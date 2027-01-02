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
var _uavs_activos: Array[Dictionary] = []
var _jammers_activos: Array[Dictionary] = []
var _mq9s: Array[Dictionary] = []
var _hellfires: Array[Dictionary] = []
var _racimos: Array[Dictionary] = []
var _submuniciones: Array[Dictionary] = []
var _fab3000s: Array[Dictionary] = []
var _antibunkers: Array[Dictionary] = []
var _hipersonicos: Array[Dictionary] = []
var _humos_tacticos: Array[Dictionary] = []
var _sonidos_prog: Array[Dictionary] = []
var _nukes_prog: Array[Dictionary] = []
var _ondas_nuke: Array[Dictionary] = []
var _zonas_rad: Array[Dictionary] = []
var _pala := 0.0
var _sombras: Node2D
var _tex_geran: Texture2D
var _tex_uav: Texture2D
var _tex_jammer: Texture2D
var _tex_mq9: Texture2D
var _tex_cbu: Texture2D
var _tex_fab3000: Texture2D
var _tex_fab500: Texture2D
var _tex_hipersonico: Texture2D
var _tex_termo: Texture2D
var _tex_artilleria: Texture2D
var _tex_nuclear: Texture2D
var _tex_nube_suave: Texture2D
var _tex_brillo_suave: Texture2D
var _tex_aro_suave: Texture2D
var _mat_add: CanvasItemMaterial

func _crear_texturas_suaves() -> void:
	var img_n := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	var img_b := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			var dx: float = (float(x) - 47.5) / 47.5
			var dy: float = (float(y) - 47.5) / 47.5
			var r2: float = dx * dx + dy * dy
			var an: float = pow(maxf(0.0, 1.0 - r2), 2.1)
			var ab: float = exp(-r2 * 4.2) * maxf(0.0, 1.0 - r2)
			img_n.set_pixel(x, y, Color(1.0, 1.0, 1.0, an))
			img_b.set_pixel(x, y, Color(1.0, 1.0, 1.0, ab))
	_tex_nube_suave = ImageTexture.create_from_image(img_n)
	_tex_brillo_suave = ImageTexture.create_from_image(img_b)
	var img_a := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var dx: float = (float(x) - 63.5) / 63.5
			var dy: float = (float(y) - 63.5) / 63.5
			var r: float = sqrt(dx * dx + dy * dy)
			var band: float = exp(-pow((r - 0.86) / 0.085, 2.0)) * (1.0 if r <= 1.0 else 0.0)
			img_a.set_pixel(x, y, Color(1.0, 1.0, 1.0, band))
	_tex_aro_suave = ImageTexture.create_from_image(img_a)

func preparar(sombras: Node2D) -> void:
	z_index = 95
	_sombras = sombras
	_sombras.draw.connect(_dibujar_sombras)
	draw.connect(_dibujar)
	_crear_texturas_suaves()
	if ResourceLoader.exists("res://arte/apoyos/geran_3.png"):
		_tex_geran = load("res://arte/apoyos/geran_3.png")
	if ResourceLoader.exists("res://arte/apoyos/uav_recon.png"):
		_tex_uav = load("res://arte/apoyos/uav_recon.png")
	if ResourceLoader.exists("res://arte/apoyos/jammer_zona.png"):
		_tex_jammer = load("res://arte/apoyos/jammer_zona.png")
	if ResourceLoader.exists("res://arte/apoyos/ucav_mq9_reaper.png"):
		_tex_mq9 = load("res://arte/apoyos/ucav_mq9_reaper.png")
	if ResourceLoader.exists("res://arte/apoyos/cbu_105_racimo.png"):
		_tex_cbu = load("res://arte/apoyos/cbu_105_racimo.png")
	if ResourceLoader.exists("res://arte/apoyos/fab_3000.png"):
		_tex_fab3000 = load("res://arte/apoyos/fab_3000.png")
	if ResourceLoader.exists("res://arte/apoyos/fab_500.png"):
		_tex_fab500 = load("res://arte/apoyos/fab_500.png")
	if ResourceLoader.exists("res://arte/apoyos/misil_hipersonico.png"):
		_tex_hipersonico = load("res://arte/apoyos/misil_hipersonico.png")
	if ResourceLoader.exists("res://arte/apoyos/vfx_termobarica_4x4.jpg"):
		_tex_termo = load("res://arte/apoyos/vfx_termobarica_4x4.jpg")
	if ResourceLoader.exists("res://arte/apoyos/vfx_artilleria_4x4.jpg"):
		_tex_artilleria = load("res://arte/apoyos/vfx_artilleria_4x4.jpg")
	if ResourceLoader.exists("res://arte/apoyos/vfx_nuclear_4x4.jpg"):
		_tex_nuclear = load("res://arte/apoyos/vfx_nuclear_4x4.jpg")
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

# Salva de 3 drones rusos pesados «Geran-3» (Sección 2.2: ETA 4.0 s, letal 10–12 m, onda 18–22 m, 650–800 HP).
func salva_geran3(centro: Vector2) -> void:
	var blancos: Array[Vector2] = []
	for u_e: Node2D in op.unidades.lista:
		if is_instance_valid(u_e) and not u_e.caido and u_e.agoniza < 0.0 and u_e.bando == "enemigo":
			if u_e.position.distance_to(centro) < 480.0:
				blancos.append(u_e.position)
	for i in 3:
		var destino: Vector2 = blancos[i] if i < blancos.size() else (centro + Vector2.from_angle(i * TAU / 3.0 + randf_range(-0.3, 0.3)) * randf_range(55.0, 145.0))
		var ang := randf_range(-0.35, 0.35)
		var dir := Vector2.from_angle(ang)
		var desde := destino - dir * 4400.0
		# BUG-09: Nodo + Marker2D de tobera trasera exactamente en el eje -X del fuselaje (+X adelante).
		var piv := Node2D.new()
		piv.position = desde
		piv.rotation = dir.angle()
		var tobera := Marker2D.new()
		tobera.name = "Tobera"
		tobera.position = Vector2(-44.0, 0.0)
		piv.add_child(tobera)
		add_child(piv)
		_geranes.append({
			"de": desde, "a": destino, "p": desde, "d": dir,
			"t": -2.5 - 0.35 * i, "dura": 4.0, "nodo": piv, "tobera": tobera
		})
	_sonidos_prog.append({"nombre": "geran_turbina", "t": 3.7, "vol": -1.0, "tono": 1.14, "p": centro, "doppler": 0.14})
	_sonidos_prog.append({"nombre": "geran_turbina", "t": 5.1, "vol": 1.0, "tono": 0.88, "p": centro, "doppler": -0.12})

# UAV Reconocimiento (Sección 2.2: Rango 260 m, ETA 2.0 s, Radio revelado 90 m = 2304 px durante 25 s).
func desplegar_uav(centro: Vector2) -> void:
	var dir_in: Vector2 = (centro - op.tanque.position).normalized() if centro.distance_to(op.tanque.position) > 20.0 else Vector2.RIGHT
	var p_orb: Vector2 = centro + Vector2(520.0, 0.0)
	var desde: Vector2 = p_orb - dir_in * 2600.0
	_uavs_activos.append({
		"centro": centro, "de": desde, "p": desde, "g": dir_in.angle(),
		"eta": 2.0, "t": 0.0, "dura": 25.0, "ang": 0.0, "radio": 2304.0,
		"en_orbita": false, "pulso_motor": 0.2
	})
	op.principal.sonido.sonar_apoyo_pos("uav_motor", centro, op.tanque.position, -2.0, 1.05, 0.08)

# Domo EW / Jammer de Zona (Sección 2.2: Rango 140 m, ETA 2.0 s, Burbuja 30 m = 768 px durante 20 s).
# Domo EW (BUG-22): baja colgado del paracaídas con la sombra acercándose, suelta la campana al tocar
# suelo y despliega los mástiles. Interfiere desde que toca.
const JAMMER_BAJA := 2.0
const JAMMER_MASTIL := 0.9
func desplegar_jammer(centro: Vector2) -> void:
	_jammers_activos.append({
		"p": centro, "pos_vuelo": centro, "g": randf_range(-0.5, 0.5), "fase_viento": randf() * TAU,
		"eta": JAMMER_BAJA, "t": 0.0, "dura": 20.0, "radio": 768.0, "activo": false, "pulso": 0.0
	})

func _altura_jammer(j: Dictionary) -> float:
	return 0.0 if bool(j.activo) else 1.0 - clampf(float(j.t) / float(j.eta), 0.0, 1.0)

func _sombras_jammer() -> void:
	if _tex_jammer == null:
		return
	for j: Dictionary in _jammers_activos:
		var alto: float = _altura_jammer(j)
		# La sombra corre hacia el punto de caída a medida que pierde altura.
		if alto > 0.0:
			var ps: Vector2 = (j.pos_vuelo as Vector2) + ALTURA * 2.1 * alto
			_sombras.draw_set_transform(ps, float(j.g), Vector2.ONE)
			_sombras.draw_texture_rect(_tex_nube_suave, Rect2(-Vector2.ONE * 92.0, Vector2.ONE * 184.0), false, Color(0, 0, 0, lerpf(0.72, 0.30, alto)))
		else:
			_sombras.draw_set_transform((j.p as Vector2) + Vector2(7, 10), float(j.g), Vector2.ONE)
			_sombras.draw_texture_rect(_tex_jammer, Rect2(-38, -38, 76, 76), false, Color(0, 0, 0, 0.45))

