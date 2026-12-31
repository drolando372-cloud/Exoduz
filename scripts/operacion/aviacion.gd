# Lo que pasa por encima: helicópteros que entran, ametrallan y se van sin frenar, y el avión
# que solo se ve por su sombra y por lo que deja caer.
extends Node2D

const ALTURA := Vector2(150, 210)
# El casco mide 15 m de verdad en tierra; en vuelo, siempre a la misma altura, se ve algo mayor.
const POSADO := 384.0 / 456.0
var op: Node
# {a, b, c, d: curva; t: cuánto lleva; dura; p, g, lado: inclinación; tiro, cohete}
var naves: Array[Dictionary] = []
var aviones: Array[Dictionary] = []
# Los de carga: bajan, esperan con las palas girando y vuelven a subir. alto: 1 en vuelo, 0 en tierra.
var cargueros: Array[Dictionary] = []
var _bombas: Array[Dictionary] = []
var _rafaga_a10: Array[Dictionary] = []
var _geranes: Array[Dictionary] = []
var _humos_tacticos: Array[Dictionary] = []
var _sonidos_prog: Array[Dictionary] = []
var _pala := 0.0
var _sombras: Node2D
var _tex_geran: Texture2D
var _tex_termo: Texture2D
var _mat_add: CanvasItemMaterial

func preparar(sombras: Node2D) -> void:
	_sombras = sombras
	_sombras.draw.connect(_dibujar_sombras)
	draw.connect(_dibujar)
	if ResourceLoader.exists("res://arte/apoyos/geran_3.png"):
		_tex_geran = load("res://arte/apoyos/geran_3.png")
	if ResourceLoader.exists("res://arte/apoyos/vfx_termobarica_4x4.jpg"):
		_tex_termo = load("res://arte/apoyos/vfx_termobarica_4x4.jpg")
	_mat_add = CanvasItemMaterial.new()
	_mat_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

# Pareja en escalón: entra por un lado, recorre la horda de punta a punta y sale por el otro.
func pasada(centro: Vector2, este: bool) -> void:
	centro = _al_monton(centro, 260.0)
	var s := 1.0 if este else -1.0
	for i in 2:
		var fuera := Vector2(-s * i * 330.0, i * 210.0)
		naves.append({"a": centro + Vector2(-2900.0 * s, 1500.0) + fuera, "b": centro + Vector2(-1500.0 * s, -250.0) + fuera, "c": centro + Vector2(700.0 * s, -520.0) + fuera, "d": centro + Vector2(3300.0 * s, -1500.0) + fuera, "t": -0.35 * i, "dura": 6.6, "p": centro + Vector2(-2900.0 * s, 1500.0), "g": 0.0, "lado": 0.0, "tiro": 0.0, "cohete": 0.0, "va": Vector2(s, 0)})

func traer(sitio: Vector2, desde: Vector2, tarda: float, giro: float) -> Dictionary:
	var n := {"de": desde, "a": sitio, "p": desde, "t": 0.0, "dura": tarda, "g": (sitio - desde).angle(), "giro": giro, "alto": 1.0, "baja": true, "vivo": true}
	cargueros.append(n)
	return n

func llevar(n: Dictionary, hacia: Vector2) -> void:
	n.de = n.p
	n.a = hacia
	n.t = 0.0
	n.dura = 8.0
	n.baja = false

func _cargar(delta: float) -> float:
	var cerca := INF
	for i in range(cargueros.size() - 1, -1, -1):
		var n := cargueros[i]
		n.t += delta
		var k := clampf(n.t / n.dura, 0.0, 1.0)
		if n.baja:
			n.p = (n.de as Vector2).lerp(n.a, 1.0 - pow(1.0 - minf(1.0, k / 0.72), 2.6))
			n.alto = 1.0 - smoothstep(0.55, 1.0, k)
			n.g = lerp_angle(n.g, n.giro, smoothstep(0.45, 0.85, k) * 0.12)
		else:
			n.alto = smoothstep(0.0, 0.45, k)
			n.p = (n.de as Vector2).lerp(n.a, pow(maxf(0.0, k - 0.18) / 0.82, 2.2))
			n.g = lerp_angle(n.g, (n.a - n.de).angle(), smoothstep(0.1, 0.5, k) * 0.07)
			if k >= 1.0:
				cargueros.remove_at(i)
				continue
		cerca = minf(cerca, n.p.distance_to(op.tanque.position))
		# El rotor levanta el polvo en un anillo, más fuerte cuanto más bajo.
		var sopla: float = (1.0 - n.alto) * (1.0 if k < 1.0 else 0.16)
		if randf() < sopla * delta * 60.0:
			for j in op.tantas(4.0):
				var a := Vector2.from_angle(randf() * TAU)
				op.humo.soltar(n.p + a * randf_range(150.0, 330.0), a * randf_range(160.0, 420.0) + a.orthogonal() * 90.0, 46.0, 110.0, randf_range(1.0, 2.2), Color(0.66, 0.56, 0.43, 0.34))
	return cerca

