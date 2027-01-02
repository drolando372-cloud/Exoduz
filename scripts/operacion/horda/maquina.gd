# Máquinas de La Horda (Ficha Técnica y Animación v2.3): GOLIATH, STALKER-6, OBELISK, TITAN y WRAITH.
# Cada pieza se anima aparte; las medidas salen de los dibujos modulares, en px de mundo (25.6 = 1 m).
extends "res://scripts/operacion/unidad.gd"

const Defensa := preload("res://scripts/operacion/defensa.gd")
const M := 25.6
# Vida y recarga: balance del Sprint 4D corregido en el 4E-1 (STALKER-6, GOLIATH y WRAITH). Entre disparo y disparo pasa `tiro[2]`, carga incluida.
# vida, vel (px/s), giro (rad/s), radio y blindaje lateral/trasero vienen de la ficha. Daño y alcance del
# cañón no están en ella: son valores de equilibrio elegidos aquí.
const TIPOS := {
	"goliath": {"nombre": "GOLIATH", "arte": "horda/goliath_casco", "largo": 278.2, "torreta": "horda/goliath_torreta", "largo_torreta": 243.4, "pivote": Vector2(0.305, 0.5), "aro": -10.75, "aro_r": 25.0, "tapon": 12.6, "vida": 1365.0, "vel": 10.5 * M, "radio": 92.0, "clase": "pesado", "tiro": [420.0, 60.0, 3.61, 1750.0], "luz": 0.0, "acel": 190.0, "gira": 0.75, "giro_acel": 1.1, "torre_v": 0.6632, "carga": 0.45, "flota": true, "plasma": 1.0, "blind": 0.52, "lat": 0.60, "tra": 0.35, "metros": 950.0},
	"stalker": {"nombre": "STALKER-6", "arte": "horda/stalker_torax", "largo": 131.6, "vida": 360.0, "vel": 18.0 * M, "radio": 52.0, "clase": "ligero", "luz": 0.0, "acel": 1050.0, "gira": 2.9, "giro_acel": 9.0, "plasma": 0.0, "blind": 0.12, "lat": 0.60, "tra": 0.35, "metros": 0.0},
	"obelisk": {"nombre": "OBELISK", "arte": "horda/obelisk_casco", "largo": 272.0, "torreta": "horda/obelisk_torreta", "largo_torreta": 172.7, "pivote": Vector2(0.295, 0.5), "aro": -54.6, "vida": 1680.0, "vel": 11.0 * M, "radio": 84.0, "clase": "artilleria", "tiro": [420.0, 22.0 * M, 3.32, 6400.0], "luz": 0.0, "acel": 130.0, "gira": 0.5, "giro_acel": 0.7, "torre_v": 0.55, "carga": 0.5, "flota": true, "plasma": 1.4, "blind": 0.22, "lat": 0.60, "tra": 0.35, "metros": 3000.0},
	"titan": {"nombre": "TITAN", "arte": "horda/titan_casco", "largo": 299.0, "torreta": "horda/titan_torreta", "largo_torreta": 191.1, "pivote": Vector2(0.179, 0.5), "aro": -3.9, "vida": 8190.0, "vel": 8.5 * M, "radio": 112.0, "clase": "pesado", "tiro": [760.0, 150.0, 6.17, 2100.0], "luz": 0.0, "acel": 110.0, "gira": 0.42, "giro_acel": 0.55, "torre_v": 0.55, "carga": 0.76, "aro_r": 29.0, "plasma": 1.6, "blind": 0.66, "lat": 0.65, "tra": 0.35, "metros": 1100.0},
	"wraith": {"nombre": "WRAITH", "arte": "horda/wraith", "largo": 217.7, "vida": 315.0, "vel": 28.5 * M, "radio": 74.0, "clase": "ligero", "luz": 0.0, "acel": 700.0, "gira": 1.5, "giro_acel": 3.2, "vuela": true, "plasma": 1.0, "blind": 0.05, "lat": 0.9, "tra": 0.9, "metros": 0.0}}
# Dónde se articula cada pata y su pivote, desde el centro del dibujo.
const PATAS_STALKER := [
	["i1", Vector2(20.6, -26.2), Vector2(55.5, 51.0), Vector2(-20.9, 18.6), 0], ["d1", Vector2(20.6, 26.2), Vector2(55.5, 51.0), Vector2(-20.9, -18.9), 1],
	["i2", Vector2(-4.8, -29.7), Vector2(26.9, 56.0), Vector2(-6.8, 21.2), 1], ["d2", Vector2(-4.8, 29.9), Vector2(26.9, 56.0), Vector2(-6.8, -21.5), 0],
	["i3", Vector2(-29.6, -25.8), Vector2(51.4, 50.6), Vector2(19.5, 18.5), 0], ["d3", Vector2(-29.6, 25.8), Vector2(51.4, 50.6), Vector2(19.5, -18.6), 1]]
# BUG-28: medidas sobre el dibujo, del disco de la articulación en el casco al eje de la pata.
const PATAS_TITAN := [
	["di", Vector2(65.5, -77.0), Vector2(101.9, 97.5), Vector2(-34.0, 31.2), 0], ["dd", Vector2(65.5, 76.5), Vector2(101.9, 96.8), Vector2(-35.0, -29.0), 1],
	["ti", Vector2(-84.5, -77.0), Vector2(131.3, 94.6), Vector2(50.7, 31.7), 1], ["td", Vector2(-84.5, 76.5), Vector2(131.3, 93.7), Vector2(50.2, -28.7), 0]]
