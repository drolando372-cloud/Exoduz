# UGV de escolta (Killstreaks v2.5, 3.2): plataforma sobre orugas con torreta automática de 12.7 mm.
# Ronda a 12–20 m del vehículo del jugador y prefiere a los STALKER-6 y a los drones bajos.
extends "res://scripts/operacion/unidad.gd"

const M := 25.6
const ETA := 3.8
const DURA := 45.0
const DANO := 28.0
const CADENCIA := 6.0
const ALCANCE := 75.0 * M
const SOBRECARGA := 0.6
const SOBRECARGA_DANO := 260.0
const SOBRECARGA_RADIO := 8.0 * M
const PARACAIDAS := preload("res://arte/apoyos/paracaidas.png")
const FICHA := {"nombre": "UGV ESCOLTA", "arte": "apoyos/ugv_chasis", "largo": 78.0, "torreta": "apoyos/ugv_torreta", "largo_torreta": 41.0, "pivote": Vector2(0.245, 0.48), "aro": -1.0, "vida": 380.0, "vel": 10.0 * M, "radio": 34.0, "clase": "ligero", "luz": 0.0}

var _baja := 0.0
var _dura := DURA
var _ang := 0.0
var _gira_ronda := 1.0
var _decide := 0.0
var _pita := -1.0
var _tiro := 0.0
var _serie := 0
var _ruta := PackedVector2Array()
var _rodado := 0.0
var _apaga := -1.0
var _viento := randf() * TAU

func preparar_ugv(donde: Vector2, giro: float) -> void:
	tipo = "ugv"
	bando = "aliado"
	ficha = FICHA.duplicate()
	nombre = str(ficha.nombre)
	position = donde
	puesto = donde
	rumbo = giro
	torre = giro
	radio = float(ficha.radio)
	vida = float(ficha.vida)
	maxima = vida
	blindaje = 0.10
	rama_ia = "ligero"
	v = {"nombre": nombre, "vision": 900.0, "clase": rama_ia}
	libre.resize(180)
	libre.fill(600.0)
	oculta = true
	z_index = 62
	_ang = (donde - op.tanque.position).angle()

func en_tierra() -> bool:
	return _baja >= 1.0

func herida(dano: float) -> void:
	if caido or _pita >= 0.0 or not en_tierra() or _apaga >= 0.0:
		return
	vida = maxf(0.0, vida - dano)
	if vida <= 0.0:
		_sobrecargar()

# La sobrecarga sustituye a la agonía: 0.6 s de pitido y detonación controlada.
func _sobrecargar() -> void:
	_pita = SOBRECARGA
	marcha = 0.0
	op.principal.sonido.sonar_apoyo_pos("ugv_sobrecarga", position, op.tanque.position, 3.0)

func avanzar(delta: float) -> void:
	if caido:
		return
	visible = op.vista.grow(500.0).has_point(position)
	if visible:
		queue_redraw()
	if not en_tierra():
		_baja += delta / ETA
		if en_tierra():
			_baja = 1.0
			oculta = false
			z_index = 0
			op.principal.sonido.sonar_apoyo_pos("valla_aplasta", position, op.tanque.position, -2.0, 1.15)
			op.impactos.desplomar(position, 60.0)
		return
	if _pita >= 0.0:
		_pita -= delta
		if _pita < 0.0:
			_detonar()
		return
	if _apaga >= 0.0:
		_apaga += delta
		if _apaga > 1.6:
			caido = true
			op.unidades.quitar(self)
		return
	_dura -= delta
	if _dura <= 0.0:
		# Batería agotada: se apaga y se retira sin estallar.
		_apaga = 0.0
		oculta = true
		return
	_busca -= delta
	if _busca <= 0.0:
		_busca = randf_range(0.20, 0.32)
		_objetivo = _elegir()
		if vida < maxima * 0.2 and _pegados() >= 3:
			_sobrecargar()
			return
	if _objetivo != null and (not is_instance_valid(_objetivo) or _objetivo.caido or _objetivo.agoniza >= 0.0):
		_objetivo = null
	_rondar(delta)
	_tirar(delta)
	op.zumba_ugv = maxf(op.zumba_ugv, 1.0 - position.distance_to(op.tanque.position) / 1500.0)

func _pegados() -> int:
	var n := 0
	for u: Node2D in op.unidades.lista:
		if u.bando == "enemigo" and not u.caido and u.agoniza < 0.0 and str(u.tipo) == "stalker" and u.position.distance_to(position) < SOBRECARGA_RADIO:
			n += 1
	return n

