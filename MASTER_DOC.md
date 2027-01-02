# MASTER DOC — EXTERMINIO

> **Documento Maestro Oficial del Proyecto**
> Válido para cualquier desarrollador o IA (Antigravity, Claude, Gemini, etc.).
> Si retomas este proyecto en una sesión nueva, **lee este documento completo antes de modificar código**.

---

## 1. Identidad del Proyecto

| Campo | Valor oficial |
|---|---|
| **Nombre del juego** | **Exterminio** *(antes llamado `Neblina`; el repo `Exoduz` conservó el nombre de un prototipo espacial previo)* |
| **Motor y renderizado** | **Godot 4.7+** (`GL Compatibility` / móvil) |
| **Plataforma objetivo** | **Android**, orientación horizontal (`1280×720` lógico expandible, inmersivo, **100% offline**) |
| **Package ID Android** | `com.neblina.game` (**PROHIBIDO cambiar**: permite actualizar el APK encima sin borrar partidas guardadas) |
| **Rama principal de trabajo** | `main` *(unificada desde `neblina`; el viejo prototipo `EXODUS` quedó archivado en `legacy-exodus`)* |
| **Compilación en la nube** | GitHub Actions (`.github/workflows/android_apk.yml`) → genera `exterminio-android-apk` en cada push a `main` |
| **Idioma del código y datos** | Español (nombres de scripts, variables, clases, JSON y diálogos) |

---

## 2. Reglas de Oro para Cualquier IA

1. **Un solo proyecto, una sola rama (`main`):** Todo el juego real vive en la raíz (`scripts/`, `scenes/`, `data/`, `arte/`, `sonido/`). No reintroducir archivos `.zip` de parches ni flujos de doble rama.
2. **Respetar el HUD personalizado del usuario:** Los jugadores configuran posición, tamaño y opacidad de sus botones táctiles en `scripts/interfaz/mandos.gd` (`puestos` en el guardado). **Nunca mover ni sobrescribir** posiciones guardadas (`tanque0`, `tanque1`, `palanca`, `fuego`, etc.). Todo botón nuevo debe registrarse en `RADIOS` y `NOMBRES` de `mandos.gd` y mostrarse solo cuando sea útil.
3. **Conservar compatibilidad de guardado (`Guardado.VERSION = 4`):** Las partidas se guardan en `user://neblina.json` (con respaldo `user://neblina.bak`). Nunca romper la migración en `scripts/nucleo/guardado.gd` ni cambiar `com.neblina.game`.
4. **Conservar el tono y la estética:** Ciencia ficción militar sobria y realista (paleta táctico-blindada oscura con acento ámbar `#d99b38` / crema `#ece6d4`, sin estética arcade chillona ni verde radioactivo).
5. **Validar antes de terminar:** Todo cambio debe respetar la sintaxis estricta de Godot 4.7 (tipado explícito para evitar errores de inferencia `Variant`) y documentarse arriba de todo en `CHANGELOG_IA.md` y en `PROJECT_STATE.md`.

---

## 3. Concepto Jugable, Historia y Personajes

### Concepto central
Juego de **combate táctico vehicular con vista cenital (*top-down*)** para un jugador. Conduces un blindado (y en misiones avanzadas o repeticiones alternas entre **una escuadra de 2 a 3 vehículos** con IA de escolta autónoma para los que no estás manejando) enfrentándote a enjambres biológicos masivos (**La Marea**) que emergen de grietas dimensionales.

