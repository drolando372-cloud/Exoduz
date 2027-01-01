# Presupuesto gráfico: todo lo que se dibuja pregunta aquí cuánto puede gastar.
class_name Calidad

const NIVELES := [
	{"nombre": "Baja", "mundo": 0.6, "luz": 0.25, "luces": 8, "particulas": 300, "cuerpos": 150, "fps": 30, "bruma": 0, "sombras": 0, "agua": 0, "incendios": 2, "tic": 0.12},
	{"nombre": "Media", "mundo": 0.7, "luz": 0.35, "luces": 24, "particulas": 900, "cuerpos": 500, "fps": 60, "bruma": 1, "sombras": 1, "agua": 1, "incendios": 5, "tic": 0.09},
	{"nombre": "Alta", "mundo": 0.85, "luz": 0.5, "luces": 64, "particulas": 2000, "cuerpos": 1500, "fps": 60, "bruma": 2, "sombras": 2, "agua": 1, "incendios": 10, "tic": 0.066}]
const AUTOMATICA := 3
static var nivel := 1
# Escalones que se quitan solos si el teléfono se queda corto.
static var recorte := 0

static var vibra := true

static func vibrar(ms: int) -> void:
	if vibra:
		Input.vibrate_handheld(ms)

static func v(clave: String) -> float:
	return float(NIVELES[nivel][clave])

static func mundo() -> float:
	# En la batalla más grande cede un poco de nitidez para no caer de 45 cuadros; al calmarse la recupera.
	return maxf(minf(v("mundo"), 0.50), v("mundo") - 0.06 * recorte)

static func efectos() -> float:
	return v("particulas") / 900.0 * (0.5 if recorte >= 2 else 1.0)

static func aplicar(datos: Dictionary) -> void:
	recorte = 0
	vibra = int(datos.vibracion) == 1
	if int(datos.calidad) == AUTOMATICA:
		nivel = int(datos.medida) if int(datos.medida) >= 0 else 1
	else:
		nivel = clampi(int(datos.calidad), 0, 2)
	Engine.max_fps = int(v("fps"))

static func nombre(datos: Dictionary) -> String:
	if int(datos.calidad) == AUTOMATICA:
		return "automática" + (" (%s)" % str(NIVELES[nivel].nombre).to_lower() if int(datos.medida) >= 0 else "")
	return str(NIVELES[int(datos.calidad)].nombre).to_lower()
