# Operación en la Autopista Norte: ritmo, combate y botín.
extends Node2D

const Mundo := preload("res://scripts/operacion/mundo.gd")
const Marea := preload("res://scripts/operacion/marea.gd")
const Tanque := preload("res://scripts/operacion/tanque.gd")
const Colosos := preload("res://scripts/operacion/colosos.gd")
const Efectos := preload("res://scripts/operacion/efectos.gd")
const Manadas := preload("res://scripts/operacion/manadas.gd")
const Mandos := preload("res://scripts/interfaz/mandos.gd")
const Tablero := preload("res://scripts/interfaz/tablero.gd")
const ZOOM := 0.8
const RECARGA_ARTILLERIA := 38.0
const FUEGO := Color(1.0, 0.6, 0.25, 0.9)
enum Fase { AVANCE, SELLADA, CARRETERA, CALMA, ASEDIO, ABIERTA, FIN }

var principal: Node
var mundo: Node2D
var marea: MultiMeshInstance2D
var tanque: Node2D
var colosos: Node2D
var manadas: Node
var humo: Node2D
var fuego: Node2D
var camara: Camera2D
var niebla: ShaderMaterial
var mandos: Control
var tablero: Control
var panel: PanelContainer
var herida: ColorRect
var avisos: Node2D

var fase := Fase.AVANCE
var abiertas := 0
var tiempo := 0.0
var ruido := 0.0
var bajas := 0
var grandes := 0
var botin := {"creditos": 0, "aleacion": 0}
var asegurado := {"creditos": 0, "aleacion": 0}
var multiplicador := 1.0
var proyectiles: Array[Dictionary] = []
var obuses: Array[Dictionary] = []
var destellos: Array[Vector4] = []
var ametralla := 0.0
var mordida := 0.0
var avisos_dados := {}
var ultima_huella := Vector2.ZERO
var cuenta := 0.0
var explosion := Vector3.ZERO
var artilleria := RECARGA_ARTILLERIA
var sacudida := 0.0
var golpe_camara := Vector2.ZERO
var chasquido := 3.0
var terminado := false
var pico_marea := 0
var cuadros := 0
var suma_delta := 0.0
var peor_delta := 0.0
var atajo := 0.0
var logica := 0.0
var dano_total := 0.0
var invulnerable := false

func _ready() -> void:
	mundo = Mundo.new()
	add_child(mundo)
	marea = Marea.new()
	add_child(marea)
	marea.add_sibling(marea.cuerpos)
	move_child(marea.cuerpos, marea.get_index())
	colosos = Colosos.new()
	colosos.op = self
	add_child(colosos)
	tanque = Tanque.new()
	tanque.preparar(Datos.vehiculos()[int(principal.datos.vehiculo)])
	tanque.position = Vector2(500, mundo.centro + 60.0)
	add_child(tanque)
	humo = Efectos.new()
	add_child(humo)
	fuego = Efectos.new()
	fuego.aditivo = true
	add_child(fuego)
	avisos = Node2D.new()
	avisos.draw.connect(_dibujar_avisos)
	add_child(avisos)
	camara = Camera2D.new()
	camara.zoom = Vector2.ONE * ZOOM
	camara.position = tanque.position
	add_child(camara)
	_capas()
	manadas = Manadas.new()
	manadas.op = self
	add_child(manadas)
	principal.sonido.elegir_motor(tanque.v.motor)
	tablero.radio("Control a %s: silencio radial en el Sector Norte. Avance por la autopista y busque la fuente de la niebla." % tanque.v.nombre)
	sonido("radio")

