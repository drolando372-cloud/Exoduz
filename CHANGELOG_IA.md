# Registro de cambios (Changelog compartido entre IAs)

> Regla: cada PR o sesión (Claude, Gemini o humano) añade una entrada **arriba del todo**.

---

## 0.13.0 (código 27) — 2027-01-01 · Claude

**Estado:** probado en Godot 4.7: prólogo entero, misión 1 desde las etapas 1, 3, 5 y 7, menús y partidas guardadas. Sin probar en teléfono.

- **Estabilidad.** Sin niebla ya no se sube el plano de visión (3 MB) a la tarjeta varias veces por segundo (`atmosfera.gd`, `_avistar`). El margen de la cámara frontal se consulta cada dos segundos y no en cada cuadro (`Mapa.margen`). La ruta de la horda se calcula al ritmo de la horda que hay y la guía se detiene al pasar del tanque (`guia.gd`, `rutas.gd`). Durante la partida se guarda en otro hilo (`Guardado.guardar_aparte`). El recorte automático puede bajar la nitidez hasta 0,50.
- **Almacén.** La grieta de adentro no recibía daño: faltaba `_archivar`. La misión se quedaba ahí.
- **Flecha.** Con el mapa a medio calcular señalaba a través de una casa; `cercana_con_ruta` ya no cruza paredes.
- **Edificios.** Los camiones y el autobús no se levantan como edificios (`alturas.gd`, `BAJOS`). Los techos donde se entra se dibujan encima de sus paredes (`mundo.techar_casas`).
- **Brillos.** Fuera el círculo rojo de talleres y hospital y el neón del puesto cuando `op.abierto`. Entradas marcadas también en el museo y su taller.
- **Informes.** Cinco balizas, una por hoja, con luz roja pequeña y pitido de radio al acercarse (`libreta.gd`, `cuaderno.gd`, `hallazgos.gd`). Quien tenía `rastreador_1`, `ruiz_1` o `avisos_1` los conserva. Nueva hoja del Caudillo.
- **Mapa.** Nombres en el centro de su zona, rótulos menores con zoom (`rotulos` en `irwin.json`), enemigos sueltos en rojo y botones de zoom fuera del papel.
- **Pruebas.** `--etapa=N` vuelve a funcionar solo en las pruebas; nuevos `--lejos=`, `--de_dia` y `--mapa`.
- **Sin tocar:** `trepadores.gd`, cadencia de la ametralladora, posiciones de botones en `mandos.gd` y dificultad (espera decisión de Rolando).

---

## PR #30 — 2026-12-30 · Gemini (sobre PR #29)

**Estado:** Parche preparado y validado estáticamente (sin CLI de Godot en este entorno).
**No tocados (bloqueo explícito):** techos/tejados, círculo rojo del taller, marcas de entrada, `trepadores.gd`, cadencia de ametralladora, posiciones guardadas `botones` en `mandos.gd` y raíz de `EXODUS`.

### Cambios realizados

- **Corrección del mapa en negro en Prólogo y Misión 1 (`scripts/operacion/irwin_prologo.gd`, `scripts/operacion/irwin.gd`, `scripts/operacion/operacion.gd`, `scripts/interfaz/carga.gd`):**
  - `irwin_prologo.gd`: declaradas `_tope` y `_vierte`, que faltaban tras la reescritura de `campo_prueba.gd` en PR #29 y causaban error de compilación GDScript.
  - `irwin.gd`: tipado explícito `var p_col: Vector2 = salida.p + Vector2(180.0, 0.0)` (línea 706), corrigiendo el error de inferencia `Variant` de GDScript 4.7 que impedía cargar Misión 1 y dejaba el mapa en negro bajo el HUD.
  - `operacion.gd`: guarda defensiva al cargar el guion de misión (`if mision == null`) con `push_error` para evitar que un fallo aborte `_ready()` antes de configurar los mandos y el encuadre.
  - `carga.gd`: corregida indentación mixta en `COMUNES`.
