# Registro de cambios (Changelog compartido entre IAs)

> Regla: cada PR o sesión (Claude, Gemini o humano) añade una entrada **arriba del todo**.

---

## PR #27 — 2026-12-30 · Gemini (sobre PR #26)
**Estado:** Parche preparado y validado estáticamente (sin CLI de Godot en este entorno).
**No tocados (bloqueo explícito):** techos/tejados, círculo rojo del taller, marcas de entrada e historia de Prólogo (`irwin_prologo.gd`) y Misión 1 (`irwin.gd`); pistas de audio (pendientes del documento y pistas nuevas del usuario).

### Cambios realizados
- **Corrección de «Abandonar la operación» (`scripts/operacion/operacion.gd`):**
  - `_abandonar()` dejaba caer la vida a `0.0` y dependía de `_morir()` (espera `await cuadro` ~8.5 s en cámara lenta), atrapando al jugador si la partida estaba frenada o con fundido negro. Ahora reinicia `escena`, `ritmo`, `frenazo`, `pantalla._tapa`, `_lamina` y `tablero`, guarda la mitad del botín y abre de inmediato la hoja de parte (`OPERACIÓN ABANDONADA`).
  - `_terminar()` ahora protege contra doble disparo, limpia fundidos negros/estado de escena, oculta el panel de pausa y comprueba `mision != null`.
- **Seguridad al retomar misión (`scripts/operacion/operacion.gd`, `scripts/operacion/irwin.gd`, `scripts/interfaz/tablero.gd`, `scripts/nucleo/guardado.gd`):**
  - `operacion._ready()` limpia `pantalla._tapa`, comprueba existencia de `pasos.desde_puesto` antes de reposicionar y ejecuta `_encuadrar(0.0)` y `atmosfera.avanzar(0.0)` para asegurar encuadre válido desde el cuadro 1.
  - `irwin.gd`: acota `etapa` a `1..9`, corta `_abre()`/`_historia()` si `op.terminado` es verdadero y comprueba `op.trepadores != null`.
  - `tablero.gd`: comprueba `op.mision != null` en `_dibujar_jefe()`.
  - `guardado.gd`: valida que `puestos`, `botones`, `garaje`, `oidos`, `paginas`, `pintas` y `camuflajes` tengan el tipo esperado al cargar el JSON.
- **Identificador visual (`scripts/interfaz/menu.gd`):**
  - Pie del menú actualizado a `PR #27 · RETOMAR/SALIR`.

---

## PR #26 — 2026-12-30 · Gemini (sobre PR #25)
**Estado:** Parche completo preparado y verificado estáticamente (compilación APK en GitHub Actions).
**No tocados:** `scripts/operacion/trepadores.gd`, cadencia de ametralladora, `scripts/nucleo/guardado.gd`, posiciones guardadas `botones` en `mandos.gd`, raíz de `EXODUS`.

### Cambios realizados
- **Banda sonora clásica épica orquestal (`sonido/musica_metal.wav`, `scripts/nucleo/sonido.gd`, `scripts/nucleo/principal.gd`, `scripts/operacion/operacion.gd`):**
  - Reemplazada la pista anterior por una composición sinfónica épica de 20.00 s (8 compases en Re menor a 96 BPM, 32 kHz PCM mono sin aliasing ni clipping) con sección de cuerdas (contrabajos, violonchelos, ostinato marcato y violines en octavas), metales nobles (trompas y trombones), timbales afinados con redobles crecientes, platillos sinfónicos y reverberación circular de sala de conciertos.
  - Nuevo estado `"menu"` activado en `principal.menu()` y nuevo estado `"combate"` para escaramuzas medias (`marea.activas() > 35`), además de `"grieta"`, `"horda"` y `"evacuacion"`, reiniciando a `"calma"` al entrar al hangar, desplegar, morir o terminar.
- **Identificador visual y flujo GitHub (`.github/workflows/aplicar_parche.yml`, `scripts/interfaz/menu.gd`):**
  - Pie del menú actualizado a `PR #26 · SINFÓNICA`.
  - Actualizado `aplicar_parche.yml` para dispararse al subir `neblina_parche*.zip` a `main`, detectar automáticamente el archivo ZIP más reciente (incluyendo copias numeradas por Chrome), aceptar `Neblina` o `Exterminio` en `project.godot`, empujar a `parche-exterminio` y abrir/actualizar el PR hacia `neblina` automáticamente.
- **Corrección de compilación GDScript (`scripts/operacion/mision.gd`):**
  - Corregido `poder_escuadra()` (`for nivel: Variant in p:` en lugar de `p.keys()`) ya que `Guardado.piezas()` devuelve un `Array` de 4 niveles y provocaba `Parse Error` en `godot --headless --import`.

