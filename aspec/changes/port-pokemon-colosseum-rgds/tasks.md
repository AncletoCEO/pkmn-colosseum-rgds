# Tasks: Port nativo de Pokémon Colosseum para Anbernic RG DS (definición e investigación)

> Change de definición: todas las tareas están pendientes y no se implementa nada en esta iteración.
> Las decisiones abiertas están en `proposal.md` (`## Decisiones`, `Estado: propuesto`).
> `specs/` se omite por ahora: el alcance definitivo y el comportamiento funcional se especifican al acordar las decisiones y crear el change definitivo.

## Fase 0 — Definición

- [ ] 0.1 Confirmar si este change se convierte en el change definitivo o se reemplaza al hacer apply.
- [ ] 0.2 Decidir base de código (OrreDROID + PR #681 vs otro fork del port) y backend de render (GLES 3.1 recomendado vs Vulkan + PanVK/KMS).
- [ ] 0.3 Definir criterio de aceptación de rendimiento (fps mínimos en campo y batalla, 30 fps/1x/4:3) y fallback si no se alcanza (Android OrreDROID / optimizaciones).
- [ ] 0.4 Definir distribución (zip PortMaster-format personal, licencias/créditos), manejo de la ISO (lectura directa vs extracción), controles (gptokeyb2 vs pad SDL) y uso/estado de la segunda pantalla; confirmar que no se busca PR upstream.

## Fase 1 — Spike de viabilidad (arm64 Linux + rendimiento)

- [ ] 1.1 Preparar un build aarch64 Linux del port nativo adaptando el PR #681 (OrreDROID/port), sin datos del juego; verificar el binario resultante.
- [ ] 1.2 Ejecutar en la RG DS con BananaOS y la ISO en `gamedata/`; medir arranque y fps en campo y batalla con `COLO_FPS=30`, `SMS_GX_SCALE=1`, 4:3 y sin extras; registrar resultados contra el criterio 0.3.
- [ ] 1.3 (Opcional) Probar el APK de OrreDROID en el Android 14 stock de la RG DS si el driver Mali soporta Vulkan 1.1 + dynamic rendering + timeline semaphores, como referencia de rendimiento o fallback.

## Fase 2 — Renderer GLES 3.1 en `sms_gx` (si se aprueba esa ruta)

- [ ] 2.1 Auditar el uso de GL/GLSL de `sms_gx` frente a Panfrost GLES 3.1: geometry shaders, `gl_ClipDistance`, `glDrawElementsBaseVertex`, `ARB_shader_image_load_store`, caché de programas, `glBufferStorage`, targets float y formatos de `glReadPixels`; documentar brechas y fallbacks.
- [ ] 2.2 Agregar selección de contexto OpenGL ES en SDL y carga de entry points GLES (SDL/EGL), con fallback de líneas de 1 px y early-Z equivalente al backend Vulkan/Metal.
- [ ] 2.3 Emitir GLSL ES 310 para los shaders generados y fijos; validar con selftest/render mínimo antes de avanzar a escenas del juego.

## Fase 3 — Integración BananaOS + empaquetado PortMaster

- [ ] 3.1 Escribir el script de lanzamiento estilo PortMaster (`control.txt`, `mod_${CFW_NAME}.txt`, `get_controls`, gptokeyb2, `bind_directories`, `pm_finish`) con panel superior, 640×480, SDL KMSDRM y variables de rendimiento (30 fps, 1x, 4:3, extras off).
- [ ] 3.2 Armar el paquete PortMaster-format (`port.json`, `gameinfo.xml`, README, screenshot real 640×480, `licenses/`) sin symlinks, sin datos del juego y sin SDL2/drivers empaquetados.
- [ ] 3.3 Configurar guardados en `$XDG_DATA_HOME/colo-port` (bajo `/data/home`) y carga de `gamedata/GC6E01.iso`; probar instalación manual/zip en BananaOS y salida limpia al menú.

## Fase 4 — Validación, rendimiento y cierre

- [ ] 4.1 Validar en RG DS: título, Nueva Partida, campo, batalla, guardado/carga, retorno desde Ports; registrar problemas.
- [ ] 4.2 Perfilar y ajustar (flags Cortex-A55/-O3, opciones visuales, threading) hasta cumplir 0.3; documentar fps reales y limitaciones.
- [ ] 4.3 Actualizar `## Decisiones` con lo resuelto, actualizar/crear `specs/` si se define comportamiento, documentar licencias/créditos y no-soporte de PortMaster upstream; cerrar con `/cleto-archive`.

E2E no viable: no hay herramienta de test declarada (sin `.ancletorc`, `PRODUCT.md` ni `package.json`) y el cambio es de definición/spike sobre hardware, no de web.
