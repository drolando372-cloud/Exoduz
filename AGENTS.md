# Protocolo de trabajo para IAs y desarrolladores — Exterminio

Antes de modificar cualquier archivo del repositorio, **lee en este orden**:

1. `MASTER_DOC.md` — Historia, personajes, campaña, mecánicas, tabla de vehículos, fórmulas de balanceo y arquitectura completa.
2. `PROJECT_STATE.md` — Decisiones bloqueadas, estado actual y roadmap inmediato.
3. `CHANGELOG_IA.md` — Historial cronológico de Pull Requests y sesiones previas.

## Reglas obligatorias

- **Rama única:** El juego oficial **Exterminio** vive en la raíz de la rama **`main`**. (El viejo prototipo espacial `EXODUS` quedó archivado en `legacy-exodus`; no lo resucites ni subas archivos `.zip` de parches).
- **Nombre e ID de paquete:** El nombre visible es **`Exterminio`**. Conservar `package/unique_name="com.neblina.game"` en `export_presets.cfg` para que cada APK actualice encima del anterior sin borrar partidas.
- **No pisar el HUD personalizado del usuario:** El jugador organiza sus botones desde Opciones (`scripts/interfaz/mandos.gd`). **No mover ni sobrescribir** posiciones/tamaños/opacidades guardadas en `puestos`. Todo botón contextual nuevo debe registrarse en `RADIOS` y `NOMBRES` de `mandos.gd`.
- **Tipado GDScript 4.7:** Evita inferencias `Variant` ambiguas (`godot --headless --import` debe pasar con 0 `SCRIPT ERROR` y 0 `Parse Error`).
- **Compilación Android:** Todo push a `main` dispara `.github/workflows/android_apk.yml` y genera `exterminio-android-apk`.
- **Al terminar cada sesión o PR:**
  1. Añade una entrada arriba en `CHANGELOG_IA.md` (fecha, autor/IA, archivos tocados, resumen y verificación).
  2. Actualiza `PROJECT_STATE.md` y `MASTER_DOC.md` si cambió alguna mecánica, vehículo, balance o decisión.
