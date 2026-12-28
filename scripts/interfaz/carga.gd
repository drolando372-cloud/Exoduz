# Entre el taller y la misión: trae el arte y prepara los efectos, para que el teléfono
# no se detenga a cargarlos en plena partida.
extends CanvasLayer

signal lista
const Mundo := preload("res://scripts/operacion/mundo.gd")
const COMUNES := ["arcen", "asfalto", "tierra", "patio", "baranda_rota", "barrera_rota", "bloque_roto", "coloso_hoja", "coloso_luz", "rastrero_hoja", "copa_0", "copa_1", "copa_2", "copa_3", "crater", "derrumbe", "disco", "grieta", "grieta_brillo", "grieta_sellada", "grieta_chica", "isla", "isla_rota", "lluvia", "luz", "muro_recto", "panel_senal", "particulas", "pilar_redondo", "rodada", "ruido", "t_mando", "tocon", "zarpazo", "zanja", "escombro", "estallidos", "impactos", "heridas", "charco_fuego", "b_placa_fuego", "b_placa_salva", "b_placa_motor", "b_placa_orden", "b_fuego", "b_salva", "b_motor", "b_encender", "mapa_papel",
	"raiz_0", "raiz_1", "raiz_2", "raiz_3", "raiz_4", "raiz_5", "maleza_0", "maleza_1", "maleza_2", "maleza_3", "maleza_4", "maleza_5", "maleza_7", "contenedor_0", "contenedor_1", "contenedor_2", "contenedor_3",
	"i_rastrero", "i_coloso", "i_chatarra", "i_aleacion", "retrato_kern", "retrato_control", "retrato_vega", "retrato_nora", "retrato_wilk", "retrato_acosta", "retrato_mori", "clavo", "estacion", "t34_casco", "t34_torreta", "m4_casco", "m4_torreta"]
const EFECTOS := ["criatura", "ascua", "savia", "particula", "lamina", "oculto", "mapa", "herida", "faros", "mirada", "atmosfera", "suelo", "sombra"]
# Mientras alguien los guarde, no se vuelven a preparar.
static var _efectos := {}
var principal: Node
var _faltan: Array[String] = []
var _total := 1
var _barra: ColorRect
var _fin := false

func _ready() -> void:
	var fondo := ColorRect.new()
	fondo.color = Color(0.025, 0.032, 0.035)
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var medida := fondo.get_viewport_rect().size
	var ficha := Misiones.ficha(principal.mision)
	var titulo := Estilo.texto("%s · %s" % [ficha.rotulo, ficha.nombre], 34)
	titulo.position = Vector2(medida.x * 0.5 - 320.0, medida.y * 0.42)
	titulo.size.x = 640.0
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(titulo)
	var carril := ColorRect.new()
	carril.color = Color(Estilo.GRIS, 0.25)
	carril.position = Vector2(medida.x * 0.5 - 180.0, medida.y * 0.42 + 72.0)
	carril.size = Vector2(360.0, 4.0)
	add_child(carril)
	_barra = ColorRect.new()
	_barra.color = Estilo.SODIO
	_barra.position = carril.position
	_barra.size = Vector2(0.0, 4.0)
	add_child(_barra)
	var mapa := Datos.leer("res://data/%s.json" % Misiones.mapa(principal.mision))
	var nombres := {}
	for nombre: String in COMUNES:
		nombres[nombre] = true
	for clave: String in ["objetos", "adornos"]:
		for dato: Array in mapa.get(clave, []):
			nombres[str(dato[0])] = true
	if mapa.has("personas"):
		for i in 8:
			nombres["persona_%d_%d" % [i / 2, i % 2]] = true
	if mapa.has("arboledas"):
		var monte: Array = mapa.get("monte", ["n1_bosque", "copa"])
		nombres[str(monte[0])] = true
		for i in 4:
			nombres["%s_%d" % [monte[1], i]] = true
	nombres[str(mapa.get("campo", "tierra"))] = true
	for dato: Array in mapa.get("riscos", []):
		nombres[str(dato[0])] = true
	if nombres.has("fi_tanque"):
		nombres["fi_tanque_casco"] = true
		nombres["fi_tanque_torreta"] = true
	for tipo: String in nombres.keys():
		if Mundo.CLASES.has(tipo) and Mundo.CLASES[tipo].has("resto"):
			nombres[Mundo.CLASES[tipo].resto] = true
	for dato: Array in mapa.get("caminos", []):
		nombres[str(dato[0])] = true
	for dato: Array in mapa.get("techos", []):
		nombres[str(dato[0])] = true
		nombres[str(dato[1])] = true
	var salen := Misiones.escuadra(principal.datos, principal.mision)
	var suma: String = Misiones.ficha(principal.mision).get("suma", "")
	for id in salen + ([suma] as Array[String] if suma != "" else [] as Array[String]):
		var elegido := Datos.vehiculo(id)
		for clave: String in ["casco", "torreta", "plano", "oruga"]:
			nombres[str(elegido.get(clave, ""))] = true
	for nombre: String in nombres:
		if nombre != "" and ResourceLoader.exists("res://arte/%s.png" % nombre):
			_faltan.append(nombre)
	_total = _faltan.size() + EFECTOS.size()
	_calentar()

# Dibuja cada efecto una vez, casi invisible, para que quede compilado.
func _calentar() -> void:
	var forma := QuadMesh.new()
	forma.size = Vector2(2.0, 2.0)
	for i in EFECTOS.size():
		var nombre: String = EFECTOS[i]
		if not _efectos.has(nombre):
			_efectos[nombre] = load("res://scripts/operacion/%s.gdshader" % nombre)
		var pintura := ShaderMaterial.new()
		pintura.shader = _efectos[nombre]
		var punto := ColorRect.new()
		punto.material = pintura
		punto.size = Vector2(2.0, 2.0)
		punto.position = Vector2(4.0 + i * 3.0, 4.0)
		add_child(punto)
		var malla := MultiMesh.new()
		malla.transform_format = MultiMesh.TRANSFORM_2D
		malla.use_colors = true
		malla.use_custom_data = true
		malla.mesh = forma
		malla.instance_count = 1
		malla.set_instance_transform_2d(0, Transform2D(0.0, Vector2(4.0 + i * 3.0, 9.0)))
		var varios := MultiMeshInstance2D.new()
		varios.multimesh = malla
		varios.material = pintura
		add_child(varios)
	var tapa := ColorRect.new()
	tapa.color = Color(0.025, 0.032, 0.035)
	tapa.size = Vector2(60.0, 20.0)
	add_child(tapa)

func _process(_delta: float) -> void:
	if _fin:
		return
	var antes := Time.get_ticks_msec()
	while not _faltan.is_empty() and Time.get_ticks_msec() - antes < 40:
		Datos.arte(_faltan.pop_back())
	_barra.size.x = 360.0 * (1.0 - float(_faltan.size()) / float(_total))
	if _faltan.is_empty():
		_fin = true
		lista.emit.call_deferred()