### Trasfondo e historia
- **El incidente del Anillo (Cárpatos, 03:12 / 14-11-2031):** La física **Dra. Elena Kern** diseñó una máquina experimental llamada **El Anillo**. Advirtió que podía rasgar el espacio y fue despedida. Dos años después, otros la encendieron a potencia máxima: el receptor registró una anomalía de **11 segundos exactos** antes incluso de iniciar la prueba, el personal desapareció instantáneamente y el suelo se abrió.
- **El estallido global:** Nueve luces aparecieron en el cielo; se abrieron grietas simultáneas en **Tokio (10:12)**, **París (02:12)**, **Río de Janeiro (22:12)**, **Nueva York (20:12)** y el campo de tiro de **Fort Irwin, California (17:14)**.
- **La amenaza tiene método:** La doctora Kern descubre que las grietas siguen un procedimiento sistemático en cada ciudad: *1) munición → 2) energía → 3) comunicaciones → 4) puentes*, y que sobre cada lugar que deja de responder aparece una luz (*"no es solo una invasión: están limpiando el terreno"*).

### Personajes principales
| Personaje | Rol en la historia | Archivo de retrato |
|---|---|---|
| **Capitán (Jugador)** | Comandante de *Blindado Uno* y líder de la escuadra. | — |
| **Mori** | Operador de radio e inteligencia; registra las balizas negras en el *Informe de Inteligencia*. Su hermana **Aiko Mori** estaba en Tokio. | `arte/retrato_mori.png` |
| **Wilk** | Conductor veterano del tanque principal. | `arte/retrato_wilk.png` |
| **Acosta** | Artillero/cargador del tanque principal. | `arte/retrato_acosta.png` |
| **Nora Whitlock** | Veterana que mantuvo el Museo de Blindados de Fort Irwin durante 30 años; convierte el museo en centro de mando y apoya con obús de largo alcance. | `arte/retrato_nora.png` |
| **Control (Coronel)** | Mando central de Fort Irwin que coordina las operaciones por radio. | `arte/retrato_control.png` |
| **Sargento Ruiz** | Comandante de la columna de 5 tanques (*1 Abuela, 2 Sin Frenos, 3 Doña Rosa, 4 Martes, 5 Última Cuota*) cercada sin munición. | `arte/retrato_ruiz.png` |
| **Marisol** | Maestra que evacúa un autobús escolar con 22 niños hacia el museo. | `arte/retrato_marisol.png` |
| **Dra. Elena Kern** | Física exiliada en las antenas de **Goldstone**; detecta la señal de 11 segundos antes de cada grieta. | `arte/retrato_kern.png` |
| **Andrés y Tina** | Padre e hija (*"Cacahuate"*). Tina sobrevive en el pueblo falso usando una transmisión de celular que queda misteriosamente activa con *«1 persona viendo»* tras apagarlo. | `arte/retrato_andres.png`, `arte/retrato_tina.png` |
| **Sargento Vega** | Superviviente de la contratista **Umbral** en el peaje (buscaban unas cajas); pone en marcha la artillería **M7 Priest**. | *(en Misión del Peaje)* |

---

## 4. Estructura de Campaña y Modos

Definida en `scripts/nucleo/misiones.gd`:

1. **Prólogo (`prologo` — "El último ejercicio", Fort Irwin 16:30):**
   - Comienzas con un **Abrams** prestado. Tutorial de movimiento, puntería, cañón y ametralladora coaxial.
   - Señal de 11s, cinemática del Anillo y las 4 ciudades, primera grieta en la línea, caída de la línea y retirada por la avenida escoltando el autobús escolar de Marisol hasta el Museo de Nora.
   - Defensa del portón blindado, apertura de una grieta dentro del patio del museo (descubren que **disparar al centro cuando se abre del todo cierra la grieta y mata a toda su horda**), embestida del primer Caudillo/Coloso y elección de tu primer tanque histórico del museo.
   - **Premio:** `320 chatarra`.
