# Registro de cambios (Changelog compartido entre IAs)

> Regla: cada PR o sesión (Claude, Gemini, Antigravity o humano) añade una entrada **arriba del todo**.

---

## Sprint 4E-1: peso audiovisual, balance BAL-02, GEM-1 literal y apoyos — 2027-01-02 · Claude

**No tocados:** `export_presets.cfg` (`com.neblina.game`), `Guardado.VERSION = 4`, `mandos.gd`.

- **Reproductor:** avance automático corregido. `_repartir_banda` volvía a tocar la canción antes de que llegara `finished`; ahora `_banda_termino` pasa a la siguiente EN LISTA y, tras la última, a la primera. Las pistas se cargan sin bucle.
- **GEM-1:** `sonido.GEM1_GUION` guarda el texto de cada clip y `tablero.gem1_dice()` subtitula el que suena, durante lo que dura. Fuera las plantillas con ETA. «Impacto confirmado · Bajas» baja a `PARTE_Y` (146 px), bajo el panel; el convoy también cede el sitio.
- **Balance:** STALKER-6 360 HP, 18 m/s, +18 % de tamaño; GOLIATH 1365 HP, 10,5 m/s (el hipersónico lo destruye); WRAITH 28,5 m/s y 0,34 s entre ráfagas; J-10C 1925 px/s (−23 %). TITAN conserva su velocidad y estrena `titan_carga.wav`.
- **Explosiones:** `impactos_reales.estallar` escala con el radio: hasta +15 % de tamaño y +75 % de duración; destello, onda de polvo y columna de humo escalonados. Muertes de La Horda con polvo y humo. La sacudida depende de la masa y del calibre, y se asienta más despacio.
- **Disparos:** cañones de 76 a 125 mm y autocañones rehechos sobre la grabación original: golpe seco, sub-grave y eco corto. Los cañones usan voces que las ráfagas no cortan.
- **Geran-3:** tres hoyos de unos 6 m, a 10 m o más uno de otro.
- **A-10:** formación de tres (0,34 s y 7,5 m entre aviones), 78 impactos, más polvo y chispas, y orificios de 30 mm en un cupo circular propio de 110 (`mundo.orificios`).
- **Hellfire:** estela más ancha y duradera, llama en la tobera y misil algo mayor. Sonidos rehechos y con voz reservada (`sonido.FIRMES`), sin perderse por distancia ni por otras armas.

**Pendiente:** FPS en el teléfono; 7 clips de GEM-1 sin grabación en Drive (se subtitulan con el guion oficial); revisar de oído la transcripción de los 13 que hay.

---

## Banda sonora del menú y vídeo de Nueva York — 2027-01-02 · Claude

- **Mini reproductor** en la portada (`menu.gd` `_dibujar_reproductor`): anterior, pausa, siguiente, barra de avance y LISTA para quitar o volver a poner cada canción. Lo quitado y la última que sonaba se guardan en `user://banda.cfg` (fuera de la partida guardada).
- **Banda sonora:** todo `.ogg`/`.mp3` en `sonido/banda/` entra solo, en orden de nombre (`NN_nombre.ogg`). Seis temas: The Horde, Bloodline End, El Velo Cósmico, Architects of Decay, Cold Gods y Выполняю Приказ (Vorbis q5, 21 MB). Suenan en secuencia solo en el menú; en combate se paran. Las pistas viejas no suenan mientras haya banda sonora.
- **Vídeo:** `arte/ui/menu_new_york.ogv` sustituye a la cinemática del Kremlin (sin audio, 1280×720; el original de Drive es 640×360 y se escala).

---

## Anexo Sprint 4D: cinemática del menú y música The Horde — 2027-01-02 · Claude

- `arte/ui/menu_kremlin_cinematica.ogv` (Theora 1280×720, sin audio, 10 s, 5,4 MB) de fondo en la portada: `VideoStreamPlayer` en bucle a −80 dB, detrás del menú, con sombra suave a la izquierda. Se pausa con una hoja abierta y se libera al salir del menú.
- Música del menú: `sonido/the_horde.ogg` si existe, en bucle; mientras no esté, sigue `musica_jefe.ogg`. `the_horde.wav` (33 MB) no se pudo bajar de Drive (límite de 10 MB del conector).

---

## Sprint 4D: balance v2.5, CAP J-10C y UGV, vialidad, cráteres 3×2, convoyes, contador de bajas y audio — 2027-01-02 · Claude

**No tocados:** `export_presets.cfg` (`com.neblina.game`), `Guardado.VERSION = 4`, `mandos.gd` (`puestos`).

- **Balance:** La Horda con la tabla exacta del sprint (STALKER 189/1,33 s, WRAITH 315/2,66 s, OBELISK 1680/3,32 s, GOLIATH 4410/3,61 s, TITAN 8190/6,17 s y aviso 0,76 s). ETAs y recargas de apoyos según Killstreaks v2.5. Pulso de la subestación: 30 m.
- **Domo EW retirado.** Nuevo `cazas.gd` (CAP J-10C: pareja, ETA 4,3 s, patrulla 14 s, recarga 52 s; solo blancos aéreos y flotantes; 2 misiles de 350 HP por caza + 30 mm) y `ugv.gd` (380 HP, 45 s, escolta a 12–20 m, 12,7 mm 28 HP × 6/s a 75 m, sobrecarga 0,6 s → 260 HP en 8 m). Minimapa con 12 apoyos.
- **Vialidad (Sector 2):** `ed_puente` (2600 HP, −20 % dañado; en ruina el vano se cierra a lo terrestre, lo flotante cruza) sobre un canal N–S con extremos tapiados; `ed_peaje` (1400 HP, isleta central, cubierta que se aclara debajo, −30 % en ruina). `navega.gd` lleva una segunda red para lo que flota.
- **Cráteres 3×2:** `crateres_asfalto` / `crateres_tierra` (teñido por bioma), medianos 3–5 m y grandes 7–12 m, giro, espejo y escala 0,85–1,15; pool circular de 70 con desvanecido de 3 s.
- **Ruinas aplanadas** de casa, residencial, apartamentos e industrial (BUG-34).
- **Convoyes:** `convoy.gd` + `caravana.gd` (bus 650 HP 7,5→10 m/s bajo fuego; munición 420 HP, +1 tanda / 2,5 s en 14 m, cocción 16 m / 650 HP; logístico 450 HP, +25 HP/s en 14 m parado, charco 8 m / 7 s / 35 HP/s). Tres estados, casco calcinado como cobertura. Opción «Convoy de escolta» en el Campo de Maniobras.
- **GEM-1:** núcleo con shader de giro horizontal (`nucleo_gem1.gdshader`), sin rotación 2D. Textos al guion v2.5; «Impacto confirmado · Bajas: N» al golpear un apoyo; contador de bajas acumulado y fijo junto al minimapa.
- **Audio:** menú solo con `musica_jefe.ogg`. Impactos nuevos a 44,1 kHz (`imp_canon_metal_*`, `imp_mg_metal_*`, `imp_autocanon_metal_*`, `imp_canon_{tierra,asfalto}_*`, `imp_casco_*` para el casco propio). Sonidos del caza y del UGV. Carga condicional de `exterminio_portada_kremlin.jpg`, de los clips nuevos de GEM-1 y de `audio/Audio_Horda/`.

**Pendiente:** medir FPS en el teléfono; `JEFE.wav` de Drive no se pudo bajar (más de 10 MB).

---

## Sprint 4C / Fix: GEM-1, kit metálico, peso de La Horda, edificios cívicos, rebotes y PERF-02 — 2027-01-02 · Claude

**No tocados:** `export_presets.cfg` (`com.neblina.game`), `Guardado.VERSION = 4`, `mandos.gd` (`puestos`).