---

## PR #25 — 2026-12-29 · Gemini (sobre PR #24.2)
**Estado:** Parche completo preparado y verificado estáticamente (compilación APK pendiente en GitHub Actions; no hay CLI de Godot en este entorno).
**No tocados:** `scripts/operacion/trepadores.gd`, cadencia de ametralladora, contador de trepadores (se dejan intactos para Claude según pidió el usuario), posiciones guardadas `puestos` en `mandos.gd`, código fuente raíz de `EXODUS`.

### Cambios realizados
- **Controles táctiles minimalistas translúcidos (`scripts/interfaz/mandos.gd`, `scripts/interfaz/botones.gd`):**
  - Rediseño visual completo a estilo minimalista translúcido moderno con anillos finos, marcas cardinales sutiles, siluetas vectoriales limpias (`fuego`, `salva`, `a10`, `cable`, `motor`, `palanca`, `tanque0/1`, pausa) y respeto del 100% a las posiciones, tamaños y opacidades guardadas en `puestos`.
  - Botones `a10` (arrastre para fijar corredor) y `cable` (toque simple; solo visible cuando hay aliado caído en rango, se está remolcando o dentro del editor de Opciones) registrados en `RADIOS` y `NOMBRES`.
- **Ataque normal A-10 y mecánica de remolque/taller (`scripts/operacion/aviacion.gd`, `scripts/operacion/operacion.gd`, `scripts/operacion/campo_prueba.gd`, `scripts/operacion/irwin_prologo.gd`):**
  - `aviacion.pasada_a10()` reutiliza el avión `alto_avion`, sombra, sonido `"avion"`, trazadoras, polvo, humo, `explotar()` y `estallido.soltar_onda()` en ráfaga recta de 30 mm (sin napalm / sin hogueras).
  - Corredor de vista previa oeste→este en `_mira_a10()`, recarga `RECARGA_A10 = 48.0`, desactivado en el prólogo del museo y pre-cargado en laboratorio (`campo_prueba.gd`) y misiones abiertas.
  - Cable de acero visible con física de arrastre/reducción de velocidad (`0.64`), polvo/chispas al remolcar y reparación acelerada (`2.6×`, restaura al `65%`) con chispas/destello/sonido de taller al llevar el tanque caído a una `estacion` con reserva.
- **Audio metal interactivo (`scripts/nucleo/sonido.gd`, `sonido/musica_metal.wav`):**
  - Regenerado `musica_metal.wav` (7.50 s exactos a 128 BPM, bucle sin chasquidos, guitarras palm-muted filtradas + lead de metales + doble bombo/caja/ride, pico normalizado a 0.90).
  - Protecciones contra nulos en `_pulso`/`_metal`, cálculo seguro de `loop_end` y transición suave de `pitch_scale` por estado (`grieta`, `horda`, `evacuacion`).
- **Workflows GitHub Actions (`.github/workflows/neblina_parche.yml`, `.github/workflows/android_build.yml`):**
  - Eliminado `android-actions/setup-android@v3` (que fallaba por inputs inválidos `api-level`/`build-tools-version`/`cache` y conflicto con `cmdline-tools;20.0` preinstalado). Reemplazado por paso bash directo usando `sdkmanager` del runner.
  - Habilitado `pull_request` sobre cualquier rama que modifique `neblina/**` o `.github/workflows/neblina_parche.yml`.

---

## PR #24.2 — 2026-12-29 · Gemini (sobre PR #24 / PR #24.1)
**Estado:** Parche preparado y verificado estáticamente (compilación APK pendiente en GitHub Actions).
**No tocados:** `scripts/interfaz/mandos.gd`, `scripts/operacion/trepadores.gd`, cadencia de ametralladora (se dejan intactos para ajuste con Claude según pidió el usuario), raíz de `EXODUS`.

### Cambios realizados
- **Menú principal táctico moderno (`scripts/interfaz/menu.gd`):**
  - Reemplazada la libreta inclinada de la portada por un chasis blindado oscuro con remaches, esquinas ámbar, cabecera `CONFIDENCIAL // FORT IRWIN` con LED pulsante y tipografía nítida.
  - Fondo dinámico con movimiento lento sobre `arte/menu/portada.jpg`, bandas de niebla desértica en desplazamiento y viñeta cinematográfica (se pausa automáticamente al abrir modales para ahorrar batería).
  - Tarjeta de estado de campaña con progreso (`P / M1 / M2`), balizas recuperadas (`X/5`) y chatarra; botones tácticos de respuesta inmediata con insignias y ficha de radio actualizada para Mori.

### Verificación
- Balance sintáctico de paréntesis/corchetes/llaves/comillas, firmas heredadas de `Papel` y rutas `res://` en `menu.gd`: **0 errores**.

