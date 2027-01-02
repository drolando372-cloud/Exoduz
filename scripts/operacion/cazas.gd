# CAP Cazas 4.5 Gen (Killstreaks v2.5, 3.1): pareja de J-10C en la capa aérea alta. Limpia el cielo de
# WRAITH y drones con PL-15 / PL-10 y cañón de 30 mm. Nunca tira a tierra ni a edificios.
extends Node2D

const M := 25.6
const CAZA := preload("res://arte/apoyos/caza_j10c.png")
const MISIL := preload("res://arte/apoyos/agm114_hellfire.png")
const ETA := 4.3
const PATRULLA := 14.0
const LARGO := 16.0 * M
const MISILES := 2
const MISIL_DANO := 350.0
# La ficha no da estos números: velocidad en pantalla, giro, alcance de caza y daño por proyectil de 30 mm.
# 4E-1: 23 % más lentos, para que no dejen en ridículo a los WRAITH.
const VEL := 1925.0
const GIRO := 2.5
const CAZA_A := 150.0 * M
const MISIL_VEL := 5200.0
const CANON_DANO := 34.0
const CANON_ALCANCE := 1150.0
const RAFAGA := 9
const RAFAGA_CADA := 0.034
const SOMBRA := Vector2(330, 460)
# Las puntas de las alas, sobre el dibujo con la nariz al este.
const PUNTAS := [Vector2(-132.0, -124.0), Vector2(-132.0, 124.0)]

var op: Node
var _aviones: Array[Dictionary] = []
var _misiles: Array[Dictionary] = []
var _sombras: Node2D
var _salida := 0

func preparar(sombras: Node2D) -> void:
	z_index = 2
	_sombras = sombras
	_sombras.draw.connect(_dibujar_sombras)
	draw.connect(_dibujar)

func activos() -> bool:
	return not _aviones.is_empty()

func desplegar(centro: Vector2) -> void:
	_salida += 1
	var lado: Vector2 = centro - op.tanque.position
	var d: Vector2 = lado.normalized() if lado.length() > 200.0 else Vector2.RIGHT.rotated(-0.35)
	for i in 2:
		# Formación abierta: el punto va detrás y abierto a un costado.
		var hueco := (Vector2(-430.0, 560.0) * float(i)).rotated(d.angle())
		var mete := centro + hueco
		var alas: Array[Line2D] = []
		for q in 2:
			alas.append(VfxHibrido.estela(self, Color(0.97, 0.98, 1.0, 0.50), 5.0, 0.75))
		_aviones.append({
			"p": mete - d * VEL * ETA, "g": d.angle(), "c": centro, "t": 0.0, "fase": 0, "lado": 0.0, "misiles": MISILES, "tira": 0.5 + 0.5 * i,
			"rafaga": 0, "bala": 0.0, "canon": 0.0, "i": i, "sentido": 1.0 if i == 0 else -1.0, "alas": alas, "salida": _salida, "ya": false, "blanco": null})

# Solo lo que vuela: la doctrina prohíbe gastar un PL-15 en un blindado.
func _blanco(a: Dictionary) -> Node2D:
	var mejor: Node2D = null
	var nota := INF
	for u: Node2D in op.unidades.lista:
		if not is_instance_valid(u) or u.bando != "enemigo" or u.caido or u.agoniza >= 0.0 or not u.ficha.has("vuela"):
			continue
		if u.position.distance_to(a.c) > CAZA_A and u.position.distance_to(a.p) > CAZA_A:
			continue
		var d: float = u.position.distance_to(a.p)
		if _misiles.any(func(m: Dictionary) -> bool: return is_same(m.u, u)):
			d += 6000.0
		for b in _aviones:
			if not is_same(a, b) and is_same(b.blanco, u):
				d += 2500.0
		if d < nota:
			nota = d
			mejor = u
	return mejor

func _vivo(u: Variant) -> bool:
	return u != null and is_instance_valid(u) and not u.caido and u.agoniza < 0.0