# Atacan donde está la horda, no un punto del papel. `libra`: a qué distancia respetan a los nuestros.
func _al_monton(centro: Vector2, libra: float) -> Vector2:
	var p: Vector2 = op.marea.monton(centro, 1500.0, libra, op.en_pie) if op.abierto else Vector2.INF
	return p if p != Vector2.INF else centro

# Una hilera de bombas de oeste a este, o al revés, por donde vienen más.
func bombardeo(centro: Vector2, este: bool) -> void:
	var d := Vector2(1.0 if este else -1.0, randf_range(-0.10, 0.10)).normalized()
	centro = _al_monton(centro, 620.0)
	op.sonido("avion", 3.0)
	aviones.append({"p": centro - d * 8800.0, "d": d, "t": 0.0})
	for i in 7:
		_bombas.append({"p": centro + d * (i - 3) * 250.0 + Vector2(randf_range(-50, 50), randf_range(-70, 70)), "t": 2.35 + i * 0.085})

# Bote de humo táctico rojo/naranja apagado arrastrado por el viento (Artillería 155 mm).
func marcar_humo_tactico(centro: Vector2, dura: float = 4.2) -> void:
	_humos_tacticos.append({"p": centro, "t": dura})

# Salva de 3 drones rusos pesados «Geran-3» a reacción (ojiva 90 kg HE/termobárica).
func salva_geran3(centro: Vector2) -> void:
	var blancos: Array[Vector2] = []
	for c: Dictionary in op.colosos.lista:
		if (c.p as Vector2).distance_to(centro) < 520.0:
			blancos.append(c.p)
	for g: Dictionary in op.especiales:
		if g.tipo == "grieta" and g.vivo and (g.p as Vector2).distance_to(centro) < 560.0:
			blancos.append(g.p)
	for i in 3:
		var destino: Vector2 = blancos[i] if i < blancos.size() else (centro + Vector2.from_angle(i * TAU / 3.0 + randf_range(-0.35, 0.35)) * randf_range(55.0, 155.0))
		var ang := randf_range(-0.35, 0.35)
		var dir := Vector2.from_angle(ang)
		var desde := destino - dir * 3200.0
		_geranes.append({
			"de": desde, "a": destino, "p": desde, "d": dir,
			"t": -0.38 * i, "dura": 2.35, "sonado": false
		})
	_sonidos_prog.append({"nombre": "geran_turbina_loop", "t": 0.05, "vol": -2.0, "tono": 1.18})
	_sonidos_prog.append({"nombre": "geran_turbina_loop", "t": 0.85, "vol": 0.0, "tono": 0.84})

# Pasada normal del A-10 sobre el objetivo marcado por el jugador: ráfaga de cañón GAU-8 30 mm
# con desfase acústico supersónico obligatorio (impactos primero en 0.0 s, BRRRRRRT 0.45 s después).
func pasada_a10(centro: Vector2, este: bool = true) -> void:
	var d := Vector2(1.0 if este else -1.0, randf_range(-0.06, 0.06)).normalized()
	aviones.append({"p": centro - d * 8600.0, "d": d, "t": 0.0})
	var n := 18
	for i in n:
		var avance := (i - (n - 1) * 0.5) * 72.0
		var p := centro + d * avance + d.orthogonal() * randf_range(-24.0, 24.0)
		_rafaga_a10.append({"p": p, "d": d, "t": 2.15 + i * 0.038, "n": i})
	_sonidos_prog.append({"nombre": "a10_impactos", "t": 2.15, "vol": 1.5, "tono": 1.0})
	_sonidos_prog.append({"nombre": "a10_brrrt", "t": 2.60, "vol": 2.5, "tono": 1.0})

