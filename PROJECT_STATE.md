# Estado del proyecto — Exterminio (antes Neblina)

- **Repositorio objetivo:** `drolando372-cloud/Exoduz`, rama **`main`** *(unificada desde `neblina`; prototipo antiguo `EXODUS` archivado en `legacy-exodus`)*
- **Motor:** Godot 4.7+ (`GL Compatibility`), Android horizontal, sin conexión
- **Nombre visible:** `Exterminio` (`project.godot` y `export_presets.cfg`)
- **Package ID (NO cambiar):** `com.neblina.game`
- **Documento Maestro:** [`MASTER_DOC.md`](MASTER_DOC.md) (leer junto con [`AGENTS.md`](AGENTS.md))
- **Último parche:** Sprint 4A (Claude) — menús sin campaña, laboratorio 1–100, minimapa centrado, MQ-9/CBU-105/FAB-3000, Campo de Pruebas propio de 480 × 360 m, zona de reparación y munición limitada (ver `CHANGELOG_IA.md`). Anterior: Sprint 3 (Antigravity) — apoyos en minimapa, BUG-14/15/16/17, LIM-02. Anterior: Sprint 2 (Antigravity) — Destrucción progresiva de edificios en 4 categorías (`Casa 1p`, `Residencial 2p`, `Apartamentos 3p`, `Industrial`) con estados `Sano → Brechas → En llamas → Ruina / Arrasado` (`BUG-04`), Polígono Modular de estructuras y defensas en Campo de Pruebas (`BUG-05`) e IA Táctica por rol con *standoff* de Artillería/ATGM y búsqueda de cobertura para infantería (`BUG-06`).

## Decisiones de diseño aprobadas (NO revertir sin permiso)

- **HUD personalizable:** El usuario ya colocó sus botones desde el menú (`scripts/interfaz/mandos.gd`). No mover `tanque0`/`tanque1` ni forzar posiciones. Cualquier botón futuro (remolque, A-10) debe registrarse en `mandos.gd` y aparecer solo cuando sea utilizable.
- **Prólogo y Museo:** El interior del museo se purga de enemigos antes y después de cerrar el portón (`marea.limpiar_rect`). El portón tiene apariencia blindada pesada con cierre de `1.15s`. La horda se mueve y golpea afuera del portón (`op.horda_en_escena = true`). La 1.ª grieta incluye reacción de asombro del soldado; la 2.ª grieta mantiene núcleo negro opaco (`grieta.gdshader` / `grietas_negras.gd`).
- **Emboscada del Almacén:** Sin vigas ni claraboyas; la horda se retira en caja 3, se abre `_grieta_almacen` dentro, un Coloso bloquea la salida y la horda rodea por fuera.
- **Convoyes:** Ruta fija lenta (`_fijo_ruta`), frenan automáticamente ante grietas abiertas delante y muestran siluetas numeradas `1-2-3` con % de vida e indicador `FRENO` en el HUD.
- **Misión 1 (Cerco de Ruiz, Goldstone, Tina):**
  - Cerco de Ruiz sincronizado con el cruce físico de `_tanques[4]` (con guarda `_tanques.size() > 4` y timeout de 6s) + ataque externo y Colosos.
  - Goldstone sin regeneración de antena y **70%** de la horda enfocada en la antena (`objetivo_prioritario`, `peso_prioritario = 0.70`).
  - Tina sin criatura mímica ni diálogos de falso padre. Sin bengalas aleatorias en `_cruce()`. Sin tarjeta duplicada de Wilk (`_anunciadas`).
  - Protección contra pantalla negra al saltar escenas (`cine(false)` reinicia `_tapa` y `_tapa_va`).
