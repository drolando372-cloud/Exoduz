# Guardado local versionado con copia de respaldo.
class_name Guardado

const RUTA := "user://neblina.json"
const RESPALDO := "user://neblina.bak"

static func nuevo() -> Dictionary:
	return {"version": 2, "chatarra": 0, "aleacion": 0, "xp": 0, "vehiculo": 0, "sonido": 1, "luz": 0, "calidad": 3, "medida": -1, "disparo": 0, "operaciones": 0, "completadas": 0, "bajas": 0,
		"empezada": 0, "tutorial": 1, "puesto": 0, "cerco": 0, "piezas_0": 0, "piezas_1": 0}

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
			for clave: String in datos:
				datos[clave] = int(leido.get(clave, datos[clave]))
			datos.version = 2
			if leido.has("creditos"):
				# Partidas anteriores a la 0.5: los créditos ya eran chatarra.
				datos.chatarra += int(leido.creditos)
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
