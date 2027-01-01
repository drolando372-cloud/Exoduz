# Guardado local versionado con copia de respaldo.
class_name Guardado

const RUTA := "user://neblina.json"
const RESPALDO := "user://neblina.bak"
const VERSION := 4
# Hasta la versión 3 los vehículos se guardaban por su número en esta lista. No cambiar.
const ANTES := ["t34_85m", "m4a3e8", "brdm1", "m26", "m7"]
# Lo que se cambia en el menú de opciones, con sus valores de fábrica.
const OPCIONES := {"vol_general": 100, "vol_armas": 75, "vol_motores": 75, "vol_criaturas": 75, "vol_voces": 75, "vol_ambiente": 75, "vol_musica": 75,
	"brillo": 50, "calidad": 3, "disparo": 0, "tutorial": 1, "vibracion": 1, "sacudida": 100, "letra": 0}

# avance: cuántas misiones de la campaña están superadas, contando el prólogo.
# garaje: las cuatro piezas de cada vehículo que tienes, por nombre.
# puestos: misiones que se retoman desde su puesto de control.
# ordenes: ya te enseñaron a cambiar de vehículo.
# botones: dónde y cómo puso el jugador cada botón: [x, y] en partes de pantalla, tamaño y opacidad.
# pintas: el camuflaje que lleva cada vehículo. camuflajes: los comprados, que sirven para todos.
# oidos: frases de radio ya escuchadas; esas se pueden saltar.
# paginas: las que ya están en la libreta de Mori.
# estrena: vehículo recién recibido que el taller todavía no te presentó.
static func nuevo() -> Dictionary:
	var datos := {"version": VERSION, "chatarra": 0, "aleacion": 0, "xp": 0, "vehiculo": "t34_85m", "medida": -1, "operaciones": 0, "completadas": 0, "bajas": 0,
		"empezada": 0, "ordenes": 0, "avance": 0, "estrena": "", "garaje": {}, "puestos": {}, "oidos": {}, "paginas": {}, "botones": {}, "pintas": {}, "camuflajes": []}
	datos.merge(OPCIONES)
	return datos

static func tiene(datos: Dictionary, vehiculo: String) -> bool:
	return datos.garaje.has(vehiculo)

static func agregar(datos: Dictionary, vehiculo: String) -> void:
	if not tiene(datos, vehiculo):
		datos.garaje[vehiculo] = [0, 0, 0, 0]

static func piezas(datos: Dictionary, vehiculo: String) -> Array:
	return (datos.garaje.get(vehiculo, [0, 0, 0, 0]) as Array).duplicate()

static func poner_pieza(datos: Dictionary, vehiculo: String, cual: int, nivel: int) -> void:
	datos.garaje[vehiculo][cual] = nivel

static func cargar() -> Dictionary:
	esperar()
	for ruta: String in [RUTA, RESPALDO]:
		if not FileAccess.file_exists(ruta):
			continue
		var leido: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta))
		if leido is Dictionary:
			return convertir(leido)
	return nuevo()

# Acepta partidas de cualquier versión y devuelve una de la actual.
static func convertir(leido: Dictionary) -> Dictionary:
	var datos := nuevo()
	var version := int(leido.get("version", 1))
	for clave: String in datos:
		# La campaña cambió de estructura en la 0.5.2: de antes solo se conservan los ajustes.
		if datos[clave] is int and (version >= 3 or OPCIONES.has(clave) or clave == "medida"):
			datos[clave] = int(leido.get(clave, datos[clave]))
	# Hasta la 0.10.0 el sonido eran cuatro pasos y el brillo dos.
	if leido.has("sonido"):
		datos.vol_general = [0, 100, 70, 45][clampi(int(leido.sonido), 0, 3)]
	if leido.has("luz"):
		datos.brillo = 70 if int(leido.get("luz", 0)) == 1 else 50
	datos.version = VERSION
	if version == 3:
		_de_numeros(datos, leido)
	elif version >= 4:
		for clave: String in ["vehiculo", "estrena"]:
			datos[clave] = str(leido.get(clave, datos[clave]))
		# JSON solo conoce decimales: los niveles vuelven a ser enteros.
		var garaje: Variant = leido.get("garaje", {})
		if garaje is Dictionary:
			for vehiculo: String in garaje:
				if garaje[vehiculo] is Array:
					datos.garaje[vehiculo] = (garaje[vehiculo] as Array).map(func(n: Variant) -> int: return int(n))
		datos.puestos = leido.get("puestos", {}) if leido.get("puestos", {}) is Dictionary else {}
		datos.oidos = leido.get("oidos", {}) if leido.get("oidos", {}) is Dictionary else {}
		datos.paginas = leido.get("paginas", {}) if leido.get("paginas", {}) is Dictionary else {}
		datos.botones = leido.get("botones", {}) if leido.get("botones", {}) is Dictionary else {}
		datos.pintas = leido.get("pintas", {}) if leido.get("pintas", {}) is Dictionary else {}
		datos.camuflajes = leido.get("camuflajes", []) if leido.get("camuflajes", []) is Array else []
	return datos

static func _de_numeros(datos: Dictionary, leido: Dictionary) -> void:
	var tengo := int(leido.get("tengo", 0))
	for i in ANTES.size():
		if tengo & (1 << i) != 0:
			# Dos bits por pieza.
			var junto := int(leido.get("piezas_%d" % i, 0))
			datos.garaje[ANTES[i]] = [junto & 3, (junto >> 2) & 3, (junto >> 4) & 3, (junto >> 6) & 3]
	datos.vehiculo = ANTES[clampi(int(leido.get("vehiculo", 0)), 0, ANTES.size() - 1)]
	if int(leido.get("control", 0)) == 1:
		datos.puestos["mision_1"] = true
	# El ligero ahora lo da la misión 1; quien ya la superó no se queda sin él.
	if datos.avance >= 2 and not tiene(datos, "brdm1"):
		agregar(datos, "brdm1")
		datos.estrena = "brdm1"

static var _tarea := -1

# En plena partida: el texto se arma aquí y el disco trabaja aparte, sin detener el cuadro.
static func guardar_aparte(datos: Dictionary) -> void:
	esperar()
	var texto := JSON.stringify(datos)
	_tarea = WorkerThreadPool.add_task(func() -> void: _escribir(texto))

static func esperar() -> void:
	if _tarea >= 0:
		WorkerThreadPool.wait_for_task_completion(_tarea)
		_tarea = -1

static func guardar(datos: Dictionary) -> void:
	esperar()
	_escribir(JSON.stringify(datos))

static func _escribir(texto: String) -> void:
	var temporal := RUTA + ".tmp"
	var archivo := FileAccess.open(temporal, FileAccess.WRITE)
	if archivo == null:
		push_error("No se pudo guardar")
		return
	archivo.store_string(texto)
	archivo.close()
	if FileAccess.file_exists(RUTA):
		DirAccess.copy_absolute(RUTA, RESPALDO)
	DirAccess.rename_absolute(temporal, RUTA)