const AMBAR := Color(1.0, 0.78, 0.46)
# STALKER-6: preparar, tajo y recuperar, en segundos. El daño por tajo no viene en la ficha.
const TAJO := [0.12, 0.08, 0.18]
const TAJO_DANO := 95.0
# El ciclo entero, con el tajo, dura 1.33 s.
const TAJO_PAUSA := 0.95
# WRAITH: ráfaga corta de plasma y pausa, en vez del chorro continuo de una ametralladora.
const DARDOS := 4
const DARDO_CADA := 0.075
const DARDO_PAUSA := 0.34
const DARDO_DANO := 90.0

var modelo := ""
# El GOLIATH que manda la célula y el sitio de cada STALKER en el abanico.
var guia_celula: Node2D
var puesto_celula := 0
# Hasta dónde ve; las emboscadas esperan con la vista corta y se despiertan si les pegan.
var vista_max := 2300.0
# Patrulla: ida y vuelta entre estos puntos mientras no haya blanco.
var ronda := PackedVector2Array()
var _va_ronda := 0
var _vel := Vector2.ZERO
var _reloj := randf() * 10.0
var _paso := randf()
var _carga := -1.0
var _brillo := 0.0
var _culata := 0.0
var _ruta := PackedVector2Array()
var _rehace := randf()
var _fase_tajo := -1
var _t_tajo := 0.0
var _enfria := 0.0
var _aletas := 0.0
var _quieto := false
var _sale := Vector2.INF
var _estelas: Array = []
var _rafagas := 0.0
var _dardos := 0
# Velocidad angular del casco: nada gira de golpe (BUG-29).
var _omega := 0.0
# Segundos que le quedan de sensores quemados por un pulso electromagnético.
var ciega := 0.0

func preparar_horda(cual: String, donde: Vector2, giro: float) -> void:
	modelo = cual
	tipo = cual
	bando = "enemigo"
	ficha = TIPOS[cual].duplicate()
	nombre = str(ficha.nombre)
	position = donde
	puesto = donde
	rumbo = giro
	torre = giro
	radio = float(ficha.radio)
	vida = float(ficha.vida)
	maxima = vida
	blindaje = float(ficha.blind)
	rama_ia = str(ficha.clase)
	recarga = randf_range(1.0, 3.0)
	if cual == "obelisk":
		vista_max = 6400.0
	v = {"nombre": nombre, "vision": 1200.0, "clase": rama_ia}
	libre.resize(180)
	libre.fill(600.0)
	if cual == "wraith":
		z_index = 60

func avanzar(delta: float) -> void:
	if caido:
		return
	_reloj += delta
	_enfria = maxf(0.0, _enfria - delta)
	recarga = maxf(0.0, recarga - delta)
	_culata = lerpf(_culata, 0.0, 1.0 - exp(-7.0 * delta))
	_brillo = move_toward(_brillo, 0.0, delta / 0.6)
	if agoniza >= 0.0:
		_morir(delta)
		return
	if ciega > 0.0:
		_apagada(delta)
		return
	_busca -= delta
	if _busca <= 0.0:
		_busca = randf_range(0.35, 0.6)
		_objetivo = _elegir()
	if _objetivo != null and (not is_instance_valid(_objetivo) or _objetivo.caido):
		_objetivo = null
	_blanco = _objetivo.position if _objetivo != null else Vector2.INF
	if _objetivo != null and vista_max < 2300.0:
		vista_max = 2300.0
	if _objetivo == null and not ronda.is_empty():
		vigila = ronda[_va_ronda]
		if position.distance_to(vigila) < 330.0:
			_va_ronda = (_va_ronda + 1) % ronda.size()
	match modelo:
		"stalker": _cazar(delta)
		"wraith": _volar(delta)
		"obelisk": _batir(delta)
		_: _combatir(delta)
	visible = op.vista.grow(520.0).has_point(position)
	if visible:
		queue_redraw()

# Sin sensores ni riel: pierde el blanco, la carga y la tracción hasta que el núcleo arranca otra vez.
func _apagada(delta: float) -> void:
	ciega = maxf(0.0, ciega - delta)
	_objetivo = null
	_blanco = Vector2.INF
	_carga = -1.0
	_fase_tajo = -1
	_busca = 0.0
	_brillo = 0.0
	if modelo == "wraith":
		# Sigue de largo por inercia.
		position += _vel * delta
		_sale = position + frente() * 900.0
	else:
		_vel = _vel.move_toward(Vector2.ZERO, float(ficha.acel) * 0.8 * delta)
		position = op.mundo.ajustar(position + _vel * delta, radio * 0.78)
		marcha = _vel.length()
		impulso = _vel
		_omega = move_toward(_omega, 0.0, 2.0 * delta)
	visible = op.vista.grow(520.0).has_point(position)
	if not visible:
		return
	if randf() < delta * 12.0:
		var a := Vector2.from_angle(randf() * TAU) * radio * randf_range(0.2, 0.8)
		op.fuego.trazo(position + a, position + a.rotated(randf_range(0.4, 1.0)), 3.0, 0.07, Color(0.90, 0.95, 1.0, 0.85))
	queue_redraw()

