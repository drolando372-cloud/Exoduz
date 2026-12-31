# Controlador modular de la Horda OTAN (Laboratorio de Pruebas · Canon v1.9).
# Gestiona OB-01 COFFIN (nave de desembarco), Nido Biológico Grande, CH-01 TORCH (lanzallamas)
# y SPG-01 HOWLER (artillería ácida 360°) con tipado estricto GDScript 4.7.
extends Node2D

var op: Node
var coffins: Array[Dictionary] = []
var nidos: Array[Dictionary] = []
var torches: Array[Dictionary] = []
var howlers: Array[Dictionary] = []
var proyectiles: Array[Dictionary] = []
var nubes_acidas: Array[Dictionary] = []

var _tex_coffin: Texture2D
var _tex_nido: Texture2D
var _tex_torch_cuerpo: Texture2D
var _tex_torch_vejiga: Texture2D
var _tex_howler_casco: Texture2D
var _tex_howler_canon: Texture2D
var _vfx_coffin: Texture2D
var _vfx_nido: Texture2D
var _vfx_torch: Texture2D
var _vfx_howler: Texture2D
var _mat_add: CanvasItemMaterial
var _reloj: float = 0.0

func _ready() -> void:
	_tex_coffin = _cargar("res://arte/enemigos/coffin.png")
	_tex_nido = _cargar("res://arte/enemigos/nido_grande.png")
	_tex_torch_cuerpo = _cargar("res://arte/enemigos/torch_cuerpo.png")
	_tex_torch_vejiga = _cargar("res://arte/enemigos/torch_vejiga.png")
	_tex_howler_casco = _cargar("res://arte/enemigos/howler_casco.png")
	_tex_howler_canon = _cargar("res://arte/enemigos/howler_canon.png")
	_vfx_coffin = _cargar("res://arte/enemigos/vfx_coffin_4x4.jpg")
	_vfx_nido = _cargar("res://arte/enemigos/vfx_nido_4x4.jpg")
	_vfx_torch = _cargar("res://arte/enemigos/vfx_torch_4x4.jpg")
	_vfx_howler = _cargar("res://arte/enemigos/vfx_howler_4x4.jpg")
	_mat_add = CanvasItemMaterial.new()
	_mat_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	draw.connect(_dibujar)

func _cargar(ruta: String) -> Texture2D:
	if ResourceLoader.exists(ruta):
		return load(ruta) as Texture2D
	return null

func limpiar() -> void:
	coffins.clear()
	nidos.clear()
	torches.clear()
	howlers.clear()
	proyectiles.clear()
	nubes_acidas.clear()
	queue_redraw()

# Desembarco orbital OB-01 COFFIN: baja, aterriza con golpe sísmico + vapor 4x4 y despliega Nido + especialistas.
func invocar_coffin(donde: Vector2) -> void:
	coffins.append({
		"p": donde,
		"g": PI * 0.5 + randf_range(-0.25, 0.25),
		"t": 0.0,
		"fase": "baja",
		"vida": 2400.0,
		"total": 2400.0,
		"desplegado": false
	})
	if op != null and op.tablero != null:
		op.tablero.anunciar("OB-01 COFFIN EN DESCENSO")
		op.tablero.radio("¡Atención columna! Contactos OB-01 COFFIN en descenso por el sector norte. Preparen cobertura.", "control")

func crear_nido(donde: Vector2) -> void:
	nidos.append({
		"p": donde,
		"g": randf() * TAU,
		"vida": 1600.0,
		"total": 1600.0,
		"ciclo": 0.0,
		"oleada_t": 5.0
	})

func crear_torch(donde: Vector2) -> void:
	torches.append({
		"p": donde,
		"g": 0.0,
		"vida": 380.0,
		"total": 380.0,
		"estado": "avanza",
		"t": 0.0,
		"enfriamiento": 1.2
	})

func crear_howler(donde: Vector2) -> void:
	howlers.append({
		"p": donde,
		"g": PI * 0.5,
		"canon_g": PI * 0.5,
		"vida": 460.0,
		"total": 460.0,
		"estado": "avanza",
		"t": 0.0,
		"recarga": 3.5,
		"retroceso": 0.0
	})