func avanzar(delta: float) -> void:
	if _aviones.is_empty() and _misiles.is_empty():
		op.principal.sonido.lazo("b_caza", 0.0, delta)
		return
	var oye := 0.0
	var tono := 1.0
	for i in range(_aviones.size() - 1, -1, -1):
		var a := _aviones[i]
		a.t += delta
		var antes: Vector2 = a.p
		var quiere: float = a.g
		var vel := VEL
		match int(a.fase):
			0:
				if a.t >= ETA:
					a.fase = 1
					a.t = 0.0
			1:
				a.blanco = _blanco(a)
				var meta: Vector2
				if a.blanco != null:
					var u: Node2D = a.blanco
					meta = u.position + u.impulso * (a.p.distance_to(u.position) / 3800.0)
					_pelear(a, u, delta)
				else:
					# Espera en círculos abiertos alrededor del punto marcado.
					var r: Vector2 = a.p - a.c
					var fuera := clampf((r.length() - 1050.0 - 260.0 * a.i) / 900.0, -0.9, 1.1)
					meta = a.p + r.normalized().rotated((PI * 0.5 + fuera * 0.9) * a.sentido) * 900.0
				quiere = a.p.angle_to_point(meta)
				if a.t >= PATRULLA:
					a.fase = 2
					a.t = 0.0
					a.blanco = null
			_:
				# Nivela y se va con poscombustión.
				vel = VEL * (1.0 + 0.5 * minf(a.t, 1.6))
				if a.t > 4.0:
					for e: Line2D in a.alas:
						e.suelta = true
					_aviones.remove_at(i)
					continue
		var gira := clampf(angle_difference(a.g, quiere), -GIRO * delta, GIRO * delta)
		a.g = wrapf(a.g + gira, -PI, PI)
		a.lado = lerpf(a.lado, clampf(gira / maxf(GIRO * delta, 0.0001), -1.0, 1.0), 1.0 - exp(-5.0 * delta))
		a.p += Vector2.from_angle(a.g) * vel * delta
		_disparar_canon(a, delta)
		for q in 2:
			(a.alas[q] as VfxHibrido.Estela).alargar(a.p + _ala(a, q))
		var lejos: float = a.p.distance_to(op.tanque.position)
		var suena := clampf(1.0 - lejos / 7200.0, 0.0, 1.0)
		if suena > oye:
			oye = suena
			tono = 1.0 - clampf((lejos - antes.distance_to(op.tanque.position)) / maxf(delta, 0.001) / 340.0 / M, -0.28, 0.24)
	op.principal.sonido.lazo("b_caza", oye * oye, delta, tono)
	_guiar(delta)
	queue_redraw()

# El costado que se recuesta se acorta, igual que el dibujo.
func _ala(a: Dictionary, q: int) -> Vector2:
	var p: Vector2 = PUNTAS[q]
	return Vector2(p.x, p.y * (1.0 - 0.30 * absf(a.lado))).rotated(a.g)

func _pelear(a: Dictionary, u: Node2D, delta: float) -> void:
	a.tira -= delta
	a.canon -= delta
	var d: float = a.p.distance_to(u.position)
	var yerra := absf(angle_difference(a.g, a.p.angle_to_point(u.position)))
	if a.misiles > 0 and a.tira <= 0.0 and d > 500.0 and d < 4200.0 and yerra < 0.75 and not _misiles.any(func(m: Dictionary) -> bool: return is_same(m.u, u)):
		a.misiles -= 1
		a.tira = 1.5
		var boca: Vector2 = a.p + Vector2(20.0, 92.0 * (1.0 if a.misiles % 2 == 0 else -1.0)).rotated(a.g)
		_misiles.append({"p": boca, "g": a.g, "u": u, "t": 0.0, "fin": u.position, "salida": a.salida, "estela": VfxHibrido.estela(self, Color(0.93, 0.93, 0.92, 0.66), 6.0, 1.1)})
		op.fuego.soltar(boca, Vector2.ZERO, 16.0, 34.0, 0.10, Color(1.0, 0.90, 0.68, 0.95))
		op.principal.sonido.sonar_apoyo_pos("caza_misil", boca, op.tanque.position, 2.0, randf_range(0.96, 1.05))
	elif a.rafaga == 0 and a.canon <= 0.0 and d < CANON_ALCANCE and yerra < 0.16:
		a.rafaga = RAFAGA
		a.canon = 0.8
		op.principal.sonido.sonar_apoyo_pos("caza_canon", a.p, op.tanque.position, 2.0, randf_range(0.97, 1.04))

func _disparar_canon(a: Dictionary, delta: float) -> void:
	if a.rafaga <= 0:
		return
	a.bala -= delta
	while a.bala <= 0.0 and a.rafaga > 0:
		a.bala += RAFAGA_CADA
		a.rafaga -= 1
		var d := Vector2.from_angle(a.g)
		var boca: Vector2 = a.p + d * 120.0
		var fin: Vector2 = boca + d.rotated(randf_range(-0.02, 0.02)) * CANON_ALCANCE
		if _vivo(a.blanco):
			var u: Node2D = a.blanco
			if absf(angle_difference(a.g, boca.angle_to_point(u.position))) < 0.24:
				fin = u.position + Vector2(randf_range(-34, 34), randf_range(-34, 34))
				u.herida(CANON_DANO)
				op.impactos.chispa(fin, 22.0)
				_baja(u, a.salida)
		op.fuego.trazo(boca, boca.lerp(fin, randf_range(0.45, 1.0)), 6.0, 0.05, Color(1.0, 0.88, 0.58, 0.95))
		op.fuego.soltar(boca, Vector2.ZERO, 18.0, 0.0, 0.04, Color(1.0, 0.82, 0.50, 0.9), op.fuego.BRILLO)
	if a.rafaga == 0:
		a.bala = 0.0