# --- Sentidos ---

func _vivo(n: Variant) -> bool:
	return n != null and is_instance_valid(n) and not n.caido

func _rivales() -> Array[Node2D]:
	var r: Array[Node2D] = []
	for t: Node2D in op.en_pie:
		if _vivo(t):
			r.append(t)
	for u: Node2D in op.unidades.lista:
		if u.bando == "aliado" and _vivo(u) and u.agoniza < 0.0 and not u.oculta:
			r.append(u)
	return r

func _elegir() -> Node2D:
	var mejor: Node2D = null
	var nota := INF
	# El STALKER muerde a quien su GOLIATH tiene fijado.
	if modelo == "stalker" and _vivo(guia_celula) and guia_celula._objetivo != null and is_instance_valid(guia_celula._objetivo) and guia_celula.position.distance_to(position) < 2600.0:
		return guia_celula._objetivo
	for c: Node2D in _rivales():
		var d: float = position.distance_to(c.position)
		if d > vista_max and modelo != "wraith":
			continue
		if modelo == "wraith":
			var clase: String = str(c.v.get("clase", ""))
			if clase == "artilleria" or str(c.v.get("arma_tipo", "")) == "mlrs":
				d *= 0.35
		if d < nota:
			nota = d
			mejor = c
	return mejor

func _a_tiro(c: Node2D) -> bool:
	if c == null or position.distance_to(c.position) > float(ficha.tiro[3]) or op.unidades.en_humo(c.position):
		return false
	var tapa: Array = op.mundo.choque(position, c.position, 8.0)
	# Un arma montada en un búnker se bate pegándole al búnker.
	return tapa.is_empty() or c is Defensa and is_same(tapa[1], c.base)

# --- Movimiento ---

# Arranca y frena el giro con inercia: acelera hasta su tope y empieza a frenar antes de encarar.
func _virar(hacia: float, delta: float) -> void:
	var falta := angle_difference(rumbo, hacia)
	var acel: float = float(ficha.giro_acel)
	var quiere := signf(falta) * minf(float(ficha.gira), sqrt(1.5 * acel * absf(falta)))
	_omega = move_toward(_omega, quiere, acel * delta)
	if absf(falta) <= absf(_omega) * delta and absf(_omega) < acel * delta * 2.0:
		rumbo = hacia
		_omega = 0.0
	else:
		rumbo = wrapf(rumbo + _omega * delta, -PI, PI)

# Con patas no se camina de lado: hasta encarar el rumbo solo da pasos cortos.
func _encarado(d: Vector2) -> float:
	if d.length_squared() < 0.01:
		return 1.0
	return lerpf(0.68 if ficha.has("flota") else 0.34, 1.0, maxf(0.0, cos(angle_difference(rumbo, d.angle()))))

# Empuja hacia `deseo` con inercia, rodea lo que estorba y conserva la velocidad de verdad.
func _mover(meta: Vector2, tope: float, delta: float, encara: float = INF) -> void:
	var deseo := Vector2.ZERO
	if meta != Vector2.INF:
		_rehace -= delta
		if _rehace <= 0.0:
			if position.distance_to(meta) < 2200.0 and op.guia.despejado(position, meta):
				_ruta = PackedVector2Array([meta])
				_rehace = randf_range(0.5, 0.9)
			else:
				var nueva: PackedVector2Array = op.navega.camino(position, meta, ficha.has("flota"))
				if not nueva.is_empty():
					_ruta = nueva
					_rehace = randf_range(1.6, 2.6)
		while _ruta.size() > 1 and position.distance_to(_ruta[0]) < 110.0:
			_ruta.remove_at(0)
		var hacia: Vector2 = _ruta[0] if not _ruta.is_empty() else meta
		if position.distance_to(hacia) > 20.0:
			deseo = position.direction_to(hacia)
	deseo += _apartarse()
	if op.mundo.en_ruina(position) and not ficha.has("flota"):
		tope *= 0.6
	tope *= _encarado(deseo)
	if marcha > 40.0 and not ficha.has("flota"):
		tope *= op.hollar(position, marcha, modelo == "titan", delta)
	_vel = _vel.move_toward(deseo.limit_length(1.0) * tope, float(ficha.acel) * delta)
	var antes := position
	if ficha.has("flota"):
		op.mundo.flota = true
	position = op.mundo.ajustar(position + _vel * delta, radio * 0.78)
	op.mundo.flota = false
	if delta > 0.0:
		var real := (position - antes) / delta
		if real.length() < _vel.length() * 0.6:
			_vel = real
	impulso = _vel
	marcha = _vel.length()
	var g := encara if encara != INF else (_vel.angle() if marcha > 22.0 else rumbo)
	_virar(g, delta)

func _apartarse() -> Vector2:
	var suma := Vector2.ZERO
	for o: Node2D in op.unidades.lista:
		if o == self or o.ficha.has("vuela"):
			continue
		var d: Vector2 = position - o.position
		var minimo: float = radio + o.radio + 12.0
		if absf(d.x) < minimo and absf(d.y) < minimo and d.length() < minimo and d.length() > 0.5:
			suma += d.normalized() * (1.0 - d.length() / minimo) * 2.2
	return suma