func danar_area(donde: Vector2, radio: float, dano: float) -> void:
	if dano <= 0.0:
		return
	var r_extra: float = radio + 95.0
	for i in range(coffins.size() - 1, -1, -1):
		var c: Dictionary = coffins[i]
		if str(c.fase) != "baja" and (c.p as Vector2).distance_to(donde) < r_extra + 140.0:
			c.vida = float(c.vida) - dano
			if float(c.vida) <= 0.0:
				var pc: Vector2 = c.p as Vector2
				coffins.remove_at(i)
				_soltar_vfx(_vfx_coffin, pc, 2.6, 0.9)
				op.principal.sonido.sonar_enemigo("nido_colapso", 2.0, 0.85)
				op.sacudida = maxf(op.sacudida, 28.0)
				op.tablero.radio("Casco OB-01 COFFIN neutralizado. Zona asegurada.", "control")
	for i in range(nidos.size() - 1, -1, -1):
		var n: Dictionary = nidos[i]
		if (n.p as Vector2).distance_to(donde) < r_extra + 90.0:
			n.vida = float(n.vida) - dano
			if float(n.vida) <= 0.0:
				var pn: Vector2 = n.p as Vector2
				nidos.remove_at(i)
				_soltar_vfx(_vfx_nido, pn, 2.1, 0.85)
				op.estallido.soltar_onda(pn, 1400.0, 0.0)
				op.principal.sonido.sonar_enemigo("nido_colapso", 2.5, 1.0)
				op.sacudida = maxf(op.sacudida, 24.0)
	for i in range(torches.size() - 1, -1, -1):
		var t: Dictionary = torches[i]
		if (t.p as Vector2).distance_to(donde) < r_extra:
			t.vida = float(t.vida) - dano
			if float(t.vida) <= 0.0:
				var pt: Vector2 = t.p as Vector2
				torches.remove_at(i)
				_soltar_vfx(_vfx_torch, pt, 1.2, 0.65)
				op.tablero.radio("Vejiga reventada. CH-01 TORCH fuera de combate.", "mori")
	for i in range(howlers.size() - 1, -1, -1):
		var h: Dictionary = howlers[i]
		if (h.p as Vector2).distance_to(donde) < r_extra + 20.0:
			h.vida = float(h.vida) - dano
			if float(h.vida) <= 0.0:
				var ph: Vector2 = h.p as Vector2
				howlers.remove_at(i)
				_soltar_vfx(_vfx_howler, ph, 1.4, 0.75)
				op.tablero.radio("Blanco SPG-01 HOWLER neutralizado. Humo disipándose, sector despejado.", "mori")

func avanzar(delta: float) -> void:
	_reloj += delta
	if op == null or op.tanque == null:
		return
	var blanco: Vector2 = op.tanque.position
	_avanzar_coffins(delta)
	_avanzar_nidos(delta)
	_avanzar_torches(delta, blanco)
	_avanzar_howlers(delta, blanco)
	_avanzar_proyectiles(delta)
	_avanzar_nubes(delta)
	queue_redraw()

func _avanzar_coffins(delta: float) -> void:
	for c: Dictionary in coffins:
		c.t = float(c.t) + delta
		var tc: float = float(c.t)
		var pc: Vector2 = c.p as Vector2
		if str(c.fase) == "baja":
			if tc >= 2.2:
				c.fase = "tierra"
				c.t = 0.0
				_soltar_vfx(_vfx_coffin, pc, 2.5, 0.88)
				op.principal.sonido.sonar_enemigo("coffin_aterrizaje", 3.0, 1.0)
				op.sacudida = maxf(op.sacudida, 30.0)
				op.estallido.soltar_onda(pc, 1300.0, 0.0)
				op.tablero.radio("OB-01 COFFIN en tierra. Está abriendo bahías y soltando SW-01 SKIMMER.", "mori")
		elif not bool(c.desplegado) and tc >= 1.4:
			c.desplegado = true
			crear_nido(pc + Vector2(0.0, 240.0))
			crear_torch(pc + Vector2(-180.0, 160.0))
			crear_torch(pc + Vector2(180.0, 160.0))
			crear_howler(pc + Vector2(-260.0, -90.0))
			crear_howler(pc + Vector2(260.0, -90.0))
		elif randf() < delta * 6.0:
			op.humo.soltar(pc + Vector2(randf_range(-90, 90), randf_range(-90, 90)), Vector2(25.0, -45.0), 20.0, 52.0, 1.4, Color(0.38, 0.38, 0.36, 0.25))