2. **Misión 1 (`mision_1` — "La noche más larga", Fort Irwin 02:00 → 06:52):**
   - Guion continuo de 9 etapas en `scripts/operacion/irwin.gd`:
     1. *Almacén:* Carga de cajas y emboscada con grieta interna + Coloso en la salida.
     2. *Los Cinco (Columna Ruiz):* Rescate y reabastecimiento de los 5 tanques de Ruiz; convoy lento (`_fijo_ruta`) que frena ante grietas abiertas e indica `1-2-3` y `FRENO` en HUD.
     3. *El Sector:* Avance táctico y cruce nocturno.
     4. *Familias y Pueblo Falso:* Evacuación civil casa por casa (cada camión perdido resta `12%` al premio y `14` civiles de `43`) y rescate de Tina.
     5. *Helicópteros:* Defensa de zona de extracción de 1 minuto.
     6. *Escape:* Reagrupamiento bajo persecución.
     7. *El Cerco (Jefe):* Grieta masiva que traga 2 tanques de Ruiz; 7 dedos destructibles bloquean el núcleo; ataques combinados de grieta + perímetro + Colosos + apoyo de obús desde el museo de Nora.
     8. *Goldstone:* Persecución con grietas cazadoras tras tu posición y defensa final en 12 oleadas donde **el 70% de la horda prioriza destruir la antena** (`objetivo_prioritario`, `peso_prioritario = 0.70`). Cinemática final con Kern, Andrés y Tina.
     9. *De vuelta en el Museo:* Cierre y desbloqueo de escuadra de 3 tanques.
   - **Premio:** `600 chatarra`, `6 aleación`, vehículo ligero (`M8 Greyhound` si elegiste tanque de EE. UU. o `BRDM-1` si no), `Compañía Alba` y **5 balizas de inteligencia** (`Libreta.PIEZAS`: `rastreador_1..3`, `ruiz_1`, `avisos_1`).
3. **Misiones planificadas en `CAMPANA` (`lista: false`):**
   - `vegas` (*Misión 2: "La ciudad de la luz"*): Las Vegas iluminada como muralla; algo hecho de tanques muertos viene por el desierto.
   - `hoover` (*Misión 3: "La presa"*): Defensa energética en la Presa Hoover.
   - `nochevieja` (*Misión 4: "Nochevieja"*): Las Vegas a oscuras.
   - `mision_2` (*Misión del Peaje: "El peaje"*): Guion ya escrito en `scripts/operacion/mision_2.gd` (3 rutas: autopista, pueblo con linternas o granja; rescate de Vega y la artillería **M7 Priest**; sales con 2 vehículos y vuelves con 3). Premio: `900 chatarra`, `24 aleación`, entrega `m7`.
4. **Laboratorio de Pruebas (`prueba_tarde` / `prueba_noche`):**
   - Configurable desde `Laboratorio` (`Misiones.LAB`): cualquiera de los 25 vehículos (catálogo con miniatura, nombre y clase), nación y escolta aliadas, MBT/IFV aliados, aliado averiado para probar **remolque**, nación enemiga y cuatro contadores libres (MBT, IFV, Recon/ATGM, Artillería/MLRS) que suman de **1 a 100**, recarga de apoyos `NORMAL`/`RÁPIDA 5 s`, hora e invulnerabilidad. No da premios ni altera la campaña. Se juega en el Campo de Pruebas propio (480 × 360 m): zona de reparación al oeste, avenida destructible, flancos fortificados y enemigo al este. Munición principal limitada; se repone, con +65 HP/s, detenido en la zona de reparación.

---

## 5. Mecánicas de Juego y Controles

- **Conducción y puntería (`mandos.gd`, `tanque.gd`):**
  - **Palanca izquierda:** Conducción del casco (velocidad, aceleración, giro e inercia propios de cada vehículo; en reversa o giro cerrado el tanque responde según `freno` e `inercia_giro`).
  - **Zona derecha:** Arrastrar gira la torreta (`giro_torreta`). La **ametralladora coaxial** dispara automáticamente en ráfagas contra objetivos en mira y limpia trepadores. El **cañón principal** dispara con el botón `FUEGO` (o al soltar la mira según opción de usuario) con daño explosivo en radio (`ALCANCES` en `operacion.gd`) y retroceso (`culatazo`).