func _dibujar_jammers() -> void:
	for j: Dictionary in _jammers_activos:
		var alto: float = _altura_jammer(j)
		var p: Vector2 = j.pos_vuelo as Vector2
		var g: float = float(j.g)
		if alto <= 0.0:
			_mastiles(j)
		draw_set_transform(p, g, Vector2.ONE * (1.0 + 0.55 * alto))
		draw_texture_rect(_tex_jammer, Rect2(-38, -38, 76, 76), false)
		if alto > 0.0:
			# Cordaje y campana, por encima de la carga y mecidos por el viento.
			var mece: Vector2 = Vector2(sin(float(j.t) * 2.6 + float(j.fase_viento)), cos(float(j.t) * 2.1)) * 11.0
			var abre: float = smoothstep(0.0, 0.22, 1.0 - alto)
			var lado: float = 78.0 * (1.0 + 0.45 * alto) * lerpf(0.35, 1.0, abre) * (1.0 + 0.03 * sin(float(j.t) * 9.0))
			draw_set_transform(p, 0.0, Vector2.ONE)
			for i in 8:
				var d: Vector2 = Vector2.from_angle(i * TAU / 8.0 + g)
				draw_line(d * 20.0, mece + d * lado * 0.9, Color(0.12, 0.12, 0.10, 0.55), 1.4)
			draw_set_transform(p + mece, g + 0.08 * sin(float(j.t) * 1.7), Vector2.ONE)
			draw_texture_rect(PARACAIDAS, Rect2(-Vector2.ONE * lado, Vector2.ONE * lado * 2.0), false, Color(1, 1, 1, 0.94))
		else:
			# Campana suelta: se arruga, se la lleva el viento y desaparece.
			var ido: float = float(j.t) / 1.6
			if ido < 1.0:
				draw_set_transform(p + Vector2(150.0, 62.0) * ease(ido, 0.6), g + ido * 0.7, Vector2(1.0 - 0.45 * ido, 0.82 - 0.50 * ido))
				draw_texture_rect(PARACAIDAS, Rect2(-78, -78, 156, 156), false, Color(0.86, 0.86, 0.84, 0.94 * (1.0 - ido * ido)))
			var r_j: float = float(j.radio) * smoothstep(0.0, 1.0, float(j.t) / JAMMER_MASTIL)
			var onda: float = fposmod(float(j.pulso) * 0.65, 1.0)
			draw_set_transform(p, 0.0, Vector2.ONE)
			Trazo.arco(self, Vector2.ZERO, r_j, 0.0, TAU, Color(0.52, 0.78, 0.86, 0.24), 2.2)
			Trazo.arco(self, Vector2.ZERO, r_j * onda, 0.0, TAU, Color(0.68, 0.88, 0.94, 0.26 * (1.0 - onda)), 1.8)

# Tres patas y tres antenas telescópicas que salen de la caja al tocar suelo.
func _mastiles(j: Dictionary) -> void:
	var sale: float = ease(clampf(float(j.t) / JAMMER_MASTIL, 0.0, 1.0), 0.45)
	draw_set_transform(j.p as Vector2, float(j.g), Vector2.ONE)
	for i in 3:
		var d: Vector2 = Vector2.from_angle(i * TAU / 3.0 + 0.5)
		var pie: Vector2 = d * (22.0 + 34.0 * sale)
		draw_line(d * 16.0, pie, Color(0.16, 0.17, 0.15), 5.0)
		Trazo.disco(self, pie, 4.5, Color(0.22, 0.23, 0.20))
		var a: Vector2 = Vector2.from_angle(i * TAU / 3.0 + 0.5 + PI / 3.0)
		var fin: Vector2 = a * (18.0 + 50.0 * sale)
		draw_line(a * 14.0, a * (18.0 + 26.0 * sale), Color(0.34, 0.36, 0.31), 3.6)
		draw_line(a * (18.0 + 26.0 * sale), fin, Color(0.50, 0.52, 0.46), 2.0)
		draw_line(fin - a.orthogonal() * 8.0 * sale, fin + a.orthogonal() * 8.0 * sale, Color(0.56, 0.58, 0.52), 2.0)

# Por dónde entra lo que viene del borde del mapa, del lado de `hacia`.
func _borde(centro: Vector2, hacia: Vector2, tope: float) -> Vector2:
	var d: Vector2 = hacia.normalized() if hacia.length() > 0.01 else Vector2.LEFT
	var mapa := Rect2(0.0, 0.0, op.mundo.largo, op.mundo.alto)
	var paso: float = 1200.0
	while paso < tope and mapa.has_point(centro + d * paso):
		paso += 200.0
	return centro + d * paso

func _vehiculos_enemigos(centro: Vector2, radio: float) -> Array[Node2D]:
	var lista: Array[Node2D] = []
	for u: Node2D in op.unidades.lista:
		if is_instance_valid(u) and not u.caido and u.agoniza < 0.0 and u.bando == "enemigo" and not u.ficha.has("gente"):
			if u.position.distance_to(centro) <= radio:
				lista.append(u)
	return lista

# UCAV MQ-9 Reaper (Sección 3.3): rango 340 m, ETA 3.5 s, órbita de 45 m durante 24 s,
# caza a 95 m y hasta 4 AGM-114 de 680 HP HEAT, uno cada 3.5 s.
const MQ9_ETA := 6.0
const MQ9_DURA := 24.0
const MQ9_ORBITA := 45.0 * 25.6
const MQ9_CAZA := 95.0 * 25.6
const HELLFIRE_DANO := 680.0
const HELLFIRE_CADENCIA := 3.5
const HELLFIRE_TOPE := 4
const HELLFIRE := preload("res://arte/apoyos/agm114_hellfire.png")
const PARACAIDAS := preload("res://arte/apoyos/paracaidas.png")
func desplegar_mq9(centro: Vector2) -> void:
	var desde: Vector2 = _borde(centro, op.tanque.position - centro, 6500.0)
	# Se incorpora a la órbita por la tangente, girando a la izquierda.
	var ang: float = (desde - centro).angle() + 1.15
	_mq9s.append({
		"centro": centro, "de": desde, "p": desde, "g": (centro - desde).angle(), "fase": 0, "ang": ang,
		"t": 0.0, "lado": 0.0, "tiro": 0.8, "disparos": 0, "sale": Vector2.ZERO
	})

# AGM-114 de verdad: se descuelga del soporte, enciende el motor y trepa antes de caer sobre el techo.
func _lanzar_hellfire(m: Dictionary, u: Node2D) -> void:
	var lado: float = -1.0 if int(m.disparos) % 2 == 0 else 1.0
	m.disparos = int(m.disparos) + 1
	var va: Vector2 = Vector2.from_angle(float(m.g))
	var boca: Vector2 = (m.p as Vector2) + va.orthogonal() * lado * 62.0
	_hellfires.append({
		"de": boca, "p": boca, "u": u, "a": u.position, "g": float(m.g), "t": 0.0, "va": va, "lado": lado, "enciende": false,
		"dura": 0.28 + clampf(boca.distance_to(u.position) / 1500.0, 0.75, 1.7),
		"estela": VfxHibrido.estela(self, Color(0.88, 0.88, 0.86, 0.62), 9.0, 1.5)})