func _avanzar_nidos(delta: float) -> void:
	for n: Dictionary in nidos:
		n.ciclo = float(n.ciclo) + delta
		n.oleada_t = float(n.oleada_t) - delta
		var pn: Vector2 = n.p as Vector2
		var hp_pct: float = float(n.vida) / maxf(1.0, float(n.total))
		if hp_pct < 0.75 and randf() < delta * (10.0 if hp_pct < 0.5 else 5.0):
			op.humo.soltar(pn + Vector2(randf_range(-50, 50), randf_range(-50, 50)), Vector2(18.0, -50.0), 20.0, 56.0, 1.5, Color(0.24, 0.28, 0.22, 0.36))
		if float(n.oleada_t) <= 0.0:
			n.oleada_t = 14.0
			if torches.size() < 4:
				crear_torch(pn + Vector2.from_angle(randf() * TAU) * 110.0)
			if howlers.size() < 3:
				crear_howler(pn + Vector2.from_angle(randf() * TAU) * 150.0)

func _avanzar_torches(delta: float, blanco: Vector2) -> void:
	for t: Dictionary in torches:
		var pt: Vector2 = t.p as Vector2
		var dir: Vector2 = blanco - pt
		var dist: float = dir.length()
		if dist > 1.0:
			t.g = lerp_angle(float(t.g), dir.angle(), minf(1.0, delta * 5.0))
		t.enfriamiento = maxf(0.0, float(t.enfriamiento) - delta)
		var est: String = str(t.estado)
		if est == "avanza":
			if dist > 260.0:
				t.p = pt + dir.normalized() * 105.0 * delta
			elif float(t.enfriamiento) <= 0.0:
				t.estado = "carga"
				t.t = 0.45
				op.tablero.radio("¡Cuidado el frente! Un CH-01 TORCH presurizando... ¡retrocedan o nos cocina la torreta!", "wilk")
		elif est == "carga":
			t.t = float(t.t) - delta
			if float(t.t) <= 0.0:
				t.estado = "chorro"
				t.t = 1.2
				op.principal.sonido.sonar_enemigo("torch_chorro", 1.5, randf_range(0.94, 1.06))
				var frente_t: Vector2 = Vector2.from_angle(float(t.g))
				_soltar_vfx(_vfx_torch, pt + frente_t * 140.0, 1.35, 0.95, float(t.g))
		elif est == "chorro":
			t.t = float(t.t) - delta
			if dist < 310.0:
				op.herir(26.0 * delta, pt, false)
			if float(t.t) <= 0.0:
				t.estado = "avanza"
				t.enfriamiento = 3.2

func _avanzar_howlers(delta: float, blanco: Vector2) -> void:
	for h: Dictionary in howlers:
		var ph: Vector2 = h.p as Vector2
		var dir: Vector2 = blanco - ph
		var dist: float = dir.length()
		h.retroceso = maxf(0.0, float(h.retroceso) - delta * 3.5)
		h.recarga = maxf(0.0, float(h.recarga) - delta)
		if dist > 1.0:
			h.canon_g = lerp_angle(float(h.canon_g), dir.angle(), minf(1.0, delta * 3.8))
		var est: String = str(h.estado)
		if est == "avanza":
			if dist > 780.0:
				h.g = lerp_angle(float(h.g), dir.angle(), minf(1.0, delta * 2.5))
				h.p = ph + dir.normalized() * 64.0 * delta
			elif float(h.recarga) <= 0.0:
				h.estado = "carga"
				h.t = 0.65
		elif est == "carga":
			h.t = float(h.t) - delta
			if float(h.t) <= 0.0:
				h.estado = "avanza"
				h.recarga = 5.4
				h.retroceso = 1.0
				op.principal.sonido.sonar_enemigo("howler_disparo", 1.5, randf_range(0.92, 1.06))
				var dest: Vector2 = blanco + Vector2(randf_range(-90.0, 90.0), randf_range(-90.0, 90.0))
				proyectiles.append({"de": ph, "a": dest, "p": ph, "t": 0.0, "dura": 1.65})
				op.tablero.radio("¡Fuego de HOWLER en camino! Dispersen la formación.", "control")