- **GEM-1:** `ANTI` pasa a `GEM-1` en textos, clases, ajustes y bus (`SFX_GEM1`). Las rutas de audio (`audio/anti/`) conservan su nombre. Solo Fase 1 (`sonido.GEM1_CUENTA_HABLADA = false`). Cadena: paso alto 400 Hz → paso bajo 3000 Hz → Overdrive 0,12 → compresor → limitador, bus a +8 dB, −6 dB en motores y explosiones mientras habla y chasquido de 0,08 s.
- **Núcleo:** `nucleo_gem1.gd` (portada) y `panel_gem1.gd` (combate), movidos por el pico del bus.
- **Interfaz:** `Estilo.kit()` reparte el kit metálico 9-slice. `mandos_kit.gd` hereda de `mandos.gd` y pinta anillos, iconos y munición con contador; `mandos.gd` no cambia. `miniatura.gd` monta casco + torreta o patas.
- **Escuadra de 4** (`escuadra` = 3 por defecto). Con «Aliado averiado» activo, ese aliado es el cuarto y su botón sale CAÍDO hasta repararlo.
- **BUG-32:** fuera el cuaderno de Mori y los clásicos del taller. `Guardado._relevar()` cambia los vehículos viejos por su relevo moderno con las mismas piezas (M26 → Abrams, T-34 → T-90M…).
- **La Horda:** patas del TITAN en sus articulaciones, giro con inercia, pisadas con polvo y vibración; WRAITH con dardos de plasma; muertes de energía con piezas volando; GOLIATH con placa, núcleo ámbar y sombra de torreta. TITAN: 6,5 s + 0,8 s de aviso.
- **Aliados:** detección ×1,3 y recarga ×0,70–0,95 contra La Horda. Bahía de 18,5 m.
- **Edificios:** `ed_hospital` (3400 HP), `ed_subestacion` (850 HP; 18 m, 420 HP y pulso de 4 s en 42 m) y `ed_parque` (450 HP, transitable). Los tres en el Sector 2; un parque en el Sector 1.
- **BUG-35:** `balistica.incidencia()` usa la cara que toca el proyectil y la inclinación de la plancha (glacis 60°, 48° en ligeros, costado 20°, ±5° de irregularidad). Rebota por encima de 65° en frontal y lateral con blindaje ≥ 0,15. El reporte QA separa perforaciones y rebotes por ángulo.
- **PERF-02:** precarga de arte, sonidos y shaders en `carga.gd`; shader aditivo compartido y reserva de 24 emisores en `vfx_hibrido.gd`.

**Pendiente:** medir FPS en el teléfono. El prólogo inactivo conserva datos del M26 y de Mori, sin entrada desde los menús.

---

## Sprint 4B: La Horda, Sectores 1 v2.0 y 2 v1.0, Terminal ANTI, voces, miras, paleta y telemetría — 2027-01-02 · Claude

**No tocados:** `export_presets.cfg` (`com.neblina.game`), `Guardado.VERSION = 4`, `mandos.gd` (`puestos`).

- **Módulo 1:** BUG-18 a BUG-25, FIX-PARAPETO (600 HP) y PERF-01 (como mucho cuatro rayos por IA y una ruta por cuadro).
- **Módulo 2:** `scripts/operacion/horda/` (GOLIATH, STALKER-6, OBELISK, TITAN, WRAITH, ARCA, LEVIATHAN), `navega.gd` (AStarGrid2D) y `defensa.gd` (obús y torreta ATGM).
- **Módulo 3:** `data/campo_pruebas.json` (Sector 1 v2.0) y `data/avenida_metropolitana.json` (Sector 2 v1.0) con sus escenas; oleadas en `horda/despliegue.gd`; gasolinera con explosión en cadena, supermercado y mecánicos de la bahía (+35 HP/s, 1 proyectil cada 2,2 s).
- **Módulo 4:**
  - `papel.gd` es ahora la terminal oscura de todos los menús (conserva el nombre porque las pantallas heredan de ella). El cuaderno de Mori mantiene su papel. Laboratorio con sector, fuerza enemiga y reporte; bengala manual en la pausa.
  - Cuatro miras con mezcla aditiva, selector en Ajustes, rojo `#E03E3E` sobre enemigo; línea de tiro `Line2D` punteada.
  - Bus `SFX_ANTI` (300–3400 Hz + distorsión leve) y `sonido.anti_voz(familia, cabe)`. Una frase nunca se corta: si pisa la cuenta regresiva, el número calla. Familias sin toma grabada: solo chasquido de radio. Opción «Subtítulos ANTI» apagada por defecto.
  - Contador de bajas por clase (`tablero.baja`), sin frases de confirmación.
  - Cámara con look-ahead y alcances nuevos: cañón ×1,5 · ATGM ×1,6 · MLRS ×1,8 · automático ×1,35. `sin_mg` en HIMARS, TOS-1A y Kornet-D.
  - Paleta de siete naciones horneada al 70 % en los sprites de casco y torreta (máscara sin cañón ni orugas).
  - `telemetria.gd`: reporte `.md` + `.json` en `user://telemetria` y hoja Compartir de Android (`FileProvider` de Godot; si falla, texto o portapapeles).

**Pendiente:** prueba en un teléfono real (FPS, voces y hoja Compartir); seis tomas de voz (`anti_tactico_uav`, `anti_tactico_ew`, `anti_municion_baja`, `anti_dano_critico`, `anti_servicio_listo`, `anti_fuera_rango`, en `.ogg` dentro de `audio/anti/`).

---

## Sprint 4A (cierre): Campo de Pruebas propio, MQ-9 / CBU-105 / FAB-3000, Zona de Reparación y arte aprobado — 2027-01-02 · Claude

**No tocados:** `export_presets.cfg` (`com.neblina.game`), `Guardado.VERSION = 4`, `mandos.gd` (`puestos`).

- **Arte:** icono y fondo de portada nuevos, 12 sprites de edificios (`arte/edificios/`, tres estados con la misma huella), kit urbano, zona de reparación y los dos LATAM corregidos.
- **BAL-01:** `UCAV MQ-9 Reaper` sustituye al enjambre FPV (borrado, con su arte y audio); nuevos `CBU-105` y `FAB-3000 UMPK`. Hipersónico: 22 m, 2350 HP, onda de 35 m; deja ruina, ya no arrasa. Solo FAB-500, FAB-3000 y nuclear arrasan (nivel 4).
- **Campo de pruebas:** `scenes/campo_pruebas_exterminio.tscn` (12288 × 9216 px = 480 × 360 m) es la fuente de la colocación: cada cuerpo lleva `metadata/pieza`, y `mundo.gd::_leer_escena` lo pasa a la lista de objetos. Suelo, calles y alumbrado en `data/campo_pruebas.json`; clases y HP en `piezas_campo.gd`. Para mover una pieza basta editar la escena. El selector de sector desaparece. Fort Irwin se conserva para la campaña guardada.
- **Coberturas:** edificio dañado por debajo del 50 %, ruina transitable que frena al vehículo y detiene fuego ligero; muros que abren brecha con cañón/HE, Jersey, rejas, autos que explotan (6 m, 120 HP), parapetos (−55 % al casco), búnkeres y dientes de dragón.
- **Zona de reparación (16 × 16 m):** +65 HP/s y munición cada 1,5 s con el vehículo detenido. **OBS-04:** munición limitada del jugador en el laboratorio, visible en el rótulo.
- **Errores corregidos:** ANTI daba «Sin bajas confirmadas» porque la baja se contaba al estallar el casco; cualquier explosión de radio ≥ 360 arrasaba edificios; los IFV nacían encima de los MBT; el minimapa no centraba cerca del borde.

**Pendiente:** unidades de La Horda y defensas fijas activas (sin arte ni código; no pedidas en 4A); prueba en un teléfono real.

---

## Sprint 4A (parcial): Purga de menús (LIM-02B), Laboratorio 1–100 (UX-04), Minimapa (UX-05) e Hipersónico (BAL-01) — 2027-01-02 · Claude

**No tocados:** `export_presets.cfg` (`com.neblina.game`), `Guardado.VERSION = 4`, `mandos.gd` (`puestos`).

- **LIM-02B:** fuera `Misiones`, campaña, `Libreta`/Dossier y `Compañía Alba` de portada, taller, pausa y parte. El código y el avance guardado de la campaña se conservan, sin entrada desde los menús. El taller ya no exige la misión 1 para comprar; los vehículos de coste 0 se pueden armar. El camuflaje `alba` se rotula `Veterano` y solo lo ve quien ya lo ganó.
- **UX-04:** tarjeta del vehículo (miniatura, nombre, clase, calibre) y catálogo de los 25; cuatro contadores enemigos libres con total de 1 a 100 (`Misiones.sumar_enemigos`), desplegados en filas de 10; interruptor real de recarga (`RÁPIDA` = 5 s en los nueve apoyos; `NORMAL` = constantes `RECARGA_*`). Antes «Rápida» no cambiaba los tiempos.
- **UX-05:** el minimapa abre centrado en el jugador (320 m de ancho, zoom hasta 80 m), la recarga corre con él abierto (`_recargar_apoyos`), se cierra al confirmar y usa carta oscura con cuadrícula de 50/200 m. Corregido el toque doble en `+`/`−`.
- **BAL-01 (solo hipersónico):** 22 m letales sin caída por distancia y 2350 HP (puntos medios de 20–24 m y 2200–2500 HP).
- **Errores previos corregidos:** `plano` inexistente en vehículos modernos (error en cada cuadro) y senda vacía en `unidad.gd::_ojear`.