func _polvo(delta: float, cuanto: float) -> void:
	if marcha < 40.0 or not op.vista.grow(200.0).has_point(position) or randf() > delta * cuanto:
		return
	var tinte: Color = op.impactos.POLVOS[op.impactos.suelo(position)]
	for s: float in [-1.0, 1.0]:
		var p: Vector2 = position + Vector2(-float(ficha.largo) * 0.22, s * radio * 0.72).rotated(rumbo)
		op.humo.soltar(p, -_vel * 0.18 + Vector2(randf_range(-14, 14), randf_range(-14, 14)), 26.0, 54.0, randf_range(0.7, 1.2), Color(tinte.darkened(0.25), 0.22))

# --- GOLIATH y TITAN ---

func _combatir(delta: float) -> void:
	var t := _objetivo
	var ve := t != null and _a_tiro(t)
	var meta := Vector2.INF
	if t != null:
		var d := position.distance_to(t.position)
		if not ve or d > float(ficha.metros):
			meta = t.position
		elif d < float(ficha.metros) * 0.5:
			meta = position - position.direction_to(t.position) * 300.0
	elif vigila != Vector2.INF and position.distance_to(vigila) > 300.0:
		meta = vigila
	# Mientras carga el riel se aguanta casi quieto.
	_mover(meta, float(ficha.vel) * (0.25 if _carga >= 0.0 else 1.0), delta, INF if meta != Vector2.INF else position.angle_to_point(t.position) if t != null else INF)
	if modelo == "titan":
		_pisar(delta)
	else:
		_polvo(delta, 9.0)
		if op.vista.has_point(position):
			op.horda.zumba = maxf(op.horda.zumba, 1.0 - position.distance_to(op.tanque.position) / 1700.0)
	var hacia: float = position.angle_to_point(t.position) if t != null else rumbo
	torre = rotate_toward(torre, hacia, float(ficha.torre_v) * delta)
	if _carga >= 0.0:
		_carga += delta
		_brillo = maxf(_brillo, _carga / float(ficha.carga))
		if _carga >= float(ficha.carga):
			_carga = -1.0
			_fuego()
	elif ve and recarga <= 0.0 and absf(angle_difference(torre, hacia)) < 0.05:
		_carga = 0.0
		if modelo == "titan":
			op.principal.sonido.sonar_apoyo_pos("titan_carga", position, op.tanque.position, 5.0)
			op.sacudida = maxf(op.sacudida, 5.0 * clampf(1.0 - position.distance_to(op.tanque.position) / 1600.0, 0.0, 1.0))
		else:
			op.principal.sonido.sonar_apoyo_pos("goliath_carga", position, op.tanque.position, -2.0)

func _fuego() -> void:
	recarga = float(ficha.tiro[2])
	_culata = 1.0
	_brillo = 1.0
	var boca: Vector2 = position + frente() * float(ficha.aro) + mira() * float(ficha.largo_torreta) * (1.0 - (ficha.pivote as Vector2).x)
	op.horda.riel(self, boca, mira(), modelo == "titan")
	op.principal.sonido.sonar_apoyo_pos("goliath_disparo" if modelo == "goliath" else "titan_disparo", position, op.tanque.position, 3.0, randf_range(0.97, 1.03))

# Marcha en diagonal: cada par de patas apoya a la vez y el suelo lo nota.
func _pisar(delta: float) -> void:
	var antes := _paso
	# Girando en el sitio también camina: la pata recorre el arco de su articulación.
	var anda := marcha + absf(_omega) * 190.0
	_paso = fposmod(_paso + anda * delta / 330.0, 1.0)
	if anda < 20.0 or floorf(antes * 2.0) == floorf(_paso * 2.0):
		return
	var par := 0 if _paso < 0.5 else 1
	var a_la_vista: bool = op.vista.grow(300.0).has_point(position)
	var tinte: Color = op.impactos.POLVOS[op.impactos.suelo(position)]
	for q: Array in PATAS_TITAN:
		if int(q[4]) == par and a_la_vista:
			var pie: Vector2 = position + ((q[1] as Vector2) * 1.9).rotated(rumbo)
			for i in op.tantas(7):
				var d := Vector2.from_angle(randf() * TAU)
				op.humo.soltar(pie + d * randf_range(6.0, 22.0), d * randf_range(40, 120), 12.0, 40.0, randf_range(0.45, 0.95), Color(tinte.darkened(0.15), 0.32))
			for i in op.tantas(3):
				op.restos.soltar(pie, Vector2.from_angle(randf() * TAU) * randf_range(50.0, 150.0), randf_range(1.5, 3.0), 0.0, randf_range(0.5, 1.2), Color(tinte.darkened(0.35), 0.9), op.restos.TERRON)
	var cerca := clampf(1.0 - position.distance_to(op.tanque.position) / 1100.0, 0.0, 1.0)
	op.sacudida = maxf(op.sacudida, 4.5 * cerca)
	op.principal.sonido.sonar_apoyo_pos("titan_paso", position, op.tanque.position, -2.0, randf_range(0.94, 1.06))

# --- OBELISK ---

