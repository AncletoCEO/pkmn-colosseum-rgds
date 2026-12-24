// Optional lower-panel GBA presenter (DSI-1 / CRTC 71 on the RG DS), separate from the
// Vulkan/DRM top-screen swapchain. It shares the DRM master fd owned by glvk and uses a
// CPU dumb buffer, because libmali cannot export memory and VK_KHR_display has no displays.
#ifndef SMS_GX_GBA_BOTTOM_H
#define SMS_GX_GBA_BOTTOM_H

#include <stdint.h>

namespace gx {

// Called from the GL thread while presenting. Returns true when the bottom output was
// enabled, COLO_GBA2 is configured, and DSI-1 could be acquired. Safe to call repeatedly.
bool gbaBottomInit();
bool gbaBottomActive();
// rgba is the 240x160 GBA picture (stride bytes per row), or null when off/blank.
void gbaBottomPresent(const uint8_t* rgba, int width, int height, int stride,
                      const char* caption, int state, bool fresh);
// Restores DSI-1's previous CRTC/mode before glvk closes the DRM fd/master.
void gbaBottomShutdown();

}  // namespace gx

#endif