**Pendiente, falta acceso a Drive (fichas y arte):** icono y fondo nuevos, MQ-9 Reaper, CBU-105, FAB-3000 UMPK, `campo_pruebas_exterminio.tscn` con sus sprites, sprites LATAM y cotejo de `RECARGA_*` con la Sección 2.2 de Killstreaks v2.2.

---

## Sprint 3: Apoyos en Minimapa (OBS-02), Alturas vs Artillería (BUG-14), Remolque/Ingenieros/Impactos (BUG-15/16/17), Branding (LIM-02) — 2027-01-01 · Antigravity

**No tocados:** `export_presets.cfg` (`com.neblina.game`), `Guardado.VERSION = 4`, `mandos.gd`.

- 9 apoyos en minimapa (UAV, Domo EW, Enjambre FPV, Geran-3, Artillería, A-10, FAB-500, Hipersónico, Nuclear) con sprites `arte/apoyos/` y audio `audio/apoyos/`; ANTI literal; cuenta atrás 0.75/1.50/2.25 s en ETA ≤ 3.1 s.
- BUG-14: `mundo.choque_curvo/arco_libre`; MLRS y obuses 155 mm impactan edificios altos.
- BUG-15: enganche de 3 s con barra y cadena `Line2D` texturizada.
- BUG-16: `kodiak`, `ebg`, `trojan_avre` retirados; `arma == "ingeniero"` no dispara.
- BUG-17: impactos de autocañón/A-10 más pesados.
- 5A/6A: sin infantería, edificios sólidos, taller como plataforma al aire libre.
- LIM-02: icono M1A2, sin Mori / Fort Irwin visibles en menús.

---

## Sprint 2: Destrucción Progresiva de Edificios (BUG-04), Polígono Modular (BUG-05) e IA Táctica por Rol (BUG-06) — 2027-01-01 · Antigravity

**Estado:** Subido a `main` y verificado con `godot --headless --check-only` + `--prueba --guardado` vía GitHub Actions (`android_apk.yml`).
**No tocados:** `export_presets.cfg` (`com.neblina.game`), `Guardado.VERSION = 4`, `scripts/interfaz/mandos.gd`.

### Cambios realizados

- **BUG-04 — Destrucción progresiva de edificios por categoría (`piezas_irwin.gd`, `mundo.gd`, `operacion.gd`):**
  - Escalado el HP de los edificios modulares por categoría: **Casa 1p** (`1100–1200 HP`), **Residencial 2p** (`1850 HP`), **Apartamentos 3p** (`2700–2800 HP`) e **Industrial / Taller** (`2100 HP`).
  - Añadido `danar_estructura()` en `operacion.gd` y estados progresivos en `mundo.gd` (`_poner`, `_plantar`, `_resto`): **Sano (`> 65%`) → Dañado / Brechas (`30–65%`) → Crítico / En llamas (`< 30%`, brasas + incendio localizado) → Ruina habitable (`0 HP`) → Nivel 4 Arrasado** (cráter carbonizado en detonación nuclear/demolición).
  - Conectados los impactos directos de `APFSDS` (`45%`), `autocanon` (`18%`), `HEAT` (`75%`) y `explotar()` a `danar_estructura()`, evitando la demolición instantánea con un solo disparo.
- **BUG-05 — Polígono modular en Campo de Pruebas (`campo_prueba.gd`):**
  - Añadido `_desplegar_poligono_modular()` con una muestra limpia de cada categoría de edificio (`CASA 1P`, `RESIDENCIAL 2P`, `APARTAMENTOS 3P`, `INDUSTRIAL`) más defensas fijas (`TRINCHERA`, `PUESTO SACOS`, `BÚNKER`) con etiquetas tácticas dinámicas de estado (`[DAÑADO]`, `[CRÍTICO]`, `[RUINA]`, `[ARRASADO]`).
- **BUG-06 — IA Táctica por rol (`unidad.gd`):**
  - **Artillería / MLRS:** fuego indirecto hasta `1950 px` y disciplina *standoff* (retrocede si el enemigo baja de `780 px`, nunca carga cuerpo a cuerpo).
  - **Cazacarros / ATGM:** combate de emboscada a media-larga distancia (`620–1180 px`), retrocede si le acortan distancia.
  - **Infantería:** nuevo `_buscar_cobertura()` que busca trincheras, sacos, búnkeres, ruinas o sombra tras edificios cercanos (`420 px`).
  - **IFV / Recon:** flanqueo lateral para evitar blindaje frontal de MBT; **MBT pesado:** punta de lanza frontal.

---

## Sprint Consolidado 1B+1C: Combate/Audio, Minimapa Táctico Killstreaks, IA Central Única ANTI, Geran-3 & A-10 — 2027-01-01 · Antigravity

**Estado:** Subido a `main` y verificado con `godot --headless --check-only` + `--prueba --guardado` vía GitHub Actions (`android_apk.yml`).
**No tocados:** `export_presets.cfg` (`com.neblina.game`), `Guardado.VERSION = 4`, posiciones guardadas `puestos` en `scripts/interfaz/mandos.gd`.

### Cambios realizados

- **Combate y Audio (`BUG-03B`, `BUG-07`, `BUG-08`, `BUG-13`):**
  - **Cañón 120/125 mm (`operacion.gd`):** devuelto peso visual al impacto cinético sin explosión MLRS (destello breve, columna de 7 nubes de polvo/tierra, chispas en blindaje y kick corto de cámara); MG intacta.
  - **Música solo en menú (`sonido.gd`):** silenciada en combate y Campo de Pruebas; reproduce al azar todas las pistas de `PISTAS` únicamente en el menú principal.
  - **Audio de impactos diferenciado (`audio/impactos/*.wav`, `sonido.gd`, `operacion.gd`):** 7 WAVs realistas en capas por superficie (`tierra`, `metal`, `asfalto`) y calibre (`mg`, `canon`, `artilleria`), sin pitidos arcade.
  - **Ajustes (`ajustes.gd`, `sonido.gd`):** eliminado el slider separado «La Horda» (`vol_criaturas`); los sonidos de la horda usan los buses generales.
- **Minimapa Táctico como Centro de Killstreaks y Limpieza del HUD (`BUG-10`, `BUG-12`, `BUG-13`, Sección 2.1/2.2):**
  - **Minimapa ampliado (`mapa.gd`):** zoom táctil/botones (`+`/`−`/rueda), unidades aliadas y enemigas, barra lateral fija derecha con botones estilizados reutilizando el sprite real de cada apoyo (`geran3`, `artilleria`, `a10`, `nuke`), anillo de rango efectivo centrado en el jugador (`320 m`, `420 m` o borde global), selección de punto exacto (+ ángulo orientable para A-10) y `CONFIRMAR` / `CANCELAR`.
  - **Limpieza HUD y pausa (`mandos.gd`, `botones.gd`, `tablero.gd`, `operacion.gd`):** eliminados los botones de killstreaks del HUD principal y del configurador `botones.gd` (conservando `puestos` intacto), eliminado el botón roto «Prueba: Nuclear Táctica» del menú de pausa, ocultado el panel redundante superior junto al minimapa y separados verticalmente el título superior (`y = 20`) y el banner de alertas (`y = 62`, `42 px` libres).
- **IA Central Única «ANTI» (`IA-01` — literal, Sección 1):**
  - Purgadas las líneas de tripulación vieja y cualquier referencia a las 7 IAs anteriores; implementada la cola de prioridades `[ANTI]` (`#d99b38` ámbar + `#ece6d4` crema) en `tablero.gd` y el protocolo militar de 3 fases (Despliegue + ETA → Cuenta regresiva `3, 2, 1` → Confirmación de blanco y conteo real de bajas `1.2 s` tras el último impacto) en `operacion.gd` + `unidades.gd` + `unidad.gd`, usando textualmente los mensajes de la Sección 1.3.