func _capas() -> void:
	var capa_niebla := CanvasLayer.new()
	capa_niebla.layer = 1
	add_child(capa_niebla)
	var velo := ColorRect.new()
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	niebla = ShaderMaterial.new()
	niebla.shader = load("res://scripts/operacion/niebla.gdshader")
	niebla.set_shader_parameter("ruido", Datos.arte("ruido"))
	niebla.set_shader_parameter("densidad", 0.74 if principal.datos.luz == 1 else 0.92)
	velo.material = niebla
	capa_niebla.add_child(velo)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var capa := CanvasLayer.new()
	capa.layer = 2
	add_child(capa)
	herida = ColorRect.new()
	herida.mouse_filter = Control.MOUSE_FILTER_IGNORE
	herida.color = Color(0.45, 0.02, 0.0, 0.0)
	capa.add_child(herida)
	herida.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tablero = Tablero.new()
	tablero.op = self
	capa.add_child(tablero)
	mandos = Mandos.new()
	capa.add_child(mandos)
	mandos.pausa.connect(_pausar)
	mandos.artilleria.connect(_pedir_artilleria)
	panel = PanelContainer.new()
	panel.visible = false
	panel.add_theme_stylebox_override("panel", Estilo.caja(Color(0.04, 0.05, 0.05, 0.94), Color(Estilo.GRIS, 0.5)))
	capa.add_child(panel)

func sonido(nombre: String, volumen: float = 0.0, tono: float = 1.0) -> void:
	principal.sonido.tocar(nombre, volumen, tono)

func en_pantalla(p: Vector2) -> Vector2:
	return (p - camara.position - camara.offset) * ZOOM + get_viewport_rect().size * 0.5

# --- Objetivos ---

func objetivo() -> String:
	match fase:
		Fase.AVANCE:
			return "Destruye las grietas que alimentan la marea · quedan %d" % grietas(1).size()
		Fase.SELLADA:
			return "Puerta abierta: llega al puesto de control"
		Fase.CARRETERA:
			return "Enciende el generador" + (" · opcional: sella la grieta del patio norte" if not grietas(2).is_empty() else "")
		Fase.CALMA:
			return "…"
		Fase.ASEDIO:
			return "RESISTE: la puerta abre en %d s" % ceili(cuenta)
		Fase.ABIERTA:
			return "Puerta abierta: alcanza el segundo puesto"
	return ""

func meta() -> Vector2:
	match fase:
		Fase.AVANCE:
			var mejor := tanque.position
			var minimo := INF
			for g in grietas(1):
				var d: float = tanque.position.distance_to(g.p)
				if d < minimo:
					minimo = d
					mejor = g.p
			return mejor
		Fase.SELLADA:
			return _punto("puesto_1") + Vector2(0, 420)
		Fase.CARRETERA, Fase.CALMA, Fase.ASEDIO:
			return _punto("generador")
	return _punto("puesto_2") + Vector2(0, 420)

func hitos() -> Array:
	var lista := []
	for o: Dictionary in mundo.objetos:
		if o.tipo == "grieta":
			lista.append([o.p.x / mundo.largo, Color("5fe0b0") if o.vivo else Estilo.GRIS])
	for o: Dictionary in mundo.objetos:
		if o.tipo == "estacion":
			lista.append([o.p.x / mundo.largo, Color("6fb4d8") if o.reserva > 0.0 else Estilo.GRIS])
	for clave: String in ["puesto_1", "generador", "puesto_2"]:
		var x := _punto(clave).x
		var color := Estilo.GRIS if x < tanque.position.x else (Color("d9d6c8") if clave.begins_with("puesto") else Estilo.ROJO)
		lista.append([x / mundo.largo, color])
	return lista

func _punto(clave: String) -> Vector2:
	return Vector2(mundo.datos[clave][0], mundo.datos[clave][1])

func grietas(grupo: int) -> Array[Dictionary]:
	var vivas: Array[Dictionary] = []
	for o: Dictionary in mundo.objetos:
		if o.tipo == "grieta" and o.vivo and (grupo == 0 or o.grupo == grupo):
			vivas.append(o)
	return vivas