func avanzar(delta: float) -> void:
	_pala += delta * 23.0
	var cerca := _cargar(delta)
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
			op.explotar(p, 250.0, 420.0, true, {}, Vector2.INF, 3, false, 330.0)
			if _bombas.size() % 3 == 0:
				op.estallido.soltar_onda(p, 1300.0, 0.0)
			if randf() < 0.55:
				op.hogueras.prender(p + Vector2(randf_range(-60, 60), randf_range(-60, 60)), randf_range(24.0, 66.0), randf_range(12.0, 40.0))
	for i in range(_rafaga_a10.size() - 1, -1, -1):
		_rafaga_a10[i].t -= delta
		if _rafaga_a10[i].t <= 0.0:
			var r := _rafaga_a10[i]
			_rafaga_a10.remove_at(i)
			var p: Vector2 = r.p
			var d: Vector2 = r.d
			var origen: Vector2 = p - d * 680.0 - ALTURA * 1.4
			op.fuego.trazo(origen, p, 8.0, 0.06, Color(1.0, 0.80, 0.42, 0.92))
			op.impactos.bala(p, d, 2.2)
			op.explotar(p, 148.0, 310.0, true, {}, origen, 4, false, 205.0, true)
			if int(r.n) % 6 == 0:
				op.estallido.soltar_onda(p, 980.0, 0.0)
			op.humo.soltar(p, d * 80.0 + Vector2(0, -45.0), 28.0, 96.0, randf_range(1.6, 2.8), Color(0.42, 0.36, 0.30, 0.42))
	for i in range(_geranes.size() - 1, -1, -1):
		var g: Dictionary = _geranes[i]
		g.t = float(g.t) + delta
		if float(g.t) < 0.0:
			continue
		var k: float = clampf(float(g.t) / float(g.dura), 0.0, 1.0)
		var curva: float = pow(k, 1.22)
		g.p = (g.de as Vector2).lerp(g.a as Vector2, curva)
		if randf() < delta * 28.0:
			var dir_g: Vector2 = g.d
			op.humo.soltar(g.p - dir_g * 44.0, -dir_g * 90.0 + Vector2(0, -14.0), 10.0, 26.0, 0.45, Color(0.28, 0.27, 0.26, 0.36))
		if k >= 1.0:
			var imp: Vector2 = g.a
			_geranes.remove_at(i)
			# Ojiva pesada rusa de 90 kg HE/termobárica (~1.2x largo IS-2).
			op.explotar(imp, 210.0, 620.0, true, {}, imp - (g.d as Vector2) * 200.0, 5, false, 280.0, true)
			op.estallido.soltar_onda(imp, 1450.0, 0.0)
			op.principal.sonido.sonar_apoyo("geran_impacto_termobarico", 2.0, randf_range(0.95, 1.05))
			op.sacudida = maxf(op.sacudida, 26.0)
			_soltar_termobarica(imp)
	for i in range(_humos_tacticos.size() - 1, -1, -1):
		var h := _humos_tacticos[i]
		h.t -= delta
		if randf() < delta * 18.0:
			op.humo.soltar(h.p + Vector2(randf_range(-10, 10), randf_range(-10, 10)), Vector2(randf_range(35, 70), randf_range(-55, -25)), 18.0, 68.0, randf_range(1.6, 2.8), Color(0.76, 0.26, 0.16, 0.46))
		if h.t <= 0.0:
			_humos_tacticos.remove_at(i)
	for i in range(_sonidos_prog.size() - 1, -1, -1):
		_sonidos_prog[i].t -= delta
		if _sonidos_prog[i].t <= 0.0:
			var s := _sonidos_prog[i]
			_sonidos_prog.remove_at(i)
			op.principal.sonido.sonar_apoyo(str(s.nombre), float(s.vol), float(s.tono))
	op.principal.sonido.lazo("b_helice", clampf(1.25 - cerca / 2600.0, 0.0, 1.0), delta)
	queue_redraw()
	_sombras.queue_redraw()