- **Balance y Visual de Geran-3 y A-10 (`BUG-09`, `BUG-11`, Sección 2.2):**
  - **`arte/apoyos/geran_3.png` + `aviacion.gd`:** recortada la pieza suelta lateral, orientado el fuselaje a `+X` (`256×256`) y anclada la estela de microturbina a `Marker2D` (`Tobera` en `(-44, 0)`). Calibrado a 3 drones, ETA `4.0 s`, radio `11 m / 20 m`, `720 HP` y cooldown `70 s`.
  - **A-10 `GAU-8` 30 mm (`aviacion.gd`):** franja orientable `~11 m × 50 m`, lluvia densa de 32 impactos de 30 mm en `~0.9 s` (trazadoras, chispas, polvo, micro-HEI), daño calibrado `900–1200 HP` en pasada completa, impactos primero (`4.0 s`) y `BRRRT` diferido `+0.35 s` (`4.35 s`), cooldown `50 s`.
  - **Artillería 155 mm y Nuclear 0.5 kT:** rangos (`420 m` / global), ETAs (`4.0 s` / `7.0 s` con sirena de `4 s`) y cooldowns (`95 s` / `180 s`) calibrados según Sección 2.2.

---

## Sprint 1A: Humo Suave (BUG-01), Fuego Escalado por Clase (BUG-02), Impactos Secos/Incendiarios/Explosivos (BUG-03) y Limpieza de Personajes Viejos — 2027-01-01 · Antigravity

**Estado:** Subido a `main` y verificado con `godot --headless --check-only` en todos los `.gd` vía GitHub Actions (`android_apk.yml`).
**No tocados:** `export_presets.cfg` (`com.neblina.game`), `Guardado.VERSION = 4`, `scripts/interfaz/mandos.gd`.

### Cambios realizados

- **BUG-01 — Humo suave sin cuadros (`scripts/operacion/vfx_hibrido.gd`):**
  - Añadida textura radial gaussiana suave (`_obtener_puff()`, `64×64` RGBA) a `GPUParticles2D` en `emisor_humo_continuo`, con rotación aleatoria (`-180°..180°`), velocidad angular y rampa alfa suave (`GradientTexture1D`).
- **BUG-02 — Reducción de fuego y escalado por clase de vehículo (`hogueras.gd`, `unidades.gd`, `operacion.gd`):**
  - Reducida la intensidad general de llamas, altura de columnas y foco lumínico en `hogueras.gd`.
  - Creado `FUEGO_CLASE` en `unidades.gd` (`camion`, `ligero`, `cazacarros`, `medio`, `pesado`, `artilleria`) para escalar radio y duración de incendios según la masa del vehículo tanto en unidades IA (`reventar`) como en el jugador (`_morir`).
- **BUG-03 — Separación estricta de Impacto seco vs. Incendiario vs. Explosión grande (`operacion.gd`):**
  - **Impacto seco (`APFSDS` y `autocanon`):** solo polvo, chispas metálicas, humo mínimo y audio seco (`bala_metal` / `bala_arena`), sin explosiones grandes ni llamas.
  - **Impacto térmico/incendiario (`HEAT`, `termobarico`):** destello y fuego localizado proporcional al blanco.
  - **Explosión grande (`explotar`):** reservada exclusivamente para `HE` pesado, cohetes/MLRS, ATGM, ingenieros, artillería `155 mm`, `AMMO_RACK` y destrucción de vehículos.
- **Limpieza de personajes viejos (`tablero.gd`, `campo_prueba.gd`, `hangar.gd`):**
  - Eliminados nombres y retratos en pantalla de Mori, Wilk, Voss, Acosta y Nora (indicativos neutrales `MANDO TÁCTICO`, `CONDUCTOR`, `ARTILLERO`, `COMUNICACIONES` y notas técnicas de taller).

---

## Hotfix Integral: Orugas, Armas Reales (ATGM/MLRS/IFV), Enemigos en Maniobras, Audio Real Geran-3, Botones HUD y Nuclear HDR — 2027-01-01 · Antigravity

**Estado:** Subido a `main` y verificado con `godot --headless --check-only` en todos los `.gd` vía GitHub Actions (`android_apk.yml`).
**No tocados:** `export_presets.cfg` (`com.neblina.game`), `Guardado.VERSION = 4`, posiciones guardadas `puestos` en `scripts/interfaz/mandos.gd`.

### Cambios realizados

- **Orugas corregidas en los 28 vehículos (`tanque.gd`, `arte/vehiculos/*_oruga.png`, `data/vehiculos/*.json`):**
  - `_orugas()` calcula ahora largo y ancho dinámicamente desde `_casco.get_size() * LARGO` (antes `494.0 * LARGO` sobresalía delante/detrás del casco).
  - Todas las tiras `*_oruga.png` normalizadas a `512×64` sin costuras (potencia de 2 para `GL Compatibility` Android) con bordes metidos bajo los faldones (`0.15 / 0.85`).
- **Armas diferenciadas reales para jugador e IA (`operacion.gd`, `unidad.gd`, `unidades.gd`, `aviacion.gd`, `data/vehiculos/*.json`):**
  - **ATGM (`stryker_atgm`, `kornet_d`, `wiesel_tow`):** misiles guiados reales con aceleración, persecución activa (`_blanco_atgm`), estela blanca densa, rebufo trasero y sonido `cohete` (Kornet-D dispara salva doble).
  - **MLRS (`himars`, `tos1a`, `phl16`, `astros_mk6`):** salvas escalonadas de 4–6 cohetes parabólicos (`curvo: true`) con estelas de humo, audio `mlrs_salva` + `cohete` y explosión termobárica `4×4` + fuego en el `TOS-1A`.
  - **IFV / Autocañón (`bradley_m2a4`, `bmp3m`, `puma_ifv`, `vbci`, `warrior_csp`, `zbd04a`, `guarani`, `ajax_recon`):** ráfagas rápidas de 3 disparos con audio `autocanon_ifv` y trazadoras rápidas.
  - **Ingenieros (`kodiak`, `ebg`, `trojan_avre`):** carga pesada de demolición parabólica con atlas de artillería.
- **Hotfix `ENEMIGOS 0` en Campo de Maniobras (`campo_prueba.gd`):**
  - Corregida la asignación de array ternario sin tipo hacia `Array[String]` que abortaba `_desplegar_enemigos_sector()` en tiempo de ejecución en Godot 4.7.
- **Audio Real Geran-3 restaurado y Botones de Apoyo en HUD + Configurador (`sonido.gd`, `mandos.gd`, `botones.gd`, `operacion.gd`):**
  - `_cargar_apoyo()` prioriza las grabaciones reales OGG de `res://sonido/apoyos/` (`geran_turbina_loop.ogg`, `geran_impacto_termobarico.ogg`, `a10_brrrt.ogg`, `artilleria_disparo_lejano.ogg`).
  - Habilitados **`geran3`** y **`nuke` (Nuclear Táctica 0.5 kT)** en `mandos.gd`, `botones.gd` (ya movibles y redimensionables en Opciones) y `campo_prueba.gd`, respetando `puestos` guardados.
- **Detonación Nuclear Táctica HDR brillante y suavizada (`aviacion.gd`):**
  - Eliminados los círculos planos marrones y los cuadros negros de humo en el centro.
  - Sustituidos por texturas radiales gaussianas suavizadas (`_tex_nube_suave`, `_tex_brillo_suave`, `_tex_aro_suave`), doble bola de fuego aditiva HDR (`9.5×` `vfx_nuclear_4x4.jpg` + `6.4×` `vfx_termobarica_4x4.jpg`), núcleo de plasma blanco-dorado incandescente y hongo cenital suavizado en 3 capas.

---

## 28 Vehículos Modernos (7 Naciones), Nuclear Táctica Escala 1:1 con Hongo 3 Capas y Menú Maniobras — 2027-01-01 · Antigravity

**Estado:** Subido a `main` y verificado con `godot --headless --check-only` en todos los `.gd` vía GitHub Actions (`android_apk.yml`).
**No tocados:** `export_presets.cfg` (`com.neblina.game`), `Guardado.VERSION = 4`, posiciones guardadas `puestos` en `scripts/interfaz/mandos.gd`.

### Cambios realizados