func _avanzar_fase(delta: float) -> void:
	match fase:
		Fase.SELLADA:
			if tanque.position.distance_to(_punto("puesto_1")) < 640.0:
				_puesto(false)
		Fase.CARRETERA:
			if tanque.position.distance_to(_punto("generador")) < 260.0:
				fase = Fase.CALMA
				cuenta = 4.0
				principal.sonido.silencio(true)
				tablero.radio("Generador en marcha… ¿Oye eso? Ya no se oye nada.")
				sonido("radio")
		Fase.CALMA:
			cuenta -= delta
			if cuenta <= 0.0:
				fase = Fase.ASEDIO
				cuenta = float(mundo.datos.asedio_segundos) - atajo
				principal.sonido.silencio(false)
				sonido("sirena", 2.0)
				tablero.radio("¡La sirena los atrae a todos! ¡Aguante junto al generador hasta que abra la puerta!")
		Fase.ASEDIO:
			# La cuenta solo corre si defiendes la zona.
			if tanque.position.distance_to(_punto("generador")) < 1300.0:
				cuenta -= delta
			ruido = 100.0
			if cuenta <= 0.0:
				fase = Fase.ABIERTA
				abiertas = 2
				tablero.radio("Puerta abierta. ¡Salga de ahí!")
				sonido("radio")
		Fase.ABIERTA:
			if tanque.position.distance_to(_punto("puesto_2")) < 640.0:
				_puesto(true)

func _puesto(final: bool) -> void:
	for clave: String in botin:
		asegurado[clave] += int(botin[clave] * multiplicador)
		botin[clave] = 0
	sonido("radio")
	if final:
		_terminar("CORREDOR SUPERADO", "La niebla no era un fallo temporal. Es el primer latido de algo nuevo.", true)
		return
	fase = Fase.CARRETERA
	manadas.calmar()
	manadas.reloj = 9.0
	multiplicador = 1.25
	tanque.integridad = minf(tanque.maxima, tanque.integridad + tanque.maxima * 0.6)
	artilleria = RECARGA_ARTILLERIA
	_mostrar("PUESTO DE CONTROL", "Botín asegurado: %d créditos y %d de aleación.\nVehículo reparado y artillería lista.\n\nSi sigues, todo vale un 25 %% más, pero puedes perder la mitad." % [asegurado.creditos, asegurado.aleacion], [
		["SEGUIR AVANZANDO", _cerrar_panel, true],
		["Salir con lo asegurado", _terminar.bind("RETIRADA ORDENADA", "Volviste con vida. Otros no.", false), false]])

# --- Bucle ---

func _process(delta: float) -> void:
	if terminado or panel.visible:
		return
	cuadros += 1
	suma_delta += delta
	peor_delta = maxf(peor_delta, delta)
	delta = minf(delta, 0.05)
	tiempo += delta
	_mover_tanque(delta)
	manadas.avanzar(delta)
	_estaciones(delta)
	var vista := Rect2(camara.position - get_viewport_rect().size * 0.5 / ZOOM, get_viewport_rect().size / ZOOM)
	var antes := Time.get_ticks_usec()
	marea.avanzar(delta, tanque.position, 172.0, tanque.mira(), float(tanque.v.vision), vista)
	logica += (Time.get_ticks_usec() - antes) / 1000.0
	pico_marea = maxi(pico_marea, marea.cantidad)
	_contacto(delta)
	colosos.avanzar(delta)
	_armas(delta)
	_recoger_caidos()
	_avanzar_fase(delta)
	if terminado:
		return
	mundo.vista = vista
	mundo.dibujar(abiertas, tiempo)
	_ambientar(delta)
	avisos.queue_redraw()
	if tanque.integridad <= 0.0:
		explotar(tanque.position, 200.0, 0.0, false)
		for clave: String in botin:
			asegurado[clave] += int(botin[clave] * 0.5)
			botin[clave] = 0
		_terminar("VEHÍCULO DESTRUIDO", "Perdiste la mitad de lo que no habías asegurado.", false)

