// Lower-panel GBA picture for the RG DS: a small CPU dumb-buffer presenter on DSI-1's
// independent CRTC. It shares glvk's DRM master fd and leaves the top-screen Vulkan/DRM
// swapchain untouched. Disabled unless COLO_GBA_SCREEN=bottom and COLO_GBA2 (mGBA) is set.
#include "gx_gba_bottom.h"
#include "gx_internal.h"

#include <algorithm>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>

#if defined(__linux__) && defined(SMS_GX_HAVE_DRM)
#include "vk/glvk.h"
#include <drm/drm_fourcc.h>
#include <errno.h>
#include <fcntl.h>
#include <sys/mman.h>
#include <unistd.h>
#include <xf86drm.h>
#include <xf86drmMode.h>
#endif

namespace gx {
namespace {

#if defined(__linux__) && defined(SMS_GX_HAVE_DRM)
struct Bottom {
    bool tried = false;
    bool active = false;
    bool driven = false;
    int fd = -1;
    uint32_t connector = 0, crtc = 0, fb = 0, handle = 0, pitch = 0;
    uint32_t width = 0, height = 0;
    drmModeCrtc* oldCrtc = nullptr;
    drmModeModeInfo mode{};
    uint8_t* map = nullptr;
    size_t mapSize = 0;
    std::string lastCaption;
    int lastState = -1;
    bool lastHadFrame = false;
    std::vector<uint8_t> capPx;
    int capW = 0, capH = 0;
    const uint8_t kBg[4] = {16, 18, 24, 200};
    const uint8_t kText[4] = {235, 238, 245, 255};
};
Bottom s_bottom;

bool envBottom(void) {
    const char* e = getenv("COLO_GBA_SCREEN");
    return e && (!strcmp(e, "bottom") || !strcmp(e, "1"));
}

bool envMgba(void) {
    const char* e = getenv("COLO_GBA2");
    return e && *e;
}

void bottomCleanup(bool restore) {
    Bottom& b = s_bottom;
    if (b.fd >= 0) {
        if (restore && b.driven && b.oldCrtc && b.oldCrtc->mode_valid) {
            const int r = drmModeSetCrtc(b.fd, b.oldCrtc->crtc_id, b.oldCrtc->buffer_id,
                                         b.oldCrtc->x, b.oldCrtc->y, &b.connector, 1,
                                         &b.oldCrtc->mode);
            logmsg("GBA bottom: restored connector %u crtc %u (errno=%d)", b.connector,
                   b.oldCrtc->crtc_id, r ? errno : 0);
        }
        if (b.map && b.mapSize) munmap(b.map, b.mapSize);
        if (b.fb) drmModeRmFB(b.fd, b.fb);
        if (b.handle) drmModeDestroyDumbBuffer(b.fd, b.handle);
        if (b.oldCrtc) drmModeFreeCrtc(b.oldCrtc);
    }
    b.active = false;
    b.driven = false;
    b.fd = -1;
    b.connector = b.crtc = b.fb = b.handle = b.pitch = 0;
    b.width = b.height = 0;
    b.oldCrtc = nullptr;
    b.map = nullptr;
    b.mapSize = 0;
    b.lastCaption.clear();
    b.lastState = -1;
    b.lastHadFrame = false;
    b.capPx.clear();
    b.capW = b.capH = 0;
}
#endif

}  // namespace

bool gbaBottomInit() {
#if defined(__linux__) && defined(SMS_GX_HAVE_DRM)
    Bottom& b = s_bottom;
    if (b.tried) return b.active;
    b.tried = true;
    if (!envBottom() || !envMgba()) return false;
    const int fd = glvk::drmMasterFd();
    if (fd < 0) {
        logmsg("GBA bottom: unavailable (no DRM master fd); keeping the upper overlay");
        return false;
    }
    drmModeRes* res = drmModeGetResources(fd);
    if (!res) {
        logmsg("GBA bottom: no DRM modesetting resources (%s); keeping the upper overlay",
               strerror(errno));
        return false;
    }
    drmModeConnector* chosen = nullptr;
    int chosenMode = -1;
    for (int i = 0; i < res->count_connectors; i++) {
        drmModeConnector* c = drmModeGetConnector(fd, res->connectors[i]);
        if (!c) continue;
        if (c->connection != DRM_MODE_CONNECTED || c->count_modes == 0 ||
            !(c->connector_type == DRM_MODE_CONNECTOR_DSI && c->connector_type_id == 1)) {
            drmModeFreeConnector(c);
            continue;
        }
        int mode = -1;
        for (int k = 0; k < c->count_modes; k++) {
            const drmModeModeInfo& md = c->modes[k];
            if (md.hdisplay == 640 && md.vdisplay == 480)
                if (mode < 0 || (md.type & DRM_MODE_TYPE_PREFERRED)) mode = k;
        }
        if (mode < 0) {
            drmModeFreeConnector(c);
            continue;
        }
        if (chosen) drmModeFreeConnector(chosen);
        chosen = c;
        chosenMode = mode;
        break;
    }
    if (!chosen) {
        logmsg("GBA bottom: DSI-1 has no 640x480 mode; keeping the upper overlay");
        drmModeFreeResources(res);
        return false;
    }
    uint32_t crtc = 0;
    drmModeEncoder* enc = chosen->encoder_id ? drmModeGetEncoder(fd, chosen->encoder_id) : nullptr;
    if (enc) {
        crtc = enc->crtc_id;
        if (!crtc) {
            for (int i = 0; i < res->count_crtcs; i++)
                if (enc->possible_crtcs & (1u << i)) { crtc = res->crtcs[i]; break; }
        }
        drmModeFreeEncoder(enc);
    }
    if (!crtc && res->count_crtcs > 0) crtc = res->crtcs[0];
    if (!crtc) {
        logmsg("GBA bottom: no CRTC for DSI-1; keeping the upper overlay");
        drmModeFreeConnector(chosen);
        drmModeFreeResources(res);
        return false;
    }
    const drmModeModeInfo mode = chosen->modes[chosenMode];
    const uint32_t connector = chosen->connector_id;
    drmModeFreeConnector(chosen);
    drmModeFreeResources(res);

    b.fd = fd;
    b.connector = connector;
    b.crtc = crtc;
    b.width = uint32_t(mode.hdisplay);
    b.height = uint32_t(mode.vdisplay);
    b.mode = mode;
    b.oldCrtc = drmModeGetCrtc(fd, crtc);
    uint32_t handle = 0, pitch = 0;
    uint64_t size = 0;
    int r = drmModeCreateDumbBuffer(fd, b.width, b.height, 32, 0, &handle, &pitch, &size);
    if (r) {
        logmsg("GBA bottom: dumb buffer creation failed (%s); keeping the upper overlay",
               strerror(errno));
        bottomCleanup(false);
        return false;
    }
    b.handle = handle;
    b.pitch = pitch;
    b.mapSize = size_t(size);
    uint64_t off = 0;
    r = drmModeMapDumbBuffer(fd, handle, &off);
    if (r) {
        logmsg("GBA bottom: dumb buffer map failed (%s); keeping the upper overlay",
               strerror(errno));
        bottomCleanup(false);
        return false;
    }
    b.map = static_cast<uint8_t*>(mmap(nullptr, b.mapSize, PROT_READ | PROT_WRITE,
                                       MAP_SHARED, fd, off_t(off)));
    if (b.map == MAP_FAILED) {
        b.map = nullptr;
        logmsg("GBA bottom: mmap failed (%s); keeping the upper overlay", strerror(errno));
        bottomCleanup(false);
        return false;
    }
    uint32_t handles[4] = {handle, 0, 0, 0};
    uint32_t pitches[4] = {pitch, 0, 0, 0};
    uint32_t offsets[4] = {0, 0, 0, 0};
    r = drmModeAddFB2(fd, b.width, b.height, DRM_FORMAT_XRGB8888, handles, pitches, offsets,
                      &b.fb, 0);
    if (r) {
        logmsg("GBA bottom: drmModeAddFB2 failed (%s); keeping the upper overlay",
               strerror(errno));
        bottomCleanup(false);
        return false;
    }
    memset(b.map, 0, b.mapSize);
    b.active = true;
    logmsg("GBA bottom: DSI-1 connector %u crtc %u %ux%u", b.connector, b.crtc, b.width,
           b.height);
    return true;
#else
    return false;
#endif
}

bool gbaBottomActive() {
#if defined(__linux__) && defined(SMS_GX_HAVE_DRM)
    return s_bottom.active;
#else
    return false;
#endif
}

void gbaBottomPresent(const uint8_t* rgba, int sw, int sh, int srcStride, const char* caption,
                      int state, bool fresh) {
#if defined(__linux__) && defined(SMS_GX_HAVE_DRM)
    Bottom& b = s_bottom;
    if (!b.active || !b.map) return;
    const bool had = rgba && sw > 0 && sh > 0 && srcStride >= sw * 4;
    const std::string cap = caption ? caption : "";
    const bool capChanged = cap != b.lastCaption;
    if (!fresh && !capChanged && had == b.lastHadFrame && state == b.lastState) return;
    memset(b.map, 0, b.mapSize);

    int capBand = 0;
    if (!cap.empty()) {
        capBand = 28;
        if (capChanged || b.capPx.empty() || b.capW != int(b.width) || b.capH != capBand) {
            b.capW = int(b.width);
            b.capH = capBand;
            b.capPx.assign(size_t(b.capW) * b.capH * 4, 0);
            overlayFillRect(b.capPx, b.capW, b.capH, 0, 0, b.capW, b.capH, b.kBg);
            overlayText(b.capPx, b.capW, b.capH, 8, 6, cap.c_str(), b.kText, 2);
        }
        const int cw = std::min(b.capW, int(b.width));
        const int ch = std::min(b.capH, int(b.height));
        for (int y = 0; y < ch; y++) {
            uint32_t* row = reinterpret_cast<uint32_t*>(b.map + size_t(y) * b.pitch);
            const uint8_t* s = b.capPx.data() + size_t(y) * b.capW * 4;
            for (int x = 0; x < cw; x++)
                row[x] = (uint32_t(s[x * 4]) << 16) | (uint32_t(s[x * 4 + 1]) << 8) |
                         uint32_t(s[x * 4 + 2]);
        }
    }
    if (had) {
        const int availH = std::max(1, int(b.height) - capBand);
        int scale = std::max(1, std::min(int(b.width) / sw, availH / sh));
        const int dw = sw * scale, dh = sh * scale;
        const int x0 = (int(b.width) - dw) / 2;
        const int y0 = capBand + (availH - dh) / 2;
        for (int y = 0; y < dh; y++) {
            const int sy = y / scale;
            const uint8_t* srow = rgba + size_t(sy) * srcStride;
            uint32_t* drow = reinterpret_cast<uint32_t*>(b.map + size_t(y0 + y) * b.pitch);
            for (int x = 0; x < dw; x++) {
                const int sx = x / scale;
                const uint8_t* p = srow + size_t(sx) * 4;
                drow[x0 + x] = (uint32_t(p[0]) << 16) | (uint32_t(p[1]) << 8) | uint32_t(p[2]);
            }
        }
    }
    const int r = drmModeSetCrtc(b.fd, b.crtc, b.fb, 0, 0, &b.connector, 1, &b.mode);
    if (r) logmsg("GBA bottom: drmModeSetCrtc failed (%s)", strerror(errno));
    else b.driven = true;
    b.lastCaption = cap;
    b.lastState = state;
    b.lastHadFrame = had;
#else
    (void)rgba; (void)sw; (void)sh; (void)srcStride; (void)caption; (void)state; (void)fresh;
#endif
}

void gbaBottomShutdown() {
#if defined(__linux__) && defined(SMS_GX_HAVE_DRM)
    bottomCleanup(true);
#else
#endif
}

}  // namespace gx
