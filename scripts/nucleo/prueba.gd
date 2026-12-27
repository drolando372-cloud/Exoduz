# Piloto automático para comprobar el juego sin manos: godot -- --prueba
extends Node

const Rutas := preload("res://scripts/operacion/rutas.gd")

class Ciego:
	extends Node
	func sin_muros(_p: Vector2) -> bool:
		return false

var principal: Node
var _camino: RefCounted
var _ciego := Ciego.new()
var _t := 0.0
var _foto := 0
var _proxima := 0.0
var _limite := 520.0
var _ancla := Vector2.ZERO
var _reloj := 0.0
var _rodeo := 0.0

func _ready() -> void:
	process_priority = -10
	DirAccess.make_dir_recursive_absolute("res://pruebas")
	_guion()

func _guion() -> void:
	await get_tree().create_timer(1.0).timeout
	await _capturar("menu")
	principal.actual._elegir()
	await get_tree().create_timer(0.5).timeout
	await _capturar("eleccion")
	for dato in OS.get_cmdline_user_args():
		if dato.begins_with("--calidad="):
			principal.datos.calidad = int(dato.trim_prefix("--calidad="))
	principal.datos.vehiculo = 1 if OS.get_cmdline_user_args().has("--m4") else 0
	principal.desplegar("peaje" if OS.get_cmdline_user_args().has("--zona") else "")
	Engine.max_fps = 0
	principal.actual.invulnerable = OS.get_cmdline_user_args().has("--recorrido")
	if OS.get_cmdline_user_args().has("--vistazo"):
		set_process(false)
		principal.actual.invulnerable = true
		if principal.zona != "":
			_vistazo_zona(principal.actual)
		else:
			_vistazo(principal.actual)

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
	_llevar(op, Vector2(3900, 1900), 0.0)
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
	_llevar(op, Vector2(3200, 1900), 0.0)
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

# Vistas de la zona del peaje.
func _vistazo_zona(op: Node) -> void:
	await _espera(1.5)
	var tomas := [["salida", Vector2(700, 1900), 0.0, Vector2(1, 0)], ["puente", Vector2(1330, 1850), 0.0, Vector2(1, 0.1)], ["peaje", Vector2(2200, 2010), 0.0, Vector2(1, 0)], ["bajo_techo", Vector2(2560, 2017), 0.0, Vector2(0.3, 0)],
		["cruce", Vector2(3150, 1600), -PI / 2.0, Vector2(0, -1)], ["patio", Vector2(3560, 560), 0.1, Vector2(1, 0.05)], ["servicio", Vector2(1250, 640), PI, Vector2(-1, 0)], ["campo", Vector2(950, 2950), 0.3, Vector2(1, 0.3)], ["subestacion", Vector2(2720, 2760), 0.0, Vector2(1, 0.1)]]
	for toma: Array in tomas:
		_llevar(op, toma[1], toma[2])
		op.mandos.mover = toma[3]
		await _espera(1.6)
		await _capturar(toma[0])
	await _probar_palanca(op)
	_llevar(op, Vector2(4650, 1900), 0.0)
	await _espera(1.4)
	await _capturar("puesto")
	_llevar(op, Vector2(4100, 1960), 0.0)
	op.colosos.nacer(Vector2(4560, 1860), 620.0)
	op.colosos.lista[0].t = 0.1
	await _espera(1.05)
	await _capturar("coloso_carga")
	await _espera(0.45)
	await _capturar("coloso_embiste")
	op.colosos.lista.clear()
	_llevar(op, Vector2(3500, 2330), 0.0)
	for o: Dictionary in op.especiales:
		if o.tipo == "estacion":
			print("NEON reserva ", o.reserva)
	await _espera(1.2)
	await _capturar("taller")
	var herida: Dictionary = op.grietas(1)[1]
	op.mandos.marcando = true
	op.mandos.marca = Vector2(520, -120)
	await _espera(0.4)
	await _capturar("mira_artilleria")
	op.mandos.marcando = false
	_llevar(op, herida.p + Vector2(-330, 60), 0.0)
	await _espera(0.45)
	await _capturar("grieta")
	op.romper(herida)
	await _espera(3.0)
	await _capturar("sellada")
	# La horda tiene que rodear el patio para llegar.
	_llevar(op, Vector2(3150, 1750), -PI / 2.0)
	op.mandos.mover = Vector2.ZERO
	_soltar_horda(op, Vector2(4000, 900), 600, 260.0)
	_soltar_horda(op, Vector2(2100, 2500), 300, 200.0)
	await _espera(4.5)
	await _capturar("horda_puerta")
	await _espera(2.5)
	await _capturar("horda_encima")
	# FUEGO sin apuntar con la horda pegada al casco.
	var tiros := 0
	var antes: float = op.tanque.recarga
	op.mandos.fuego = true
	for i in 300:
		await get_tree().process_frame
		if op.tanque.recarga > antes + 0.5:
			tiros += 1
		antes = op.tanque.recarga
	op.mandos.fuego = false
	print("QUEMARROPA ", tiros, " disparos en 10 s, recarga ", op.tanque.v.recarga)
	await _capturar("quemarropa")
	_tirar(op, Vector2(430, -160))
	op.mandos.fuego = false
	await _espera(2.2)
	await _capturar("mira")
	op._pausar()
	await _espera(0.2)
	await _capturar("pausa")
	principal.datos.calidad = 1
	Ajustes._pasar(principal, "calidad", 4, op._reajustar)
	principal.datos.luz = 0
	Ajustes._pasar(principal, "luz", 2, op._reajustar)
	await _espera(0.2)
	await _capturar("pausa_brillo")
	var clara: float = get_viewport().get_texture().get_image().get_region(Rect2i(1150, 250, 100, 100)).get_pixel(50, 50).v
	print("PAUSA pixel=", clara, " calidad=", Calidad.nivel, " luz=", principal.datos.luz, " detenido=", op.detenido())
	principal.datos.luz = 0
	op._cerrar_panel()
	await _espera(0.3)
	op.colosos.nacer(op.tanque.position + Vector2(420, -60), 620.0)
	_dedo(Vector2(110, 110))
	await _espera(0.3)
	await _capturar("mapa")
	print("RESULTADO zona ", op.resumen().replace("\n", " · "))
	get_tree().quit()

