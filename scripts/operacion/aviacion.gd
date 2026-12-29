# Lo que pasa por encima: helicópteros que entran, ametrallan y se van sin frenar, y el avión
# que solo se ve por su sombra y por lo que deja caer.
extends Node2D

const ALTURA := Vector2(150, 210)
var op: Node
# {a, b, c, d: curva; t: cuánto lleva; dura; p, g, lado: inclinación; tiro, cohete}
# Contorno del avión de ataque: ala recta, dos motores atrás y cola doble.
const AVION := [Vector2(172, 0), Vector2(150, -13), Vector2(44, -17), Vector2(30, -176), Vector2(-14, -180), Vector2(-22, -20), Vector2(-46, -22), Vector2(-52, -46), Vector2(-112, -44), Vector2(-116, -20), Vector2(-138, -16), Vector2(-142, -66), Vector2(-172, -64), Vector2(-170, 64), Vector2(-142, 66), Vector2(-138, 16), Vector2(-116, 20), Vector2(-112, 44), Vector2(-52, 46), Vector2(-46, 22), Vector2(-22, 20), Vector2(-14, 180), Vector2(30, 176), Vector2(44, 17), Vector2(150, 13)]
var naves: Array[Dictionary] = []
var cohetes: Array[Dictionary] = []
var aviones: Array[Dictionary] = []
var _bombas: Array[Dictionary] = []
var _pala := 0.0
var _sombras: Node2D

func preparar(sombras: Node2D) -> void:
	_sombras = sombras
	_sombras.draw.connect(_dibujar_sombras)
	draw.connect(_dibujar)

# Pareja en escalón: entra por un lado, recorre la horda de punta a punta y sale por el otro.
func pasada(centro: Vector2, este: bool) -> void:
	var s := 1.0 if este else -1.0
	for i in 2:
		var fuera := Vector2(-s * i * 330.0, i * 210.0)
		naves.append({"a": centro + Vector2(-2900.0 * s, 1500.0) + fuera, "b": centro + Vector2(-1500.0 * s, -250.0) + fuera, "c": centro + Vector2(700.0 * s, -520.0) + fuera, "d": centro + Vector2(3300.0 * s, -1500.0) + fuera, "t": -0.35 * i, "dura": 6.6, "p": centro + Vector2(-2900.0 * s, 1500.0), "g": 0.0, "lado": 0.0, "tiro": 0.0, "cohete": 0.0, "va": Vector2(s, 0)})

# Una hilera de bombas de oeste a este, o al revés, por donde vienen más.
func bombardeo(centro: Vector2, este: bool) -> void:
	var d := Vector2(1.0 if este else -1.0, randf_range(-0.10, 0.10)).normalized()
	op.sonido("avion", 3.0)
	aviones.append({"p": centro - d * 8800.0, "d": d, "t": 0.0})
	for i in 7:
		_bombas.append({"p": centro + d * (i - 3) * 250.0 + Vector2(randf_range(-50, 50), randf_range(-70, 70)), "t": 2.35 + i * 0.085})

func avanzar(delta: float) -> void:
	_pala += delta * 23.0
	var cerca := INF
	for i in range(naves.size() - 1, -1, -1):
		var n := naves[i]
		n.t += delta
		if n.t < 0.0:
			continue
		var k: float = n.t / n.dura
		if k >= 1.0:
			naves.remove_at(i)
			continue
		var antes: Vector2 = n.p
		n.p = (n.a as Vector2).bezier_interpolate(n.b, n.c, n.d, k)
		var va: Vector2 = (n.p - antes) / maxf(delta, 0.001)
		if n.t > delta * 2.0:
			var g := va.angle()
			n.lado = lerpf(n.lado, clampf(angle_difference(n.g, g) / maxf(delta, 0.001) * 1.4, -1.0, 1.0), 1.0 - exp(-4.0 * delta))
			n.g = g
			n.va = va
		else:
			n.g = (n.b - n.a).angle()
		cerca = minf(cerca, n.p.distance_to(op.tanque.position))
		if k > 0.30 and k < 0.80:
			_ametrallar(n, delta)
	for i in range(cohetes.size() - 1, -1, -1):
		var c := cohetes[i]
		c.t += delta
		var antes: Vector2 = c.p
		c.p = (c.a as Vector2).lerp(c.b, ease(minf(1.0, c.t / c.dura), 1.6))
		op.impactos._humo(antes, 9.0, 24.0, 1.1, Color(0.78, 0.76, 0.72, 0.5))
		op.fuego.soltar(c.p, Vector2.ZERO, 17.0, 0.0, 0.05, Color(1.0, 0.75, 0.4, 0.9), op.fuego.BRILLO)
		if c.t >= c.dura:
			cohetes.remove_at(i)
			op.explotar(c.b, 118.0, 170.0, true, {}, c.a)
	for i in range(aviones.size() - 1, -1, -1):
		var a := aviones[i]
		a.t += delta
		a.p += a.d * 3700.0 * delta
		if a.t > 5.0:
			aviones.remove_at(i)
	for i in range(_bombas.size() - 1, -1, -1):
		_bombas[i].t -= delta
		if _bombas[i].t <= 0.0:
			var p: Vector2 = _bombas[i].p
			_bombas.remove_at(i)
			op.explotar(p, 250.0, 420.0, true)
			if _bombas.size() % 3 == 0:
				op.estallido.soltar_onda(p, 1300.0, 0.0)
			if randf() < 0.55:
				op.hogueras.prender(p + Vector2(randf_range(-60, 60), randf_range(-60, 60)), randf_range(24.0, 66.0), randf_range(12.0, 40.0))
	op.principal.sonido.lazo("b_helice", clampf(1.25 - cerca / 2600.0, 0.0, 1.0), delta)
	queue_redraw()
	_sombras.queue_redraw()