func _batir(delta: float) -> void:
	var t := _objetivo
	var d := position.distance_to(t.position) if t != null else INF
	var meta := Vector2.INF
	if t == null:
		if vigila != Vector2.INF:
			meta = vigila
	elif d < float(ficha.metros) * 0.45:
		meta = position - position.direction_to(t.position) * 600.0
	elif d > float(ficha.tiro[3]) * 0.8 or not _quieto and not op.mundo.arco_libre(position, t.position):
		meta = t.position
	var listo := t != null and meta == Vector2.INF and d < float(ficha.tiro[3])
	_quieto = listo
	_mover(meta, float(ficha.vel), delta, position.angle_to_point(t.position) if listo else INF)
	_polvo(delta, 7.0)
	# Solo tira parado y con las aletas fuera.
	_aletas = move_toward(_aletas, 1.0 if listo and marcha < 12.0 else 0.0, delta / 1.1)
	var hacia: float = position.angle_to_point(t.position) if t != null else rumbo
	torre = rotate_toward(torre, hacia, float(ficha.torre_v) * delta)
	if _carga >= 0.0:
		_carga += delta
		_brillo = maxf(_brillo, _carga / float(ficha.carga))
		if _carga >= float(ficha.carga):
			_carga = -1.0
			recarga = float(ficha.tiro[2])
			_culata = 1.0
			var blanco := _concentracion()
			if blanco != Vector2.INF:
				op.horda.mortero(position + mira() * 110.0, blanco, float(ficha.tiro[0]), float(ficha.tiro[1]), "aliado")
				op.principal.sonido.sonar_apoyo_pos("obelisk_disparo", position, op.tanque.position, 2.0, randf_range(0.96, 1.04))
	elif listo and _aletas >= 1.0 and recarga <= 0.0 and absf(angle_difference(torre, hacia)) < 0.06:
		_carga = 0.0

# Donde más juntos están; con el arco tapado por un edificio, cae sobre el edificio.
func _concentracion() -> Vector2:
	var mejor := Vector2.INF
	var nota := 0.0
	var todos := _rivales()
	for a: Node2D in todos:
		if position.distance_to(a.position) > float(ficha.tiro[3]):
			continue
		var n := 0.0
		for b: Node2D in todos:
			if a.position.distance_to(b.position) < float(ficha.tiro[1]):
				n += 1.0
		if a == _objetivo:
			n += 0.5
		if n > nota:
			nota = n
			mejor = a.position
	if mejor == Vector2.INF:
		return mejor
	return mejor + Vector2.from_angle(randf() * TAU) * randf_range(0.0, 70.0)

# --- STALKER-6 ---

func _cazar(delta: float) -> void:
	var t := _objetivo
	if _fase_tajo >= 0:
		_tajar(delta)
		return
	var meta := Vector2.INF
	var encara := INF
	if t != null:
		var d := position.distance_to(t.position)
		var alcance: float = radio + t.radio + 20.0
		# Abanico: del costado a la popa del blanco, cada uno en su sitio.
		var lado := 1.0 if puesto_celula % 2 == 0 else -1.0
		var ang: float = t.rumbo + lado * (1.75 + 0.55 * floorf(puesto_celula / 2.0))
		var flanco: Vector2 = t.position + Vector2.from_angle(ang) * (alcance + 120.0)
		var encima := absf(angle_difference((position - t.position).angle(), t.rumbo)) > 1.05
		meta = t.position if encima and d < alcance + 260.0 else flanco
		if not op.guia.libre(meta):
			meta = t.position
		if d < alcance + 30.0:
			encara = position.angle_to_point(t.position)
			meta = Vector2.INF if d < alcance else t.position
			if _enfria <= 0.0 and absf(angle_difference(rumbo, encara)) < 0.5 and d < alcance + 12.0:
				_fase_tajo = 0
				_t_tajo = 0.0
	elif _vivo(guia_celula):
		meta = guia_celula.position + Vector2(-180.0, (puesto_celula - 1.5) * 130.0).rotated(guia_celula.rumbo)
	elif vigila != Vector2.INF and position.distance_to(vigila) > 300.0:
		meta = vigila
	_mover(meta, float(ficha.vel), delta, encara)
	var antes := _paso
	_paso = fposmod(_paso + (marcha + absf(_omega) * 54.0) * delta / 139.0, 1.0)
	if marcha > 60.0 and floorf(antes * 2.0) != floorf(_paso * 2.0) and op.vista.has_point(position) and randf() < 0.35:
		op.principal.sonido.sonar_apoyo_pos("stalker_paso", position, op.tanque.position, -13.0, randf_range(0.9, 1.15))
	if randf() < delta * 5.0:
		_polvo(1.0, 1.0)

# A ras de suelo: se agacha, embiste 8 px y cierra la pinza. Nunca se sube al casco.
func _tajar(delta: float) -> void:
	_vel = _vel.move_toward(Vector2.ZERO, 2400.0 * delta)
	marcha = 0.0
	_t_tajo += delta
	if _t_tajo < float(TAJO[_fase_tajo]):
		return
	_t_tajo = 0.0
	_fase_tajo += 1
	if _fase_tajo == 2 and _vivo(_objetivo):
		var t := _objetivo
		var golpe: Vector2 = t.position + t.position.direction_to(position) * t.radio * 0.8
		if position.distance_to(t.position) < radio + t.radio + 46.0:
			# Frente 100 %, costado 55 %, popa 30 % de blindaje: el tajo rinde al revés.
			var da: float = absf(angle_difference((position - t.position).angle(), t.rumbo))
			var rinde := 0.45 if da < 0.9 else 1.0 if da < 2.3 else 1.5
			op.herir(TAJO_DANO * rinde, position, true, t)
			op.impactos.chispa(golpe, 30.0)
			op.atmosfera.destello(golpe, 240.0, Color(1.0, 0.93, 0.80, 0.8), 0.06, 0.0)
			for i in op.tantas(9):
				op.fuego.soltar(golpe, position.direction_to(t.position).orthogonal().rotated(randf_range(-0.7, 0.7)) * randf_range(-520.0, 520.0), randf_range(2.4, 4.4), 0.0, randf_range(0.14, 0.30), Color(1.0, 0.88, 0.60), op.fuego.CHISPA)
			if t == op.tanque:
				op.sacudida = maxf(op.sacudida, 7.0)
			op.principal.sonido.sonar_apoyo_pos("stalker_tajo", golpe, op.tanque.position, 1.0, randf_range(0.92, 1.08))
	elif _fase_tajo > 2:
		_fase_tajo = -1
		_enfria = TAJO_PAUSA