func _baja(u: Node2D, _cual: int) -> void:
	if not _vivo(u):
		op.parte_apoyo()

func _guiar(delta: float) -> void:
	for i in range(_misiles.size() - 1, -1, -1):
		var m := _misiles[i]
		m.t += delta
		if _vivo(m.u):
			m.fin = (m.u as Node2D).position
			m.g = rotate_toward(m.g, m.p.angle_to_point(m.fin), lerpf(1.5, 9.0, minf(1.0, m.t * 2.2)) * delta)
		var paso := MISIL_VEL * minf(1.0, 0.45 + m.t * 1.6) * delta
		if _vivo(m.u) and m.p.distance_to(m.fin) <= paso + 46.0:
			_misiles.remove_at(i)
			(m.estela as VfxHibrido.Estela).suelta = true
			_estallar(m)
			continue
		m.p += Vector2.from_angle(m.g) * paso
		(m.estela as VfxHibrido.Estela).alargar(m.p - Vector2.from_angle(m.g) * 30.0)
		if m.t > 3.0 or (not _vivo(m.u) and m.t > 0.9):
			# Sin blanco se autodestruye en el aire.
			_misiles.remove_at(i)
			(m.estela as VfxHibrido.Estela).suelta = true
			op.fuego.soltar(m.p, Vector2.ZERO, 14.0, 34.0, 0.08, Color(1.0, 0.92, 0.76, 0.9))

func _estallar(m: Dictionary) -> void:
	var u: Node2D = m.u
	var p: Vector2 = m.fin
	op.fuego.soltar(p, Vector2.ZERO, 46.0, 118.0, 0.12, Color(1.0, 0.92, 0.74, 0.96))
	op.atmosfera.destello(p, 460.0, Color(1.0, 0.92, 0.76, 0.75), 0.10, 0.0)
	for n in op.tantas(14.0):
		op.fuego.soltar(p, Vector2.from_angle(randf() * TAU) * randf_range(260.0, 760.0), randf_range(2.4, 4.6), 0.0, randf_range(0.16, 0.36), Color(1.0, 0.86, 0.56), op.fuego.CHISPA)
	for n in op.tantas(4.0):
		op.humo.soltar(p, Vector2.from_angle(randf() * TAU) * randf_range(30.0, 130.0), 20.0, 64.0, randf_range(0.7, 1.3), Color(0.34, 0.33, 0.32, 0.46))
	op.principal.sonido.sonar_apoyo_pos("hellfire_impacto", p, op.tanque.position, 1.0, randf_range(1.08, 1.18))
	u.herida(MISIL_DANO)
	_baja(u, m.salida)

func _caja(largo: float) -> Rect2:
	var t := Vector2(largo, largo * CAZA.get_height() / CAZA.get_width())
	return Rect2(-t * 0.5, t)

func _dibujar_sombras() -> void:
	for a in _aviones:
		_sombras.draw_set_transform(a.p + SOMBRA, a.g, Vector2(1.0, 1.0 - 0.30 * absf(a.lado)) * 0.82)
		_sombras.draw_texture_rect(CAZA, _caja(LARGO), false, Color(0, 0, 0, 0.36))
	_sombras.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _dibujar() -> void:
	for m in _misiles:
		draw_set_transform(m.p, m.g, Vector2.ONE)
		draw_texture_rect(MISIL, Rect2(-32, -7, 64, 14), false)
		Trazo.halo(self, Vector2(-34, 0), 10.0, Color(1.0, 0.88, 0.62, 0.95))
	for a in _aviones:
		draw_set_transform(a.p, a.g, Vector2(1.0, 1.0 - 0.30 * absf(a.lado)))
		# La tobera: más larga al entrar y al irse.
		var quema := 1.0 if int(a.fase) != 1 else 0.62
		Trazo.halo(self, Vector2(-LARGO * 0.5, 0), 26.0 * quema, Color(1.0, 0.72, 0.42, 0.75))
		Trazo.halo(self, Vector2(-LARGO * 0.5 - 20.0 * quema, 0), 15.0 * quema, Color(1.0, 0.90, 0.72, 0.85))
		draw_texture_rect(CAZA, _caja(LARGO), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