func _elegir() -> Node2D:
	var mejor: Node2D = null
	var nota := INF
	for u: Node2D in op.unidades.lista:
		if u.bando != "enemigo" or u.caido or u.agoniza >= 0.0 or u.oculta:
			continue
		var d := position.distance_to(u.position)
		if d > ALCANCE or op.unidades.en_humo(u.position):
			continue
		if not (str(u.tipo) == "stalker" or u.ficha.has("vuela")):
			d += ALCANCE * 2.0
		if d >= nota or (not u.ficha.has("vuela") and not op.mundo.choque(position, u.position, 6.0).is_empty()):
			continue
		nota = d
		mejor = u
	return mejor

# Da vueltas al jugador entre 12 y 20 m; con un STALKER cerca se planta en medio.
func _rondar(delta: float) -> void:
	var t: Node2D = op.tanque
	_decide -= delta
	var d := position.distance_to(t.position)
	if _decide <= 0.0:
		_decide = randf_range(0.7, 1.1)
		var aparta := 16.0 * M
		if _objetivo != null:
			_ang = lerp_angle(_ang, t.position.angle_to_point(_objetivo.position), 0.7)
			aparta = 14.0 * M
		else:
			_ang += _gira_ronda * 0.55
		var meta := Vector2.INF
		for i in 6:
			var a := _ang + _gira_ronda * 0.5 * i
			var q: Vector2 = t.position + t.impulso * 0.8 + Vector2.from_angle(a) * aparta
			if op.guia.libre(q):
				meta = q
				break
		if meta == Vector2.INF:
			meta = t.position
		if position.distance_to(meta) < 50.0:
			_ruta = PackedVector2Array()
		elif op.guia.despejado(position, meta):
			_ruta = PackedVector2Array([meta])
		else:
			var larga: PackedVector2Array = op.navega.camino(position, meta)
			_ruta = larga if not larga.is_empty() else PackedVector2Array([meta])
		if randf() < 0.06:
			_gira_ronda = -_gira_ronda
	while _ruta.size() > 1 and position.distance_to(_ruta[0]) < 60.0:
		_ruta.remove_at(0)
	var deseo := Vector2.ZERO
	if not _ruta.is_empty() and position.distance_to(_ruta[0]) > 22.0:
		deseo = position.direction_to(_ruta[0])
	# Cede el paso: nunca se queda debajo de un blindado propio.
	for o: Node2D in op.en_pie:
		var lejos := position.distance_to(o.position)
		var hueco: float = o.radio + radio + 26.0
		if lejos < hueco * 1.5:
			deseo += o.position.direction_to(position) * (hueco * 1.5 - lejos) / (hueco * 0.5)
	var tope: float = float(ficha.vel) * (1.35 if d > 26.0 * M else 1.0)
	if deseo.length() > 0.05:
		var falta := angle_difference(rumbo, deseo.angle())
		rumbo = wrapf(rumbo + clampf(falta, -2.6 * delta, 2.6 * delta), -PI, PI)
		marcha = move_toward(marcha, maxf(0.0, cos(falta)) * tope, 520.0 * delta)
	else:
		marcha = move_toward(marcha, 0.0, 620.0 * delta)
	if op.mundo.en_ruina(position):
		marcha = minf(marcha, tope * 0.6)
	impulso = frente() * marcha
	var antes := position
	position = op.mundo.ajustar(position + impulso * delta, radio * 0.8)
	for o: Node2D in op.en_pie:
		var hueco: float = o.radio * 0.62 + radio * 0.8
		var lejos := position.distance_to(o.position)
		if lejos < hueco and lejos > 0.1:
			position = op.mundo.ajustar(o.position + o.position.direction_to(position) * hueco, radio * 0.8)
	_rodado = fposmod(_rodado + position.distance_to(antes), 7.0)
	if marcha > 60.0 and randf() < delta * 5.0 and visible:
		op.humo.soltar(position - frente() * 34.0, -frente() * 14.0, 7.0, 20.0, 0.7, Color(op.impactos.POLVOS[op.impactos.suelo(position)], 0.24))