# --- WRAITH ---

func _volar(delta: float) -> void:
	var t := _objetivo
	if _estelas.is_empty():
		for i in 2:
			_estelas.append(VfxHibrido.estela(op.horda, Color(1.0, 0.74, 0.44, 0.42), 9.0, 0.55))
	if _sale != Vector2.INF and position.distance_to(_sale) < 260.0:
		_sale = Vector2.INF
	var meta: Vector2 = _sale if _sale != Vector2.INF else t.position if t != null else vigila
	if meta == Vector2.INF:
		meta = op.tanque.position
	_virar(position.angle_to_point(meta), delta)
	torre = rumbo
	_vel = frente() * float(ficha.vel)
	position += _vel * delta
	impulso = _vel
	marcha = _vel.length()
	for i in 2:
		_estelas[i].alargar(position + Vector2(-92.0, 34.0 * (1.0 if i == 0 else -1.0)).rotated(rumbo))
	if t == null or _sale != Vector2.INF:
		return
	var d := position.distance_to(t.position)
	if d < 150.0:
		# Pasa de largo y vuelve a entrar por otro lado.
		_sale = position + frente().rotated(randf_range(-0.5, 0.5)) * 1500.0
		return
	_rafagas -= delta
	if d < 900.0 and _rafagas <= 0.0 and absf(angle_difference(rumbo, position.angle_to_point(t.position))) < 0.22:
		_dardos = (_dardos + 1) % DARDOS
		_rafagas = DARDO_CADA if _dardos != 0 else DARDO_PAUSA
		var lado := 26.0 * (1.0 if _dardos % 2 == 0 else -1.0)
		# El dardo tarda en llegar: apunta adonde va a estar.
		var va: Vector2 = t.impulso * (d / op.horda.DARDO_V)
		op.horda.dardo(position + Vector2(90.0, lado).rotated(rumbo), t.position + va + Vector2(randf_range(-40, 40), randf_range(-40, 40)), DARDO_DANO)
		if not has_meta("pasa") or _reloj - float(get_meta("pasa")) > 4.0:
			set_meta("pasa", _reloj)
			op.principal.sonido.sonar_apoyo_pos("wraith_pasada", position, op.tanque.position, 1.0, randf_range(0.94, 1.06), 0.1)

# --- Muerte ---

func herida(dano: float) -> void:
	vista_max = maxf(vista_max, 3200.0)
	super(dano)
	if agoniza > 0.9:
		agoniza = randf_range(0.35, 0.9)

func _morir(delta: float) -> void:
	agoniza -= delta
	if randf() < delta * 26.0:
		op.fuego.soltar(position + Vector2(randf_range(-30, 30), randf_range(-30, 30)), Vector2.from_angle(randf() * TAU) * randf_range(120, 420), randf_range(2.5, 4.5), 0.0, 0.3, Color(1.0, 0.86, 0.58), op.fuego.CHISPA)
		op.humo.soltar(position, Vector2(randf_range(10, 40), -70), 16.0, 40.0, randf_range(0.5, 1.0), Color(0.62, 0.58, 0.52, 0.22))
	if randf() < delta * 7.0:
		op.horda.plasma(position + Vector2.from_angle(randf() * TAU) * radio * 0.6, 0.30)
	if modelo == "wraith":
		position += _vel * delta * 0.8
		rumbo += 2.4 * delta
	if agoniza < 0.0:
		caido = true
		_soltar_estelas()
		op.unidades.reventar(self)
	queue_redraw()

func _soltar_estelas() -> void:
	for e: Line2D in _estelas:
		if is_instance_valid(e):
			e.suelta = true
	_estelas.clear()

func _exit_tree() -> void:
	_soltar_estelas()

# --- Dibujo ---

func _pieza(arte: String, donde: Vector2, giro: float, talla: Vector2, piv: Vector2, color: Color = Color.WHITE, k: float = 1.0) -> void:
	draw_set_transform(donde, giro, Vector2.ONE * k)
	draw_texture_rect(Datos.arte(arte), Rect2(-talla * 0.5 - piv, talla), false, color)

func _talla(arte: String, largo: float) -> Vector2:
	var d := Datos.arte(arte)
	return Vector2(largo, largo * d.get_height() / d.get_width())