func _avanzar_mq9(delta: float) -> void:
	var oye: float = 0.0
	var doppler: float = 1.0
	for i in range(_mq9s.size() - 1, -1, -1):
		var m: Dictionary = _mq9s[i]
		m.t = float(m.t) + delta
		var c: Vector2 = m.centro as Vector2
		var antes: Vector2 = m.p as Vector2
		match int(m.fase):
			0:
				var k: float = clampf(float(m.t) / MQ9_ETA, 0.0, 1.0)
				m.p = (m.de as Vector2).lerp(c + Vector2.from_angle(float(m.ang)) * MQ9_ORBITA, k)
				if k >= 1.0:
					m.fase = 1
					m.t = 0.0
			1:
				m.ang = float(m.ang) + delta * 0.56
				m.p = c + Vector2.from_angle(float(m.ang)) * MQ9_ORBITA
				m.tiro = float(m.tiro) - delta
				if float(m.tiro) <= 0.0 and int(m.disparos) < HELLFIRE_TOPE:
					var blanco: Node2D = null
					var mejor: float = INF
					for u: Node2D in _vehiculos_enemigos(c, MQ9_CAZA):
						var ya: bool = _hellfires.any(func(h: Dictionary) -> bool: return is_same(h.u, u))
						var d: float = u.position.distance_to(m.p) + (4000.0 if ya else 0.0)
						if d < mejor:
							mejor = d
							blanco = u
					if blanco != null:
						m.tiro = HELLFIRE_CADENCIA
						_lanzar_hellfire(m, blanco)
				if float(m.t) >= MQ9_DURA:
					m.fase = 2
					m.t = 0.0
					m.sale = Vector2.from_angle(float(m.g)) * 900.0
			_:
				m.p = (m.p as Vector2) + (m.sale as Vector2) * delta * (1.0 + float(m.t) * 0.6)
				if float(m.t) > 7.0:
					_mq9s.remove_at(i)
					continue
		var va: Vector2 = (m.p as Vector2) - antes
		if va.length() > 0.05:
			m.g = lerp_angle(float(m.g), va.angle(), 1.0 - exp(-5.0 * delta))
		# En la órbita se recuesta hacia dentro; recto, nivela las alas.
		m.lado = move_toward(float(m.lado), 1.0 if int(m.fase) == 1 else 0.0, delta * 1.4)
		var dist: float = (m.p as Vector2).distance_to(op.tanque.position)
		var suena: float = clampf(1.0 - dist / 5200.0, 0.0, 1.0) * 0.75
		if suena > oye:
			oye = suena
			doppler = 1.0 - clampf((dist - antes.distance_to(op.tanque.position)) / maxf(delta, 0.001) / 340.0 / 25.6, -0.07, 0.07)
	op.principal.sonido.lazo("b_mq9", oye, delta, doppler)
	for i in range(_hellfires.size() - 1, -1, -1):
		var h: Dictionary = _hellfires[i]
		h.t = float(h.t) + delta
		if is_instance_valid(h.u) and not (h.u as Node2D).caido:
			h.a = (h.u as Node2D).position
		var va_h: Vector2 = h.va as Vector2
		var suelta: Vector2 = (h.de as Vector2) + va_h * 52.0 + va_h.orthogonal() * float(h.lado) * 16.0
		var antes: Vector2 = h.p as Vector2
		if float(h.t) < 0.28:
			h.p = (h.de as Vector2).lerp(suelta, ease(float(h.t) / 0.28, 0.6))
			continue
		if not bool(h.enciende):
			h.enciende = true
			op.fuego.soltar(h.p, -va_h * 60.0, 12.0, 30.0, 0.12, Color(1.0, 0.88, 0.66, 0.95))
			for q in 5:
				op.humo.soltar(h.p, -va_h * randf_range(60.0, 190.0) + Vector2(randf_range(-30, 30), randf_range(-30, 30)), 9.0, 34.0, randf_range(0.5, 1.0), Color(0.84, 0.84, 0.82, 0.42))
			op.principal.sonido.sonar_apoyo_pos("hellfire_lanzamiento", h.p, op.tanque.position, 1.0, randf_range(0.97, 1.04), 0.0)
		var k: float = clampf((float(h.t) - 0.28) / maxf(0.1, float(h.dura) - 0.28), 0.0, 1.0)
		var fin: Vector2 = h.a as Vector2
		var lejos: float = suelta.distance_to(fin)
		h.p = suelta.bezier_interpolate(suelta + va_h * lejos * 0.30, fin + (suelta - fin).normalized().rotated(0.35 * float(h.lado)) * lejos * 0.30, fin, pow(k, 1.45))
		if (h.p as Vector2).distance_to(antes) > 0.5:
			h.g = ((h.p as Vector2) - antes).angle()
			var cola: Vector2 = (h.p as Vector2) - Vector2.from_angle(float(h.g)) * 24.0
			(h.estela as VfxHibrido.Estela).alargar(cola)
			if randf() < delta * 30.0:
				op.humo.soltar(cola, Vector2(randf_range(-12, 12), randf_range(-12, 12)), 5.0, 19.0, randf_range(0.8, 1.4), Color(0.82, 0.82, 0.80, 0.26))
		if k >= 1.0:
			(h.estela as VfxHibrido.Estela).suelta = true
			_hellfires.remove_at(i)
			_detonar_hellfire(h)

func _detonar_hellfire(h: Dictionary) -> void:
	var p: Vector2 = h.a as Vector2
	# Ataque cenital: entra por el techo, no cuenta el blindaje frontal.
	if is_instance_valid(h.u) and not (h.u as Node2D).caido:
		(h.u as Node2D).herida(HELLFIRE_DANO)
	_chispazo_heat(p, 1.0, float(h.g))
	op.principal.sonido.sonar_apoyo_pos("hellfire_impacto", p, op.tanque.position, 3.0, randf_range(0.96, 1.04), 0.0)
	op.sacudida = maxf(op.sacudida, 11.0 * clampf(1.0 - p.distance_to(op.tanque.position) / 2600.0, 0.15, 1.0))

# Destello HEAT seco con chispas de metal: sin bola de fuego.
func _chispazo_heat(p: Vector2, fuerza: float, giro: float) -> void:
	op.impactos.chispa(p, 30.0 * fuerza)
	op.impactos.bala(p, Vector2.from_angle(giro), 2.4 * fuerza)
	op.fuego.soltar(p, Vector2.ZERO, 30.0 * fuerza, 74.0 * fuerza, 0.09, Color(1.0, 0.94, 0.80, 0.96))
	op.atmosfera.destello(p, 420.0 * fuerza, Color(1.0, 0.93, 0.80, 0.8), 0.10)
	for n in op.tantas(11.0 * fuerza):
		op.fuego.soltar(p, Vector2.from_angle(randf() * TAU) * randf_range(200.0, 560.0), randf_range(2.4, 4.4), 0.0, randf_range(0.14, 0.34), Color(1.0, 0.84, 0.50), op.fuego.CHISPA)
	for n in op.tantas(3.0 * fuerza):
		op.humo.soltar(p, Vector2(randf_range(-40, 40), -randf_range(20, 70)), 16.0, 46.0 * fuerza, randf_range(0.7, 1.3), Color(0.30, 0.28, 0.26, 0.42))

# CBU-105 de racimo antiblindaje (Sección 3.4): global, ETA 4.5 s, dispersión 35–40 m, 10 submuniciones de 480–550 HP.
const CBU_ETA := 6.5
const CBU_BAJA := 0.6
const CBU_RADIO := 38.0 * 25.6 * 0.5
const CBU_CANTIDAD := 10
func racimo_cbu105(centro: Vector2, dir_entrada: Vector2 = Vector2.RIGHT) -> void:
	var d: Vector2 = dir_entrada.normalized() if dir_entrada.length() > 0.01 else Vector2(0.8, 0.6)
	var desde: Vector2 = _borde(centro, -d, 5600.0)
	_racimos.append({"de": desde, "a": centro, "p": desde, "d": d, "t": 0.0, "dura": CBU_ETA - CBU_BAJA})
	_sonidos_prog.append({"nombre": "cbu105_caida", "t": CBU_ETA - CBU_BAJA - 2.2, "vol": 1.0, "tono": 1.0, "p": centro, "doppler": -0.04})

func _abrir_racimo(r: Dictionary) -> void:
	var c: Vector2 = r.a as Vector2
	op.principal.sonido.sonar_apoyo_pos("cbu105_apertura", c, op.tanque.position, 2.0, 1.0, 0.0)
	op.fuego.soltar(c, Vector2.ZERO, 26.0, 58.0, 0.08, Color(1.0, 0.95, 0.84, 0.95))
	for n in op.tantas(5.0):
		op.humo.soltar(c, Vector2.from_angle(randf() * TAU) * randf_range(60.0, 190.0), 12.0, 34.0, 0.6, Color(0.74, 0.73, 0.70, 0.42))
	var blancos: Array[Node2D] = _vehiculos_enemigos(c, CBU_RADIO + 110.0)
	blancos.shuffle()
	var giro: float = randf() * TAU
	for n in CBU_CANTIDAD:
		# Abanico parejo: la espiral reparte las diez sin amontonarlas.
		var donde: Vector2 = c + Vector2.from_angle(giro + n * 2.39996) * CBU_RADIO * sqrt((n + 0.5) / CBU_CANTIDAD)
		var u: Node2D = null
		# Cada una busca el blindado más próximo a su caída; las que no ven ninguno van al suelo.
		var mejor: float = 340.0
		for b: Node2D in blancos:
			if b.position.distance_to(donde) < mejor:
				mejor = b.position.distance_to(donde)
				u = b
		_submuniciones.append({"de": c, "a": donde, "u": u, "t": 0.0, "dura": CBU_BAJA + 0.4 * n / (CBU_CANTIDAD - 1.0), "g": randf() * TAU, "n": n})

func _avanzar_racimos(delta: float) -> void:
	for i in range(_racimos.size() - 1, -1, -1):
		var r: Dictionary = _racimos[i]
		r.t = float(r.t) + delta
		r.p = (r.de as Vector2).lerp(r.a as Vector2, pow(clampf(float(r.t) / float(r.dura), 0.0, 1.0), 1.15))
		if float(r.t) >= float(r.dura):
			_racimos.remove_at(i)
			_abrir_racimo(r)
	for i in range(_submuniciones.size() - 1, -1, -1):
		var b: Dictionary = _submuniciones[i]
		b.t = float(b.t) + delta
		b.g = float(b.g) + delta * 21.0
		if is_instance_valid(b.u) and not (b.u as Node2D).caido:
			b.a = (b.u as Node2D).position
		if float(b.t) < float(b.dura):
			continue
		_submuniciones.remove_at(i)
		var p: Vector2 = b.a as Vector2
		var dano: float = randf_range(480.0, 550.0)
		if is_instance_valid(b.u) and not (b.u as Node2D).caido:
			(b.u as Node2D).herida(dano)
			_chispazo_heat(p, 0.7, -PI / 2.0)
		else:
			op.marea.golpear(p, p, 70.0, dano, 40, true)
			for o: Dictionary in op.mundo.cercanos(p, 340.0):
				if o.vivo and float(o.vida) < INF and op.mundo.toca(o, p, 16.0):
					op.danar_estructura(o, dano, p)
					break
			op.impactos.hoyo(p, 62.0)
		# Penetrador térmico vertical: un dardo de luz y una columna corta de polvo.
		op.fuego.trazo(p + Vector2(-14.0, -150.0), p, 7.0, 0.10, Color(1.0, 0.90, 0.70, 0.95))
		op.fuego.soltar(p, Vector2.ZERO, 18.0, 40.0, 0.08, Color(1.0, 0.92, 0.76, 0.95))
		op.atmosfera.destello(p, 260.0, Color(1.0, 0.90, 0.72, 0.7), 0.09)
		for n in op.tantas(3.0):
			op.humo.soltar(p, Vector2(randf_range(-26, 26), -randf_range(70, 190)), 10.0, 34.0, randf_range(0.5, 0.95), Color(0.56, 0.50, 0.42, 0.46))
			op.fuego.soltar(p, Vector2.from_angle(randf() * TAU) * randf_range(160.0, 400.0), randf_range(2.2, 3.8), 0.0, randf_range(0.12, 0.26), Color(1.0, 0.82, 0.48), op.fuego.CHISPA)
		op.principal.sonido.sonar_apoyo_pos("cbu105_impacto", p, op.tanque.position, 0.5, randf_range(0.9, 1.15), 0.0)
		op.sacudida = maxf(op.sacudida, 6.0)