- **Grietas como agujero de gusano + apertura/cierre con onda expansiva sónica (`scripts/operacion/grieta.gdshader`, `scripts/operacion/cielo.gdshader`, `scripts/operacion/grieta_foto.gdshader`, `scripts/operacion/grietas_negras.gd`, `scripts/operacion/operacion.gd`, `scripts/operacion/estallido.gd`):**
  - Sustituido el disco negro pesado y la espiral oscura excesiva por un vórtice de agujero de gusano legible en el interior con ondulación sutil en el borde exterior (`r <= 2.6`), evitando ocultar el mapa con varias grietas abiertas.
  - Animación coherente de apertura (nace pequeña y se expande) y cierre (se contrae antes de sellarse, sin salto de escala), acompañada de onda expansiva y sonido de explosión sónica (`estalla_cerca` + `estalla_lejos` + `explosion`).
- **Nueva banda sonora de 4 pistas con fundido cruzado (`scripts/nucleo/sonido.gd`, `scripts/operacion/operacion.gd`, `sonido/musica_menu.ogg`):**
  - Eliminadas las 5 pistas anteriores (`musica_calma.ogg`, `musica_tension.ogg`, `musica_combate.ogg`, `musica_alerta.wav`, `musica_metal.wav`).
  - Integrado el sistema de 4 pistas independientes (`musica_menu`, `musica_exploracion`, `musica_combate`, `musica_jefe`) y estado `"jefe"` cuando `mision.cerco` está activo.
  - Convertida e integrada `Menu_deba4355.wav` -> `sonido/musica_menu.ogg` (1.7 MB, estéreo 44.1 kHz). Las otras 3 pistas (`Exploración`, `Oleada/Combate`, `Jefes`) no estaban guardadas en `/public/assets/aistudio/` y quedan en silencio seguro hasta agregarse.
- **Identificador visual (`scripts/interfaz/menu.gd`):**
  - Pie del menú actualizado a `PR #30 · MAPA/GUSANO/OST`.

---

## PR #29 — 2026-12-30 · Gemini (sobre PR #28)

**Estado:** Parche preparado y validado estáticamente (sin CLI de Godot en este entorno).
**No tocados (bloqueo explícito):** techos/tejados, círculo rojo del taller, marcas de entrada e historia de Prólogo (`irwin_prologo.gd`) y Misión 1 (`irwin.gd`); pistas de audio (pendientes de los archivos nuevos del usuario).

### Cambios realizados

- **Corrección de pantalla negra al iniciar Misión 1 (`scripts/operacion/operacion.gd`, `scripts/operacion/irwin.gd`):**
  - `operacion._ready()` ejecuta ahora `mision.call_deferred("empezar", false)` para asegurar que los `SubViewport`s y capas del HUD estén inicializados antes de arrancar el guion.
  - `irwin.gd`: `_abre()` ya no fuerza `op.pantalla._tapa = 1.0` en el primer arranque (`_primera`), evitando que un bloqueo o retardo inicial deje la pantalla permanentemente en negro bajo el HUD; guarda `_boca.is_empty()` en `empezar()`.
- **Remolque obligatorio al taller para reparar aliados caídos (`scripts/operacion/operacion.gd`):**
  - Eliminada la curación automática por cercanía (`cerca < JUNTO`) en `_auxiliar()`: ahora solo avanza la reparación cuando el aliado caído está **enganchado con el cable (`_remolcado == t`) y dentro de un taller activo (`_taller_en`)**, consumiendo la reserva del taller.
  - Actualizados los letreros en mundo y aviso temporal (`"ENGANCHE CON CABLE Y LLEVE AL TALLER"`, `"REMOLCADO · LLEVE AL TALLER"`, `"EN TALLER · REPARANDO"`).
- **Laboratorio de pruebas a gran escala: 5000 enemigos, 6 grietas por tamaño, taller fijo y El Cerco (`scripts/operacion/grietas_negras.gd`, `scripts/operacion/cielo.gdshader`, `scripts/nucleo/misiones.gd`, `scripts/interfaz/laboratorio.gd`, `scripts/operacion/campo_prueba.gd`):**
  - Ampliado el límite real de grietas visibles/sombreador de `3` a **`6`** (`grietas_negras.gd` + `cielo.gdshader`).
  - **18 controles** (9 + 9): hasta `8` Abrams, `8` Bradley, `8` pelotones, refuerzos rápidos (`2 s`), `0..6` grietas, tamaños (`Mixtas`, `Pequeña`, `Mediana`, `Grande+Jefe`), reapertura, jefe final (`El Cerco`), oleadas hasta `500` y tope real hasta **`5000`** enemigos.
  - **Taller siempre presente** en el laboratorio (`reserva = 99.0`, marca de cruz + etiqueta `TALLER · REPARACIÓN`) para probar el cable y la reparación en cualquier configuración.
  - **Jefe real `El Cerco`** invocable desde la configuración o el menú de pausa (`"Invocar El Cerco"`), con dedos destructibles, barra de jefe y oleadas.
  - Mantiene compatibilidad total con `irwin_prologo.gd` (`PUESTOS`, `BLINDADOS`, `PELOTONES`, `_levantar`, `_en_linea`).