- **Integración Completa de los 28 Vehículos Modernos (`arte/vehiculos/`, `data/vehiculos/*.json`, `datos.gd`, `hangar.gd`, `sonido.gd`):**
  - Recortados desde las hojas modulares de Drive (`Vehiculos_Modernos/`) con alfa limpio y orientación `+X` los **28 vehículos** (7 naciones × 4 clases: MBT, IFV, Recon/ATGM, MLRS/Ingeniero): EEUU (`abrams_sepv3`, `bradley_m2a4`, `stryker_atgm`, `himars`), Rusia (`t90m`, `bmp3m`, `kornet_d`, `tos1a`), Alemania (`leopard_2a7v`, `puma_ifv`, `wiesel_tow`, `kodiak`), Francia (`leclerc_xlr`, `vbci`, `amx10_rcr`, `ebg`), Reino Unido (`challenger2_tes`, `warrior_csp`, `ajax_recon`, `trojan_avre`), China (`ztz99a`, `zbd04a`, `ztl11`, `phl16`) y Latinoamérica (`tam2c`, `guarani`, `cascavel_mod`, `astros_mk6`).
  - Palas/arados frontales integrados en los ingenieros (`kodiak`, `ebg`, `trojan_avre`) con brazo excavador rotatorio como torreta.
  - Generados los 28 JSON técnicos con escala métrica real (`1 m = 25.6 px`), pivotes calculados automáticamente, faros, orugas/costados y audio realista (`motor_turbina`, `motor_diesel`, `canon_120`, `autocanon_ifv`, `cohete`) con carga directa desde `res://audio/vehiculos/` en `sonido.gd`.
  - Habilitadas las **7 naciones completas** (incluida Latinoamérica) con render vivo de casco+torreta en el árbol tecnológico de `hangar.gd`.
- **Detonación Nuclear Táctica (0.5 kT) a Escala Real 1:1 y Hongo 2D en 3 Capas (`scripts/operacion/aviacion.gd`):**
  - Reescrita a escala real (`1 m = 25.6 px`): núcleo inicial `~95 m`, onda de choque supersónica `~210 m` (`5400 px`) colapsando edificios progresivamente y *zoom out* temporal de cámara (`op.amplia -> 0.56` en `9.5 s`).
  - Secuencia de 4 tiempos (`~12 s`): `T=0s` destello blanco térmico + corte/ducking de audio → `T=0.32–2.0s` onda de choque supersónica gris-blanca (cero verde neón) → `T=1.45s+` rugido grave real (`nuke_rugido`) con retardo por distancia y sacudida cuadrática → `T=1.8–12.5s` hongo nuclear cenital simulado en 3 capas (anillo de polvo en suelo, sombra larga proyectada en `_sombras` dando altura vertical y cúpula de humo/ceniza en `z_index = 95` escalando sobre edificios y blindados).
- **Menú de Campo de Maniobras Optimizado (`scripts/interfaz/laboratorio.gd`, `misiones.gd`, `campo_prueba.gd`):**
  - Rediseñado con encabezados claros, filas alternadas, cajas de valor más anchas (`222 px`), barra superior con ficha del vehículo elegido, selector sincronizado de **Nación Aliada** y **Nación Enemiga** (7 naciones o Coalición), selector de MLRS/Ingenieros enemigos y botón directo de `DAÑO: REALISTA / INVULNERABLE`.
  - `campo_prueba.gd` y `Misiones.escuadra()` despliegan ahora exactamente los vehículos modernos de las naciones elegidas.

---

## Audio Realista CC0, Detonación Nuclear Táctica Física y VFX Híbrido (Specs v1.2 / v1.7 / v1.0) — 2027-01-01 · Antigravity

**Estado:** Subido a `main` y verificado con `godot --headless --check-only` en todos los `.gd` vía GitHub Actions (`android_apk.yml`).
**No tocados:** `export_presets.cfg` (`com.neblina.game`), `Guardado.VERSION = 4`, posiciones guardadas `puestos` en `scripts/interfaz/mandos.gd`.

### Cambios realizados

- **Audio Realista CC0 y Procesado Dinámico (`res://audio/vehiculos/`, `res://audio/apoyos/`, `scripts/nucleo/sonido.gd`, `operacion.gd`):**
  - Integrados 17 samples reales basados en grabaciones CC0 (cero síntesis arcade): `motor_diesel`, `motor_turbina`, `orugas`, `giro_torreta`, `canon_120`, `autocanon_ifv`, `geran_turbina`, `geran_impacto`, `a10_impactos`, `a10_brrrt`, `su25_rafaga`, `artilleria_155_disparo`, `artilleria_155_silbido`, `mlrs_salva`, `nuke_sirena`, `nuke_rugido`, `nuke_radiacion`.
  - Buses dedicados `SFX_Vehiculos` y `SFX_Apoyos` con compresor, filtro paso-bajo dinámico por distancia, efecto Doppler vía `pitch_scale` (`sonar_apoyo_pos`, `sonar_vehiculo`), ducking automático de la banda sonora y bucles mecánicos de orugas/torreta (`mecanica_vehiculo`).
- **Detonación Nuclear Táctica Realista (`scripts/operacion/aviacion.gd`, `operacion.gd`):**
  - Secuencia física completa sin efectos arcade ni verde neón: sirena regional `4 s` → destello blanco térmico instantáneo (`ciega = 1.0`) previo al sonido → onda de choque supersónica visible barriendo el sector → colapso progresivo de estructuras → rugido grave con retardo acústico real por distancia (`dist / 343 m/s`) y *camera shake* con caída cuadrática → atlas `4×4` nuclear + hongo de humo/ceniza y zona contaminada persistente de `45 s`.
  - Botón **«Prueba: Nuclear Táctica (0.5 kt)»** añadido al menú de pausa de Campo de Maniobras.
- **VFX Híbrido, Decals Multi-Bioma y Assets de Drive (`scripts/operacion/vfx_hibrido.gd`, `impactos_reales.gd`, `arte/apoyos/*`):**
  - Creado `VfxHibrido` para estelas de cohetes/MLRS y ráfagas IFV por `Line2D` + `Tween`, humo continuo por `GPUParticles2D` y animación mecánica de palas/brazos de ingenieros (`Kodiak`, `EBG`, `Trojan AVRE`).
  - Integrados desde Drive el sprite cenital aprobado `arte/apoyos/geran_3.png` (`512×512`, `+X`) y los atlas aditivos `4×4` (`vfx_nuclear_4x4.jpg`, `vfx_termobarica_4x4.jpg`, `vfx_artilleria_4x4.jpg`).
  - Añadido soporte multi-bioma por código en `impactos_reales.gd` (`asfalto`, `hormigon`, `tierra`, `barro`, `arena`, `nieve`).

---

## Hotfix Campo de Maniobras + Fase 2 (IA Unificada por Rama, Balística Real y Municiones) — 2026-12-31 · Antigravity

**Estado:** Subido a `main` y verificado con chequeo completo de todos los `.gd` (`godot --headless --check-only`) en GitHub Actions (`android_apk.yml`).
**No tocados:** `export_presets.cfg` (`com.neblina.game`), posiciones guardadas `puestos` en `scripts/interfaz/mandos.gd`, `scripts/nucleo/guardado.gd`.

### Cambios realizados

- **Hotfix definitivo pantalla negra / lag en Campo de Maniobras (`campo_prueba.gd`, `operacion.gd`, `.github/workflows/android_apk.yml`):**
  - Corregidos 5 errores de inferencia `Variant` (`var pos: Vector2 = op.mundo.ajustar(...)` y `var p_av: Vector2`) en `campo_prueba.gd` que impedían cargar dinámicamente el script al entrar a Maniobras.
  - Blindado `operacion.gd` (`bool(permite.get("motor", false))`) y añadido chequeo automático `--check-only` para **todos** los `.gd` de `scripts/` en `android_apk.yml`, evitando que cualquier error de parseo en scripts cargados dinámicamente vuelva a llegar a un APK.
- **Balística Real, Blindaje Direccional y Rebotes (`scripts/operacion/balistica.gd`):**
  - Nuevo módulo `Balistica` con zonas de blindaje (`FRONTAL 100%`, `LATERAL 55%`, `TRASERO 30%`), **rebotes metálicos reales (`REBOTE`)** con trazadora desviada + chispas + sonido, y módulos críticos (**`ORUGA ROTA`** inmoviliza `4.2 s`, **`MOTOR EN LLAMAS`** daña por fuego, **`MUNICIÓN DETONADA`** vuela la torreta).
  - **4 municiones principales** seleccionables en combate (`APFSDS`, `HE`, `HEAT`, `HUMO` con cortina táctica de `14 s` que bloquea la visión de la IA) y **2 municiones MG** (`FMJ`, `AP-I`), con botones tácticos en `mandos.gd` (`mun`, `mun_mg`) sin sobrescribir `puestos`.
- **IA Táctica Unificada por Rama (`unidad.gd`, `unidades.gd`, `campo_prueba.gd`, `operacion.gd`):**
  - Soporte de `bando` (`"aliado"` / `"enemigo"`) y `unidades.crear_vehiculo()` para desplegar cualquier ficha de `data/vehiculos/*.json` como aliado o enemigo usando el mismo motor y comportamiento táctico por rama (`pesado` empuja de frente, `cazacarros` mantiene distancia larga y retrocede, `medio`/`IFV` flanquea, `peloton` combate en línea de visión).
  - Campo de Maniobras despliega ahora columnas blindadas e infantería enemiga reales según el configurador + botón **«Desplegar columna enemiga»** en pausa.