func _avanzar_proyectiles(delta: float) -> void:
	for i in range(proyectiles.size() - 1, -1, -1):
		var pr: Dictionary = proyectiles[i]
		pr.t = float(pr.t) + delta
		var k: float = clampf(float(pr.t) / float(pr.dura), 0.0, 1.0)
		pr.p = (pr.de as Vector2).lerp(pr.a as Vector2, k)
		if k >= 1.0:
			var imp: Vector2 = pr.a as Vector2
			proyectiles.remove_at(i)
			_soltar_vfx(_vfx_howler, imp, 1.5, 0.78)
			op.principal.sonido.sonar_enemigo("howler_acido", 1.5, randf_range(0.94, 1.08))
			nubes_acidas.append({"p": imp, "t": 5.5, "r": 145.0})
			if op.tanque.position.distance_to(imp) < 155.0:
				op.herir(42.0, imp, false)

func _avanzar_nubes(delta: float) -> void:
	for i in range(nubes_acidas.size() - 1, -1, -1):
		var nb: Dictionary = nubes_acidas[i]
		nb.t = float(nb.t) - delta
		var pn: Vector2 = nb.p as Vector2
		if randf() < delta * 9.0:
			op.humo.soltar(pn + Vector2(randf_range(-70, 70), randf_range(-70, 70)), Vector2(14.0, -24.0), 22.0, 48.0, 1.2, Color(0.36, 0.44, 0.28, 0.24))
		if op.tanque.position.distance_to(pn) < float(nb.r):
			op.herir(10.0 * delta, pn, false)
		if float(nb.t) <= 0.0:
			nubes_acidas.remove_at(i)