func _ametrallar(n: Dictionary, delta: float) -> void:
	var d := Vector2.from_angle(n.g)
	n.tiro -= delta
	n.cohete -= delta
	var morro: Vector2 = n.p + d * 190.0
	if n.tiro <= 0.0:
		n.tiro = 0.045
		var suelo: Vector2 = n.p + d * randf_range(560.0, 760.0) + d.orthogonal() * randf_range(-46.0, 46.0)
		op.marea.golpear(suelo, suelo, 34.0, 60.0, 6)
		op.fuego.trazo(morro, suelo, 11.0, 0.10, Color(1.0, 0.72, 0.36, 0.95))
		op.fuego.soltar(morro, Vector2.ZERO, 26.0, 0.0, 0.05, Color(1.0, 0.75, 0.42, 0.9), op.fuego.BRILLO)
		op.impactos.bala(suelo, d, 1.7)
		op.sonido("rafaga", -7.0 - clampf(n.p.distance_to(op.tanque.position) / 260.0, 0.0, 10.0), 0.78)
		if randf() < 0.3:
			op.atmosfera.destello(morro, 420.0, Color(1.0, 0.86, 0.62, 0.5), 0.07, 0.0)
	if n.cohete <= 0.0:
		n.cohete = 0.30
		for lado: float in [-1.0, 1.0]:
			var sale: Vector2 = n.p + d.orthogonal() * lado * 46.0
			cohetes.append({"a": sale, "p": sale, "b": n.p + d * randf_range(820.0, 1080.0) + d.orthogonal() * (lado * 90.0 + randf_range(-70, 70)), "t": 0.0, "dura": randf_range(0.42, 0.55)})
		op.sonido("cohete", -5.0 - clampf(n.p.distance_to(op.tanque.position) / 300.0, 0.0, 10.0))

func _dibujar_sombras() -> void:
	var casco := Datos.arte("fi_helicoptero_solo")
	var t := Vector2(422.0, 422.0 * casco.get_height() / casco.get_width())
	for n in naves:
		if n.t > 0.0:
			_sombras.draw_set_transform(n.p + ALTURA, n.g, Vector2.ONE)
			_sombras.draw_texture_rect(casco, Rect2(-t * Vector2(0.693, 0.39), t), false, Color(0, 0, 0, 0.36))
			_sombras.draw_texture_rect(Datos.arte("disco"), Rect2(-212, -212, 424, 424), false, Color(0, 0, 0, 0.13))
	for a in aviones:
		# Ala recta y dos motores atrás: la sombra cruza antes que el ruido.
		_sombras.draw_set_transform(a.p, a.d.angle(), Vector2.ONE * 1.5)
		var negro := Color(0, 0, 0, 0.42)
		_sombras.draw_colored_polygon(PackedVector2Array(AVION), negro)
	_sombras.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _dibujar() -> void:
	var casco := Datos.arte("fi_helicoptero_solo")
	var rotor := Datos.arte("rotor")
	var t := Vector2(456.0, 456.0 * casco.get_height() / casco.get_width())
	for n in naves:
		if n.t <= 0.0:
			continue
		# Al virar se inclina: se estrecha y enseña un costado.
		var echa: float = 1.0 - 0.16 * absf(n.lado)
		var d := Vector2.from_angle(n.g)
		draw_set_transform(n.p, n.g, Vector2(1.0, echa))
		draw_texture_rect(casco, Rect2(-t * Vector2(0.693, 0.39), t), false, Color(0.96, 0.95, 0.92))
		for i in 2:
			draw_set_transform(n.p - d.orthogonal() * n.lado * 9.0, _pala * (1.0 if i == 0 else 0.73) + i * 0.7, Vector2(1.0, echa))
			draw_texture_rect(rotor, Rect2(-232, -232, 464, 464), false, Color(1, 1, 1, 0.9 if i == 0 else 0.45))
		draw_set_transform(n.p, n.g, Vector2.ONE)
		if fmod(op.tiempo, 1.0) < 0.12:
			Trazo.halo(self, Vector2(-250, 0), 34.0, Color(1.0, 0.25, 0.15, 0.9))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