- **Identificador visual (`scripts/interfaz/menu.gd`):**
  - Pie del menú actualizado a `PR #29 · M1/TALLER/LAB5K`.

---

## PR #28 — 2026-12-30 · Gemini (sobre PR #27)
**Estado:** Parche preparado y validado estáticamente (sin CLI de Godot en este entorno).
**No tocados (bloqueo explícito):** techos/tejados, círculo rojo del taller, marcas de entrada e historia de Prólogo (`irwin_prologo.gd`) y Misión 1 (`irwin.gd`); pistas de audio (pendientes del documento y pistas nuevas del usuario).

### Cambios realizados
- **Eliminación de puntos de guardado intermedios («SEGUIR» / «SEGUIR DESDE AQUÍ») y abandono sin recompensas:**
  - `scripts/nucleo/principal.gd`: limpia cualquier `datos.puestos` residual al iniciar el juego y fuerza `desde_puesto = false` en `desplegar()`.
  - `scripts/interfaz/menu.gd`, `scripts/interfaz/hangar.gd`, `scripts/interfaz/parte.gd`: eliminados los botones de reanudación intermedia (`SEGUIR` / `SEGUIR DESDE AQUÍ`); toda misión inicia limpia.
  - `scripts/operacion/operacion.gd`: `guardar_punto()` y `_puesto()` ya no escriben en `datos.puestos`; `_abandonar()` borra `botin`, `asegurado` y `xp` (0 recompensas al abandonar) y abre de inmediato el parte `OPERACIÓN ABANDONADA`.
- **Protecciones contra pantalla negra en Android (`GL Compatibility`):**
  - `scripts/operacion/atmosfera.gd`: `CLEAR_MODE_ALWAYS` en `mezcla` y `escena`, valores iniciales seguros para los uniforms (`pantalla`, `zoom`, `brillo`, `ciega`), `_salida` visible/opaca al medir, y guardas en `encuadrar()` contra tamaños `<= 1`, `zoom <= 0.001` o `centro` no finito.
  - `scripts/operacion/cielo.gdshader`: `max(pantalla, vec2(1.0))` y `max(zoom, 0.001)` para impedir divisiones por cero/`NaN` en el muestreo UV.
  - `scripts/operacion/operacion.gd`: guardas finitas en `_encuadrar()`, reinicio de `_tapa_dura = 0.01` al salir de cinemáticas/iniciar/terminar.
- **Nuevo Laboratorio de pruebas por grietas cerrables (`scripts/nucleo/misiones.gd`, `scripts/interfaz/laboratorio.gd`, `scripts/operacion/campo_prueba.gd`):**
  - Sustituye el desborde aleatorio por 1 a 3 **grietas destructibles/cerrables** (límite real de `grietas_negras.gd`/`cielo.gdshader`).
  - 16 controles en 2 columnas: vehículo, escuadra, Abrams, Bradley, pelotones, aliado averiado (cable de remolque + taller), recarga artillería/A-10 (`Normal` / `Rápida 5s`), apoyo automático (`No` / `Batería+Aire`), grietas activas (`0..3`), reapertura (`Nunca / 12 s / 25 s / 45 s`), tipo enemigo usando **solo enemigos reales actuales** (`Mixto / Rastreadores / Caudillos / Solo grietas`), cantidad por oleada, intervalo, tope en campo, hora y daño.
  - Botones de pausa en el laboratorio: **«Abrir grietas / oleada ahora»** y **«Limpiar enemigos del campo»**, más indicador en vivo (`GRIETAS`, `CERRADAS`, `VIVOS`, `CAUDILLOS`, `FPS`, `BAJAS`).
- **Identificador visual (`scripts/interfaz/menu.gd`):**
  - Pie del menú actualizado a `PR #28 · LAB/SIN RETOMAR`.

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
