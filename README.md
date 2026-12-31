# EXTERMINIO

Juego de combate táctico con vehículos blindados contra enjambres (**Godot 4.7+**, `GL Compatibility`, Android horizontal, 100 % offline).

## Documentación principal (leer antes de editar)
- [`MASTER_DOC.md`](MASTER_DOC.md) — Documento maestro completo: historia, personajes, campaña, mecánicas, 15 vehículos, fórmulas de balanceo, arquitectura y flujo de trabajo.
- [`AGENTS.md`](AGENTS.md) — Reglas obligatorias para IAs y colaboradores.
- [`PROJECT_STATE.md`](PROJECT_STATE.md) — Decisiones bloqueadas y roadmap activo.
- [`CHANGELOG_IA.md`](CHANGELOG_IA.md) — Registro histórico de cambios entre sesiones e IAs.

## Estructura
- `scripts/` (`nucleo/`, `operacion/`, `interfaz/`), `scenes/`, `data/`: lógica, mapas y fichas de vehículos.
- `arte/`, `sonido/`: gráficos, retratos, efectos y banda sonora.
- `.github/workflows/android_apk.yml`: validación automática y compilación del APK en cada push a `main`.