func _draw() -> void:
	if caido:
		return
	match modelo:
		"stalker": _dibujar_stalker()
		"wraith": _dibujar_wraith()
		_: _dibujar_pesado()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if agoniza < 0.0:
		var w := 30.0 if modelo == "stalker" else 46.0
		draw_rect(Rect2(-w, -radio - 26.0, w * 2.0, 6), Color(0.06, 0.07, 0.08, 0.76))
		draw_rect(Rect2(-w + 1.0, -radio - 25.0, (w * 2.0 - 2.0) * clampf(vida / maxima, 0.0, 1.0), 4), Color(0.85, 0.26, 0.21, 0.92))

func _dibujar_pesado() -> void:
	var bob := 1.0
	var casco_t := _talla(ficha.arte, ficha.largo)
	if ficha.has("flota"):
		# Nunca toca el suelo: la sombra va despegada y constante.
		bob = lerpf(0.99, 1.015, 0.5 + 0.5 * sin(_reloj * 2.3))
		_pieza(ficha.arte, Vector2(20, 28), rumbo, casco_t * 0.97, Vector2.ZERO, Color(0, 0, 0, 0.46))
	else:
		_pieza(ficha.arte, Vector2(14, 20), rumbo, casco_t, Vector2.ZERO, Color(0, 0, 0, 0.46))
		_patas(PATAS_TITAN, "titan_pata_", 0.235, 1.04, 1)
	if modelo == "obelisk" and _aletas > 0.01:
		for s: float in [-1.0, 1.0]:
			var n := "horda/obelisk_aleta_" + ("i" if s < 0.0 else "d")
			var raiz := Vector2(-52.0, s * lerpf(6.0, 52.0, ease(_aletas, 0.6))).rotated(rumbo)
			_pieza(n, raiz, rumbo - s * 0.24 * (1.0 - _aletas), _talla(n, 78.3), Vector2(0.0, -s * 55.0))
	_pieza(ficha.arte, Vector2.ZERO, rumbo, casco_t, Vector2.ZERO, Color.WHITE, bob)
	if modelo == "titan":
		# Las patas nacen de los discos del casco: van encima de él, no debajo.
		_patas(PATAS_TITAN, "titan_pata_", 0.235, 1.04, 2)
	var aro := frente() * float(ficha.aro)
	# Hueco del aro: placa oscura, anillo de giro y el núcleo térmico ámbar al fondo.
	var late := 0.34 + 0.10 * sin(_reloj * 1.9)
	var calor := maxf(late, _brillo)
	var r: float = float(ficha.get("aro_r", 27.0)) * bob
	draw_set_transform(aro, rumbo, Vector2.ONE)
	draw_circle(Vector2.ZERO, r, Color(0.045, 0.045, 0.05))
	draw_arc(Vector2.ZERO, r * 0.86, 0.0, TAU, 28, Color(0.16, 0.155, 0.15), r * 0.12, true)
	for i in 8:
		var d := Vector2.from_angle(i * TAU / 8.0)
		draw_line(d * r * 0.50, d * r * 0.80, Color(0.10, 0.10, 0.10), 2.2)
	draw_circle(Vector2.ZERO, r * 0.46, Color(0.30, 0.13, 0.04))
	draw_circle(Vector2.ZERO, r * 0.34, Color(0.95, 0.52, 0.16).lerp(Color(1.0, 0.94, 0.80), calor * 0.6))
	Trazo.halo(self, Vector2.ZERO, r * 1.35, Color(1.0, lerpf(0.60, 0.90, calor), lerpf(0.24, 0.74, calor), calor))
	var atras := mira() * -lerpf(0.0, 6.0 if modelo == "titan" else 11.0, _culata)
	var t := _talla(ficha.torreta, ficha.largo_torreta)
	var piv := Vector2(((ficha.pivote as Vector2).x - 0.5) * t.x, 0.0)
	# Sombra proyectada en dos pasos, densa junto a la torreta: la separa del casco.
	_pieza(ficha.torreta, aro + atras + Vector2(17, 23), torre, t, piv, Color(0, 0, 0, 0.34), bob * 1.02)
	_pieza(ficha.torreta, aro + atras + Vector2(9, 12), torre, t, piv, Color(0, 0, 0, 0.58), bob)
	_pieza(ficha.torreta, aro + atras, torre, t, piv, Color.WHITE, bob)
	if ficha.has("tapon"):
		# El dibujo de la torreta trae un agujero en su eje: placa oscura atornillada y núcleo cálido.
		var tr: float = float(ficha.tapon) * bob
		draw_set_transform(aro + atras, torre, Vector2.ONE)
		draw_circle(Vector2.ZERO, tr, Color(0.055, 0.052, 0.05))
		draw_arc(Vector2.ZERO, tr * 0.86, 0.0, TAU, 24, Color(0.20, 0.19, 0.18), 1.8, true)
		draw_circle(Vector2.ZERO, tr * 0.60, Color(0.42, 0.17, 0.04))
		draw_circle(Vector2.ZERO, tr * 0.44, Color(1.0, 0.58, 0.20).lerp(Color(1.0, 0.95, 0.82), calor * 0.7))
		Trazo.halo(self, Vector2.ZERO, tr * 1.7, Color(1.0, 0.62, 0.26, 0.45 + 0.5 * calor))
		draw_set_transform(aro + atras, torre, Vector2.ONE * bob)
	if _brillo > 0.02:
		# El riel se pone al rojo de la recámara a la boca, llega al blanco y se enfría en 0.6 s.
		var tramos := 6 if modelo == "titan" else 4
		for i in tramos:
			var f := float(i) / (tramos - 1)
			var llega := clampf(_brillo * 1.7 - f * 0.7, 0.0, 1.0) if _carga >= 0.0 else _brillo
			var tono := Color(1.0, 0.36, 0.10).lerp(Color(1.0, 0.92, 0.76), llega)
			Trazo.halo(self, Vector2(lerpf(0.22, 0.74, f) * t.x, 0.0), lerpf(13.0, 19.0, llega), Color(tono, 0.62 * llega))
		if modelo == "titan" and _carga >= 0.0:
			# Aviso de 0.8 s: la boca se ve venir aunque el casco esté tapado.
			Trazo.halo(self, Vector2((1.0 - (ficha.pivote as Vector2).x) * t.x, 0.0), 20.0 + 46.0 * _brillo, Color(1.0, 0.74, 0.42, 0.75 * _brillo))