# FAB-3000 UMPK (Sección 3.5): global, ETA 5.5 s, letal 35–40 m, onda 55–60 m, 2600–3000 HP (puntos medios).
const FAB3000_ETA := 7.5
# De los 7.5 s, los últimos 5.5 son el planeo visible.
const FAB3000_PLANEO := 5.5
const FAB3000_RADIO := 37.5 * 25.6
const FAB3000_ONDA := 57.5 * 25.6
const FAB3000_DANO := 2800.0
func bomba_fab3000(centro: Vector2, dir_entrada: Vector2 = Vector2.RIGHT) -> void:
	var d: Vector2 = dir_entrada.normalized() if dir_entrada.length() > 0.01 else Vector2(0.9, 0.44)
	var desde: Vector2 = _borde(centro, -d, 6800.0)
	_fab3000s.append({"de": desde, "a": centro, "p": desde, "d": d, "t": 0.0, "roto": false, "humo": 0.0})
	_sonidos_prog.append({"nombre": "fab3000_caida", "t": FAB3000_ETA - 3.0, "vol": 3.0, "tono": 1.0, "p": centro, "doppler": 0.0})
	_sonidos_prog.append({"nombre": "fab3000_impacto", "t": FAB3000_ETA, "vol": 7.0, "tono": 1.0, "p": centro, "doppler": 0.0})

func _planeo(b: Dictionary) -> float:
	return clampf((float(b.t) - FAB3000_ETA + FAB3000_PLANEO) / FAB3000_PLANEO, 0.0, 1.0)

func _avanzar_fab3000(delta: float) -> void:
	for i in range(_fab3000s.size() - 1, -1, -1):
		var b: Dictionary = _fab3000s[i]
		b.t = float(b.t) + delta
		b.p = (b.de as Vector2).lerp(b.a as Vector2, pow(_planeo(b), 1.2))
		var p: Vector2 = b.a as Vector2
		if float(b.t) >= FAB3000_ETA and not bool(b.roto):
			b.roto = true
			# Retardo térmico: 0.08 s de fogonazo blanco antes del golpe.
			op.atmosfera.destello(p, 1900.0, Color(1.0, 0.95, 0.84, 1.0), 0.16, 0.2)
			op.fuego.soltar(p, Vector2.ZERO, 300.0, 620.0, 0.12, Color(1.0, 0.90, 0.72, 0.9), op.fuego.BRILLO)
		if float(b.t) >= FAB3000_ETA + 0.08:
			_fab3000s.remove_at(i)
			_detonar_fab3000(p, b.d as Vector2)

func _detonar_fab3000(p: Vector2, d: Vector2) -> void:
	_golpe_letal(p, FAB3000_RADIO, FAB3000_DANO)
	# Arrasa todo lo construido en el radio letal: nivel 4.
	for o: Dictionary in op.mundo.cercanos(p, FAB3000_RADIO + 420.0):
		if o.vivo and float(o.vida) < INF and op.mundo.toca(o, p, FAB3000_RADIO):
			op.danar_estructura(o, 9999.0, p, true)
	op.solo_entorno = true
	op.explotar(p, FAB3000_RADIO, FAB3000_DANO, true, {}, p - d * 400.0, 12, false, 620.0, true)
	op.solo_entorno = false
	op.estallido.soltar_onda(p, FAB3000_ONDA, 0.0)
	_soltar_atlas(_tex_termo, p, 3.6, 1.35)
	_soltar_atlas(_tex_artilleria, p, 3.1, 1.20)
	op.impactos.hoyo(p, 1150.0, true)
	# Onda de polvo a ras de suelo hasta los 57.5 m.
	for n in op.tantas(46.0):
		var a: Vector2 = Vector2.from_angle(randf() * TAU)
		op.humo.soltar(p + a * randf_range(200.0, 420.0), a * randf_range(620.0, 1150.0), 60.0, 150.0, randf_range(1.1, 2.0), Color(0.58, 0.51, 0.42, 0.40))
	VfxHibrido.emisor_humo_continuo(self, p, Color(0.11, 0.105, 0.10, 0.62), 22.0, 3.0)
	VfxHibrido.emisor_humo_continuo(self, p + Vector2(130, -60), Color(0.17, 0.16, 0.15, 0.50), 17.0, 2.2)
	op.sacudida = maxf(op.sacudida, 48.0)

# Sin decaer con la distancia: en el radio letal todos reciben el mismo golpe.
func _golpe_letal(p: Vector2, radio: float, dano: float) -> void:
	for u: Node2D in op.unidades.lista.duplicate():
		if is_instance_valid(u) and u.bando != "aliado" and u.position.distance_to(p) <= radio + float(u.radio):
			u.herida(dano)

# Bomba Planeadora Antibúnker FAB-500 / JDAM (Sección 2.2: Global, ETA 7.5 s, Radio 16 m = 410 px, 1400 HP + demolición instantánea).
const FAB500_ETA := 7.5
func bomba_antibunker(centro: Vector2, dir_entrada: Vector2 = Vector2.RIGHT) -> void:
	var d: Vector2 = dir_entrada.normalized() if dir_entrada.length() > 0.01 else Vector2(0.85, 0.52).normalized()
	var desde: Vector2 = centro - d * 5200.0
	_antibunkers.append({"de": desde, "a": centro, "p": desde, "d": d, "t": 0.0, "dura": FAB500_ETA})
	# fab500_caida.wav tiene 1.02 s de silbido aerodinámico antes de la doble detonación subterránea.
	_sonidos_prog.append({"nombre": "fab500_caida", "t": FAB500_ETA - 1.02, "vol": 3.5, "tono": 1.0, "p": centro, "doppler": -0.06})

# Misil Hipersónico (BAL-01: Global, ETA 3.0 s, letal 20–24 m, 2200–2500 HP; se usa el punto medio).
const HIPERSONICO_ETA := 5.5
const HIPERSONICO_RADIO := 22.0 * 25.6
const HIPERSONICO_ONDA := 35.0 * 25.6
const HIPERSONICO_DANO := 2350.0
func misil_hipersonico(centro: Vector2, dir_entrada: Vector2 = Vector2.RIGHT) -> void:
	var d: Vector2 = dir_entrada.normalized() if dir_entrada.length() > 0.01 else Vector2(0.92, 0.38).normalized()
	var desde: Vector2 = centro - d * 7800.0
	_hipersonicos.append({"de": desde, "a": centro, "p": desde, "d": d, "t": 0.0, "dura": HIPERSONICO_ETA, "onda_emitida": false})
	# hipersonico_impacto.wav tiene 0.36 s de rasgado hipersónico antes del doble estampido sónico + impacto.
	_sonidos_prog.append({"nombre": "hipersonico_impacto", "t": HIPERSONICO_ETA - 0.36, "vol": 4.5, "tono": 1.0, "p": centro, "doppler": 0.0})

func en_zona_uav(punto: Vector2) -> bool:
	for u: Dictionary in _uavs_activos:
		if bool(u.get("en_orbita", false)) and punto.distance_to(u.centro as Vector2) <= float(u.radio):
			return true
	return false

func en_zona_jammer(punto: Vector2) -> bool:
	for j: Dictionary in _jammers_activos:
		if bool(j.get("activo", false)) and punto.distance_to(j.p as Vector2) <= float(j.radio):
			return true
	return false

# Pasada orientable del A-10 (Sección 2.2 + BUG-11 + BUG-17):
# ETA 6.5 s · Franja ~11 m × 50 m (280 × 1280 px) · 32 impactos 30 mm (900–1200 HP) · BRRRT +0.35 s después.
const A10_ETA := 6.5
func pasada_a10(centro: Vector2, dir_pasada: Vector2 = Vector2.RIGHT) -> void:
	var d: Vector2 = dir_pasada.normalized() if dir_pasada.length() > 0.01 else Vector2.RIGHT
	aviones.append({"p": centro - d * 3700.0 * A10_ETA, "d": d, "t": 0.0})
	var n := 32
	var largo_franja := 1280.0
	var ancho_franja := 280.0
	for i in n:
		var u_f: float = (float(i) / float(n - 1)) - 0.5
		var p := centro + d * (u_f * largo_franja) + d.orthogonal() * randf_range(-ancho_franja * 0.45, ancho_franja * 0.45)
		_rafaga_a10.append({"p": p, "d": d, "t": A10_ETA + i * 0.028, "n": i})
	_sonidos_prog.append({"nombre": "a10_impactos", "t": A10_ETA, "vol": 2.5, "tono": 1.0, "p": centro, "doppler": 0.0})
	_sonidos_prog.append({"nombre": "a10_brrrt", "t": A10_ETA + 0.35, "vol": 3.5, "tono": 1.0, "p": centro, "doppler": -0.05})