func _mover_tanque(delta: float) -> void:
	var antes: Vector2 = tanque.position
	var deseo: Vector2 = tanque.conducir(delta, mandos.mover, mandos.apuntar)
	var tope: float = tanque.radio
	for o: Dictionary in mundo.objetos:
		# Una ambulancia no detiene a un tanque: la aplasta.
		if o.vivo and o.tipo == "ambulancia" and absf(tanque.marcha) > 70.0 and mundo.toca(o, deseo, tope + 6.0):
			romper(o)
			tanque.marcha *= 0.6
	tanque.position = mundo.ajustar(antes, deseo, tope, abiertas)
	if tanque.position.distance_to(deseo) > 1.5:
		if absf(tanque.marcha) > 120.0:
			sacudida = maxf(sacudida, 7.0)
			sonido("golpe")
		tanque.marcha *= 0.8
	var esfuerzo: float = absf(tanque.marcha) / float(tanque.v.velocidad)
	principal.sonido.motor(clampf(esfuerzo, 0.0, 1.0))
	ruido = clampf(ruido + (esfuerzo * 3.0 - ruido * 0.12) * delta, 0.0, 100.0)
	if esfuerzo > 0.25 and randf() < delta * 14.0:
		var atras: Vector2 = tanque.position - tanque.frente() * 78.0
		humo.soltar(atras + Vector2(randf_range(-22, 22), randf_range(-22, 22)), -tanque.frente() * 30.0, 14.0, 34.0, 1.1, Color(0.16, 0.16, 0.16, 0.4))
	if tanque.position.distance_to(ultima_huella) > 27.0:
		ultima_huella = tanque.position
		mundo.pisar(tanque.position, tanque.rumbo)

func _avisar(clave: String, mensaje: String) -> void:
	if not avisos_dados.has(clave):
		avisos_dados[clave] = true
		tablero.radio(mensaje)
		sonido("radio")

# Estaciones de campaña: reparan hasta agotar su reserva, pero hacen ruido.
func _estaciones(delta: float) -> void:
	for o: Dictionary in mundo.objetos:
		if o.tipo == "muro_roto" and o.vivo and tanque.position.distance_to(o.p) < 520.0:
			_avisar("muros", "Ese muro está agrietado, Blindado Uno. Un disparo y tendrá paso.")
		if o.tipo != "estacion":
			continue
		var lejos: float = tanque.position.distance_to(o.p)
		if lejos < 700.0:
			_avisar("estacion", "Estación de campaña cerca. Repara el casco, pero su generador hace ruido.")
		if lejos < 230.0 and o.reserva > 0.0 and tanque.integridad < tanque.maxima:
			var parte := minf(o.reserva, delta * 0.09)
			o.reserva -= parte
			tanque.integridad = minf(tanque.maxima, tanque.integridad + tanque.maxima * parte)
			ruido = minf(100.0, ruido + 16.0 * delta)
			sonido("taller", -8.0)
			if randf() < delta * 16.0:
				fuego.soltar(tanque.position + Vector2(randf_range(-60, 60), randf_range(-35, 35)), Vector2(randf_range(-60, 60), -60), 7.0, 0.0, 0.25, Color(0.6, 0.85, 1.0))

# --- Marea ---

func _contacto(delta: float) -> void:
	var rapidez := absf(tanque.marcha)
	if rapidez > 60.0:
		var morro: Vector2 = tanque.position + tanque.frente() * signf(tanque.marcha) * 34.0
		var aplasta: Vector2i = marea.golpear(morro, morro, 54.0, float(tanque.v.embestida), 30)
		if aplasta.y > 0:
			# Atropellar frena: meterse de lleno en la marea sigue siendo peligroso.
			tanque.marcha *= pow(0.9945, aplasta.y)
			sacudida = maxf(sacudida, 2.5)
			sonido("golpe", -8.0)
	mordida -= delta
	if mordida <= 0.0:
		var encima: Vector2i = marea.golpear(tanque.position, tanque.position, 74.0, 0.0, 12)
		if encima.x > 0:
			mordida = 0.4
			herir(0.95 * encima.x)

func herir(dano: float) -> void:
	var real := dano * (1.0 - float(tanque.v.blindaje))
	dano_total += real
	if not invulnerable:
		tanque.integridad -= real
	herida.color.a = maxf(herida.color.a, 0.3 if dano > 20.0 else 0.07)
	if dano > 20.0:
		sacudida = maxf(sacudida, 14.0)
		sonido("golpe", 3.0, 0.7)
	else:
		sonido("golpe", -10.0, 1.4)

func empujar(fuerza: Vector2) -> void:
	tanque.position = mundo.ajustar(tanque.position, tanque.position + fuerza, tanque.radio, abiertas)

