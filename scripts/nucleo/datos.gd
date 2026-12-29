class_name Datos

static func leer(ruta: String) -> Dictionary:
	var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	if datos is Dictionary:
		return datos
	push_error("Datos inválidos: " + ruta)
	return {}

# El orden en que se muestran. Las partidas guardan el nombre, no el lugar en la lista.
const VEHICULOS := ["t34_85m", "m4a3e8", "brdm1", "m26", "m7"]

static func vehiculo(id: String) -> Dictionary:
	return leer("res://data/vehiculos/%s.json" % id)

static func vehiculos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for id: String in VEHICULOS:
		lista.append(vehiculo(id))
	return lista

# Se conservan en memoria: una textura dibujada a mano no puede liberarse.
static var _arte := {}

static func foto(nombre: String) -> Texture2D:
	return load("res://arte/%s.jpg" % nombre)

static func arte(nombre: String) -> Texture2D:
	if not _arte.has(nombre):
		_arte[nombre] = load("res://arte/%s.png" % nombre)
	return _arte[nombre]