- **Sigilo, ruido y faros:**
  - El ruido (`ruido` + `ruidos` discretos por disparos) alerta a manadas y Colosos.
  - El botón **Motor** apaga toda la escuadra: corta faros y reduce el alcance al que te detectan (`190` vs `420` / `900` con faros encendidos). Volver a encender tarda `ARRANQUE = 0.9s`.
  - De día los faros van apagados; de noche la iluminación ambiental y de focos trabaja al `65-75%` para mantener atmósfera y visibilidad.
- **Escuadra y cambio de vehículo:**
  - Puedes llevar hasta 3 vehículos en escuadra y cambiar entre ellos con `tanque0` / `tanque1`. Los que no conduces usan `escolta.gd` (siguen, cubren y disparan automáticamente cuando ya rompiste el silencio).
- **Remolque con cable y Taller:**
  - Un aliado caído queda inmovilizado hasta que te acercas (`ALCANCE_CABLE = 240.0`), activas el botón **Cable** (`LARGO_CABLE = 148.0`, velocidad reducida a `0.64×`) y lo **remolcas dentro de un taller activo** (`estacion` con reserva), donde se repara al `65%` de integridad. *(La curación automática por cercanía fue eliminada en PR #29)*.
- **Apoyos tácticos:**
  - **Artillería (`salva`):** Arrastras para marcar zona; recarga base `38.0s`.
  - **Ataque aéreo A-10 (`a10`):** Arrastras para fijar corredor; pasada oeste→este de 11 impactos de cañón de 30 mm + onda expansiva (sin napalm), recarga base `48.0s`.
- **Abandono sin recompensas:**
  - Todas las misiones inician limpias desde el principio (se eliminaron los botones de reanudación intermedia *Seguir*). Abandonar la operación borra el botín acumulado de esa incursión (`0` recompensas) y muestra el parte inmediato.

---

## 6. Enemigos ("La Marea") y Jefes

| Entidad | Archivo | Comportamiento y números clave |
|---|---|---|
| **Rastreadores (La Marea)** | `marea.gd`, `manadas.gd` | Hasta **5000** simultáneos en un `MultiMesh`, agrupados en hasta **64 manadas** (`DUERME`, `RODEA`, `ATACA`, `VAGA`, `EMBOSCA`; roles `CEBO` y `CIERRA`). Vida base `28.0`. Tienen ojos/ascuas visibles sobre la niebla y reaccionan a ruido y luz. |
| **Trepadores** | `trepadores.gd` | Se suben al casco (más rápido si vas lento o parado). Reducen la velocidad hasta un tope (`0.20–0.25`) y desgarran el casco cada segundo (`0.31–0.80` en cerrados, **`1.80`** en vehículos abiertos como M7/M18). Se quitan con ametralladora, cañón cercano o giros bruscos. |
| **Colosos / Caudillos** | `colosos.gd` | Pastores blindados (`AGUANTE = 1.9`, resistencia frontal `3`, costado `2`). Dirigen manadas, rodean fuera del alcance medio (`640`), amagan y **saltan sobre tu casco** (máx. 2 encima a la vez), tapando mira, frenando según peso (`MONTURAS`) y aplastando a su propia horda. Se sueltan con cañonazos/ametralladora o fuego aliado. |
| **Grietas** | `grietas_negras.gd`, `grieta.gdshader` | Vórtices tipo agujero de gusano (hasta `6` activas en shader). Generan niebla y escupen oleadas; cuentan con animación de apertura/cierre y onda expansiva sónica. |
| **El Cerco** | `irwin.gd` | Jefe de Misión 1 (y configurable en Laboratorio). Posee 7 dedos móviles que deben destruirse por fases (`1/3` y `2/3` de vida) para exponer y cerrar el núcleo. |

---

## 7. Vehículos, Mejoras y Balanceo Matemático

### Catálogo actual (15 vehículos en `data/vehiculos/*.json`)

| ID | Nombre | Nación | Clase | Tier | Coste / Llega | Vida | Blindaje | Vel | Cañón (Daño / Rec / Alc / Rad) | MG (Daño × Cad/s) |
|---|---|---|---|---|---|---|---|---|---|---|
| `abrams` | Abrams | EE. UU. | Pesado | T3 | Préstamo prólogo | 1100 | 0.45 | 215 | 120mm (320 / 1.9s / 820 / 200) | 24 × 13/s |
| `m8` | M8 Greyhound | EE. UU. | Ligero | T1 | 500 (`mision_1`) | 285 | 0.05 | 325 | 37mm (34 / 0.42s / 560 / 62) | 20 × 11/s |
| `brdm1` | BRDM-1 | Rusia | Ligero | T1 | 500 (`mision_1`) | 270 | 0.06 | 312 | 14.5mm (30 / 0.34s / 540 / 58) | 14 × 11/s |
| `cascavel` | EE-9 Cascavel | LATAM | Ligero | T1 | 500 | 290 | 0.08 | 325 | 90mm (150 / 1.9s / 600 / 130) | 18 × 10/s |
| `gongchen` | Gongchen | China | Ligero | T1 | 400 | 330 | 0.10 | 255 | 47mm (72 / 0.95s / 560 / 85) | 16 × 10/s |
| `m4a3e8` | M4A3E8 Easy Eight | EE. UU. | Medio | T1 | 600 | 480 | 0.16 | 200 | 76mm (118 / 1.25s / 690 / 128) | 20 × 12/s |
| `t34_85m` | T-34-85M | Rusia | Medio | T1 | 600 | 460 | 0.18 | 218 | 85mm (150 / 1.7s / 620 / 155) | 20 × 10/s |
| `tipo58` | Tipo 58 | China | Medio | T1 | 600 | 440 | 0.16 | 230 | 85mm (142 / 1.6s / 620 / 148) | 20 × 10/s |
| `m26` | M26 Pershing | EE. UU. | Pesado | T1 | 1200 | 760 | 0.30 | 158 | 90mm (230 / 2.6s / 680 / 185) | 20 × 10/s |
| `is2` | IS-2 | China | Pesado | T1 | 1200 | 740 | 0.34 | 155 | 122mm (390 / 4.2s / 650 / 205) | 20 × 10/s |
| `kv2` | KV-2 | Rusia | Pesado | T1 | 1200 | 860 | 0.32 | 120 | 152mm (420 / 4.6s / 600 / 250) | 18 × 9/s |
| `m18` | M18 Hellcat | EE. UU. | Cazacarros | T1 | 900 | 430 | 0.10 | 290 | 76mm (310 / 2.0s / 800 / 125) | 20 × 11/s *(abierto)* |
| `su100` | SU-100 | China | Cazacarros | T1 | 900 | 480 | 0.25 | 235 | 100mm (400 / 3.0s / 820 / 155) | 20 × 9/s |
| `isu122s` | ISU-122S | Rusia | Cazacarros | T1 | 900 | 600 | 0.30 | 150 | 122mm (480 / 3.7s / 780 / 165) | 18 × 8/s |
| `m7` | M7 Priest | EE. UU. | Artillería | T1 | `mision_2` | 350 | 0.10 | 182 | 105mm (260 / 3.4s / 980 / 235) | 22 × 9/s *(curvo, abierto)* |

### Piezas y mejoras (`scripts/nucleo/piezas.gd`)
Cada vehículo tiene **4 sistemas** (`Armamento`, `Motor`, `Blindaje`, `Óptica`) con **3 niveles** (`0`: serie, `1`: `300 chatarra`, `2`: `900 chatarra + 15 aleación`):
- **Armamento:** daño `+12% / +21%`, recarga `-7% / -13.5%`, cadencia y cinta MG `+10% / +20%`.
- **Motor:** velocidad `+7% / +14%`, aceleración `+12% / +25%`, giro `+8% / +16%`, embestida `+20% / +45%`.
- **Blindaje:** integridad `+14% / +27%`, más `+0.04 / +0.08` de reducción de daño plano.
- **Óptica:** visión `+10% / +20%`, alcance de cañón y MG `+6% / +12%`, giro de torreta `+12% / +25%`.

### Índice de Poder y Director Dinámico (`piezas.gd` + `mision.gd`)
- **`Piezas.poder`:** El **M4A3E8 de serie = 100**. Combina potencia de fuego (`0.4`), aguante efectivo (`0.4`) y velocidad (`0.2`), multiplicado por `+5%` por cada nivel de pieza instalado.
- **`Mision.poder_escuadra()`:** Suma el `Piezas.poder` de cada vehículo activo en pie + bono de `24.0 * nivel` por pieza mejorada, escalado por `xp_bono = 1.0 .. 1.65` según XP acumulada (`xp / 1800`).
- **`Mision.presion_balance()` (`1.0 .. 4.0`):** Compara `poder_escuadra()` contra `poder_amenaza()` (`rastreros * 0.55 + colosos * 85 + grietas * 40`) para escalar el tamaño de oleadas (`extra_oleada()`) y la cantidad/vida de Colosos.
- **Recompensa por repetición:** Repetir misiones ya superadas rinde `RINDE_REPETIDA = 0.35` (`35%`) más premios reducidos en `Misiones.CAMPANA`.

### Camuflajes (`scripts/nucleo/camuflajes.gd`)
Se hornean una vez en GPU (`SubViewport` + `camuflaje.gdshader`) usando la máscara y brillo medio de cada pieza:
- `250 chatarra`: Ameba 1941, Invierno 1944
- `400 chatarra`: Cuatro colores (MERDC 1975), Tres tonos, Desierto 1991, Dos tonos (Brasil)
- `600 chatarra`: Digital chino, Selva pixelada (Colombia)
- **Desbloqueable:** Compañía Alba (al superar Misión 1)

---

## 8. Arquitectura del Código y Recursos

```text
Exoduz/
├── MASTER_DOC.md          # Este documento maestro (historia, mecánicas, balance, arquitectura)
├── AGENTS.md              # Protocolo corto de arranque para cualquier IA
├── PROJECT_STATE.md       # Estado vivo, decisiones bloqueadas y roadmap inmediato
├── CHANGELOG_IA.md        # Registro cronológico de cambios entre IAs
├── project.godot          # Configuración Godot 4.7 (Exterminio, 1280×720, GL Compatibility)
├── export_presets.cfg     # Export Android (arm64-v8a, com.neblina.game)
├── .github/workflows/
│   ├── android_apk.yml    # Build único y automático del APK al empujar a main
│   └── vistazo.yml        # Capturas automáticas en headless (rama taller)
├── data/
│   ├── irwin.json         # Mapa completo de Fort Irwin (Prólogo, Misión 1)
│   ├── campo_pruebas.json # Terreno del Campo de Pruebas (Laboratorio)
│   ├── mision_2.json      # Mapa de El Peaje
│   └── vehiculos/*.json   # 15 fichas de vehículos
├── scenes/principal.tscn  # Escena raíz
├── scenes/campo_pruebas.tscn, avenida_metropolitana.tscn # Piezas de los Sectores 1 y 2
├── scripts/
│   ├── nucleo/            # principal, datos, guardado, misiones, piezas, camuflajes, calidad, rendimiento, sonido, libreta, prueba
│   ├── operacion/         # operacion (bucle), mision, irwin_prologo, irwin, mision_2, campo_prueba, tanque, escolta, marea, manadas, colosos, trepadores, aviacion, mundo, alturas, atmosfera, pantalla, impactos, estallido, particulas, grietas_negras, voces, *.gdshader
│   └── interfaz/          # menu, hangar, laboratorio, mandos, tablero, mapa, mandos_kit, nucleo_gem1, panel_gem1, miniatura, ajustes, parte, carga, eleccion, leccion, botones, papel, estilo, trazo
├── arte/                  # Sprites, retratos, tarjetas, camuflajes, fuente letra.ttf
└── sonido/                # SFX WAV + ambiente.ogg + murmullo.ogg + musica_menu.ogg
```

### Audio dinámico (`scripts/nucleo/sonido.gd`)
- **6 canales:** `armas`, `motores`, `criaturas`, `voces`, `ambiente`, `musica` + `AudioEffectHardLimiter` en Master.
- **Banda sonora de 4 pistas con fundido cruzado (`PISTAS`):**
  - `musica_menu.ogg` (**integrada**, 1.7 MB, estéreo 44.1 kHz)
  - `musica_exploracion.ogg` *(pendiente de agregar archivo en `sonido/`)*
  - `musica_combate.ogg` *(pendiente de agregar archivo en `sonido/`)*
  - `musica_jefe.ogg` *(pendiente de agregar archivo en `sonido/`)*
  *(Si falta un `.ogg`, el sistema queda en silencio seguro sin crashear).*

### Rendimiento móvil (`scripts/nucleo/calidad.gd`, `rendimiento.gd`)
- 3 perfiles (`Baja` 30 FPS / `Media` 60 FPS / `Alta` 60 FPS) + modo `Automática` que calibra y recorta dinámicamente resolución de mundo y partículas para sostener ~45+ FPS en batalla masiva.

---

## 9. Flujo Único de Desarrollo con GitHub (Sin PC ni ZIPs)

1. **Rama única:** Trabajar siempre sobre **`main`** (o PRs directo hacia `main` si se desea revisar antes).
2. **Compilación automática:** Cada push a `main` ejecuta `.github/workflows/android_apk.yml`:
   - Descarga Godot `4.7-stable`.
   - Valida importación sin `SCRIPT ERROR` / `Parse Error`.
   - Ejecuta la prueba automática `--prueba --guardado`.
   - Exporta `build/neblina.apk` firmado con el secreto `FIRMA_APK` (conserva partidas en Android).
   - Publica el artefacto descargable **`exterminio-android-apk`** en la pestaña *Actions* de GitHub.
3. **Para trabajar desde el celular con cualquier IA:**
   - Conecta la IA (por ejemplo Antigravity dentro de un Proyecto con el repo `drolando372-cloud/Exoduz` adjunto) y dile qué quieres implementar o corregir.
   - La IA lee `AGENTS.md`, `MASTER_DOC.md`, `PROJECT_STATE.md` y `CHANGELOG_IA.md`, edita directamente los archivos en `main`, prueba y sube los cambios a GitHub.
   - Tú solo descargas `exterminio-android-apk` desde GitHub Actions e instalas el APK en tu teléfono.

---

## 10. Roadmap Pendiente

### Corto plazo (Audio y Misión 1–2)
- Agregar las 3 pistas OGG faltantes (`musica_exploracion.ogg`, `musica_combate.ogg`, `musica_jefe.ogg`) en `sonido/`.
- Activar e integrar completamente `mision_2` (*El peaje*) en la campaña jugable (`lista: true` cuando mapa y balance estén cerrados).
- Pulir detalle final de cinemáticas, textos o bugs reportados en pruebas reales en Android.

### Mediano plazo (Campaña Las Vegas y Árboles)
- **Misión 2 (`vegas`):** *"La ciudad de la luz"* — amenaza mecánica/biológica hecha de tanques destruidos.
- **Misión 3 (`hoover`):** *"La presa"* — Presa Hoover.
- **Misión 4 (`nochevieja`):** *"Nochevieja"* — Las Vegas a oscuras.
- **Tiers 2–10 y facción Europa:** Desbloquear vehículos ya listados en `hangar.gd` (`PT-76`, `T-54`, `IS-3`, `ISU-152`, `M41`, `M48`, `M103`, `M44`, línea LATAM `Nahuel DL 43` hasta `El camión minero`).
- **Armamento avanzado y progresión:** Lanzallamas, cohetes, misiles, bombas FAB-500/3000, bomba nuclear táctica y sistema de perks/niveles por XP.
