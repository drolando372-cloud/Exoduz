# Protocolo de trabajo para IAs y desarrolladores — Exterminio

Antes de modificar cualquier archivo dentro de `neblina/`, **lee en este orden**:

1. `PROJECT_STATE.md` — Estado actual, decisiones aprobadas/bloqueadas y qué está prohibido romper.
2. `CHANGELOG_IA.md` — Historial de Pull Requests (qué se cambió, en qué archivos y por qué).

## Reglas obligatorias

- **No mezclar proyectos:** El juego real vive en `neblina/` (Godot 4.7+, Android). El prototipo antiguo `EXODUS` en la raíz / rama `v11` **no se toca**.
- **Nombre e ID de paquete:** El nombre visible es **`Exterminio`**. Conservar `package/unique_name="com.neblina.game"` en `export_presets.cfg` para que cada APK actualice encima del anterior sin borrar partidas.
- **No pisar el HUD personalizado del usuario:** El usuario organiza sus botones desde el menú de configuración (`scripts/interfaz/mandos.gd`). **No mover ni sobrescribir** posiciones/tamaños/opacidades en `mandos.gd`. Todo botón nuevo contextual (ej. remolque, apoyo aéreo) debe registrarse en `mandos.gd` y mostrarse solo cuando corresponda.
- **Un PR reversible por iteración:** Documentar cambios claros para poder cerrar o revertir un PR sin perder la versión anterior funcional.
- **Al terminar cada PR/sesión:**
  1. Añade una entrada arriba en `CHANGELOG_IA.md` (fecha, número de PR, herramienta/autor, archivos tocados, resumen, notas de reversión y qué queda pendiente).
  2. Actualiza `PROJECT_STATE.md` si cambió alguna mecánica, decisión o elemento del roadmap.
