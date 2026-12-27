# Piloto automático para comprobar el juego sin manos: godot -- --prueba
extends Node

var principal: Node
var _t := 0.0
var _foto := 0
var _proxima := 0.0
var _limite := 560.0
var _ancla := Vector2.ZERO
var _reloj := 0.0
var _rodeo := 0.0
var _paso := ""
var _paneles := 0

func _hay(cual: String) -> bool:
	return OS.get_cmdline_user_args().has(cual)

func _ready() -> void:
	process_priority = -10
	DirAccess.make_dir_recursive_absolute("res://pruebas")
	_guion()

func _guion() -> void:
	set_process(false)
	await get_tree().create_timer(1.0).timeout
	for dato in OS.get_cmdline_user_args():
		if dato.begins_with("--calidad="):
			principal.datos.calidad = int(dato.trim_prefix("--calidad="))
	principal.datos.vehiculo = 1 if _hay("--m4") else 0
	Engine.max_fps = 0
	if _hay("--vistazo"):
		await _interfaz()
	var elite := 170 if _hay("--elite") else 0
	principal.datos.piezas_0 = elite
	principal.datos.piezas_1 = elite
	principal.desplegar(_hay("--cerco"))
	principal.actual.invulnerable = _hay("--recorrido") or _hay("--vistazo")
	if _hay("--vistazo"):
		_vistazo(principal.actual)
	else:
		set_process(true)

# Portada, elección, introducción y hangar.
func _interfaz() -> void:
	await _capturar("portada")
	principal.actual._elegir()
	await _espera(0.5)
	await _capturar("eleccion")
	principal.intro()
	for i in 7:
		await _espera(4.6)
		await _capturar("intro_%d" % (i + 1))
		if i < 6:
			principal.actual._pasar()
	principal.datos.empezada = 1
	principal.datos.chatarra = 1650
	principal.datos.aleacion = 40
	principal.datos.piezas_0 = 0
	principal.hangar()
	await _espera(0.6)
	await _capturar("hangar")
	principal.actual._comprar(0, 1)
	await _espera(0.3)
	principal.datos.piezas_0 = 170
	principal.datos.puesto = 1
	principal.actual._armar()
	await _espera(0.4)
	await _capturar("hangar_elite")
	principal.actual._cambiar()
	principal.datos.piezas_1 = 170
	await _espera(0.5)
	await _capturar("hangar_m4")
	principal.datos.vehiculo = 0
	principal.datos.puesto = 0
	principal.menu()
	await _espera(0.4)
	await _capturar("portada_2")

