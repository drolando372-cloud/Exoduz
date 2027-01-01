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
var _nukes_prog: Array[Dictionary] = []
var _ondas_nuke: Array[Dictionary] = []
var _zonas_rad: Array[Dictionary] = []
var _pala := 0.0
var _sombras: Node2D
var _tex_geran: Texture2D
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
			"t": -0.35 * i, "dura": 4.0, "nodo": piv, "tobera": tobera
		})
	_sonidos_prog.append({"nombre": "geran_turbina", "t": 1.2, "vol": -1.0, "tono": 1.14, "p": centro, "doppler": 0.14})
	_sonidos_prog.append({"nombre": "geran_turbina", "t": 2.6, "vol": 1.0, "tono": 0.88, "p": centro, "doppler": -0.12})

# Pasada orientable del A-10 (Sección 2.2 + BUG-11):
# ETA 4.0 s · Franja ~11 m × 50 m (280 × 1280 px) · 32 impactos 30 mm (900–1200 HP) · BRRRT +0.35 s después.
func pasada_a10(centro: Vector2, dir_pasada: Vector2 = Vector2.RIGHT) -> void:
	var d: Vector2 = dir_pasada.normalized() if dir_pasada.length() > 0.01 else Vector2.RIGHT
	aviones.append({"p": centro - d * 14800.0, "d": d, "t": 0.0})
	var n := 32
	var largo_franja := 1280.0
	var ancho_franja := 280.0
	for i in n:
		var u_f: float = (float(i) / float(n - 1)) - 0.5
		var p := centro + d * (u_f * largo_franja) + d.orthogonal() * randf_range(-ancho_franja * 0.45, ancho_franja * 0.45)
		_rafaga_a10.append({"p": p, "d": d, "t": 4.0 + i * 0.028, "n": i})
	_sonidos_prog.append({"nombre": "a10_impactos", "t": 4.0, "vol": 2.0, "tono": 1.0, "p": centro, "doppler": 0.0})
	_sonidos_prog.append({"nombre": "a10_brrrt", "t": 4.35, "vol": 3.0, "tono": 1.0, "p": centro, "doppler": -0.05})

# Detonación Nuclear Táctica (Sección 2.2): ETA 7.0 s (sirena regional de 4.0 s arrancando a T=3.0 s).
func ataque_nuclear_tactico(centro: Vector2) -> void:
	_nukes_prog.append({"p": centro, "t": 7.0})
	_sonidos_prog.append({"nombre": "nuke_sirena", "t": 3.0, "vol": 1.5, "tono": 1.0, "p": centro, "doppler": 0.0})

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
		if a.t > 7.5:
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
			var origen: Vector2 = p - d * 720.0 - ALTURA * 1.4
			# BUG-11: Lluvia densa de 30 mm (trazadoras, chispas, polvo y micro-detonaciones HEI).
			op.fuego.trazo(origen, p, 7.5, 0.055, Color(1.0, 0.84, 0.44, 0.95))
			op.impactos.bala(p, d, 2.0)
			op.impactos.chispa(p, 26.0)
			op.fuego.soltar(p, Vector2.ZERO, 24.0, 52.0, 0.11, Color(1.0, 0.70, 0.26, 0.92))
			op.humo.soltar(p, d * 55.0 + Vector2(0, -36.0), 18.0, 58.0, randf_range(0.9, 1.8), Color(0.46, 0.42, 0.36, 0.42))
			# Daño calibrado top-attack 30 mm: ~1050 HP en pasada completa (letal vs IFV/infantería, crítico/letal vs MBT).
			op.unidades.danar_area(p, 130.0, 72.0, "aliado")
			op.marea.golpear(p, p, 140.0, 120.0, 12, true)
			if int(r.n) % 4 == 0:
				op.sacudida = maxf(op.sacudida, 6.0)
				op.principal.sonido.sonar_impacto("canon", "metal", p, op.tanque.position, -3.0)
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
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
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
