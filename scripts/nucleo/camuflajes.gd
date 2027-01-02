# Camuflajes: una textura que se repite, pegada a la pintura de cualquier vehículo. Se hornea una
# sola vez por pieza, en la tarjeta gráfica, y queda como un dibujo más: no cuesta nada por cuadro.
class_name Camuflajes

# Nombre, rótulo y chatarra. El que cuesta 0 no se vende: se gana.
const LISTA := [["ameba_1941", "Ameba 1941", 250],
	["invierno_1944", "Invierno 1944", 250],
	["merdc_1975", "Cuatro colores", 400],
	["tres_tonos", "Tres tonos", 400],
	["desierto_1991", "Desierto 1991", 400],
	["brasil_dos", "Dos tonos", 400],
	["digital_china", "Digital chino", 600],
	["selva_colombia", "Selva pixelada", 600],
	["alba", "Veterano", 0]]
# Brillo medio de la pintura de cada pieza: con él se conservan sus luces y sus sombras.
const BRILLO := {"brdm1_casco": 0.2901, "brdm1_torreta": 0.2845, "cascavel_casco": 0.3649, "cascavel_torreta": 0.3387, "gongchen_casco": 0.3415, "gongchen_torreta": 0.3203, "is2_casco": 0.3325, "is2_torreta": 0.3206, "isu122s_casco": 0.3263, "isu122s_torreta": 0.3119, "kv2_casco": 0.3369, "kv2_torreta": 0.3209, "m18_casco": 0.3687, "m18_torreta": 0.3396, "m26_casco": 0.3038, "m26_torreta": 0.3355, "m4_casco": 0.382, "m4_torreta": 0.3707, "m7_casco": 0.2864, "m7_torreta": 0.281, "m8_casco": 0.3418, "m8_torreta": 0.3239, "su100_casco": 0.3366, "su100_torreta": 0.3227, "t34_casco": 0.3303, "t34_torreta": 0.3467, "tipo58_casco": 0.301, "tipo58_torreta": 0.3245}
static var _hechas := {}

# Lo que se enseña en el taller: el que no se vende solo lo ve quien ya lo tiene.
static func a_la_vista(datos: Dictionary) -> Array:
	return LISTA.filter(func(c: Array) -> bool: return int(c[2]) > 0 or tiene(datos, str(c[0])))

static func cual(datos: Dictionary, vehiculo: String) -> String:
	return str(datos.pintas.get(vehiculo, ""))

static func tiene(datos: Dictionary, id: String) -> bool:
	if id == "alba":
		return Misiones.superada(datos, "mision_1")
	return id == "" or id in datos.camuflajes

static func poner(datos: Dictionary, vehiculo: String, id: String) -> void:
	if id == "":
		datos.pintas.erase(vehiculo)
	else:
		datos.pintas[vehiculo] = id

# El dibujo ya pintado, o nada si todavía se está horneando: entonces `avisa` lo entrega.
static func pintar(pieza: String, id: String, escala: float, corrida: float, avisa: Callable) -> Texture2D:
	if id == "" or not BRILLO.has(pieza) or not ResourceLoader.exists("res://arte/camu/%s.png" % id):
		return null
	var clave := pieza + "/" + id
	if _hechas.has(clave):
		if _hechas[clave] is Texture2D:
			return _hechas[clave]
		_hechas[clave].append(avisa)
		return null
	_hechas[clave] = [avisa]
	_hornear(clave, pieza, id, escala, corrida)
	return null

static func _hornear(clave: String, pieza: String, id: String, escala: float, corrida: float) -> void:
	var dibujo := Datos.arte(pieza)
	var horno := SubViewport.new()
	horno.size = Vector2i(dibujo.get_size())
	horno.transparent_bg = true
	horno.disable_3d = true
	horno.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var tela := Sprite2D.new()
	tela.texture = dibujo
	tela.centered = false
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/nucleo/camuflaje.gdshader")
	m.set_shader_parameter("mascara", load("res://arte/camu/m_%s.png" % pieza))
	m.set_shader_parameter("tinta", load("res://arte/camu/%s.png" % id))
	m.set_shader_parameter("medio", BRILLO[pieza])
	# 512 puntos del camuflaje son 8 metros: las manchas miden lo mismo en todos.
	m.set_shader_parameter("vueltas", dibujo.get_size() * escala / 25.6 / 8.0)
	m.set_shader_parameter("corrida", Vector2(corrida, 90.0) / 512.0)
	tela.material = m
	horno.add_child(tela)
	var arbol: SceneTree = Engine.get_main_loop()
	arbol.root.add_child.call_deferred(horno)
	for i in 3:
		await RenderingServer.frame_post_draw
	var foto := horno.get_texture().get_image()
	horno.queue_free()
	foto.generate_mipmaps()
	var hecha := ImageTexture.create_from_image(foto)
	var esperan: Array = _hechas[clave]
	_hechas[clave] = hecha
	for quien: Callable in esperan:
		if quien.is_valid():
			quien.call(hecha)