func _recoger_caidos() -> void:
	var sangre := 0
	for c in marea.caidos:
		bajas += 1
		if bajas % 10 == 0:
			botin.creditos += 2
		var p := Vector2(c.x, c.y)
		var lejos: Vector2 = p - tanque.position
		var empuje := lejos.normalized() * randf_range(4.0, 22.0)
		if explosion.z > 0.0 and p.distance_to(Vector2(explosion.x, explosion.y)) < explosion.z:
			# La onda los lanza por los aires.
			empuje = (p - Vector2(explosion.x, explosion.y)).normalized() * randf_range(55.0, 120.0)
		marea.dejar_cuerpo(c, empuje)
		if sangre < 10:
			sangre += 1
			humo.soltar(p, lejos.normalized() * 90.0, 8.0, 40.0, 0.4, Color(0.25, 0.05, 0.06, 0.6))
	if sangre > 0:
		sonido("muerte", -9.0)
	marea.caidos.clear()
	explosion = Vector3.ZERO

func cayo_coloso(donde: Vector2, manada: int) -> void:
	manadas.descabezar(manada)
	grandes += 1
	botin.creditos += 40
	botin.aleacion += 3
	sonido("rugido", 0.0, 0.7)
	sacudida = maxf(sacudida, 10.0)
	mundo.marcar("crater", donde, 170.0)
	for i in 10:
		humo.soltar(donde, Vector2.from_angle(randf() * TAU) * 180.0, 24.0, 60.0, 0.9, Color(0.2, 0.05, 0.06, 0.7))

# --- Armas ---

func _armas(delta: float) -> void:
	var v: Dictionary = tanque.v
	if mandos.apuntar.length() > 0.5 and tanque.recarga <= 0.0 and tanque.alineada(mandos.apuntar):
		_canon()
	_ametrallar(delta)
	for i in range(proyectiles.size() - 1, -1, -1):
		var p := proyectiles[i]
		var antes: Vector2 = p.p
		p.p += p.d * 2100.0 * delta
		p.r -= 2100.0 * delta
		var fin: bool = p.r <= 0.0 or not mundo.dentro(p.p)
		marea.golpear(antes, p.p, 22.0, float(v.dano), 60)
		for c: Dictionary in colosos.lista:
			if Geometry2D.get_closest_point_to_segment(c.p, antes, p.p).distance_to(c.p) < 78.0:
				fin = true
		for o: Dictionary in mundo.objetos:
			if o.vivo and o.tipo != "puesto_control" and o.tipo != "generador" and o.tipo != "estacion" and absf(o.p.x - p.p.x) < 400.0:
				var alcance := 150.0 if o.tipo == "grieta" else 8.0
				var punto := Geometry2D.get_closest_point_to_segment(o.p, antes, p.p)
				if (o.tipo == "grieta" and punto.distance_to(o.p) < alcance) or (o.tipo != "grieta" and mundo.toca(o, punto, alcance)):
					fin = true
					p.p = punto
		humo.soltar(p.p, Vector2.ZERO, 7.0, 16.0, 0.35, Color(0.6, 0.6, 0.58, 0.3))
		if fin:
			explotar(p.p, float(v.radio), float(v.dano), true)
			proyectiles.remove_at(i)
	artilleria = minf(RECARGA_ARTILLERIA, artilleria + delta)
	mandos.carga = artilleria / RECARGA_ARTILLERIA
	for i in range(obuses.size() - 1, -1, -1):
		obuses[i].t -= delta
		if obuses[i].t <= 0.0:
			explotar(obuses[i].p, 175.0, 260.0, true)
			obuses.remove_at(i)