func _soltar_termobarica(donde: Vector2) -> void:
	if _tex_termo == null:
		return
	var spr := Sprite2D.new()
	spr.texture = _tex_termo
	spr.hframes = 4
	spr.vframes = 4
	spr.frame = 0
	spr.position = donde
	spr.rotation = randf() * TAU
	spr.scale = Vector2.ONE * 1.45
	spr.material = _mat_add
	add_child(spr)
	var tw := create_tween()
	tw.tween_property(spr, "frame", 15, 0.82)
	tw.parallel().tween_property(spr, "modulate:a", 0.0, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(spr.queue_free)

func _ametrallar(n: Dictionary, delta: float) -> void:
	var d := Vector2.from_angle(n.g)
	n.tiro -= delta
	# Dos ametralladoras pesadas, una por costado, en ráfagas largas: el suelo se abre en dos
	# hileras que avanzan con la nave.
	n.cohete += delta
	if fmod(n.cohete, 1.15) > 0.86:
		return
	var morro: Vector2 = n.p + d * 120.0
	while n.tiro <= 0.0:
		n.tiro += 0.032
		n["costado"] = -float(n.get("costado", 1.0))
		morro = n.p + d * 120.0 + d.orthogonal() * 40.0 * float(n.costado)
		var suelo: Vector2 = n.p + d * randf_range(600.0, 720.0) + d.orthogonal() * (52.0 * float(n.costado) + randfn(0.0, 13.0))
		op.marea.golpear(suelo - d * 26.0, suelo + d * 26.0, 21.0, 95.0, 4)
		op.colosos.golpear(suelo, suelo, 6.0, 26.0, 2, n.p)
		op.fuego.trazo(morro.lerp(suelo, randf_range(0.0, 0.5)), suelo, 9.0, 0.06, Color(1.0, 0.66, 0.30, 1.0))
		op.fuego.soltar(morro, Vector2.ZERO, 26.0, 0.0, 0.05, Color(1.0, 0.75, 0.42, 0.9), op.fuego.BRILLO)
		op.impactos.bala(suelo, d, 1.7)
		if randf() < 0.55:
			op.sonido("rafaga", -6.0 - clampf(n.p.distance_to(op.tanque.position) / 260.0, 0.0, 10.0), randf_range(0.66, 0.72))
		if randf() < 0.18:
			op.atmosfera.destello(morro, 420.0, Color(1.0, 0.80, 0.52, 0.4), 0.08, 0.0)

func _dibujar_sombras() -> void:
	var casco := Datos.arte("fi_helicoptero_solo")
	var t := Vector2(422.0, 422.0 * casco.get_height() / casco.get_width())
	for n in naves:
		if n.t > 0.0:
			_sombras.draw_set_transform(n.p + ALTURA, n.g, Vector2.ONE)
			_sombras.draw_texture_rect(casco, Rect2(-t * Vector2(0.693, 0.39), t), false, Color(0, 0, 0, 0.36))
			_sombras.draw_texture_rect(Datos.arte("disco"), Rect2(-212, -212, 424, 424), false, Color(0, 0, 0, 0.13))
	var g := t * (456.0 * POSADO / 422.0)
	for n in cargueros:
		_sombras.draw_set_transform(n.p + ALTURA * n.alto + Vector2(18, 26), n.g, Vector2.ONE)
		_sombras.draw_texture_rect(casco, Rect2(-g * Vector2(0.693, 0.39), g), false, Color(0, 0, 0, lerpf(0.55, 0.34, n.alto)))
		_sombras.draw_texture_rect(Datos.arte("disco"), Rect2(-195, -195, 390, 390), false, Color(0, 0, 0, 0.14))
	for a in aviones:
		# Ala recta y dos motores atrás: la sombra cruza antes que el ruido.
		_sombras.draw_set_transform(a.p, a.d.angle(), Vector2.ONE * 1.25)
		_sombras.draw_texture_rect(Datos.arte("alto_avion"), Rect2(-211, -227, 422, 454), false, Color(0, 0, 0, 0.42))
	if _tex_geran != null:
		for dr: Dictionary in _geranes:
			if float(dr.t) < 0.0:
				continue
			var k: float = clampf(float(dr.t) / float(dr.dura), 0.0, 1.0)
			var alto: float = 1.0 - smoothstep(0.55, 1.0, k)
			_sombras.draw_set_transform((dr.p as Vector2) + ALTURA * 0.65 * alto, (dr.d as Vector2).angle(), Vector2.ONE * lerpf(0.85, 0.92, 1.0 - alto))
			_sombras.draw_texture_rect(_tex_geran, Rect2(-52, -52, 104, 104), false, Color(0, 0, 0, 0.35))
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
	for n in cargueros:
		var crece: float = POSADO * (1.0 + 0.16 * n.alto)
		draw_set_transform(n.p, n.g, Vector2.ONE * crece)
		draw_texture_rect(casco, Rect2(-t * Vector2(0.693, 0.39), t), false, Color(0.93, 0.92, 0.88))
		for i in 2:
			draw_set_transform(n.p, _pala * (1.0 if i == 0 else 0.73) + i * 0.7, Vector2.ONE * crece)
			draw_texture_rect(rotor, Rect2(-232, -232, 464, 464), false, Color(1, 1, 1, 0.85 if i == 0 else 0.4))
	for a in aviones:
		# Muy por encima: su sombra va lejos de él.
		draw_set_transform(a.p - ALTURA * 1.6, a.d.angle(), Vector2.ONE * 1.45)
		draw_texture_rect(Datos.arte("alto_avion"), Rect2(-211, -227, 422, 454), false)
	if _tex_geran != null:
		for dr: Dictionary in _geranes:
			if float(dr.t) < 0.0:
				continue
			var k: float = clampf(float(dr.t) / float(dr.dura), 0.0, 1.0)
			var esc: float = lerpf(1.25, 0.90, smoothstep(0.55, 1.0, k))
			draw_set_transform(dr.p as Vector2, (dr.d as Vector2).angle(), Vector2.ONE * esc)
			draw_texture_rect(_tex_geran, Rect2(-52, -52, 104, 104), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
