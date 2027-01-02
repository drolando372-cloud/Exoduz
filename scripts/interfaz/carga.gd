# Entre el taller y la misión: trae el arte y prepara los efectos, para que el teléfono
# no se detenga a cargarlos en plena partida.
extends CanvasLayer

signal lista
const Mundo := preload("res://scripts/operacion/mundo.gd")
const COMUNES := ["arcen", "asfalto", "tierra", "patio", "baranda_rota", "barrera_rota", "bloque_roto", "coloso_hoja", "coloso_luz", "rastrero_hoja", "copa_0", "copa_1", "copa_2", "copa_3", "crater", "derrumbe", "disco", "grieta", "grieta_sellada", "grieta_chica", "isla", "isla_rota", "lluvia", "luz", "muro_recto", "panel_senal", "particulas", "pilar_redondo", "rodada", "ruido", "t_mando", "tocon", "zanja", "estallidos", "impactos", "heridas", "charco_fuego", "mapa_papel",
	"maleza_0", "maleza_1", "maleza_2", "maleza_3", "maleza_4", "maleza_5", "maleza_7", "contenedor_0", "contenedor_1", "contenedor_2", "contenedor_3",
	"i_rastrero", "i_coloso", "i_chatarra", "i_aleacion", "retrato_kern", "retrato_control", "retrato_vega", "retrato_nora", "retrato_wilk", "retrato_acosta", "retrato_mori", "clavo", "estacion", "fx_real", "fuego_real", "sedan_aplastado", "sedan_quemado", "quemado_suelo", "josue_tocon", "josue_ramas", "impactos_suelo", "fi_helicoptero_solo", "rotor", "t34_casco", "t34_torreta", "m4_casco", "m4_torreta"]
# Gente, soldados y unidades de Fort Irwin: no están en el mapa, los trae el guion.
const REPARTO := ["gente_piezas", "alto_farola", "alto_red", "alto_porton", "alto_copa_josue", "alto_copa_seca", "alto_copa_mezquite", "coloso_monta", "int_taller",
	"fi_tanque_casco", "fi_tanque_torreta", "fi_tanque", "fi_oruga_infanteria", "fi_camion_lona", "fi_helicoptero", "autobus",
	"retrato_wilk_despues", "retrato_acosta_despues", "retrato_mori_despues", "retrato_tina", "retrato_tina_puerta", "retrato_andres", "retrato_marisol", "retrato_ruiz", "retrato_ibarra", "retrato_pena", "retrato_conductor", "retrato_piloto"]
# Lo que se ve mientras carga cada misión.
const PORTADAS := {"mision_1": "cine_amanece"}
const EFECTOS := ["criatura", "ascua", "savia", "particula", "lamina", "oculto", "mapa", "herida", "faros", "mirada", "atmosfera", "suelo", "sombra", "terreno", "cielo", "llama", "columna", "lamina_real"]
const Particulas := preload("res://scripts/operacion/particulas.gd")
const Maquina := preload("res://scripts/operacion/horda/maquina.gd")
const SONIDOS: Array[String] = ["res://audio/apoyos", "res://audio/horda", "res://audio/impactos", "res://audio/vehiculos", "res://audio/anti", "res://sonido/apoyos", "res://sonido/enemigos"]
# Los sonidos se quedan en memoria: el primero de cada clase ya no se lee del disco en pleno combate.
static var _sonidos := {}
# Mientras alguien los guarde, no se vuelven a preparar.
static var _efectos := {}
var principal: Node
var _faltan: Array[String] = []
var _mudos: Array[String] = []
var _total := 1
var _barra: ColorRect
var _fin := false

func _ready() -> void:
	var fondo := ColorRect.new()
	fondo.color = Color(0.025, 0.032, 0.035)
	fondo.z_index = -3
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var medida := fondo.get_viewport_rect().size
	var portada: String = PORTADAS.get(principal.mision, "")
	if portada != "":
		var foto := TextureRect.new()
		foto.texture = load("res://arte/%s.jpg" % portada)
		foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		add_child(foto)
		foto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var velo := ColorRect.new()
		velo.color = Color(0.02, 0.018, 0.015, 0.62)
		velo.position = Vector2(0.0, medida.y * 0.76)
		velo.size = Vector2(medida.x, medida.y * 0.24)
		add_child(velo)
	var alto := medida.y * (0.80 if portada != "" else 0.42)
	var ficha := Misiones.ficha(principal.mision)
	var titulo := Estilo.texto("%s · %s" % [ficha.rotulo, ficha.nombre], 34)
	titulo.position = Vector2(medida.x * 0.5 - 320.0, alto)
	titulo.size.x = 640.0
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(titulo)
	var carril := ColorRect.new()
	carril.color = Color(Estilo.GRIS, 0.25)
	carril.position = Vector2(medida.x * 0.5 - 180.0, alto + 72.0)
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
	if Misiones.mapa(principal.mision) == "irwin":
		for nombre: String in REPARTO:
			nombres[nombre] = true
	for clave: String in ["objetos", "adornos"]:
		for dato: Array in mapa.get(clave, []):
			nombres[str(dato[0])] = true
	if mapa.has("escena"):
		for nombre: String in preload("res://scripts/operacion/piezas_campo.gd").dibujos():
			nombres[nombre] = true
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
	if Misiones.ficha(principal.mision).has("prueba"):
		for nombre in _tropas():
			if ResourceLoader.exists("res://arte/%s.png" % nombre) and not nombre in _faltan:
				_faltan.append(nombre)
	for carpeta in SONIDOS + (["res://audio/Audio_Horda"] if DirAccess.dir_exists_absolute("res://audio/Audio_Horda") else []):
		for archivo: String in ResourceLoader.list_directory(carpeta):
			if archivo.get_extension() in ["wav", "ogg"] and not _sonidos.has(carpeta + "/" + archivo):
				_mudos.append(carpeta + "/" + archivo)
	_total = _faltan.size() + _mudos.size() + EFECTOS.size()
	_calentar()