# Va unida al cañón: dispara sola a lo que tenga delante la torreta.
func _ametrallar(delta: float) -> void:
	var v: Dictionary = tanque.v
	if tanque.recarga_mg > 0.0:
		tanque.recarga_mg -= delta
		if tanque.recarga_mg <= 0.0:
			tanque.cinta = int(v.mg_cinta)
		return
	ametralla -= delta
	if ametralla > 0.0:
		return
	ametralla = 1.0 / float(v.mg_cadencia)
	var d: Vector2 = tanque.mira()
	var desde: Vector2 = tanque.anillo() + d * 44.0 + d.orthogonal() * 7.0
	var alcance := float(v.mg_alcance)
	var blanco: Vector2 = marea.cercana(desde + d * alcance * 0.35, alcance * 0.35)
	if blanco == Vector2.INF or absf(d.angle_to(blanco - desde)) > 0.42:
		blanco = Vector2.INF
		for c: Dictionary in colosos.lista:
			if desde.distance_to(c.p) < alcance and absf(d.angle_to(c.p - desde)) < 0.35:
				blanco = c.p
	if blanco == Vector2.INF:
		return
	var tiro := (blanco - desde).normalized().rotated(randf_range(-0.03, 0.03))
	var hasta := desde + tiro * minf(alcance, desde.distance_to(blanco) + 130.0)
	marea.golpear(desde, hasta, 13.0, float(v.mg_dano), 3)
	colosos.golpear(desde, hasta, 4.0, float(v.mg_dano), 1)
	fuego.trazo(desde.lerp(hasta, 0.2), hasta, 2.5, 0.06, Color(1.0, 0.8, 0.45, 0.9))
	fuego.soltar(desde, Vector2.ZERO, 14.0, 0.0, 0.05, FUEGO)
	sonido("ametralladora", -9.0)
	ruido = minf(100.0, ruido + 0.12)
	tanque.cinta -= 1
	if tanque.cinta <= 0:
		tanque.recarga_mg = float(v.mg_recarga)
		sonido("cinta", -3.0)

func _canon() -> void:
	var v: Dictionary = tanque.v
	var d: Vector2 = tanque.mira()
	var boca: Vector2 = tanque.boca()
	proyectiles.append({"p": boca, "d": d, "r": float(v.alcance)})
	tanque.disparado()
	var fuerza := float(v.retroceso)
	sacudida = maxf(sacudida, fuerza * 0.7)
	golpe_camara = -d * fuerza * 2.4
	ruido = minf(100.0, ruido + 5.0)
	sonido(v.sonido, 3.0)
	destellos.append(Vector4(boca.x, boca.y, 620.0, 0.16))
	for i in 7:
		fuego.soltar(boca + d * i * 9.0, d * 120.0, 34.0 - i * 3.0, 60.0, 0.12, FUEGO)
		humo.soltar(boca + d * i * 8.0, d * randf_range(60.0, 260.0) + d.orthogonal() * randf_range(-50.0, 50.0), 16.0, 70.0, 0.9, Color(0.55, 0.54, 0.5, 0.35))
	Input.vibrate_handheld(35)

func explotar(donde: Vector2, radio: float, dano: float, propia: bool) -> void:
	explosion = Vector3(donde.x, donde.y, radio + 10.0)
	marea.golpear(donde, donde, radio, dano, 4000)
	if dano > 0.0:
		colosos.golpear(donde, donde, radio * 0.55, dano, int(tanque.v.penetracion))
	mundo.marcar("crater", donde, radio * 0.95)
	destellos.append(Vector4(donde.x, donde.y, radio * 4.2, 0.35))
	var cerca := clampf(1.0 - donde.distance_to(tanque.position) / 1400.0, 0.1, 1.0)
	sacudida = maxf(sacudida, radio * 0.09 * cerca)
	sonido("explosion", lerpf(-14.0, 0.0, cerca), 150.0 / maxf(radio, 60.0) * 0.5 + 0.5)
	for i in 9:
		var a := Vector2.from_angle(randf() * TAU)
		fuego.soltar(donde + a * radio * 0.25, a * radio * 2.2, radio * 0.42, radio * 0.9, randf_range(0.18, 0.38), FUEGO)
		humo.soltar(donde + a * radio * 0.35, a * radio * 1.1, radio * 0.35, radio * 0.45, randf_range(0.9, 1.9), Color(0.13, 0.12, 0.11, 0.6))
	for o: Dictionary in mundo.objetos:
		if o.vivo and dano > 0.0 and absf(o.p.x - donde.x) < radio + 300.0 and mundo.toca(o, donde, radio * 0.6 if o.tipo != "grieta" else 60.0):
			o.vida -= dano
			if o.vida <= 0.0:
				# Se encadena un instante después, no todo a la vez.
				get_tree().create_timer(randf_range(0.05, 0.22)).timeout.connect(romper.bind(o))
	if not propia and donde.distance_to(tanque.position) < radio + 30.0 and dano > 0.0:
		herir(48.0)

