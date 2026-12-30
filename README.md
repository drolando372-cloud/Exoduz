# Exterminio (antes Neblina)
Supervivencia con blindados en un corredor tomado por la Neblina. Godot 4.7+, Android, horizontal, sin conexión.

> **Para cualquier IA o desarrollador (Claude, Gemini, etc.):** lee primero `AGENTS.md`, `PROJECT_STATE.md` y `CHANGELOG_IA.md` antes de editar.

- `data/`: vehículos y mapas (`irwin.json`, `mision_2.json`). Añadir un vehículo es crear su archivo y sus imágenes.
- `scripts/nucleo`: arranque, guardado, sonido y prueba automática. `misiones.gd` es la campaña en orden: premios, entregas y textos del taller.
- `scripts/operacion`: misión, mundo, marea, tanque, colosos, niebla y reglas. `cerebro.gd` es la cabeza que comparten las criaturas grandes: oír, recordar y elegir qué hacer. `escolta.gd` conduce a los vehículos de la escuadra que no llevas tú. La artillería (los que llevan `curvo`) va detrás y los demás la cubren.
- `scripts/interfaz`: portada, introducción, hangar, tutorial, mandos y lectura de combate.
- `sonido/`: efectos y música dinámica de 4 estados (`calma`, `grieta`, `horda`, `evacuacion`).

Colores: el verde veneno es solo de los Huecos y sus grietas; lo nuestro es ámbar.
Letra: Anonymous Pro, licencia OFL (`arte/letra/OFL.txt`).

EXODUS, el prototipo anterior, queda archivado en la rama `v11`.

## Firma del APK
El flujo de GitHub firma con el secreto `FIRMA_APK` (el almacén de claves en base64). Mientras no cambie, cada APK se instala encima del anterior y conserva la partida (`com.neblina.game`). Sin el secreto compila igual, pero con una firma nueva cada vez.
