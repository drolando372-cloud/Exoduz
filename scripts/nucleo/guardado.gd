# Guardado local versionado con copia de respaldo.
class_name Guardado

const RUTA := "user://neblina.json"
const RESPALDO := "user://neblina.bak"

static func nuevo() -> Dictionary:
	return {"version": 3, "chatarra": 0, "aleacion": 0, "xp": 0, "vehiculo": 0, "sonido": 1, "luz": 0, "calidad": 3, "medida": -1, "disparo": 0, "operaciones": 0, "completadas": 0, "bajas": 0,
		"empezada": 0, "tutorial": 1, "avance": 0, "control": 0, "regalo": 0, "tengo": 0,
		"piezas_0": 0, "piezas_1": 0, "piezas_2": 0, "piezas_3": 0, "piezas_4": 0}
# avance: 0 nada, 1 prólogo superado, 2 misión 1 superada.
# control: 1 si la misión 1 se retoma desde el puesto. regalo: queda un vehículo por elegir.
# tengo: un bit por cada vehículo del garaje.
const AJUSTES := ["sonido", "luz", "calidad", "medida", "disparo"]

static func tiene(datos: Dictionary, vehiculo: int) -> bool:
	return int(datos.tengo) & (1 << vehiculo) != 0

static func agregar(datos: Dictionary, vehiculo: int) -> void:
	datos.tengo = int(datos.tengo) | (1 << vehiculo)

# Las cuatro piezas caben en un número: dos bits por pieza.
static func piezas(datos: Dictionary, vehiculo: int) -> Array:
	var junto := int(datos["piezas_%d" % vehiculo])
	return [junto & 3, (junto >> 2) & 3, (junto >> 4) & 3, (junto >> 6) & 3]

static func poner_pieza(datos: Dictionary, vehiculo: int, cual: int, nivel: int) -> void:
	var clave := "piezas_%d" % vehiculo
	datos[clave] = (int(datos[clave]) & ~(3 << (cual * 2))) | (nivel << (cual * 2))

static func cargar() -> Dictionary:
	var datos := nuevo()
	for ruta: String in [RUTA, RESPALDO]:
		if not FileAccess.file_exists(ruta):
			continue
		var leido: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta))
		if leido is Dictionary:
			# La campaña cambió de estructura en la 0.5.2: de antes solo se conservan los ajustes.
			var claves: Array = datos.keys() if int(leido.get("version", 1)) >= 3 else AJUSTES
			for clave: String in claves:
				datos[clave] = int(leido.get(clave, datos[clave]))
			datos.version = 3
			break
	return datos

static func guardar(datos: Dictionary) -> void:
	var temporal := RUTA + ".tmp"
	var archivo := FileAccess.open(temporal, FileAccess.WRITE)
	if archivo == null:
		push_error("No se pudo guardar")
		return
	archivo.store_string(JSON.stringify(datos))
	archivo.close()
	if FileAccess.file_exists(RUTA):
		DirAccess.copy_absolute(RUTA, RESPALDO)
	DirAccess.rename_absolute(temporal, RUTA)