# Detonación Nuclear Táctica (Sección 2.2): ETA 7.0 s (sirena regional de 4.0 s arrancando a T=3.0 s).
const NUKE_ETA := 9.0
func ataque_nuclear_tactico(centro: Vector2) -> void:
	_nukes_prog.append({"p": centro, "t": NUKE_ETA})
	_sonidos_prog.append({"nombre": "nuke_sirena", "t": NUKE_ETA - 4.0, "vol": 1.5, "tono": 1.0, "p": centro, "doppler": 0.0})

func soltar_atlas_artilleria(donde: Vector2) -> void:
	_soltar_atlas(_tex_artilleria, donde, 1.25, 0.72)

func soltar_atlas_termobarica(donde: Vector2) -> void:
	_soltar_atlas(_tex_termo, donde, 1.85, 1.05)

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
		if a.t > A10_ETA + 3.5:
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
				op.hogueras.prender(p + Vector2(randf_range(-60, 60), randf_range(-60, 60)), randf_range(24.0, 46.0), randf_range(12.0, 32.0))
	for i in range(_rafaga_a10.size() - 1, -1, -1):
		_rafaga_a10[i].t -= delta
		if _rafaga_a10[i].t <= 0.0:
			var r := _rafaga_a10[i]
			_rafaga_a10.remove_at(i)
			var p: Vector2 = r.p
			var d: Vector2 = r.d
			var origen: Vector2 = p - d * 760.0 - ALTURA * 1.4
			# BUG-11 + BUG-17: Contundencia real de cañón rotativo GAU-8 30 mm (trazadoras gruesas, destellos HEI, chispas, esquirlas y columna densa de polvo).
			op.fuego.trazo(origen, p, 11.5, 0.065, Color(1.0, 0.90, 0.52, 0.98))
			op.impactos.bala(p, d, 3.3)
			op.impactos.chispa(p, 38.0)
			op.fuego.soltar(p, Vector2.ZERO, 44.0, 92.0, 0.13, Color(1.0, 0.76, 0.30, 0.96))
			op.fuego.soltar(p, Vector2.ZERO, 22.0, 46.0, 0.08, Color(1.0, 0.96, 0.80, 0.95))
			for ch_i in 5:
				var v_ch: Vector2 = (-d).rotated(randf_range(-1.45, 1.45)) * randf_range(190.0, 560.0)
				op.fuego.soltar(p, v_ch, randf_range(3.2, 5.8), 0.0, randf_range(0.16, 0.32), Color(1.0, 0.85, 0.48), op.fuego.CHISPA)
			op.humo.soltar(p, d * 70.0 + Vector2(0, -48.0), 28.0, 78.0, randf_range(0.95, 1.75), Color(0.28, 0.26, 0.24, 0.52))
			op.humo.soltar(p + Vector2(randf_range(-14, 14), randf_range(-14, 14)), -d * 42.0 + Vector2(0, -34.0), 34.0, 96.0, randf_range(1.2, 2.2), Color(0.54, 0.49, 0.42, 0.48))
			if int(r.n) % 2 == 0:
				op.atmosfera.destello(p, 360.0, Color(1.0, 0.80, 0.44, 0.62), 0.09, 0.4)
				var a_t: Vector2 = Vector2.from_angle(randf() * TAU)
				op.restos.soltar(p, a_t * randf_range(120.0, 340.0), randf_range(3.2, 6.4), 0.0, randf_range(5.0, 12.0), Color(0.32, 0.29, 0.25), op.restos.TERRON)
			# Daño calibrado top-attack 30 mm: ~1050 HP en pasada completa + desgaste estructural a cubiertas.
			op.unidades.danar_area(p, 130.0, 72.0, "aliado")
			op.marea.golpear(p, p, 140.0, 120.0, 12, true)
			if int(r.n) % 3 == 0:
				op.sacudida = maxf(op.sacudida, 8.5)
				op.principal.sonido.sonar_impacto("canon", "metal", p, op.tanque.position, -1.5)
	for i in range(_geranes.size() - 1, -1, -1):
		var g: Dictionary = _geranes[i]
		g.t = float(g.t) + delta
		if float(g.t) < 0.0:
			continue
		var k: float = clampf(float(g.t) / float(g.dura), 0.0, 1.0)
		var curva: float = pow(k, 1.18)
		g.p = (g.de as Vector2).lerp(g.a as Vector2, curva)
		var piv_n: Node2D = g.get("nodo", null)
		var tob_n: Marker2D = g.get("tobera", null)
		var pos_escape: Vector2 = (g.p as Vector2) - (g.d as Vector2) * 44.0
		if is_instance_valid(piv_n):
			piv_n.position = g.p
			piv_n.rotation = (g.d as Vector2).angle()
			if is_instance_valid(tob_n):
				pos_escape = tob_n.global_position
		if randf() < delta * 34.0:
			var dir_g: Vector2 = g.d
			op.humo.soltar(pos_escape, -dir_g * 95.0 + Vector2(0, -10.0), 9.0, 24.0, 0.48, Color(0.32, 0.30, 0.28, 0.40))
			op.fuego.soltar(pos_escape, -dir_g * 40.0, 8.0, 2.0, 0.06, Color(1.0, 0.65, 0.22, 0.85))
		if k >= 1.0:
			var imp: Vector2 = g.a
			if is_instance_valid(piv_n):
				piv_n.queue_free()
			_geranes.remove_at(i)
			# Sección 2.2: Geran-3 90 kg HE/Termobárica — letal 10–12 m (282 px), onda 18–22 m (512 px), 720 HP.
			op.explotar(imp, 282.0, 720.0, true, {}, imp - (g.d as Vector2) * 200.0, 6, false, 512.0, true)
			op.unidades.danar_area(imp, 512.0, 280.0, "aliado")
			op.estallido.soltar_onda(imp, 1280.0, 0.0)
			op.principal.sonido.sonar_apoyo_pos("geran_impacto", imp, op.tanque.position, 2.5, randf_range(0.95, 1.05), 0.0)
			op.sacudida = maxf(op.sacudida, 22.0)
			_soltar_atlas(_tex_termo, imp, 1.45, 0.82)
			VfxHibrido.emisor_humo_continuo(self, imp, Color(0.20, 0.19, 0.18, 0.48), 7.5, 1.0)
	_avanzar_apoyos_nuevos(delta)
	for i in range(_humos_tacticos.size() - 1, -1, -1):
		var h: Dictionary = _humos_tacticos[i]
		h.t = float(h.t) - delta
		if randf() < delta * 18.0:
			op.humo.soltar((h.p as Vector2) + Vector2(randf_range(-10, 10), randf_range(-10, 10)), Vector2(randf_range(35, 70), randf_range(-55, -25)), 18.0, 68.0, randf_range(1.6, 2.8), Color(0.76, 0.26, 0.16, 0.46))
		if float(h.t) <= 0.0:
			_humos_tacticos.remove_at(i)
	for i in range(_sonidos_prog.size() - 1, -1, -1):
		var sp: Dictionary = _sonidos_prog[i]
		sp.t = float(sp.t) - delta
		if float(sp.t) <= 0.0:
			_sonidos_prog.remove_at(i)
			var pos_s: Vector2 = sp.get("p", op.tanque.position) as Vector2
			var dop_s: float = float(sp.get("doppler", 0.0))
			op.principal.sonido.sonar_apoyo_pos(str(sp.nombre), pos_s, op.tanque.position, float(sp.vol), float(sp.tono), dop_s)
			if bool(sp.get("sacude_nuke", false)):
				var dist_n: float = pos_s.distance_to(op.tanque.position) / 25.6
				var caida_cuad: float = 1.0 / (1.0 + pow(dist_n / 65.0, 2.0))
				op.sacudida = maxf(op.sacudida, 38.0 * caida_cuad)
	_avanzar_nucleares(delta)
	op.principal.sonido.lazo("b_helice", clampf(1.25 - cerca / 2600.0, 0.0, 1.0), delta)
	queue_redraw()
	_sombras.queue_redraw()