func romper(o: Dictionary) -> void:
	if not o.vivo or terminado:
		return
	o.vivo = false
	match o.tipo:
		"cisterna":
			explotar(o.p, 340.0, 320.0, false)
			ruido = 100.0
			o.solido = false
		"ambulancia":
			botin.creditos += 15
			tanque.integridad = minf(tanque.maxima, tanque.integridad + 60.0)
			sonido("golpe", 2.0, 0.8)
			sacudida = maxf(sacudida, 8.0)
		"contenedor":
			botin.creditos += 35
			botin.aleacion += 6
			sonido("golpe", 2.0, 0.6)
		"grieta":
			explotar(o.p, 460.0, 400.0, true)
			botin.creditos += 150
			botin.aleacion += 10
			if o.grupo == 2:
				atajo = 25.0
				botin.aleacion += 20
				tablero.radio("Grieta del patio sellada. El próximo asedio durará menos.")
			elif grietas(1).is_empty():
				fase = Fase.SELLADA
				manadas.calmar()
				abiertas = 1
				tablero.radio("Última grieta del tramo sellada. Puerta abierta, continúe.")
			else:
				tablero.radio("Una menos. Hay otra lectura cerca, siga la señal.")
			sonido("radio")

func _pedir_artilleria(desvio: Vector2) -> void:
	if artilleria < RECARGA_ARTILLERIA or panel.visible or terminado:
		return
	artilleria = 0.0
	var centro: Vector2 = tanque.position + desvio
	for i in 9:
		var donde := centro + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * 270.0
		obuses.append({"p": donde, "t": 1.4 + i * 0.24})
	tablero.radio("Recibido. Salva en camino, agache la cabeza.")
	sonido("radio")

# --- Ambiente ---

func _ambientar(delta: float) -> void:
	sacudida = maxf(0.0, sacudida - 42.0 * delta)
	golpe_camara = golpe_camara.lerp(Vector2.ZERO, minf(1.0, 11.0 * delta))
	var delante: Vector2 = tanque.mira() * 150.0
	camara.position = camara.position.lerp(tanque.position + delante, minf(1.0, 4.0 * delta))
	camara.offset = golpe_camara + Vector2(randf_range(-sacudida, sacudida), randf_range(-sacudida, sacudida))
	var baja: float = 0.10 * (0.6 + 0.4 * sin(tiempo * 5.0)) if tanque.integridad < tanque.maxima * 0.3 else 0.0
	herida.color.a = maxf(baja, herida.color.a - delta * 0.8)
	chasquido -= delta
	if chasquido <= 0.0:
		chasquido = randf_range(2.5, 6.0)
		if marea.activas() > 30 and fase != Fase.CALMA:
			sonido("chasquidos", randf_range(-20.0, -9.0), randf_range(0.7, 1.2))
	var luces: Array[Vector4] = []
	for i in range(destellos.size() - 1, -1, -1):
		var d := destellos[i]
		d.w -= delta
		destellos[i] = d
		if d.w <= 0.0:
			destellos.remove_at(i)
		elif luces.size() < 7:
			luces.append(Vector4(d.x, d.y, d.z, minf(1.0, d.w * 6.0)))
	for grieta in grietas(0):
		luces.append(Vector4(grieta.p.x, grieta.p.y, 520.0, 0.75))
	for o: Dictionary in mundo.objetos:
		if o.tipo == "estacion" and tanque.position.distance_to(o.p) < 2000.0:
			luces.append(Vector4(o.p.x, o.p.y, 430.0, 0.8 if o.reserva > 0.0 else 0.3))
	for clave: String in ["puesto_1", "puesto_2"]:
		var p := _punto(clave)
		luces.append(Vector4(p.x, p.y, 760.0, 0.85))
	if fase == Fase.ASEDIO or fase == Fase.CALMA or fase == Fase.ABIERTA:
		var g := _punto("generador")
		luces.append(Vector4(g.x, g.y, 900.0, 0.62 + 0.05 * sin(tiempo * 21.0)))
	var total := luces.size()
	while luces.size() < 12:
		luces.append(Vector4.ZERO)
	niebla.set_shader_parameter("luces", luces)
	niebla.set_shader_parameter("total", total)
	niebla.set_shader_parameter("pantalla", get_viewport_rect().size)
	niebla.set_shader_parameter("camara", camara.position + camara.offset)
	niebla.set_shader_parameter("zoom", ZOOM)
	niebla.set_shader_parameter("tanque", tanque.position)
	niebla.set_shader_parameter("rumbo", tanque.mira())
	niebla.set_shader_parameter("alcance", float(tanque.v.vision))
	niebla.set_shader_parameter("tiempo", tiempo)