---

## PR #24 — 2026-12-29 · Gemini (sobre base PR #22 / PR #23)
**Estado:** Parche preparado y verificado estáticamente (compilación APK pendiente en GitHub Actions).
**No tocados:** `scripts/interfaz/mandos.gd`, raíz de `EXODUS` (`src/`, `scripts/`, `scenes/`, `project.godot` raíz).

### Cambios realizados
- **Prólogo / Museo / Almacén (`irwin_prologo.gd`, `irwin.gd`, `marea.gd`, `operacion.gd`, `alturas.gd`):**
  - Limpieza real del patio interior del museo (`limpiar_rect`) antes y después del cierre del portón; portón blindado reforzado con cierre pesado (`1.15s`); horda visible golpeando afuera con `horda_en_escena = true`.
  - 1.ª grieta con reacción de sorpresa del soldado; 2.ª grieta con núcleo negro opaco (`grieta.gdshader`, `grietas_negras.gd`).
  - Almacén sin vigas/claraboyas: grieta interna, Coloso bloqueando salida y horda rodeando afuera.
- **Misión 1 y balanceo (`irwin.gd`, `mision.gd`, `colosos.gd`):**
  - Cerco de Ruiz sincronizado con cruce de `_tanques[4]` (con guarda `_tanques.size() > 4` y timeout 6s) + ataque externo y Colosos.
  - Goldstone sin regeneración de antena y `70%` de foco en la antena (`objetivo_prioritario` / `peso_prioritario`).
  - Tina sin criatura mímica, sin bengalas aleatorias, sin tarjeta duplicada de Wilk (`_anunciadas`).
  - Protección de pantalla negra en `cine(false)` y `_con_kern()`.
  - Balanceo dinámico más exigente (`presion_balance` `1.0..4.0` + más Colosos).
- **Convoyes y HUD (`irwin.gd`, `tablero.gd`):**
  - Convoy en ruta fija lenta con freno automático ante grietas e indicadores `1-2-3` con % de vida y etiqueta `FRENO`.
  - Flecha de objetivo corregida para no desviar hacia atrás; diálogos con opacidad completa hasta el final; `_dibujar_parte` compactado sin tocar `mandos.gd`.
- **Iluminación y arquitectura (`atmosfera.gd`, `hogueras.gd`, `cielo.gdshader`, `alturas.gd`, `mundo.gd`):**
  - Faros apagados de día y fuegos/faros/noche al `65-75%`.
  - Ventanas laterales acotadas sin estiramiento excesivo.
  - Techo del museo con sombra y borde elevado; taller con llave mecánica (sin círculo rojo) y franjas amarillas + `P` en entradas transitables.
- **Renombre y audio (`project.godot`, `export_presets.cfg`, `menu.gd`, `cuaderno.gd`, `sonido.gd`, `sonido/*.wav`):**
  - Renombre visible a **`Exterminio`** (conservando `com.neblina.game`) y libreta a **`Informe de Inteligencia`** (carpeta militar oscura).
  - Música dinámica de 4 estados (`calma`, `grieta`, `horda`, `evacuacion`) + `musica_alerta.wav` y WAVs mejorados (`multitud.wav`, `rugido.wav`, `topetazo_0.wav`, `topetazo_1.wav`, `garras_0..2.wav`).
- **CI y documentación compartida (`.github/workflows/neblina_parche.yml`, `AGENTS.md`, `PROJECT_STATE.md`, `CHANGELOG_IA.md`, `README.md`):**
  - Workflow actualizado para compilar `exterminio-pr24-android-apk` en pushes y PRs hacia `neblina`.
  - Sistema de auditoría y relevo entre Claude/Gemini creado dentro de `neblina/`.

### Verificación
- Balance sintáctico de paréntesis/corchetes/llaves/comillas en 18 `.gd`/`.gdshader`, verificación de rutas `res://`, integridad de 8 WAV PCM 16-bit mono y `project.godot`/`export_presets.cfg`: **0 errores**.
- Pendiente: compilación real en GitHub Actions y prueba en dispositivo Android.

### Reversión
- Cerrar el PR o revertir el commit de PR #24 restaura exactamente la versión PR #23 en `neblina`.

---

## PR #23 — 2026-12-29 · Gemini (sobre base PR #22)
**Estado:** Fusionado/probado por el usuario. Motivó las correcciones del PR #24 (museo seguía mostrando enemigos pausados, horda pausada, puertas blandas, techo museo en suelo, iluminación alta, audio mejorable).

---

## PR #22 — Claude (base actual de `neblina`)
**Estado:** Última versión estable previa desarrollada con Claude.
**Referencia:** Punto seguro de retorno si algún PR posterior se descarta.