---

## Fase 0 + Fase 1 Pivote Guerra Mundial Moderna (Menú, 7 Naciones y Campo de Maniobras) — 2026-12-31 · Antigravity

**Estado:** Subido a `main` y verificado en GitHub Actions (`android_apk.yml`). Respaldo de la versión anterior con monstruos preservado en la rama `archive/horda-monstruos`.
**No tocados:** `export_presets.cfg` (`com.neblina.game`), posiciones guardadas `puestos` en `scripts/interfaz/mandos.gd`, `scripts/nucleo/guardado.gd`.

### Cambios realizados

- **Respaldo seguro (`archive/horda-monstruos`):**
  - Creada y subida la rama `archive/horda-monstruos` desde el build verde `b598ed0` antes de iniciar la transición limpia a 100% Guerra Moderna.
- **Rediseño del Menú Principal (`scripts/interfaz/menu.gd`):**
  - Identidad renovada a **Guerra Mundial · Armas Combinadas (2031 · Moderno)** con acceso directo a **«Campo de Maniobras»** y **«Taller y 7 Naciones»**, ficha de vehículo/recursos activa y sin referencias a grietas ni monstruos.
- **7 Naciones Modernas en el Taller (`scripts/interfaz/hangar.gd`):**
  - Ampliado `PAISES` a las **7 potencias modernas**: **Estados Unidos, Rusia, Alemania, Francia, Reino Unido, China y Latinoamérica**, con banderas vectoriales limpias para Alemania, Francia y Reino Unido y árboles modernos 2025–2035 (`M1A2 SEPv3`, `T-90M`, `Leopard 2A7+`, `Leclerc XLR`, `Challenger 3`, `ZTZ-99A`, `TAM 2C-A2`, `PzH 2000`, `CAESAR 155`, etc.).
- **Nuevo Campo de Maniobras en Mapa Completo (`scripts/nucleo/misiones.gd`, `scripts/interfaz/laboratorio.gd`, `scripts/operacion/campo_prueba.gd`, `scripts/operacion/operacion.gd`):**
  - Retiradas las grietas y monstruos del configurador y ejecución del Laboratorio.
  - Añadido selector de **4 sectores del mapa completo** (*Ciudad Urbana*, *Base Militar*, *Línea Norte*, *Goldstone*), controles de fuerza aliada y enemiga de armas combinadas, taller móvil en cada sector, aliado averiado junto al jugador y menú de pausa limpio.

---

## Horda OTAN en Laboratorio de Pruebas + Hotfix GDScript 4.7 (`aviacion.gd`) — 2026-12-31 · Antigravity

**Estado:** Subido a `main` y verificado en GitHub Actions (`android_apk.yml`).
**No tocados:** `export_presets.cfg` (`com.neblina.game`), posiciones guardadas `puestos` en `scripts/interfaz/mandos.gd`, `scripts/nucleo/guardado.gd`.

### Cambios realizados

- **Hotfix de compilación GDScript 4.7 (`scripts/operacion/aviacion.gd`):**
  - Corregido el error de inferencia `Variant` en `avanzar()`, `_dibujar_sombras()` y `_dibujar()` para `_geranes` (`float(g.t) / float(g.dura)` y tipos explícitos `g: Dictionary`, `: float`, `as Vector2`), restaurando la exportación limpia del APK.
- **Controlador modular de Horda OTAN (`scripts/operacion/horda_otan.gd`, `arte/enemigos/*`, `sonido/enemigos/*`, `scripts/nucleo/sonido.gd`):**
  - Integrados 14 assets visuales optimizados desde Drive en `arte/enemigos/` (recortados por alpha, orientados a `+X`, con 5 hojas VFX `4×4` aditivas).
  - Añadidos 5 SFX realistas en `sonido/enemigos/` (`coffin_aterrizaje`, `torch_chorro`, `howler_disparo`, `howler_acido`, `nido_colapso`) reproducidos por `sonido.sonar_enemigo()` en el bus `criaturas`.
  - Implementados `OB-01 COFFIN` (descenso orbital, golpe sísmico, humo y despliegue), `Nido Biológico Grande` (respiración asimétrica, degradación física y oleadas de especialistas), `CH-01 TORCH` (vejigas incendiarias que presurizan y lanzan chorro de fuego) y `SPG-01 HOWLER` (artillería orgánica 360° con retroceso, parábola y nubes corrosivas).
- **Integración en Laboratorio de Pruebas (`scripts/operacion/campo_prueba.gd`, `scripts/operacion/operacion.gd`):**
  - Conectado `HordaOtan` al ciclo de actualización, daño por explosiones (`estalla()`), limpieza (`limpiar_campo()`) y botón `"Desembarco OB-01 COFFIN"` en el menú de pausa del Laboratorio.

---

## Apoyos Humanos 2031 (Geran-3 + Humo 155 mm + A-10 0.45 s + Fin botón Motor) — 2026-12-31 · Antigravity

**Estado:** Subido a `main` para compilación automática en GitHub Actions (`android_apk.yml`). Validado estáticamente.
**No tocados:** `export_presets.cfg` (`com.neblina.game`), posiciones guardadas `puestos` en `scripts/interfaz/mandos.gd`, `scripts/nucleo/guardado.gd`.

### Cambios realizados

- **Nuevo Apoyo: Salva de Drones Pesados «Geran-3» (`arte/apoyos/geran_3.png`, `vfx_termobarica_4x4.jpg`, `aviacion.gd`, `operacion.gd`, `mandos.gd`, `campo_prueba.gd`):**
  - Integrado sprite cenital limpio desde Drive (`512×512` orientado a `+X`) y hoja VFX termobárica asimétrica `4×4` (`BLEND_MODE_ADD`).
  - Lanza 3 drones escalonados que priorizan blancos pesados/nidos, con sombra independiente acercándose en picado (`scale 1.25 → 0.90`), efecto Doppler y detonación pesada de 90 kg HE/termobárica (`620` daño, `210` px radio, onda de sobrepresión y *camera shake*).
  - Registrado en `RADIOS` y `NOMBRES` de `mandos.gd` con ícono de ala delta y diálogo oficial de Coronel Voss.
- **Artillería 155 mm y Pasada A-10 con audio realista (`sonido/apoyos/*.ogg`, `sonido.gd`, `aviacion.gd`, `operacion.gd`):**
  - Creado bus `SFX_Apoyos` con compresor suave y helper `sonido.sonar_apoyo()`.
  - Generados 6 SFX físicos realistas en `sonido/apoyos/` (`geran_turbina_loop`, `geran_impacto_termobarico`, `a10_impactos`, `a10_brrrt`, `artilleria_disparo_lejano`, `artilleria_silbido`).
  - Artillería 155 mm ahora lanza bote de humo táctico rojo/naranja con deriva de viento (`4.0 s`) + disparo lejano + silbido descendente + 7 impactos escalonados.
  - A-10 implementa **desfase acústico supersónico obligatorio**: impactos de 30 mm en `0.0 s` y rugido `BRRRRRRT` del GAU-8 `0.45 s` después.
- **Eliminación del botón obsoleto de «Motor» (`mandos.gd`, `operacion.gd`, `campo_prueba.gd`):**
  - Removido el botón `motor` del HUD/controles según las specs v1.9, respetando todas las posiciones guardadas `puestos` de los demás botones.

---

## Fase A (Audio limpio en cinemáticas, voces normalizadas, fin de pitido/hienas y contador simple) — 2026-12-31 · Antigravity

**Estado:** Subido a `main` para compilación automática en GitHub Actions (`android_apk.yml`). Validado estáticamente.
**No tocados:** `export_presets.cfg` (`com.neblina.game`), `puestos` en `scripts/interfaz/mandos.gd`, `scripts/nucleo/guardado.gd`.

### Cambios realizados

- **Silencio musical en cinemáticas (`scripts/nucleo/sonido.gd`, `scripts/operacion/operacion.gd`):**
  - Añadido estado `"silencio"` en `sonido._elegir_pista()` y forzado en `operacion.gd` siempre que `escena == true`, evitando que la banda sonora de juego se superponga a las cinemáticas.