func _espera(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout

func _llevar(op: Node, donde: Vector2, mira: float) -> void:
	op.tanque.position = donde
	op.tanque.rumbo = mira
	op.tanque.torre = mira
	op.ojo = donde
	op.punteria = Vector2.from_angle(mira) * 420.0
	_soltar(op)
	op.mandos.mover = Vector2.ZERO

func _soltar(op: Node) -> void:
	op.mandos.apuntando = false
	op.mandos.fuego = false
	op.mandos.apuntar = Vector2.ZERO

# Apunta a un lugar relativo al tanque y dispara.
func _tirar(op: Node, hacia: Vector2) -> void:
	var maximo := float(op.tanque.v.alcance)
	op.mandos.apuntando = true
	op.mandos.fuego = true
	op.mandos.apuntar = hacia.normalized() * clampf((hacia.length() - op.MIRA_MINIMA) / (maximo - op.MIRA_MINIMA), 0.05, 1.0)

func _soltar_horda(op: Node, centro: Vector2, cuantas: int, ancho: float) -> void:
	var g: int = op.marea.nueva_manada(op.marea.ATACA, op.tanque.position, 1.0)
	for i in cuantas:
		op.marea.nacer(centro + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * ancho, 20.0, g)

# La palanca con toques reales: vuelta entera, avance largo con el dedo corrido y reversa.
func _probar_palanca(op: Node) -> void:
	_llevar(op, Vector2(13850, 1800), 0.0)
	op.marea.golpear(op.tanque.position, op.tanque.position, 3000.0, 9999.0, 9000)
	var c: Vector2 = op.mandos._centro_mover()
	var giro := 0.0
	var antes: float = op.tanque.rumbo
	_toque(1, c + Vector2(100, 0), true)
	var pasos := 0
	while absf(giro) < TAU * 0.97 and pasos < 400:
		pasos += 1
		_mover_dedo(1, c + Vector2.from_angle(minf(pasos * 0.09, TAU)) * 100.0)
		await get_tree().process_frame
		giro += angle_difference(antes, op.tanque.rumbo)
		antes = op.tanque.rumbo
		if op.tanque.reversa:
			print("VUELTA entró reversa en el paso ", pasos)
			break
	print("VUELTA %d grados en %.1f s" % [roundi(rad_to_deg(giro)), pasos / 30.0])
	await _capturar("palanca")
	_llevar(op, Vector2(13500, 1800), 0.0)
	op.mandos.mover = Vector2.ZERO
	_tirar(op, Vector2(440, -110))
	op.mandos.fuego = false
	await _espera(0.25)
	await _capturar("mira_girando")
	await _espera(1.6)
	await _capturar("mira_lista")
	_soltar(op)
	# El pulgar resbala hacia el centro y sube: no debe perder marcha.
	for i in 120:
		_mover_dedo(1, c + Vector2(lerpf(190.0, 84.0, i / 120.0), 0))
		await get_tree().process_frame
	print("AVANCE marcha=", int(op.tanque.marcha), " de ", op.tanque.v.velocidad)
	for i in 8:
		_mover_dedo(1, c + Vector2(lerpf(84.0, -84.0, i / 7.0), 0))
		await get_tree().process_frame
	for i in 110:
		await get_tree().process_frame
	print("REVERSA marcha=", int(op.tanque.marcha), " reversa=", op.tanque.reversa, " rumbo=", snappedf(op.tanque.rumbo, 0.01))
	await _capturar("reversa")
	_toque(1, c, false)
	await get_tree().process_frame

func _limpiar(op: Node) -> void:
	op.marea.golpear(op.tanque.position, op.tanque.position, 6000.0, 99999.0, 9000)
	op.colosos.lista.clear()

# Un recorrido por todos los sitios de la misión para revisar cómo se ven.
func _vistazo(op: Node) -> void:
	await _espera(0.8)
	await _capturar("leccion_mover")
	op.leccion.cerrar()
	op.mision.ensena = false
	await _espera(1.4)
	await _capturar("base")
	op.mision.set_process(false)
	var guardado: String = op.mision.paso
	op.mision.paso = "quieto"
	for toma: Array in [["nave", Vector2(560, 1300), -PI / 2.0], ["salida", Vector2(1500, 1800), 0.0], ["columna", Vector2(3050, 1840), 0.0], ["refugio", Vector2(3300, 2380), PI / 2.0], ["gasolinera", Vector2(4960, 1330), -PI / 2.0], ["bajo_techo", Vector2(4960, 860), 0.0],
		["bloqueo", Vector2(5820, 1850), 0.0], ["puente_caido", Vector2(7050, 1800), 0.0], ["deposito", Vector2(6820, 1200), -PI / 2.0], ["deposito_2", Vector2(7560, 860), 0.0], ["campamento", Vector2(9750, 2360), 0.7], ["puente", Vector2(10850, 1800), 0.0], ["recta", Vector2(12200, 1800), 0.0], ["taller", Vector2(14280, 1330), -PI / 2.0], ["puesto", Vector2(15760, 1800), 0.0], ["puesto_paso", Vector2(16140, 1965), 0.0], ["cerco", Vector2(16900, 1800), 0.0], ["bosque", Vector2(14900, 2900), 0.4]]:
		_llevar(op, toma[1], toma[2])
		op.punteria = Vector2.from_angle(toma[2]) * 300.0
		await _espera(1.7)
		await _capturar(toma[0])
	# Grieta de cerca y sellada.
	_limpiar(op)
	var herida: Dictionary = op.grietas(1)[0]
	_llevar(op, herida.p + Vector2(-560, -60), 0.0)
	await _espera(1.5)
	await _capturar("grieta")
	op.punteria = Vector2(700.0, 0.0)
	op.sin_apuntar = 0.0
	herida.erase("guardia")
	await _espera(0.9)
	await _capturar("grieta_nace")
	await _espera(0.9)
	await _capturar("grieta_sale")
	op.romper(herida)
	await _espera(3.0)
	await _capturar("sellada")
	# Horda de frente en la autopista.
	_llevar(op, Vector2(13850, 1800), 0.0)
	_soltar_horda(op, Vector2(14900, 1800), 700, 300.0)
	await _espera(2.0)
	await _capturar("horda_lejos")
	_tirar(op, Vector2(480, -20))
	await _espera(0.12)
	await _capturar("canon")
	await _espera(1.6)
	await _capturar("horda")
	op.explotar(op.tanque.position + Vector2(420, -80), 175.0, 260.0, true)
	await _espera(0.07)
	await _capturar("explosion")
	_soltar(op)
	op.colosos.nacer(op.tanque.position + Vector2(430, -60), 620.0)
	op.colosos.lista[0].t = 0.1
	await _espera(1.0)
	await _capturar("coloso")
	op.muertes.coloso = 3
	op.botin.chatarra = 480
	op.botin.aleacion = 26
	op.tanque.integridad = op.tanque.maxima * 0.22
	op.lados[0] = 0.9
	op.lados[1] = 0.4
	await _espera(1.6)
	await _capturar("malherido")
	op.tanque.integridad = op.tanque.maxima
	_limpiar(op)
	for dato: Array in [["apuntar", "ARRASTRA AQUÍ PARA APUNTAR\nLa ametralladora dispara sola"], ["fuego", "TOCA FUEGO\nEl proyectil cae donde está la mira"], ["artilleria", "MANTÉN Y ARRASTRA\nLa salva cae donde sueltas"]]:
		op.leccion.mostrar(dato[0], dato[1])
		await _espera(1.0)
		await _capturar("leccion_" + dato[0])
	op.leccion.cerrar()
	op.mision.paso = "puesto"
	_dedo(Vector2(110, 110))
	await _espera(0.4)
	print("MAPA abierto=", op.mapa.abierto, " detenido=", op.detenido())
	await _capturar("mapa")
	_dedo(Vector2(800, 400))
	await _espera(0.3)
	op._pausar()
	await _espera(0.3)
	await _capturar("pausa")
	op._cerrar_panel()
	op.asegurar()
	op.mision.paso = "asegurado"
	_llevar(op, Vector2(16080, 1965), 0.0)
	await _espera(2.0)
	await _capturar("puesto_luz")
	await _espera(1.2)
	await _capturar("puesto_panel")
	op._cerrar_panel()
	await _probar_palanca(op)
	op.mision.paso = guardado
	print("RESULTADO vistazo ", op.resumen().replace("\n", " · "))
	get_tree().quit()

func _toque(dedo: int, donde: Vector2, baja: bool) -> void:
	var toque := InputEventScreenTouch.new()
	toque.index = dedo
	toque.position = donde
	toque.pressed = baja
	Input.parse_input_event(toque)

func _mover_dedo(dedo: int, donde: Vector2) -> void:
	var arrastre := InputEventScreenDrag.new()
	arrastre.index = dedo
	arrastre.position = donde
	Input.parse_input_event(arrastre)

func _dedo(donde: Vector2) -> void:
	for baja: bool in [true, false]:
		var toque := InputEventScreenTouch.new()
		toque.index = 3
		toque.position = donde
		toque.pressed = baja
		Input.parse_input_event(toque)

func _capturar(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://pruebas/%02d_%s.jpg" % [_foto, nombre], 0.85)
	_foto += 1

func _process(delta: float) -> void:
	_t += delta
	var op: Node = principal.actual
	if op == null or not op.has_method("resumen") or op.mision == null:
		return
	if op.terminado:
		set_process(false)
		print("RESULTADO ", op.mision.paso, " x=", int(op.tanque.position.x), " ", op.resumen().replace("\n", " · "))
		await _capturar("final")
		get_tree().quit()
		return
	if op.panel.visible:
		set_process(false)
		_paneles += 1
		await _capturar("panel")
		op._seguir()
		set_process(true)
		return
	var t: Node2D = op.tanque
	if op.leccion.activa:
		match op.leccion._foco:
			"mover":
				op.mandos.mover = Vector2.RIGHT
			"apuntar":
				op.mandos.apuntando = true
			"fuego":
				op.mandos.tiro = 0.5
			"artilleria":
				op._pedir_artilleria(op.meta() - t.position)
		return
	if op.mision.paso != _paso:
		_paso = op.mision.paso
		print("PASO %s a los %d s" % [_paso, int(op.tiempo)])
		_capturar(_paso)
	var meta: Vector2 = op.meta() - t.position
	var mando := Vector2.ZERO
	var fijo := Vector2.INF
	var freno := 60.0
	match _paso:
		"gasolinera":
			fijo = op.marea.cercana(Vector2(4960, 830), 420.0)
			freno = 520.0
		"bloqueo":
			fijo = op.bloqueo.p
			freno = 380.0
		"campamento", "cerco":
			fijo = op.meta()
			freno = 520.0
		"recta":
			if op.mision._hecho.has("coloso"):
				freno = 99999.0
		"silencio":
			if op.mision._hecho.has("callar"):
				freno = 99999.0
	if meta.length() > freno:
		var guia: Array = op.guia.punto(170.0)
		mando = ((guia[0] as Vector2) - t.position).normalized() if not guia.is_empty() else meta.normalized()
		_reloj += delta
		_rodeo -= delta
		if _reloj > 2.0:
			_reloj = 0.0
			if t.position.distance_to(_ancla) < 40.0:
				_rodeo = 1.4
				print("TRABADO en ", t.position.round(), " paso ", _paso)
			_ancla = t.position
		if _rodeo > 0.0:
			mando = mando.rotated(1.9 if int(_t / 6.0) % 2 == 0 else -1.9)
	elif _paso == "cerco":
		mando = meta.orthogonal().normalized() * 0.8
	op.mandos.mover = mando
	var blanco: Vector2 = op.marea.cercana(t.position + t.mira() * 260.0, 420.0)
	if _rodeo > 0.0:
		blanco = t.position + meta.normalized() * 260.0
	elif fijo != Vector2.INF and fijo.distance_to(t.position) < 640.0 and (blanco == Vector2.INF or blanco.distance_to(t.position) > 190.0):
		blanco = fijo
	elif not op.colosos.lista.is_empty():
		blanco = op.colosos.lista[0].p
	if blanco != Vector2.INF and _paso != "silencio":
		_tirar(op, blanco - t.position)
	else:
		_soltar(op)
	if op.artilleria >= 38.0 and op.marea.activas() > 260 and blanco != Vector2.INF:
		op._pedir_artilleria((blanco - t.position).limit_length(700.0) + t.mira() * 200.0)
	if op.tiempo > _proxima:
		_proxima = op.tiempo + 15.0
		print("t=%d paso=%s x=%d vida=%d dano=%d marea=%d bajas=%d ruido=%d colosos=%d activas=%d roto=%d" % [int(op.tiempo), _paso, int(t.position.x), int(t.integridad), int(op.dano_total), op.marea.cantidad, op.muertes.rastrero, int(op.ruido), op.colosos.lista.size(), op.marea.activas(), int(op.mision.roto * 100.0)])
		_capturar("t%03d" % int(op.tiempo))
	if _t > _limite:
		print("LIMITE x=", int(t.position.x), " ", op.resumen())
		get_tree().quit()