func _avanzar_apoyos_nuevos(delta: float) -> void:
	# 1. UAV Reconocimiento: aproximación 2.0 s + órbita circular 25.0 s revelando 90 m (2304 px).
	for i in range(_uavs_activos.size() - 1, -1, -1):
		var u: Dictionary = _uavs_activos[i]
		u.t = float(u.t) + delta
		var c_u: Vector2 = u.centro as Vector2
		if not bool(u.en_orbita):
			var k_in: float = clampf(float(u.t) / float(u.eta), 0.0, 1.0)
			var dest_orb: Vector2 = c_u + Vector2(520.0, 0.0)
			u.p = (u.de as Vector2).lerp(dest_orb, ease(k_in, 0.8))
			u.g = ((dest_orb - (u.de as Vector2)).angle())
			if k_in >= 1.0:
				u.en_orbita = true
				u.t = 0.0
				op.atmosfera.despejar(c_u, float(u.radio))
		else:
			u.ang = float(u.ang) + delta * 0.62
			var ant_p: Vector2 = u.p as Vector2
			var nuevo_p: Vector2 = c_u + Vector2.from_angle(float(u.ang)) * 520.0
			u.p = nuevo_p
			if nuevo_p.distance_to(ant_p) > 0.1:
				u.g = (nuevo_p - ant_p).angle()
			u.pulso_motor = float(u.pulso_motor) - delta
			if float(u.pulso_motor) <= 0.0:
				u.pulso_motor = 2.6
				op.atmosfera.despejar(c_u, float(u.radio))
				op.principal.sonido.sonar_apoyo_pos("uav_motor", nuevo_p, op.tanque.position, -6.0, randf_range(0.96, 1.04), 0.0)
			if float(u.t) >= float(u.dura):
				_uavs_activos.remove_at(i)
	# 2. Domo EW / Jammer: caída táctica 2.0 s + burbuja activa 30 m (768 px) por 20.0 s.
	for i in range(_jammers_activos.size() - 1, -1, -1):
		var j: Dictionary = _jammers_activos[i]
		j.t = float(j.t) + delta
		var pj: Vector2 = j.p as Vector2
		if not bool(j.activo):
			var kj: float = clampf(float(j.t) / float(j.eta), 0.0, 1.0)
			# Deriva corta: cae casi a plomo, empujado por el viento.
			j.pos_vuelo = pj + Vector2(-64.0, 26.0) * (1.0 - kj)
			if kj >= 1.0:
				j.activo = true
				j.t = 0.0
				op.principal.sonido.sonar_apoyo_pos("jammer_pulso", pj, op.tanque.position, 1.0, 1.0, 0.0)
				op.impactos.chispa(pj, 22.0)
				for p_d in 6:
					var a_d: Vector2 = Vector2.from_angle(p_d * TAU / 6.0)
					op.humo.soltar(pj + a_d * 14.0, a_d * 85.0, 16.0, 44.0, 0.85, Color(0.54, 0.50, 0.44, 0.44))
		else:
			j.pulso = float(j.pulso) + delta
			if float(j.t) >= float(j.dura):
				_jammers_activos.remove_at(i)
	# 3. MQ-9 Reaper, CBU-105 y FAB-3000 (BAL-01).
	_avanzar_mq9(delta)
	_avanzar_racimos(delta)
	_avanzar_fab3000(delta)
	# 4. Bomba Planeadora Antibúnker FAB-500 / JDAM (ETA 7.5 s, Radio 16 m = 410 px, 1400 HP + colapso instantáneo de edificios).
	for i in range(_antibunkers.size() - 1, -1, -1):
		var fb: Dictionary = _antibunkers[i]
		fb.t = float(fb.t) + delta
		var kb: float = clampf(float(fb.t) / float(fb.dura), 0.0, 1.0)
		fb.p = (fb.de as Vector2).lerp(fb.a as Vector2, pow(kb, 1.32))
		if kb >= 1.0:
			var imp_b: Vector2 = fb.a as Vector2
			var dir_b: Vector2 = fb.d as Vector2
			_antibunkers.remove_at(i)
			# Demolición inmediata de cualquier edificio dentro de los 16 m (410 px).
			for o_b: Dictionary in op.mundo.cercanos(imp_b, 520.0):
				if o_b.vivo and float(o_b.vida) < INF and op.mundo.toca(o_b, imp_b, 410.0):
					op.danar_estructura(o_b, 9999.0, imp_b)
			op.explotar(imp_b, 410.0, 1400.0, true, {}, imp_b - dir_b * 240.0, 8, false, 560.0, true)
			op.unidades.danar_area(imp_b, 410.0, 1400.0, "aliado")
			op.estallido.soltar_onda(imp_b, 1850.0, 0.0)
			_soltar_atlas(_tex_termo, imp_b, 2.25, 1.15)
			_soltar_atlas(_tex_artilleria, imp_b, 1.95, 0.95)
			VfxHibrido.emisor_humo_continuo(self, imp_b, Color(0.22, 0.20, 0.18, 0.54), 10.0, 1.35)
			op.sacudida = maxf(op.sacudida, 29.0)
	# 5. Misil Hipersónico (ETA 5.5 s, cinético terminal).
	for i in range(_hipersonicos.size() - 1, -1, -1):
		var hm: Dictionary = _hipersonicos[i]
		hm.t = float(hm.t) + delta
		var kh: float = clampf(float(hm.t) / float(hm.dura), 0.0, 1.0)
		var ant_h: Vector2 = hm.p as Vector2
		# Aceleración terminal brutal en el último 0.55 s (Mach-5).
		var curva_h: float = pow(kh, 3.4)
		var pos_h: Vector2 = (hm.de as Vector2).lerp(hm.a as Vector2, curva_h)
		hm.p = pos_h
		var dir_h: Vector2 = hm.d as Vector2
		if kh > 0.72:
			op.fuego.trazo(ant_h, pos_h, 18.0, 0.12, Color(1.0, 0.92, 0.72, 0.96))
			op.fuego.trazo(ant_h, pos_h, 8.0, 0.16, Color(1.0, 1.0, 1.0, 0.98))
			op.humo.soltar(pos_h - dir_h * 40.0, -dir_h * 140.0, 16.0, 52.0, 0.85, Color(0.86, 0.85, 0.82, 0.55))
			if not bool(hm.onda_emitida) and kh > 0.84:
				hm.onda_emitida = true
				op.estallido.soltar_onda(pos_h, 1400.0, 0.0)
		if kh >= 1.0:
			var imp_h: Vector2 = hm.a as Vector2
			_hipersonicos.remove_at(i)
			for o_h: Dictionary in op.mundo.cercanos(imp_h, HIPERSONICO_RADIO + 104.0):
				if o_h.vivo and float(o_h.vida) < INF and op.mundo.toca(o_h, imp_h, HIPERSONICO_RADIO):
					op.danar_estructura(o_h, 9999.0, imp_h)
			# Letal en todo su radio: aquí el daño no decae con la distancia.
			_golpe_letal(imp_h, HIPERSONICO_RADIO, HIPERSONICO_DANO)
			op.solo_entorno = true
			op.explotar(imp_h, HIPERSONICO_RADIO, HIPERSONICO_DANO, true, {}, imp_h - dir_h * 300.0, 10, false, HIPERSONICO_RADIO, true)
			op.solo_entorno = false
			op.estallido.soltar_onda(imp_h, HIPERSONICO_ONDA, 0.0)
			op.atmosfera.destello(imp_h, 1600.0, Color(1.0, 0.94, 0.80, 0.95), 0.35, 0.8)
			_soltar_atlas(_tex_termo, imp_h, 2.05, 0.90, Color(1.8, 1.5, 1.2, 1.0))
			VfxHibrido.emisor_humo_continuo(self, imp_h, Color(0.18, 0.17, 0.16, 0.52), 8.5, 1.15)
			op.sacudida = maxf(op.sacudida, 34.0)

func _avanzar_nucleares(delta: float) -> void:
	for i in range(_nukes_prog.size() - 1, -1, -1):
		var nk: Dictionary = _nukes_prog[i]
		nk.t = float(nk.t) - delta
		if float(nk.t) <= 0.0:
			var centro_n: Vector2 = nk.p as Vector2
			_nukes_prog.remove_at(i)
			_detonar_nuclear(centro_n)
	for i in range(_ondas_nuke.size() - 1, -1, -1):
		var od: Dictionary = _ondas_nuke[i]
		var t_od: float = float(od.t) + delta
		od.t = t_od
		var cp: Vector2 = od.p as Vector2
		# Zoom-out temporal de cámara (T=0.0 a 9.5s) para percibir la escala real de 220 metros.
		if t_od < 9.5:
			var meta_z: float = 0.56 if t_od < 6.8 else lerpf(0.56, 0.88, clampf((t_od - 6.8) / 2.7, 0.0, 1.0))
			op.amplia = lerpf(float(op.amplia), meta_z, minf(1.0, delta * 2.2))
		# T=0.35s a 2.8s: onda de choque supersónica barriendo 180-220 m (~5200 px de radio).
		var r_prev: float = float(od.r)
		if t_od >= 0.32 and r_prev < 5400.0:
			var vel_onda: float = lerpf(2400.0, 1500.0, clampf(r_prev / 5400.0, 0.0, 1.0))
			var r_act: float = r_prev + vel_onda * delta
			od.r = r_act
			for o: Dictionary in op.mundo.cercanos(cp, minf(r_act + 140.0, 3200.0)):
				if o.vivo and o.vida < INF:
					var d_o: float = (o.p as Vector2).distance_to(cp)
					if d_o >= r_prev - 60.0 and d_o <= r_act + 60.0 and d_o <= 2800.0:
						# Nivel 4: la nuclear no deja ni ruina.
						if o.tipo != "grieta":
							o["arrasado"] = true
						op.romper(o)
			if r_act > 1600.0 and not bool(od.barrido_cero):
				od.barrido_cero = true
				op.unidades.danar_area(cp, 1536.0, 3600.0, "neutral")
			if r_act > 3100.0 and not bool(od.barrido_sec):
				od.barrido_sec = true
				op.unidades.danar_area(cp, 3072.0, 720.0, "neutral")
		# T=2.0s a 12.0s: expansión lenta del hongo nuclear (anillo de polvo + sombra larga + cúpula alta).
		if t_od >= 1.8 and t_od <= 12.5:
			od.hongo = clampf((t_od - 1.8) / 9.2, 0.0, 1.0)
			if randf() < delta * 20.0:
				var ang_c: float = randf() * TAU
				var r_base: float = lerpf(240.0, 1550.0, float(od.hongo))
				op.humo.soltar(cp + Vector2.from_angle(ang_c) * r_base, Vector2.from_angle(ang_c) * randf_range(70.0, 220.0), 75.0, 195.0, randf_range(3.5, 6.5), Color(0.24, 0.22, 0.20, 0.45))
		if t_od >= 14.5:
			_ondas_nuke.remove_at(i)
	for i in range(_zonas_rad.size() - 1, -1, -1):
		var zr: Dictionary = _zonas_rad[i]
		zr.t = float(zr.t) - delta
		zr.pulso = float(zr.pulso) - delta
		var zp: Vector2 = zr.p as Vector2
		var zrad: float = float(zr.r)
		if randf() < delta * 14.0:
			var ang_a: float = randf() * TAU
			var dist_a: float = sqrt(randf()) * zrad * 0.85
			op.humo.soltar(zp + Vector2.from_angle(ang_a) * dist_a, Vector2(28.0, -52.0), 48.0, 130.0, randf_range(2.6, 4.8), Color(0.20, 0.19, 0.18, 0.34))
		if op.tanque != null and not op.tanque.caido and op.tanque.position.distance_to(zp) < zrad:
			op.herir(12.0 * delta, zp, false)
			if float(zr.pulso) <= 0.0:
				zr.pulso = 2.4
				op.principal.sonido.sonar_apoyo("nuke_radiacion", -5.0, randf_range(0.95, 1.05))
		for u_r: Node2D in op.unidades.lista:
			if is_instance_valid(u_r) and not u_r.caido and u_r.agoniza < 0.0 and u_r.position.distance_to(zp) < zrad:
				u_r.herida(12.0 * delta)
		if float(zr.t) <= 0.0:
			_zonas_rad.remove_at(i)