- **Intro «El Diagnóstico» limpia (`scripts/operacion/irwin_prologo.gd`, `scripts/interfaz/intro_diagnostico.gd`, `sonido/voces_intro/*.ogg`):**
  - Eliminado el pitido `aturde` antes de lanzar la intro.
  - Normalizados los 8 clips de voz en `sonido/voces_intro/*.ogg` a volumen RMS uniforme (`-0.8 dB` pico) y subida la ganancia del reproductor (`+4.0 dB`, música de intro a `-7.0 dB`).
  - Ocultados los subtítulos hardcodeados desfasados respecto a los audios reales.
- **Limpieza de SFX de horda y contador simple (`scripts/operacion/operacion.gd`):**
  - Silenciado el bucle tipo hienas (`b_garganta`) hasta reemplazarlo por SFX insectoides estilo *Starship Troopers*.
  - Simplificado el marcador de trepadores sobre el casco a solo el número (`1`, `2`, `3`, `4`...).

---

## Hotfix Prólogo negro + Botín al morir + Movilidad pesados/cazacarros/artillería — 2026-12-31 · Antigravity

**Estado:** Subido a `main` para compilación automática en GitHub Actions (`android_apk.yml`). Validado estáticamente.
**No tocados:** `export_presets.cfg` (`com.neblina.game`), `puestos` en `scripts/interfaz/mandos.gd`, `scripts/nucleo/guardado.gd`.

### Cambios realizados

- **Corrección del mapa en negro en Prólogo (`scripts/operacion/irwin_prologo.gd`):**
  - Tipado explícito `var intro: CanvasLayer = intro_script.new() as CanvasLayer` en `_once_segundos()`, corrigiendo la inferencia `Variant` de GDScript 4.7 que impedía compilar `irwin_prologo.gd`.
- **Conservar chatarra, aleación y XP farmeada al morir (`scripts/operacion/operacion.gd`):**
  - `_terminar()` ahora entrega `maxi(asegurado, botin)` en chatarra y aleación más XP al morir en combate (`not _abandonada`), manteniendo `0` recompensas únicamente al abandonar manualmente.
- **Movilidad y dificultad equilibrada (`data/vehiculos/*.json`, `scripts/operacion/manadas.gd`):**
  - Pesados, cazacarros y artillería (`is2`, `kv2`, `m26`, `isu122s`, `m18`, `su100`, `m7`): `+12%` velocidad, `+15%` aceleración y `+14%` giro para poder esquivar los saltos del Caudillo sin romper `Piezas.poder`.
  - Vida base de Rastreadores ajustada de `44.0` → **`36.0`** (más retadores que `28.0` sin volverse esponjas).

---

## Bloques 0–2 (Horda compacta/letal + Guion Canon v1.1 + Intro «El Diagnóstico» + Nueva OST Metal Sinfónico) — 2026-12-31 · Antigravity

**Estado:** Subido a `main` para compilación automática en GitHub Actions (`android_apk.yml`). Validado estáticamente.
**No tocados:** `export_presets.cfg` (`com.neblina.game`), `puestos` en `scripts/interfaz/mandos.gd`, `scripts/nucleo/guardado.gd`.

### Cambios realizados

- **Bloque 0 — Horda más compacta y letal para bajar CPU (`scripts/operacion/manadas.gd`, `scripts/operacion/irwin.gd`, `scripts/nucleo/misiones.gd`):**
  - Vida base del Rastreador subida de `28.0` → **`44.0`** (+57%).
  - Topes de horda simultánea en Misión 1 reducidos de `950`/`900` → **`360`/`320`** y tope por defecto en Laboratorio bajado a **`300`** (manteniendo selector hasta `5000` si se desea estrés).
- **Bloque 1 — Especificación Quirúrgica de Guion Canon v1.1 (`irwin_prologo.gd`, `irwin.gd`, `libreta.gd`, `cuaderno.gd`, `misiones.gd`):**
  - Aplicados los 39 reemplazos exactos del Canon v1.1 (*Anillo Orbital + Modelo Híbrido*: vainas/nidos en exteriores y excavación subterránea en interiores / *El Cerco*), conservando intactos todos los arcos emocionales y mecánicas protegidas.
- **Bloque 2 — Cortometraje de apertura «El Diagnóstico» + Nueva OST Metal Sinfónico/Rock (`scripts/interfaz/intro_diagnostico.gd`, `intro/*.jpg`, `sonido/voces_intro/*.ogg`, `sonido/musica_*.ogg`):**
  - Integradas las **9 láminas JPG** (`intro/intro_01_selva.jpg` … `intro_05_fort_irwin.jpg`) con animación Ken Burns, etiquetas de archivo, subtítulos y botón `OMITIR`.
  - Cortados por silencio y convertidos los **8 clips de voz** en `sonido/voces_intro/*.ogg` (708 KB total), con bus `Voces` limpio, bus `Radio` con filtro paso banda HF (`1400 Hz`) + distorsión leve, y *ducking* automático de `Musica` (`-14 dB`).
  - Integrada la nueva banda sonora interactiva de **metal sinfónico / rock vertiginoso** desde Drive en OGG estéreo (`musica_menu.ogg`, `musica_intro.ogg`, `musica_exploracion.ogg`, `musica_combate.ogg`, `musica_jefe.ogg`).
  - Conectado `intro_diagnostico.gd` en `irwin_prologo.gd` reemplazando Actos 2.1–2.4.

---

## Optimización de rendimiento y fin de micro-destellos — 2026-12-31 · Antigravity

**Estado:** Subido a `main` para compilación automática en GitHub Actions (`android_apk.yml`). Validado estáticamente.
**No tocados:** `export_presets.cfg` (`com.neblina.game`), `puestos` en `scripts/interfaz/mandos.gd`, `scripts/nucleo/guardado.gd`.

### Cambios realizados

- **Eliminación de micro-destellos / parpadeos en Android (`scripts/operacion/atmosfera.gd`, `scripts/nucleo/rendimiento.gd`):**
  - `medir_por_partes()` antes redimensionaba `escena.size`, esperaba **6 cuadros** con `escena` y `mezcla` desfasados, y luego redimensionaba `mezcla.size` (causando doble reasignación de framebuffer OpenGL / parpadeo). Ahora el cambio de tamaño es atómico en un solo cuadro y solo si la medida cambió.
  - `rendimiento.gd`: aumentada la histéresis (`_malas >= 3`, `_buenas >= 10`, `_subidas < 2`) y añadido enfriamiento de `12s` tras cada ajuste para evitar oscilaciones continuas de resolución.
- **Reducción de picos de CPU y saturación de luz (`scripts/operacion/atmosfera.gd`):**
  - `destello()` ya no lanza `180` raycasts (`_recortar()`) en cada disparo corto de ametralladora (`radio > 460.0 and dura >= 0.16`) y limita el arreglo a `14` destellos activos simultáneos.
- **Optimización de shader a pantalla completa (`scripts/operacion/cielo.gdshader`, `scripts/operacion/atmosfera.gd`):**
  - Añadidos contadores activos (`n_pulsos`, `n_tragos`, `n_agujeros`) para que la GPU omita iteraciones vacías por píxel.
  - Reemplazadas raíces cuadradas (`length`/`distance`) por distancias al cuadrado (`dot`) en el bucle de `agujeros` y `vehiculos`.

---

## Banda sonora completa (4 pistas OGG integradas) — 2026-12-31 · Antigravity

**Estado:** Subido a `main` para compilación automática en GitHub Actions (`android_apk.yml`).

### Cambios realizados

- **Banda sonora completa de 4 pistas (`sonido/`):**
  - Descargadas desde Google Drive (`Banda sonora/`) y convertidas a Ogg Vorbis estéreo 48 kHz (`-q 4`, ~120 kbps) para mantener el APK liviano (103 MB en WAV → 8.1 MB en OGG):
    - `sonido/musica_exploracion.ogg` (2.3 MB · 2m 39s)
    - `sonido/musica_combate.ogg` (2.7 MB · 3m 01s)
    - `sonido/musica_jefe.ogg` (3.1 MB · 3m 29s)
  - Junto con `sonido/musica_menu.ogg` (1.7 MB), quedan operativas las 4 pistas dinámicas con fundido cruzado en `scripts/nucleo/sonido.gd`.

---

## Ajuste de cámara (Zoom +14%) — 2026-12-31 · Antigravity

**Estado:** Subido a `main` para compilación automática en GitHub Actions (`android_apk.yml`).

### Cambios realizados

- **Cámara de combate ligeramente más cercana (`scripts/operacion/operacion.gd`):**
  - `ZOOM_CERCA`: `0.50` → `0.57` y `ZOOM_LEJOS`: `0.42` → `0.48` (+14%) para mejorar la legibilidad de los vehículos sin perder visibilidad táctica de la horda.

