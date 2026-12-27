# Neblina
Supervivencia con blindados en un corredor tomado por la Neblina. Godot 4.7+, Android, horizontal, sin conexión.

- `data/`: vehículos y mapas (`prologo.json`, `mision_1.json`). Añadir un vehículo es crear su archivo y sus imágenes.
- `scripts/nucleo`: arranque, guardado, sonido y prueba automática.
- `scripts/operacion`: misión, mundo, marea, tanque, colosos, niebla y reglas. `cerebro.gd` es la cabeza que comparten las criaturas grandes: oír, recordar y elegir qué hacer.
- `scripts/interfaz`: portada, introducción, hangar, tutorial, mandos y lectura de combate.
- `sonido/`: efectos y música. Las tres capas `musica_*` suenan a la vez y se mezclan según el peligro.

Colores: el verde veneno es solo de los Huecos y sus grietas; lo nuestro es ámbar.
Letra: Anonymous Pro, licencia OFL (`arte/letra/OFL.txt`).

EXODUS, el prototipo anterior, queda archivado en la rama `v11`.