# Recorre escenas concretas para revisar luz, niebla y partículas.
func _vistazo(op: Node) -> void:
	op.abiertas = 2
	await _espera(2.0)
	op.mandos.mover = Vector2(1, 0.15)
	await _espera(2.5)
	await _capturar("inicio")
	_llevar(op, Vector2(4000, 3300), 0.9)
	op.mandos.mover = Vector2(0.7, 0.7)
	await _espera(2.2)
	await _capturar("patio_grieta")
	_llevar(op, Vector2(2300, 2900), 0.0)
	var quieta: int = op.marea.nueva_manada(op.marea.VAGA, Vector2(3150, 2950), 1.0)
	for i in 120:
		op.marea.nacer(Vector2(3150, 2950) + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * 170.0, 20.0, quieta)
	for i in 40:
		await _espera(0.1)
		if op.marea.modo[quieta] == op.marea.ATACA:
			print("DETECTA a los ", i / 10.0, " s")
			break
	await _espera(0.25)
	await _capturar("descubierto")
	await _espera(1.2)
	await _capturar("embiste")
	_llevar(op, Vector2(7900, 2900), PI)
	_soltar_horda(op, Vector2(7000, 2950), 700, 330.0)
	await _espera(1.6)
	_tirar(op, Vector2(-480, 20))
	await _espera(0.10)
	await _capturar("canon")
	await _espera(1.3)
	await _capturar("horda")
	op.explotar(Vector2(7450, 2820), 175.0, 260.0, true)
	await _espera(0.07)
	await _capturar("explosion")
	for o: Dictionary in op.mundo.objetos:
		if o.tipo == "cisterna" and o.vivo and o.p.x > 10000.0 and o.p.x < 16000.0:
			_llevar(op, o.p + Vector2(-430, 60), 0.0)
			await _espera(1.0)
			op.romper(o)
			await _espera(0.10)
			await _capturar("cisterna")
			await _espera(2.5)
			await _capturar("incendio")
			break
	_llevar(op, Vector2(12000, 1750), 0.0)
	op.mandos.mover = Vector2(1, 0)
	await _espera(2.0)
	await _capturar("contenedores")
	_llevar(op, Vector2(16800, 2900), 0.0)
	op.fase = op.Fase.ASEDIO
	op.cuenta = 60.0
	for lado in 3:
		_soltar_horda(op, Vector2(17000, 3000) + Vector2.from_angle(lado * 2.1) * 1100.0, 600, 300.0)
	await _espera(2.6)
	op._pedir_artilleria(Vector2(450, 150))
	_tirar(op, Vector2(420, 120))
	await _espera(2.2)
	await _capturar("asedio")
	_soltar(op)
	_dedo(Vector2(110, 110))
	await _espera(0.3)
	print("MAPA abierto=", op.mapa.abierto, " detenido=", op.detenido())
	await _capturar("mapa")
	_dedo(Vector2(800, 400))
	await _espera(0.3)
	print("MAPA abierto=", op.mapa.abierto)
	print("RESULTADO vistazo ", op.resumen().replace("\n", " · "), " medida=", principal.datos.medida)
	op.invulnerable = false
	op.tanque.integridad = 0.0
	await _espera(0.5)
	await _capturar("derrota")
	principal.desplegar()
	await _espera(1.5)
	print("REPETIR terminado=", principal.actual.terminado, " nodos=", get_tree().get_node_count())
	await _capturar("repetir")
	var nueva: Node = principal.actual
	var centro: Vector2 = nueva.mandos._centro_fuego()
	_toque(5, Vector2(1050, 330), true)
	_mover_dedo(5, Vector2(1050, 250))
	await _espera(1.5)
	print("MIRA apuntando=", nueva.mandos.apuntando, " distancia=", int(nueva.punteria.length()), " disparó=", nueva.tanque.recarga > 0.0)
	_toque(5, Vector2(1050, 250), false)
	await _espera(0.2)
	print("SUELTA disparó=", nueva.tanque.recarga > 0.0)
	_toque(6, centro, true)
	await _espera(0.15)
	print("FUEGO disparó=", nueva.tanque.recarga > 0.0)
	_toque(6, centro, false)
	await _espera(2.5)
	nueva.mandos.al_soltar = true
	_toque(5, Vector2(1050, 330), true)
	_mover_dedo(5, Vector2(1050, 260))
	await _espera(0.6)
	print("MODO2 antes=", nueva.tanque.recarga > 0.0)
	_toque(5, Vector2(1050, 260), false)
	await _espera(0.3)
	print("MODO2 al soltar=", nueva.tanque.recarga > 0.0)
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
	if op == null or not op.has_method("resumen") or op.tablero == null:
		return
	if op.terminado:
		set_process(false)
		print("RESULTADO ", op.fase, " x=", int(op.tanque.position.x), " ", op.resumen().replace("\n", " · "))
		await _capturar("final")
		get_tree().quit()
		return
	if op.panel.visible:
		await _capturar("puesto")
		if op.panel.visible and not op.terminado:
			op._cerrar_panel()
		return
	var t: Node2D = op.tanque
	var meta: Vector2 = op.meta() - t.position
	var mando := Vector2.ZERO
	var freno := 520.0 if op.fase == 0 else 200.0
	if meta.length() > freno:
		mando = meta.normalized()
		if _camino == null:
			_camino = Rutas.new()
			_camino.alcance = 400
			_camino.por_cuadro = 4000
			_camino.preparar(op.mundo)
		_camino.solido = op.mundo.rutas.solido
		_camino.avanzar(op.meta(), _ciego)
		if op.mundo.muestra:
			mando = _camino.rumbo(t.position, mando)
		# Zigzag suave para no quedarse trabado con los restos.
		_reloj += delta
		_rodeo -= delta
		if _reloj > 2.0:
			_reloj = 0.0
			if t.position.distance_to(_ancla) < 45.0:
				_rodeo = 1.6
			_ancla = t.position
		if _rodeo > 0.0:
			mando = mando.rotated(1.9 if int(_t / 6.0) % 2 == 0 else -1.9)
	else:
		mando = meta.orthogonal().normalized() * 0.8
	op.mandos.mover = mando
	var blanco: Vector2 = op.marea.cercana(t.position + t.mira() * 260.0, 420.0)
	if _rodeo > 0.0:
		# Trabado: abre paso a cañonazos hacia el objetivo.
		blanco = t.position + meta.normalized() * 260.0
	elif op.fase == 0 and meta.length() < 620.0 and (blanco == Vector2.INF or blanco.distance_to(t.position) > 210.0):
		blanco = op.meta()
	elif not op.colosos.lista.is_empty():
		blanco = op.colosos.lista[0].p
	if blanco != Vector2.INF:
		_tirar(op, blanco - t.position)
	else:
		_soltar(op)
	if op.artilleria >= 38.0 and op.marea.cantidad > 500 and blanco != Vector2.INF:
		op._pedir_artilleria((blanco - t.position).limit_length(700.0) + t.mira() * 200.0)
	if op.tiempo > _proxima:
		_proxima += 15.0
		print("t=%d fase=%d x=%d vida=%d dano=%d marea=%d bajas=%d ruido=%d colosos=%d ritmo=%d activas=%d" % [int(op.tiempo), op.fase, int(t.position.x), int(t.integridad), int(op.dano_total), op.marea.cantidad, op.bajas, int(op.ruido), op.colosos.lista.size(), op.manadas.ritmo, op.marea.activas()])
		_capturar("t%03d" % int(op.tiempo))
	if _t > _limite:
		print("LIMITE x=", int(t.position.x), " ", op.resumen())
		get_tree().quit()