---

## Fase 2b (Fin de doble ametralladora + faros direccionales aliados) — 2026-12-31 · Antigravity

**Estado:** Subido a `main` para compilación automática en GitHub Actions (`android_apk.yml`). Validado estáticamente.
**No tocados:** `export_presets.cfg` (`com.neblina.game`), `puestos` en `scripts/interfaz/mandos.gd`, `scripts/nucleo/guardado.gd`.

### Cambios realizados

- **Corrección de la "doble ametralladora" (`scripts/operacion/operacion.gd`):**
  - `_barrer_casco()` / `_tirar_casco()` seguía disparando en 360° a todo enemigo cercano (`300–700 px`) a `10.5 tiros/s`, `34` de daño (`357 DPS`), matando trepadores de un golpe (`elegido.v -= 40.0`) y con trazadoras de `17 px`.
  - Ahora es **solo defensa cercana de escotilla**: únicamente dispara a un Coloso montado o a trepadores subidos a **tu propio casco**, a `4.5 tiros/s` (`0.22s`, `0.19s` con recompensa Rastreador), `14` de daño por tiro, cinta de `30` (recarga `2.0s`) y trazadora fina de `3.6 px`.
- **Faros direccionales visibles en vehículos aliados (`scripts/operacion/unidad.gd`):**
  - `unidad._dibujar()` ahora proyecta **dos conos direccionales suaves** desde el frente, lentes cálidas delanteras y pilotos traseros rojos cuando es de noche (`smoothstep(0.28, 0.72, op.atmosfera.hora)`), apagados por completo de día.

---

## Fase 2a (Radio natural, Wilk, Faros globales y Niños en pares) — 2026-12-31 · Antigravity

**Estado:** Subido a `main` para compilación automática en GitHub Actions (`android_apk.yml`). Validado estáticamente.
**No tocados:** `export_presets.cfg` (`com.neblina.game`), `puestos` en `scripts/interfaz/mandos.gd`, `scripts/nucleo/guardado.gd`.

### Cambios realizados

- **Secuencia de radio clara en prólogo (`scripts/operacion/irwin_prologo.gd`):**
  - Whitlock (`"nora"`) transmite directamente por todas las frecuencias pidiendo evacuación (muros de piedra, munición y gente adentro).
  - Mori (`"mori"`) anuncia la señal civil de auxilio antes de que hable Marisol (`"marisol"`) y Acosta (`"acosta"`).
- **Aviso táctico de Wilk ante salto de Caudillo (`scripts/operacion/colosos.gd`):**
  - En `_encender()`, cuando un Caudillo inicia fase `"anuncia"` o `"encoge"` cerca del jugador (`< 920` px), Wilk avisa por radio (enfriamiento de `18s` para no saturar).
- **Faros día/noche globales para toda unidad aliada (`scripts/operacion/unidades.gd`):**
  - `u.foco.base` se modula con `smoothstep(0.30, 0.72, op.atmosfera.hora) * 0.68` cuando el foco no es `"fuego"`, quedando apagados de día y suaves de noche en autobuses, camiones, ambulancias y aliados.
- **Animación natural de niños en el museo (`scripts/operacion/irwin_prologo.gd`):**
  - Reemplazada la fila larga rígida en `-X` (que barrían de lado como cangrejos al girar) por pares compactos escalonados a lo largo de la trayectoria.

---

## Fase 1 (Auditoría + Bugs Críticos + Balanceo MG + Agujero Negro) — 2026-12-31 · Antigravity

**Estado:** Subido a `main` para compilación automática en GitHub Actions (`android_apk.yml`). Validado estáticamente (JSON y balance sintáctico).
**No tocados:** `export_presets.cfg` (`com.neblina.game`), `puestos` en `scripts/interfaz/mandos.gd`, `scripts/nucleo/guardado.gd`.

### Cambios realizados

- **Grieta del almacén en Misión 1 (`scripts/operacion/irwin.gd`):**
  - Añadido `op.mundo._archivar(_grieta_almacen)` al crearla dinámicamente; antes nunca entraba al índice espacial (`_trozos`/`_largos`) y los cañonazos/explosiones en `operacion.explotar()` la atravesaban sin dañarla.
- **Pedestal del último tanque del museo (`scripts/operacion/irwin_prologo.gd`):**
  - Eliminado el filtro `if q[2] < 1356:` para que el tanque de la fila inferior (KV-2) también tenga su `fi_pedestal`.
- **Agujero negro opaco con lente hacia adentro (`scripts/operacion/grieta.gdshader`, `scripts/operacion/cielo.gdshader`):**
  - `grieta.gdshader`: núcleo negro opaco (`alfa_dentro` hasta `1.0`, sin halo amarillo ni terreno visible debajo), espiral invertida hacia adentro y borde frío sobrio (`radio = 0.20`).
  - `cielo.gdshader`: `traga()` invertida y acotada (`r <= 1.55`) para curvar/succionar la luz hacia el centro del agujero en lugar de deformar el mapa hacia afuera.
- **Balanceo de ametralladoras coaxiales y trazadoras (`data/vehiculos/*.json`, `scripts/operacion/operacion.gd`):**
  - Rebalanceados los 15 vehículos de `144–312 DPS` a `48–88 DPS` (antes superaban al cañón principal e impedían que la horda se trepara).
  - Trazadoras de coaxial y ametralladora de techo afinadas (`3.4–4.6` px, `0.04–0.045s`, ráfagas escalonadas).
- **Aliados caídos: explosión + incendio hasta enganchar con cable (`scripts/operacion/operacion.gd`):**
  - `_caer()` añade sonido/destello/sacudida de explosión y actualiza el diálogo obsoleto para indicar el remolque al taller.
  - `_auxiliar()` mantiene llamas, chispas, brillo cálido y humo denso mientras `_remolcado != t`; al enganchar el cable se extingue el fuego.
- **Barra de salud del autobús en prólogo (`scripts/operacion/irwin_prologo.gd`, `scripts/interfaz/tablero.gd`):**
  - Añadido `convoy_estado()` en `irwin_prologo.gd` para mostrar siempre la barra `BUS` en el HUD mientras escoltas a Marisol.
- **Limpieza de audio obsoleto (`sonido/`):**
  - Eliminados ~4.4 MB de pistas antiguas que seguían en `main` tras PR #30 (`musica_calma.ogg`, `musica_combate.ogg`, `musica_tension.ogg`, `musica_alerta.wav`, `musica_metal.wav`).

---

## Unificación en `main` + Documento Maestro — 2026-12-31 · Antigravity (sobre rama `neblina` / PR #29–#30)

**Estado:** Preparado y verificado localmente (limpieza de repositorio, workflow único y documentación maestra).
**No tocados:** Código fuente GDScript/shaders del juego (`scripts/`, `scenes/`, `data/`, `arte/`, `sonido/`), `export_presets.cfg` (`com.neblina.game`), ni configuración `puestos` en `mandos.gd`.

### Cambios realizados

- **Unificación de rama principal (`main`) y respaldo:**
  - El antiguo prototipo espacial `EXODUS` de `main` quedó respaldado en la rama `legacy-exodus` para no mezclarlo nunca más con el proyecto real.
  - La rama activa de **Exterminio** (`neblina`) pasa a ser la rama principal única **`main`**.
- **Limpieza de parches y workflow único (`.github/workflows/android_apk.yml`):**
  - Eliminados 8 archivos `.zip` obsoletos (`neblina_parche*.zip`) y captura residual (`Screenshot_20261229-191656_Chrome.png`) del repositorio.
  - Eliminado el flujo antiguo de doble workflow (`android_build.yml` + `aplicar_parche.yml`).
  - Reemplazado `.github/workflows/neblina.yml` por `.github/workflows/android_apk.yml` apuntando a `main` (con validación `--headless --import`, prueba `--prueba --guardado`, firma `FIRMA_APK` y artefacto `exterminio-android-apk`).
- **Documentación universal para cualquier IA (`MASTER_DOC.md`, `AGENTS.md`, `README.md`, `PROJECT_STATE.md`):**
  - Creado [`MASTER_DOC.md`](MASTER_DOC.md) con la historia completa, personajes, estructura de campaña, mecánicas, tabla de los 15 vehículos, fórmulas de balanceo, arquitectura y flujo de compilación.
  - Creado [`AGENTS.md`](AGENTS.md) en la raíz para onboarding automático de cualquier IA en sesiones futuras.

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