func _detonar_nuclear(centro: Vector2) -> void:
	# T=0.0s: Destello blanco térmico cegador (~0.45s) + iluminación masiva del sector + corte seco de audio.
	op.atmosfera.ciega = 1.0
	op.atmosfera.destello(centro, 6200.0, Color(1.0, 0.98, 0.90, 1.0), 2.6, 1.0)
	op.principal.sonido.duckear_musica(12.0)
	# T=0.32-2.0s+: Onda de choque supersónica visible (180-220 m = ~5400 px) y hongo 3 capas (2-12s).
	op.estallido.soltar_onda(centro, 5400.0, 0.0)
	_ondas_nuke.append({"p": centro, "r": 60.0, "t": 0.0, "hongo": 0.0, "barrido_cero": false, "barrido_sec": false})
	# T=1.5s+: Rugido grave real con retardo por distancia + camera shake con caída cuadrática.
	var dist_m: float = centro.distance_to(op.tanque.position) / 25.6
	var retardo_sonido: float = maxf(1.45, dist_m / 343.0)
	_sonidos_prog.append({"nombre": "nuke_rugido", "t": retardo_sonido, "vol": 5.0, "tono": 0.92, "p": centro, "doppler": 0.0, "sacude_nuke": true})
	# Bola de fuego inicial escala real (~105 m): doble capa aditiva HDR brillante + núcleo térmico blanco-dorado.
	_soltar_atlas(_tex_nuclear, centro, 9.5, 6.2, Color(2.4, 1.95, 1.35, 1.0))
	_soltar_atlas(_tex_termo, centro, 6.4, 3.6, Color(2.1, 1.65, 1.15, 0.9))
	# Halo aditivo HDR de plasma blanco-naranja en el núcleo.
	var halo_spr := Sprite2D.new()
	halo_spr.texture = _tex_brillo_suave
	halo_spr.position = centro
	halo_spr.scale = Vector2.ONE * 16.0
	halo_spr.modulate = Color(2.5, 2.15, 1.55, 0.95)
	halo_spr.material = _mat_add
	halo_spr.z_index = 2
	add_child(halo_spr)
	var tw_h := create_tween()
	tw_h.tween_property(halo_spr, "scale", Vector2.ONE * 34.0, 2.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_h.parallel().tween_property(halo_spr, "modulate", Color(1.8, 0.85, 0.25, 0.55), 3.6)
	tw_h.tween_property(halo_spr, "modulate:a", 0.0, 4.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw_h.tween_callback(halo_spr.queue_free)
	op.impactos.hoyo(centro, 980.0, true)
	for j in 24:
		var ang_h: float = randf() * TAU
		op.restos.soltar(centro, Vector2.from_angle(ang_h) * randf_range(380.0, 1400.0), randf_range(6.0, 15.0), 0.0, randf_range(14.0, 38.0), Color(0.14, 0.12, 0.10), op.restos.TERRON)
	# Zona Contaminada Persistente por 45 segundos (~60 m radio cero).
	_zonas_rad.append({"p": centro, "r": 1650.0, "t": 45.0, "pulso": 1.6})

func _soltar_atlas(tex: Texture2D, donde: Vector2, escala: float, dura: float, tinte: Color = Color.WHITE) -> void:
	if tex == null:
		return
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.hframes = 4
	spr.vframes = 4
	spr.frame = 0
	spr.position = donde
	spr.rotation = randf() * TAU
	spr.scale = Vector2.ONE * escala
	spr.modulate = tinte
	spr.material = _mat_add
	spr.z_index = 1
	add_child(spr)
	var tw := create_tween()
	tw.tween_property(spr, "frame", 15, dura)
	tw.parallel().tween_property(spr, "modulate:a", 0.0, dura + 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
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

static func _caja(tex: Texture2D, ancho: float) -> Rect2:
	var t := Vector2(ancho, ancho * tex.get_height() / tex.get_width())
	return Rect2(-t * 0.5, t)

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
	if _tex_uav != null:
		for uv: Dictionary in _uavs_activos:
			_sombras.draw_set_transform((uv.p as Vector2) + ALTURA * 0.85, float(uv.g), Vector2.ONE * 0.95)
			_sombras.draw_texture_rect(_tex_uav, Rect2(-76, -76, 152, 152), false, Color(0, 0, 0, 0.32))
	# Arte con la nariz al norte: se compensa con un cuarto de vuelta.
	if _tex_mq9 != null:
		for m: Dictionary in _mq9s:
			_sombras.draw_set_transform((m.p as Vector2) + ALTURA * 1.5, float(m.g) + PI / 2.0, Vector2(1.0 - 0.12 * float(m.lado), 1.0) * 0.72)
			_sombras.draw_texture_rect(_tex_mq9, _caja(_tex_mq9, 400.0), false, Color(0, 0, 0, 0.42))
	for h: Dictionary in _hellfires:
		var kh_s: float = 1.0 - clampf(float(h.t) / float(h.dura), 0.0, 1.0)
		_sombras.draw_set_transform((h.p as Vector2) + ALTURA * 1.3 * kh_s, float(h.g), Vector2.ONE * 0.9)
		_sombras.draw_texture_rect(HELLFIRE, Rect2(-28, -8.75, 56, 17.5), false, Color(0, 0, 0, lerpf(0.5, 0.22, kh_s)))
	_sombras_jammer()
	if _tex_cbu != null:
		for r: Dictionary in _racimos:
			var kr: float = clampf(float(r.t) / float(r.dura), 0.0, 1.0)
			_sombras.draw_set_transform((r.p as Vector2) + ALTURA * 1.4 * (1.0 - kr), (r.d as Vector2).angle() + PI / 2.0, Vector2.ONE * lerpf(0.5, 0.7, kr))
			_sombras.draw_texture_rect(_tex_cbu, _caja(_tex_cbu, 36.0), false, Color(0, 0, 0, lerpf(0.22, 0.45, kr)))
	if _tex_fab3000 != null:
		for b: Dictionary in _fab3000s:
			if bool(b.roto):
				continue
			var k3: float = _planeo(b)
			_sombras.draw_set_transform((b.p as Vector2) + ALTURA * 2.2 * (1.0 - k3), (b.d as Vector2).angle() + PI / 2.0, Vector2.ONE * lerpf(1.7, 0.6, k3))
			_sombras.draw_texture_rect(_tex_fab3000, _caja(_tex_fab3000, 140.0), false, Color(0, 0, 0, lerpf(0.24, 0.55, k3)))
	if _tex_fab500 != null:
		for fb: Dictionary in _antibunkers:
			var kb: float = clampf(float(fb.t) / float(fb.dura), 0.0, 1.0)
			var alto_b: float = 1.0 - smoothstep(0.35, 1.0, kb)
			_sombras.draw_set_transform((fb.p as Vector2) + ALTURA * 0.95 * alto_b, (fb.d as Vector2).angle(), Vector2.ONE * lerpf(0.75, 0.95, 1.0 - alto_b))
			_sombras.draw_texture_rect(_tex_fab500, Rect2(-46, -46, 92, 92), false, Color(0, 0, 0, 0.36))
	# Capa B (Hongo 2D top-down): sombra larga suavizada proyectada en el terreno para dar altura vertical.
	if _tex_nube_suave != null:
		for od_s: Dictionary in _ondas_nuke:
			var h_s: float = float(od_s.get("hongo", 0.0))
			if h_s > 0.02:
				var cp_s: Vector2 = od_s.p as Vector2
				var fade_s: float = clampf(1.0 - maxf(0.0, float(od_s.t) - 10.5) / 4.0, 0.0, 1.0)
				var largo_sombra: Vector2 = Vector2(560.0, 740.0) * h_s
				var r_sombra: float = lerpf(420.0, 1750.0, h_s)
				_sombras.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				_sombras.draw_texture_rect(_tex_nube_suave, Rect2(cp_s + largo_sombra - Vector2.ONE * r_sombra, Vector2.ONE * r_sombra * 2.0), false, Color(0.0, 0.0, 0.0, 0.44 * fade_s))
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
	if _tex_jammer != null:
		_dibujar_jammers()
	if _tex_mq9 != null:
		for m: Dictionary in _mq9s:
			# Recostado hacia el centro: el ala se acorta y el fuselaje se descuelga un poco.
			var lado: float = float(m.lado)
			var dentro: Vector2 = ((m.centro as Vector2) - (m.p as Vector2)).normalized() * 9.0 * lado
			draw_set_transform_matrix(Transform2D(float(m.g) + PI / 2.0, Vector2(1.0 - 0.14 * lado, 1.0), 0.07 * lado, (m.p as Vector2) + dentro))
			draw_texture_rect(_tex_mq9, _caja(_tex_mq9, 400.0), false)
	for h: Dictionary in _hellfires:
		# Nace a la altura del avión y baja: se dibuja algo mayor al soltarse.
		draw_set_transform(h.p as Vector2, float(h.g), Vector2.ONE * lerpf(1.25, 0.95, clampf(float(h.t) / float(h.dura), 0.0, 1.0)))
		draw_texture_rect(HELLFIRE, Rect2(-28, -8.75, 56, 17.5), false)
		if bool(h.enciende):
			Trazo.halo(self, Vector2(-28, 0), 9.0, Color(1.0, 0.86, 0.58, 0.9))
	if _tex_cbu != null:
		for r: Dictionary in _racimos:
			draw_set_transform(r.p as Vector2, (r.d as Vector2).angle() + PI / 2.0, Vector2.ONE * lerpf(1.6, 0.7, clampf(float(r.t) / float(r.dura), 0.0, 1.0)))
			draw_texture_rect(_tex_cbu, _caja(_tex_cbu, 36.0), false)
	for b: Dictionary in _submuniciones:
		var ks: float = clampf(float(b.t) / CBU_BAJA, 0.0, 1.0)
		draw_set_transform((b.de as Vector2).lerp(b.a as Vector2, ease(ks, 0.55)) + Vector2(0.0, -60.0 * (1.0 - ks)), float(b.g), Vector2.ONE * lerpf(1.25, 0.85, ks))
		draw_line(Vector2(-7, 0), Vector2(7, 0), Color(0.22, 0.23, 0.20), 8.0)
		draw_line(Vector2(0, -13), Vector2(0, 13), Color(0.46, 0.47, 0.42), 2.2)
	if _tex_fab3000 != null:
		for b: Dictionary in _fab3000s:
			if not bool(b.roto):
				draw_set_transform(b.p as Vector2, (b.d as Vector2).angle() + PI / 2.0, Vector2.ONE * lerpf(1.8, 0.6, _planeo(b)))
				draw_texture_rect(_tex_fab3000, _caja(_tex_fab3000, 140.0), false)
	# Bomba Planeadora Antibúnker FAB-500 / JDAM.
	if _tex_fab500 != null:
		for fb: Dictionary in _antibunkers:
			var kb: float = clampf(float(fb.t) / float(fb.dura), 0.0, 1.0)
			var esc_b: float = lerpf(1.42, 0.88, smoothstep(0.30, 1.0, kb))
			draw_set_transform(fb.p as Vector2, (fb.d as Vector2).angle(), Vector2.ONE * esc_b)
			draw_texture_rect(_tex_fab500, Rect2(-48, -48, 96, 96), false)
	# Misil Hipersónico en picado terminal Mach-5.
	if _tex_hipersonico != null:
		for hm: Dictionary in _hipersonicos:
			var kh: float = clampf(float(hm.t) / float(hm.dura), 0.0, 1.0)
			if kh > 0.55:
				draw_set_transform(hm.p as Vector2, (hm.d as Vector2).angle(), Vector2.ONE * 1.15)
				draw_texture_rect(_tex_hipersonico, Rect2(-64, -64, 128, 128), false)
	# UAV Reconocimiento en órbita + marcadores tácticos sobre blindados enemigos revelados.
	if _tex_uav != null:
		for uv: Dictionary in _uavs_activos:
			draw_set_transform(uv.p as Vector2, float(uv.g), Vector2.ONE * 1.12)
			draw_texture_rect(_tex_uav, Rect2(-76, -76, 152, 152), false)
			if fmod(op.tiempo, 1.1) < 0.14:
				Trazo.disco(self, Vector2(0, -68), 4.5, Color(0.25, 0.95, 0.35, 0.85))
				Trazo.disco(self, Vector2(0, 68), 4.5, Color(0.98, 0.22, 0.18, 0.85))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not _uavs_activos.is_empty():
		for u_e: Node2D in op.unidades.lista:
			if is_instance_valid(u_e) and not u_e.caido and u_e.agoniza < 0.0 and u_e.bando == "enemigo" and en_zona_uav(u_e.position):
				var pe: Vector2 = u_e.position
				var rombo := PackedVector2Array([pe + Vector2(0, -48), pe + Vector2(48, 0), pe + Vector2(0, 48), pe + Vector2(-48, 0), pe + Vector2(0, -48)])
				Trazo.quebrada(self, rombo, Color(0.85, 0.61, 0.22, 0.85), 2.4)
	# Bruma persistente suavizada de ceniza y radiación térmica (cero círculos planos, cero neón).
	if _tex_nube_suave != null:
		for zr: Dictionary in _zonas_rad:
			var alfa_z: float = clampf(float(zr.t) / 45.0, 0.0, 1.0)
			var p_z: Vector2 = zr.p as Vector2
			var r_z: float = float(zr.r)
			draw_texture_rect(_tex_nube_suave, Rect2(p_z - Vector2.ONE * r_z, Vector2.ONE * r_z * 2.0), false, Color(0.24, 0.21, 0.18, 0.24 * alfa_z))
	# Onda de choque supersónica (180-220 m) + Hongo Nuclear 2D suavizado en 3 capas (T=0.3-12.5 s).
	for od: Dictionary in _ondas_nuke:
		var t_od: float = float(od.t)
		var r_od: float = float(od.r)
		var p_od: Vector2 = od.p as Vector2
		if _tex_aro_suave != null and t_od >= 0.30 and r_od < 5400.0:
			var alfa_od: float = clampf(1.0 - r_od / 5400.0, 0.0, 1.0)
			var rad_aro: float = r_od / 0.86
			# Onda de condensación blanca-plateada brillante
			draw_texture_rect(_tex_aro_suave, Rect2(p_od - Vector2.ONE * rad_aro, Vector2.ONE * rad_aro * 2.0), false, Color(1.0, 0.97, 0.92, 0.78 * alfa_od))
			# Frente de polvo levantado detrás de la onda
			var rad_pol: float = rad_aro * 0.93
			draw_texture_rect(_tex_aro_suave, Rect2(p_od - Vector2.ONE * rad_pol, Vector2.ONE * rad_pol * 2.0), false, Color(0.68, 0.58, 0.46, 0.42 * alfa_od))
		var h_n: float = float(od.get("hongo", 0.0))
		if _tex_nube_suave != null and _tex_brillo_suave != null and h_n > 0.01:
			var fade_h: float = clampf(1.0 - maxf(0.0, t_od - 10.5) / 4.0, 0.0, 1.0)
			# Capa A: anillo de polvo base rasante (base surge) suavizado expandiéndose por el suelo.
			var r_polvo: float = lerpf(380.0, 2100.0, h_n)
			if _tex_aro_suave != null:
				draw_texture_rect(_tex_aro_suave, Rect2(p_od - Vector2.ONE * r_polvo, Vector2.ONE * r_polvo * 2.0), false, Color(0.62, 0.54, 0.44, 0.46 * fade_h))
			# Capa C: cúpula de hongo nuclear voluminosa (lóbulos suaves iluminados desde el núcleo).
			var alzado: Vector2 = Vector2(-110.0, -180.0) * h_n
			var centro_cupula: Vector2 = p_od + alzado
			var r_cupula: float = lerpf(360.0, 1520.0, ease(h_n, 0.65))
			# Base de ceniza cálida semitransparente
			draw_texture_rect(_tex_nube_suave, Rect2(centro_cupula - Vector2.ONE * r_cupula, Vector2.ONE * r_cupula * 2.0), false, Color(0.28, 0.24, 0.21, 0.72 * fade_h))
			# 10 lóbulos turbulentos suaves con luz rasante cálida en el borde
			for lob in 10:
				var ang_l: float = lob * TAU / 10.0 + t_od * 0.045
				var p_lob: Vector2 = centro_cupula + Vector2.from_angle(ang_l) * (r_cupula * 0.48)
				var r_lob: float = r_cupula * (0.48 + 0.08 * sin(lob * 2.3 + t_od * 0.6))
				var luz_lob: float = clampf(0.45 + 0.35 * cos(ang_l + 0.8), 0.22, 0.85)
				draw_texture_rect(_tex_nube_suave, Rect2(p_lob - Vector2.ONE * r_lob, Vector2.ONE * r_lob * 2.0), false, Color(luz_lob * 0.92, luz_lob * 0.76, luz_lob * 0.64, 0.56 * fade_h))
			# Núcleo incandescente brillante que enfría progresivamente de blanco-dorado a brasa ardiente
			var calor: float = clampf(1.0 - h_n * 0.92, 0.0, 1.0)
			if calor > 0.02:
				var r_fuego: float = r_cupula * lerpf(0.85, 0.55, h_n)
				draw_texture_rect(_tex_brillo_suave, Rect2(centro_cupula - Vector2.ONE * r_fuego, Vector2.ONE * r_fuego * 2.0), false, Color(1.0, 0.62, 0.20, 0.92 * calor * fade_h))
				var r_sol: float = r_cupula * lerpf(0.55, 0.28, h_n)
				draw_texture_rect(_tex_brillo_suave, Rect2(centro_cupula - Vector2.ONE * r_sol, Vector2.ONE * r_sol * 2.0), false, Color(1.0, 0.95, 0.78, 0.95 * calor * fade_h))
