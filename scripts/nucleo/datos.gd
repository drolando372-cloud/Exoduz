class_name Datos

static func leer(ruta: String) -> Dictionary:
	var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	if datos is Dictionary:
		return datos
	push_error("Datos inválidos: " + ruta)
	return {}

static func vehiculos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for id: String in ["t34_85m", "m4a3e8", "brdm1", "m26", "m7"]:
		lista.append(leer("res://data/vehiculos/%s.json" % id))
	return lista

# Se conservan en memoria: una textura dibujada a mano no puede liberarse.
static var _arte := {}

static func arte(nombre: String) -> Texture2D:
	if not _arte.has(nombre):
		_arte[nombre] = load("res://arte/%s.png" % nombre)
	return _arte[nombre]