- **Iluminación y arquitectura:** Faros apagados de día; fuego/faros/noche suavizados al `65-75%`. Ventanas laterales sin estiramiento excesivo (`alturas.gd`). Techo del museo con sombra y borde elevado (`mundo.gd`). Taller marcado con llave mecánica en el techo (sin círculo rojo) y todas las entradas transitables con franjas amarillas + `P` en el suelo.
- **Balanceo dinámico:** Presión escalada a `1.0..4.0` en `mision.gd` según mejoras y experiencia de la escuadra, generando oleadas más duras y más Colosos (`irwin.gd`).
- **Identidad y dossier:** Renombrado a **`Exterminio`** y la libreta renombrada/rediseñada como **`Informe de Inteligencia`** (carpeta militar oscura en `cuaderno.gd`, conservando claves/datos de `Libreta`).
- **Audio y música:** 4 estados dinámicos (`calma`, `grieta`, `horda`, `evacuacion`) en `sonido.gd` con pulso en bucle `sonido/musica_alerta.wav` + WAVs sintetizados mejorados (`multitud.wav`, `rugido.wav`, `topetazo_0..1.wav`, `garras_0..2.wav`).
- **Flecha y diálogos:** Flecha corregida para no desviar hacia atrás (`hacia.dot(desvio) > -0.2`). Diálogos con opacidad completa hasta los últimos `0.25s`. Panel superior (`_dibujar_parte`) compactado sin tocar `mandos.gd`.

## Mapa rápido de archivos clave

| Ruta | Responsabilidad |
|---|---|
| `scripts/operacion/irwin_prologo.gd` | Cinemáticas de prólogo, 1.ª grieta, museo y portón |
| `scripts/operacion/irwin.gd` | Misión 1, convoyes fijos, almacén, Cerco de Ruiz, Goldstone, Tina, Colosos |
| `scripts/operacion/marea.gd` | Enjambre, `limpiar_rect()`, `objetivo_prioritario` / `peso_prioritario` |
| `scripts/operacion/mision.gd` | `poder_escuadra()` y `presion_balance()` (`1.0..4.0`) |
| `scripts/operacion/operacion.gd` | Loop principal, `horda_en_escena`, protección de fade en `cine(false)`, estados musicales |
| `scripts/operacion/alturas.gd` | Ventanas laterales y portón blindado |
| `scripts/operacion/piezas_campo.gd`, `scenes/campo_pruebas_exterminio.tscn`, `data/campo_pruebas.json` | Campo de Pruebas: clases y HP, colocación de piezas, terreno |
| `scripts/operacion/mundo.gd` | Llave mecánica del taller, franjas amarillas/`P`, fade/sombra del techo del museo |
| `scripts/operacion/atmosfera.gd` / `hogueras.gd` / `cielo.gdshader` | Balance de iluminación 65-75% y faros apagados de día |
| `scripts/operacion/grieta.gdshader` / `grietas_negras.gd` | Núcleo negro opaco sin fogonazo blanco |
| `scripts/operacion/colosos.gd` | IA y audio de rugido/impacto de Colosos |
| `scripts/interfaz/tablero.gd` | HUD de combate, convoy `1-2-3`, flecha, diálogos, panel compacto |
| `scripts/interfaz/menu.gd` / `cuaderno.gd` | Portada y dossier militar `Informe de Inteligencia` |
| `scripts/interfaz/mandos.gd` | Configuración personalizable de botones del usuario (NO sobrescribir) |
| `scripts/nucleo/sonido.gd` | Mezcla de efectos y música dinámica de 4 estados |

## Roadmap pendiente

### Corto plazo (Audio y Misiones 1–2)
- Agregar las 3 pistas OGG faltantes en `sonido/` (`musica_exploracion.ogg`, `musica_combate.ogg`, `musica_jefe.ogg`).
- Completar e integrar `mision_2` (*El peaje*) en la campaña (`lista: true` en `misiones.gd`).

### Mediano / Largo plazo
- Misiones de campaña: `vegas` (*La ciudad de la luz*), `hoover` (*La presa*), `nochevieja` (*Nochevieja*).
- Tiers 2–10, artillería faltante Tier 1, facción Europa y línea Latinoamérica completa.
- Lanzallamas, cohetes, misiles, bombas FAB-500/3000, bomba nuclear táctica y sistema de perks/niveles.

## Compilación y verificación
- La validación real (`godot --headless --import` + `--prueba --guardado`) y exportación del APK (`exterminio-android-apk`) ocurren automáticamente en GitHub Actions mediante `.github/workflows/android_apk.yml` en cada push a `main`.