# Todo lo que puede salir en el Campo de Maniobras: La Horda por piezas, las flotas de los dos bandos
# y las armas fijas.
func _tropas() -> Array[String]:
	var r: Array[String] = ["fijos/foso_sacos", "fijos/obus_155", "fijos/torreta_atgm", "fijos/cable_remolque", "fijos/equipo_servicio", "quemado_suelo", "charco_fuego", "alto_avion", "crateres_asfalto", "crateres_tierra", "apoyos/caza_j10c", "apoyos/ugv_chasis", "apoyos/ugv_torreta", "apoyos/ugv_oruga",
		"horda/arca_casco", "horda/arca_casco_sombra", "horda/arca_puerta_0", "horda/arca_puerta_1", "horda/arca_puerta_2", "horda/arca_puerta_3", "horda/leviathan", "horda/leviathan_sombra", "horda/wraith_sombra", "horda/obelisk_aleta_i", "horda/obelisk_aleta_d"]
	for cual: String in Maquina.TIPOS:
		for clave: String in ["arte", "torreta"]:
			if (Maquina.TIPOS[cual] as Dictionary).has(clave):
				r.append(str(Maquina.TIPOS[cual][clave]))
	if int(Misiones.ajuste("convoy")) == 1:
		for cual: String in ["bus_refugiados", "camion_municion", "camion_logistica"]:
			for estado: String in ["sano", "danado", "ruina"]:
				r.append("convoy/%s_%s" % [cual, estado])
	for q: Array in Maquina.PATAS_STALKER:
		r.append("horda/stalker_pata_" + str(q[0]))
	for q: Array in Maquina.PATAS_TITAN:
		r.append("horda/titan_pata_" + str(q[0]))
	var ids: Array = Datos.de_nacion(Datos.NACIONES[clampi(int(Misiones.ajuste("nacion")), 0, Datos.NACIONES.size() - 1)])
	if int(Misiones.ajuste("fuerza")) != 0:
		for clave: String in ["enem_tanques", "enem_ifv", "enem_caza", "enem_apoyo"]:
			ids = ids + Misiones.modelos_enemigos(clave)
	for id: Variant in ids:
		var v := Datos.vehiculo(str(id))
		r.append(str(v.get("casco", "")))
		r.append(str(v.get("torreta", "")))
	return r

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
		punto.z_index = -2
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
		varios.z_index = -2
		add_child(varios)
	# Las capas que suman luz, los dibujos aditivos y el humo por GPU también se compilan aquí.
	for cual: String in ["particula", "lamina", "lamina_real"]:
		var suma := ShaderMaterial.new()
		suma.shader = Particulas.sumado(cual)
		var malla := MultiMesh.new()
		malla.transform_format = MultiMesh.TRANSFORM_2D
		malla.use_colors = true
		malla.use_custom_data = true
		malla.mesh = forma
		malla.instance_count = 1
		malla.set_instance_transform_2d(0, Transform2D(0.0, Vector2(6.0, 14.0)))
		var varios := MultiMeshInstance2D.new()
		varios.multimesh = malla
		varios.material = suma
		varios.z_index = -2
		add_child(varios)
	var luz := CanvasItemMaterial.new()
	luz.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var brillo := TextureRect.new()
	brillo.texture = Datos.arte("luz")
	brillo.material = luz
	brillo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	brillo.size = Vector2(3.0, 3.0)
	brillo.position = Vector2(12.0, 14.0)
	brillo.z_index = -2
	add_child(brillo)
	var aire := Node2D.new()
	aire.z_index = -2
	aire.scale = Vector2(0.02, 0.02)
	aire.position = Vector2(20.0, 14.0)
	add_child(aire)
	VfxHibrido.emisor_humo_continuo(aire, Vector2.ZERO, Color(0.3, 0.3, 0.3, 0.4), 0.0)
	var cola := VfxHibrido.estela(aire, Color(1, 1, 1, 0.3), 9.0, 2.0)
	cola.alargar(Vector2.ZERO)
	cola.alargar(Vector2(60, 20))
	var tapa := ColorRect.new()
	tapa.color = Color(0.025, 0.032, 0.035)
	tapa.size = Vector2(80.0, 20.0)
	tapa.z_index = -1
	add_child(tapa)

func _process(_delta: float) -> void:
	if _fin:
		return
	var antes := Time.get_ticks_msec()
	while not _faltan.is_empty() and Time.get_ticks_msec() - antes < 40:
		Datos.arte(_faltan.pop_back())
	while _faltan.is_empty() and not _mudos.is_empty() and Time.get_ticks_msec() - antes < 40:
		var ruta: String = _mudos.pop_back()
		_sonidos[ruta] = load(ruta)
	_barra.size.x = 360.0 * (1.0 - float(_faltan.size() + _mudos.size()) / float(_total))
	if _faltan.is_empty() and _mudos.is_empty():
		_fin = true
		lista.emit.call_deferred()