# `amplitud` en radianes; la pata que va en el aire crece hasta `alza`. `capa`: 1 solo las sombras,
# 2 solo las patas, 3 todo.
func _patas(cuales: Array, prefijo: String, amplitud: float, alza: float, capa: int = 3) -> void:
	var camina := clampf(marcha / 40.0, 0.0, 1.0)
	var vira := clampf(absf(_omega) / float(ficha.gira), 0.0, 1.0)
	var anda := maxf(camina, vira)
	for q: Array in cuales:
		var f := (_paso + 0.5 * int(q[4])) * TAU
		# Al andar cada costado barre al revés que el otro; al virar, las patas barren todas hacia el giro
		# y se quedan un poco atrás del casco, como algo que pesa.
		var recto := sin(f) * amplitud * camina * (1.0 if (q[1] as Vector2).y < 0.0 else -1.0)
		var virando := sin(f) * amplitud * vira * (1.0 - camina) * signf(_omega)
		var giro := recto + virando - _omega * 0.14
		var k := 1.0 + (alza - 1.0) * maxf(0.0, cos(f)) * anda
		if modelo == "stalker" and _fase_tajo >= 0 and str(q[0]).ends_with("1"):
			# Las delanteras: se abren 30° y cierran la pinza en el tajo.
			var abre := 0.0
			match _fase_tajo:
				0: abre = _t_tajo / float(TAJO[0])
				1: abre = 1.0 - 1.45 * _t_tajo / float(TAJO[1])
				2: abre = -0.45 * (1.0 - _t_tajo / float(TAJO[2]))
			giro = 0.5236 * abre * (-1.0 if (q[1] as Vector2).y < 0.0 else 1.0)
		var raiz: Vector2 = (q[1] as Vector2).rotated(rumbo) + _desplaza()
		if capa & 1:
			_pieza("horda/" + prefijo + str(q[0]), raiz + Vector2(5, 7) * k + (Vector2(9, 13) if capa == 1 else Vector2.ZERO), rumbo + giro, q[2], q[3], Color(0, 0, 0, 0.36), k)
		if capa & 2:
			_pieza("horda/" + prefijo + str(q[0]), raiz, rumbo + giro, q[2], q[3], Color.WHITE, k)
		if modelo == "stalker" and _fase_tajo in [0, 1] and str(q[0]).ends_with("1"):
			draw_set_transform(raiz, rumbo + giro, Vector2.ONE)
			var punta := Vector2(45.0, -38.0 if (q[1] as Vector2).y < 0.0 else 38.0)
			draw_line(punta * 0.55, punta, Color(1.0, 0.90, 0.72, 0.75), 3.0)
			Trazo.halo(self, punta * 0.8, 12.0, Color(1.0, 0.82, 0.54, 0.6))

# Retrae 4 px al preparar y se lanza 8 al golpear; las patas de atrás quedan clavadas.
func _desplaza() -> Vector2:
	match _fase_tajo:
		0: return frente() * -4.0 * _t_tajo / float(TAJO[0])
		1: return frente() * lerpf(-4.0, 8.0, _t_tajo / float(TAJO[1]))
		2: return frente() * 8.0 * (1.0 - _t_tajo / float(TAJO[2]))
	return Vector2.ZERO

func _dibujar_stalker() -> void:
	var mece := sin(_paso * TAU) * 0.052 * clampf(marcha / 60.0, 0.0, 1.0)
	var t := _talla(ficha.arte, ficha.largo)
	_patas(PATAS_STALKER, "stalker_pata_", 0.314, 1.05)
	_pieza(ficha.arte, _desplaza() + Vector2(6, 9), rumbo + mece, t, Vector2.ZERO, Color(0, 0, 0, 0.42))
	_pieza(ficha.arte, _desplaza(), rumbo + mece, t, Vector2.ZERO)

func _dibujar_wraith() -> void:
	var t := _talla(ficha.arte, ficha.largo)
	var s := _talla("horda/wraith_sombra", float(ficha.largo) * 1.12)
	_pieza("horda/wraith_sombra", Vector2(120, 168), rumbo, s, Vector2.ZERO, Color(0, 0, 0, 0.34))
	_pieza(ficha.arte, Vector2.ZERO, rumbo, t, Vector2.ZERO)
	for y: float in [-34.0, 34.0]:
		Trazo.halo(self, Vector2(-96.0, y), 20.0 + 3.0 * sin(_reloj * 30.0 + y), Color(1.0, 0.80, 0.50, 0.7))