func _dibujar_avisos() -> void:
	for o in obuses:
		avisos.draw_arc(o.p, 60.0, 0.0, TAU, 28, Color(Estilo.SODIO, 0.35), 3.0)
	for p in proyectiles:
		avisos.draw_line(p.p - p.d * 46.0, p.p, Color(1.0, 0.75, 0.4, 0.8), 5.0)
	if mandos.marcando:
		var donde: Vector2 = tanque.position + mandos.marca
		avisos.draw_circle(donde, 300.0, Color(Estilo.SODIO, 0.12))
		avisos.draw_arc(donde, 300.0, 0.0, TAU, 56, Estilo.SODIO, 4.0)
		avisos.draw_line(tanque.position, donde, Color(Estilo.SODIO, 0.4), 3.0)

# --- Paneles ---

func _pausar() -> void:
	if terminado or panel.visible:
		return
	principal.sonido.motor(-1.0)
	_mostrar("PAUSA", "Salir ahora cuenta como perder el vehículo.", [["CONTINUAR", _cerrar_panel, true], ["Abandonar", _abandonar, false]])

func _abandonar() -> void:
	tanque.integridad = 0.0
	_cerrar_panel()

func _cerrar_panel() -> void:
	panel.visible = false
	mandos.soltar()

func _mostrar(titulo: String, texto: String, opciones: Array) -> void:
	mandos.soltar()
	for hijo in panel.get_children():
		panel.remove_child(hijo)
		hijo.queue_free()
	var columna := VBoxContainer.new()
	columna.custom_minimum_size.x = 660
	columna.add_theme_constant_override("separation", 14)
	panel.add_child(columna)
	columna.add_child(Estilo.texto(titulo, 40, Estilo.SODIO))
	var cuerpo := Estilo.texto(texto, 23)
	cuerpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cuerpo.custom_minimum_size.x = 660
	columna.add_child(cuerpo)
	for opcion: Array in opciones:
		columna.add_child(Estilo.boton(opcion[0], opcion[1], opcion[2]))
	panel.visible = true
	panel.reset_size()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH

func resumen() -> String:
	return "Tiempo %d:%02d · Abatidos %d · Colosos %d\nMarea máxima %d · FPS medio %d · peor cuadro %d ms · lógica %.1f ms" % [int(tiempo) / 60, int(tiempo) % 60, bajas, grandes, pico_marea, roundi(cuadros / maxf(suma_delta, 0.01)), roundi(peor_delta * 1000.0), logica / maxi(cuadros, 1)]

func _terminar(titulo: String, texto: String, victoria: bool) -> void:
	terminado = true
	principal.sonido.motor(-1.0)
	var xp := int(bajas / 4.0) + grandes * 20 + (300 if victoria else 0)
	var d: Dictionary = principal.datos
	d.creditos += asegurado.creditos
	d.aleacion += asegurado.aleacion
	d.xp += xp
	d.bajas += bajas
	d.operaciones += 1
	if victoria:
		d.completadas += 1
	Guardado.guardar(d)
	_mostrar(titulo, "%s\n\n%s\n\nObtienes %d créditos, %d de aleación y %d XP." % [texto, resumen(), asegurado.creditos, asegurado.aleacion, xp],
		[["REPETIR", principal.desplegar, true], ["Volver a la base", principal.menu, false]])