func _tirar(delta: float) -> void:
	var hacia: float = position.angle_to_point(_objetivo.position) if _objetivo != null else rumbo
	torre = rotate_toward(torre, hacia, PI * delta)
	_tiro -= delta
	recarga = maxf(0.0, recarga - delta)
	if _objetivo == null or _tiro > 0.0 or absf(angle_difference(torre, hacia)) > 0.07:
		return
	_tiro = 1.0 / CADENCIA
	recarga = 0.07
	var boca := position + mira() * 31.0
	var fin: Vector2 = _objetivo.position + Vector2(randf_range(-16, 16), randf_range(-16, 16))
	_objetivo.herida(DANO)
	op.impactos.chispa(fin, 11.0)
	if visible or op.vista.has_point(fin):
		op.fuego.trazo(boca.lerp(fin, 0.06), fin, 6.5, 0.06, Color(1.0, 0.84, 0.52, 0.92))
		op.fuego.soltar(boca, mira() * 30.0, 13.0, 0.0, 0.05, Color(1.0, 0.78, 0.44, 0.9))
	if _serie % 3 == 0:
		op.principal.sonido.sonar_apoyo_pos("ugv_rafaga", position, op.tanque.position, -3.0, randf_range(0.97, 1.04))
	_serie += 1

func _detonar() -> void:
	caido = true
	var p := position
	op.unidades.quitar(self)
	op.unidades.danar_plano(p, SOBRECARGA_RADIO, SOBRECARGA_DANO)
	op.solo_entorno = true
	op.explotar(p, SOBRECARGA_RADIO * 0.8, SOBRECARGA_DANO, true, {}, Vector2.INF, 2, false, SOBRECARGA_RADIO)
	op.solo_entorno = false
	op.parte_apoyo()

func _draw() -> void:
	if caido:
		return
	var medio := Vector2(0.5, 0.5)
	if not en_tierra():
		var alto := 1.0 - _baja
		var k := 1.0 + 0.6 * alto
		_poner(ficha.arte, Vector2(150, 210) * 2.0 * alto + Vector2(4, 6), rumbo, ficha.largo, medio, Color(0, 0, 0, lerpf(0.5, 0.25, alto)))
		_poner(ficha.arte, Vector2.ZERO, rumbo, float(ficha.largo) * k, medio, Color.WHITE)
		_poner(ficha.torreta, Vector2.ZERO, rumbo, float(ficha.largo_torreta) * k, ficha.pivote, Color.WHITE)
		var mece := Vector2(sin(op.tiempo * 2.4 + _viento), cos(op.tiempo * 1.9)) * 9.0
		var lado := 88.0 * k * smoothstep(0.0, 0.15, _baja)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for i in 8:
			var d := Vector2.from_angle(i * TAU / 8.0 + _viento)
			draw_line(d * 16.0, mece + d * lado * 0.9, Color(0.12, 0.12, 0.10, 0.5), 1.3)
		draw_set_transform(mece, _viento, Vector2.ONE)
		draw_texture_rect(PARACAIDAS, Rect2(-Vector2.ONE * lado, Vector2.ONE * lado * 2.0), false, Color(1, 1, 1, 0.94))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var tinte := Color(1, 1, 1, 1.0 if _apaga < 0.0 else clampf(1.6 - _apaga, 0.0, 1.0))
	if _pita >= 0.0 and fposmod(_pita, 0.15) > 0.075:
		tinte = Color(1.5, 1.15, 0.85)
	_poner(ficha.arte, Vector2(4, 6), rumbo, ficha.largo, medio, Color(0, 0, 0, 0.5 * tinte.a))
	# Las orugas corren con lo que de verdad avanza.
	var banda := Datos.arte("apoyos/ugv_oruga")
	draw_set_transform(Vector2.ZERO, rumbo, Vector2.ONE)
	for s: float in [-1.0, 1.0]:
		var ancho := float(banda.get_width())
		draw_texture_rect_region(banda, Rect2(-34.0, s * 18.5 - 5.0, 66.0, 10.0), Rect2(ancho * 0.1 - _rodado / 7.0 * ancho * 0.031, 0, ancho * 0.86, banda.get_height()), tinte)
	_poner(ficha.arte, Vector2.ZERO, rumbo, ficha.largo, medio, tinte)
	var atras := mira() * -2.5 * clampf(recarga / 0.07, 0.0, 1.0)
	_poner(ficha.torreta, atras + Vector2(2.5, 3.5), torre, ficha.largo_torreta, ficha.pivote, Color(0, 0, 0, 0.45 * tinte.a))
	_poner(ficha.torreta, atras, torre, ficha.largo_torreta, ficha.pivote, tinte)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _pita >= 0.0:
		Trazo.arco(self, Vector2.ZERO, SOBRECARGA_RADIO, 0.0, TAU, Color(0.85, 0.60, 0.22, 0.5), 2.0)
	elif vida < maxima and _apaga < 0.0:
		draw_rect(Rect2(-24, -radio - 16.0, 48, 5), Color(0.06, 0.07, 0.08, 0.76))
		draw_rect(Rect2(-23, -radio - 15.0, 46.0 * clampf(vida / maxima, 0.0, 1.0), 3), Color(0.85, 0.60, 0.22, 0.92))