func _soltar_vfx(tex: Texture2D, donde: Vector2, escala: float, dura: float, rot: float = -999.0) -> void:
	if tex == null:
		return
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.hframes = 4
	spr.vframes = 4
	spr.frame = 0
	spr.position = donde
	spr.rotation = randf() * TAU if rot < -900.0 else rot
	spr.scale = Vector2.ONE * escala
	spr.material = _mat_add
	add_child(spr)
	var tw := create_tween()
	tw.tween_property(spr, "frame", 15, dura)
	tw.parallel().tween_property(spr, "modulate:a", 0.0, dura + 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(spr.queue_free)

func _dibujar() -> void:
	# Nubes corrosivas leves verde-gris en suelo
	for nb: Dictionary in nubes_acidas:
		var a: float = clampf(float(nb.t) / 5.5, 0.0, 1.0)
		draw_circle(nb.p as Vector2, float(nb.r), Color(0.32, 0.40, 0.24, 0.16 * a))
	# Nidos Biológicos Grandes (respiración asimétrica + degradación física)
	if _tex_nido != null:
		for n: Dictionary in nidos:
			var pn: Vector2 = n.p as Vector2
			var f_ciclo: float = fmod(float(n.ciclo), 3.1)
			var resp: float = 1.0 + (0.025 * sin(f_ciclo / 1.8 * PI * 0.5) if f_ciclo < 1.8 else (0.025 if f_ciclo < 2.2 else lerpf(0.025, -0.01, (f_ciclo - 2.2) / 0.9)))
			var hp_pct: float = float(n.vida) / maxf(1.0, float(n.total))
			var tinte: Color = Color(1.0, 1.0, 1.0) if hp_pct > 0.5 else Color(0.82, 0.76, 0.70)
			draw_set_transform(pn, float(n.g), Vector2.ONE * resp)
			draw_texture_rect(_tex_nido, Rect2(-185, -185, 370, 370), false, tinte)
	# OB-01 COFFIN (~42 m = ~6.4x IS-2 -> ~680 px de largo visual)
	if _tex_coffin != null:
		for c: Dictionary in coffins:
			var pc: Vector2 = c.p as Vector2
			var g_c: float = float(c.g)
			var baja: bool = str(c.fase) == "baja"
			var k: float = clampf(float(c.t) / 2.2, 0.0, 1.0) if baja else 1.0
			var esc: float = lerpf(1.38, 1.0, k) if baja else (1.0 + 0.015 * sin(_reloj * 1.9))
			var sombra_off: Vector2 = Vector2(95.0, 130.0) * (1.0 - k) + Vector2(18.0, 24.0)
			draw_set_transform(pc + sombra_off, g_c, Vector2.ONE * lerpf(0.82, 1.02, k))
			draw_texture_rect(_tex_coffin, Rect2(-310, -165, 620, 330), false, Color(0, 0, 0, 0.36))
			draw_set_transform(pc, g_c, Vector2.ONE * esc)
			draw_texture_rect(_tex_coffin, Rect2(-310, -165, 620, 330), false)
	# CH-01 TORCH (~0.83x IS-2 -> ~145 px)
	if _tex_torch_cuerpo != null:
		for t: Dictionary in torches:
			var pt: Vector2 = t.p as Vector2
			var gt: float = float(t.g)
			var infla: float = 1.12 if str(t.estado) == "carga" else 1.0
			draw_set_transform(pt + Vector2(8, 10), gt, Vector2.ONE)
			draw_texture_rect(_tex_torch_cuerpo, Rect2(-74, -42, 148, 84), false, Color(0, 0, 0, 0.38))
			draw_set_transform(pt, gt, Vector2(1.0, infla))
			draw_texture_rect(_tex_torch_cuerpo, Rect2(-74, -42, 148, 84), false)
			if _tex_torch_vejiga != null:
				for s: float in [-1.0, 1.0]:
					draw_set_transform(pt + Vector2(-8.0, s * 28.0).rotated(gt), gt, Vector2(1.0, s * infla))
					draw_texture_rect(_tex_torch_vejiga, Rect2(-36, -16, 72, 32), false)
	# SPG-01 HOWLER (~1.0x IS-2 -> ~170 px casco + cañón 360°)
	if _tex_howler_casco != null:
		for h: Dictionary in howlers:
			var ph: Vector2 = h.p as Vector2
			var gh: float = float(h.g)
			var gc: float = float(h.canon_g)
			draw_set_transform(ph + Vector2(10, 12), gh, Vector2.ONE)
			draw_texture_rect(_tex_howler_casco, Rect2(-84, -64, 168, 128), false, Color(0, 0, 0, 0.40))
			draw_set_transform(ph, gh, Vector2.ONE)
			draw_texture_rect(_tex_howler_casco, Rect2(-84, -64, 168, 128), false)
			if _tex_howler_canon != null:
				var rec: Vector2 = Vector2(-18.0 * float(h.retroceso), 0.0).rotated(gc)
				draw_set_transform(ph + rec, gc, Vector2.ONE)
				draw_texture_rect(_tex_howler_canon, Rect2(-64, -34, 185, 68), false)
	# Proyectiles parabólicos de HOWLER con sombra
	for pr: Dictionary in proyectiles:
		var k: float = clampf(float(pr.t) / float(pr.dura), 0.0, 1.0)
		var arco: float = sin(k * PI) * 190.0
		var pp: Vector2 = pr.p as Vector2
		draw_circle(pp, 9.0, Color(0.0, 0.0, 0.0, 0.35))
		draw_circle(pp + Vector2(0.0, -arco), 11.0, Color(0.62, 0.48, 0.18, 0.95))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
