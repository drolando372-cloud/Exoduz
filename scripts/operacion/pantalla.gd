# Lo que la cámara no puede enseñar en el mapa: otros lugares del mundo, vistos desde arriba con
# la misma gente del juego, y el teléfono de la esquina. Va debajo de la radio y de los mandos.
extends Control

# Qué parte del radio de la grieta es ya caída libre.
const GRIETA := 0.56
var op: Node
# El lugar que se ve: su foto, cuántos píxeles mide un metro y hacia dónde caen las sombras.
var _foto: Texture2D
var _metro := 10.5
var _sol := Vector2(0.6, 0.4)
var foco := Vector2.ZERO
var zoom := 1.0
var luz := 1.0
var _tapa := 0.0
var _tapa_va := 0.0
var _tapa_dura := 0.6
var gente: Array[Dictionary] = []
# {p, r: radio en píxeles de la foto, abre: 0 a 1}
var grieta := {}
var _t := 0.0
var _plano: Node2D
var _figuras: Node2D
var _polvo: Array[Dictionary] = []
# Por dónde se puede caminar en esta foto: calles, plazas y playa. Nadie corre sobre un techo.
var calles: Array[Rect2] = []
# Algo alto que se vence hacia la grieta: el rectángulo que ocupa en la foto, su punta y cuánto cedió.
var torre := {}
var _copia: BackBufferCopy
var _agujero: Sprite2D
var telefono := {}
# La luz del cielo, vista desde arriba: cuánto lleva encendida; negativo, apagada.
var _luz_alta := -1.0

func encender_luz() -> void:
	_luz_alta = 0.0

func apagar_luz() -> void:
	_luz_alta = -1.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_plano = Node2D.new()
	_plano.draw.connect(_dibujar_plano)
	add_child(_plano)
	_copia = BackBufferCopy.new()
	_copia.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_copia.visible = false
	add_child(_copia)
	_agujero = Sprite2D.new()
	_agujero.texture = Datos.arte("luz")
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/operacion/grieta.gdshader")
	_agujero.material = m
	_agujero.visible = false
	add_child(_agujero)
	_figuras = Node2D.new()
	_figuras.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_figuras.draw.connect(_dibujar_gente)
	add_child(_figuras)

# --- Lugares ---

func abrir(cual: String, metro: float, desde: Vector2, z: float, sol: Vector2 = Vector2(0.6, 0.4)) -> void:
	_foto = Datos.foto(cual)
	_metro = metro
	_sol = sol
	foco = desde
	zoom = z
	luz = 1.0
	gente.clear()
	_polvo.clear()
	calles.clear()
	torre = {}
	grieta = {}
	_copia.visible = false
	_agujero.visible = false

func cerrar() -> void:
	_foto = null
	_copia.visible = false
	_agujero.visible = false
	gente.clear()
	grieta = {}
	_polvo.clear()
	queue_redraw()
	_plano.queue_redraw()
	_figuras.queue_redraw()

func hay() -> bool:
	return _foto != null

# De negro a la escena o de la escena a negro.
func fundir(a_negro: bool, dura: float = 0.6) -> void:
	_tapa_va = 1.0 if a_negro else 0.0
	_tapa_dura = dura

func persona(quien: String, p: Vector2, giro: float, pose: String = "") -> Dictionary:
	var g := {"q": quien, "p": p, "g": giro, "pose": pose, "v": Vector2.ZERO, "fase": randf(), "cae": 0.0, "tarda": 0.0, "modo": Figuras.QUIETO}
	gente.append(g)
	return g

# Una multitud repartida dentro de los rectángulos, sin montarse unos en otros.
func multitud(donde: Array, cuantos: int, quienes: Array, semilla: int, pose: String = "") -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var area := 0.0
	for r: Rect2 in donde:
		area += r.get_area()
	for i in cuantos:
		var toca := azar.randf() * area
		for r: Rect2 in donde:
			toca -= r.get_area()
			if toca > 0.0:
				continue
			for intento in 8:
				var p := r.position + Vector2(azar.randf(), azar.randf()) * r.size
				if gente.any(func(g: Dictionary) -> bool: return g.p.distance_squared_to(p) < _metro * _metro * 0.72):
					continue
				persona(quienes[azar.randi() % quienes.size()], p, azar.randf() * TAU, pose if azar.randf() < 0.30 else "")
				break
			break

func _pisable(p: Vector2) -> bool:
	return calles.is_empty() or calles.any(func(r: Rect2) -> bool: return r.has_point(p))

# El rumbo más parecido al suyo que no se sale de la calle.
func _por_la_calle(g: Dictionary) -> void:
	for giro: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5, 2.1, -2.1]:
		var v: Vector2 = (g.v as Vector2).rotated(giro)
		if _pisable(g.p + v * 0.35) and (grieta.is_empty() or (g.p + v * 0.35 as Vector2).distance_to(grieta.p) > grieta.r * GRIETA):
			g.v = v
			return

# El suelo cede en `p`: los de encima caen y los demás corren.
func partir(p: Vector2, radio: float) -> void:
	grieta = {"p": p, "r": radio, "abre": 0.0}
	for g in gente:
		var d: Vector2 = g.p - p
		g.tarda = 0.18 + d.length() / radio * 0.22 + randf() * 0.35
		g.pose = ""
		g.v = d.normalized().rotated(randf_range(-0.35, 0.35)) * _metro * randf_range(3.4, 5.0)

# --- Teléfono de la esquina ---

# `cara` es una foto apaisada o un retrato; `pie`, lo que se lee debajo; `graba`, si parpadea REC.
func llamar(cara: Texture2D, pie: String, graba: bool, ancho: float = 300.0) -> void:
	telefono = {"cara": cara, "pie": pie, "graba": graba, "ancho": ancho, "entra": 0.0, "sale": false, "negro": false}

func rotular(pie: String) -> void:
	if not telefono.is_empty():
		telefono.pie = pie

func colgar() -> void:
	if not telefono.is_empty():
		telefono.sale = true

# --- Cada cuadro ---

func _process(delta: float) -> void:
	if op.terminado:
		telefono = {}
	_t += delta
	if _luz_alta >= 0.0:
		_luz_alta += delta
	_tapa = move_toward(_tapa, _tapa_va, delta / maxf(_tapa_dura, 0.01))
	if not telefono.is_empty():
		telefono.entra = move_toward(telefono.entra, 0.0 if telefono.sale else 1.0, delta * 3.0)
		if telefono.sale and telefono.entra <= 0.0:
			telefono = {}
	queue_redraw()
	if _foto == null:
		return
	if not grieta.is_empty():
		grieta.abre = minf(1.0, grieta.abre + delta / 1.5)
		if grieta.abre < 0.9:
			for i in 3:
				var a := Vector2.from_angle(randf() * TAU)
				_polvo.append({"p": grieta.p + a * grieta.r * grieta.abre * 0.7, "v": a * grieta.r * randf_range(0.3, 1.1), "t": 0.0, "r": grieta.r * randf_range(0.12, 0.3)})
	for i in range(_polvo.size() - 1, -1, -1):
		var q := _polvo[i]
		q.t += delta
		q.p += q.v * delta
		q.v *= exp(-2.2 * delta)
		if q.t > 1.4:
			_polvo.remove_at(i)
	for i in range(gente.size() - 1, -1, -1):
		var g := gente[i]
		if g.cae > 0.0:
			g.cae += delta * 1.8
			g.p = g.p.lerp(grieta.p, 1.0 - exp(-3.0 * delta))
			if g.cae > 1.0:
				gente.remove_at(i)
			continue
		if not grieta.is_empty() and g.p.distance_to(grieta.p) < grieta.r * GRIETA * ease(grieta.abre, 0.5):
			g.cae = 0.01
			continue
		if g.v == Vector2.ZERO:
			continue
		g.tarda -= delta
		if g.tarda > 0.0:
			# Primero se vuelve a mirar qué fue eso.
			g.g = lerp_angle(g.g, (grieta.p - g.p).angle() if not grieta.is_empty() else g.g, 1.0 - exp(-9.0 * delta))
			continue
		if not calles.is_empty() and not _pisable(g.p + (g.v as Vector2) * 0.35):
			_por_la_calle(g)
		var va: Vector2 = g.v
		g.modo = Figuras.CORRE if va.length() > _metro * 2.2 else Figuras.CAMINA
		g.g = lerp_angle(g.g, va.angle(), 1.0 - exp(-10.0 * delta))
		g.p += va * delta
		g.fase = fposmod(g.fase + va.length() * delta / (_metro * 1.35 * Figuras.ciclo(g.modo) / Figuras.METRO), 1.0)
		if g.has("hasta") and g.p.distance_to(g.hasta) < va.length() * delta * 1.6:
			g.v = Vector2.ZERO
			g.modo = Figuras.QUIETO
	var tiembla := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * float(op.sacudida) * 0.5
	# La foto cubre siempre toda la pantalla.
	var mide := _foto.get_size()
	zoom = maxf(zoom, maxf((size.x + 30.0) / mide.x, (size.y + 30.0) / mide.y))
	var medio := (size + Vector2(24, 24)) * 0.5 / zoom
	foco = foco.clamp(medio, mide - medio)
	_plano.scale = Vector2.ONE * zoom
	_plano.position = size * 0.5 - foco * zoom + tiembla
	# Las figuras se dibujan a la escala del juego: aquí se encogen a la de la foto.
	var k := _metro * 1.35 / Figuras.METRO
	_figuras.scale = Vector2.ONE * zoom * k
	_figuras.position = _plano.position
	_tragar()
	_plano.queue_redraw()
	_figuras.queue_redraw()

# La misma grieta del mapa: curva lo que tenga debajo, aquí la foto.
func _tragar() -> void:
	var hay_grieta: bool = not grieta.is_empty() and Calidad.nivel > 0
	_copia.visible = hay_grieta
	_agujero.visible = hay_grieta
	if not hay_grieta:
		return
	var abre: float = maxf(0.02, ease(grieta.abre, 0.45))
	var mide_g: float = grieta.r * 3.75 * abre * zoom
	_agujero.position = _plano.position + (grieta.p as Vector2) * zoom
	_agujero.scale = Vector2.ONE * mide_g / _agujero.texture.get_width()
	_agujero.material.set_shader_parameter("fuerza", minf(1.0, abre * 1.6) + 0.45 * sin(minf(1.0, grieta.abre) * PI))
	_agujero.material.set_shader_parameter("lado", Vector2.ONE * mide_g / get_viewport_rect().size)
	if not torre.is_empty():
		torre.cede = minf(1.0, torre.cede + get_process_delta_time() / 2.6)

# La torre es una malla: su punta es lo más alto y se corre más que sus patas.
func _dibujar_torre() -> void:
	var r: Rect2 = torre.r
	var punta: Vector2 = torre.punta
	var k: float = pow(float(torre.cede), 2.2)
	var cae: Vector2 = ((grieta.p if not grieta.is_empty() else punta) as Vector2) - punta
	var puntos := PackedVector2Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var n := 12
	for y in n + 1:
		for x in n + 1:
			var p := r.position + r.size * Vector2(x, y) / n
			var u := (p - r.get_center()) / (r.size * 0.5)
			var alto := pow(maxf(0.0, 1.0 - maxf(absf(u.x), absf(u.y))), 0.8)
			puntos.append(p + cae * alto * 0.62 * k)
			uvs.append(p / _foto.get_size())
			if x < n and y < n:
				var a := y * (n + 1) + x
				indices.append_array(PackedInt32Array([a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]))
	RenderingServer.canvas_item_add_triangle_array(_plano.get_canvas_item(), indices, puntos, PackedColorArray([Color(luz, luz, luz * 1.04)]), uvs, PackedInt32Array(), PackedFloat32Array(), _foto.get_rid())

func _dibujar_plano() -> void:
	if _foto == null:
		return
	_plano.draw_rect(Rect2(-4000, -4000, 9000, 9000), Color.BLACK)
	_plano.draw_texture(_foto, Vector2.ZERO, Color(luz, luz, luz * 1.04))
	if not torre.is_empty():
		_dibujar_torre()
	if not grieta.is_empty() and Calidad.nivel <= 0:
		var a: float = ease(grieta.abre, 0.45)
		var lado: float = grieta.r * 2.0 * a
		var dibujo := Datos.arte("grieta")
		Trazo.halo(_plano, grieta.p, lado * 0.62, Color(0, 0, 0, 0.7))
		_plano.draw_texture_rect(dibujo, Rect2(grieta.p - Vector2(lado, lado) * 0.5, Vector2(lado, lado)), false, Color(0.9, 0.92, 0.86) * Color(luz, luz, luz, 1.0))
	for q in _polvo:
		Trazo.halo(_plano, q.p, q.r * (1.0 + q.t * 2.0), Color(0.30, 0.28, 0.25, 0.42 * (1.0 - q.t / 1.4)))

func _dibujar_gente() -> void:
	if _foto == null:
		return
	var k := _metro * 1.35 / Figuras.METRO
	var antes := [Trazo.sol, Trazo.fuerza]
	Trazo.sol = _sol
	Trazo.fuerza = 0.9 * luz
	for g in gente:
		var tinte := Color(luz, luz, luz, 1.0 - clampf(g.cae, 0.0, 1.0))
		Figuras.poner(_figuras, g.q, g.p / k, g.g, g.modo, g.fase, _t + g.fase * 9.0, g.pose if g.modo == Figuras.QUIETO else "", tinte)
	Trazo.sol = antes[0]
	Trazo.fuerza = antes[1]

func _draw() -> void:
	pass

# Encima de todo lo demás de esta capa: el negro y el teléfono.
class Encima extends Control:
	var p: Control
	func _process(_delta: float) -> void:
		queue_redraw()
	func _draw() -> void:
		if p._luz_alta >= 0.0:
			p.dibujar_luz(self)
		if p._tapa > 0.0:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, p._tapa))
		if not p.telefono.is_empty():
			p.dibujar_telefono(self)

# Entre la cámara y el suelo: una aguja mirada de punta. Abajo todo se queda sin color.
func dibujar_luz(l: Control) -> void:
	var c := size * 0.5
	var k := smoothstep(0.0, 1.6, _luz_alta)
	var tiembla := 1.0 + 0.05 * sin(_t * 3.1) + 0.03 * sin(_t * 7.7)
	l.draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.05, 0.42 * k))
	var salta := maxf(0.0, 1.0 - _luz_alta * 2.2) if _luz_alta > 0.05 else 1.0
	Trazo.halo(l, c, 560.0 * k * tiembla, Color(0.72, 0.84, 1.0, 0.24 * k))
	Trazo.halo(l, c, 230.0 * k * tiembla, Color(0.86, 0.93, 1.0, 0.50 * k))
	Trazo.halo(l, c, 84.0 * k, Color(1, 1, 1, 0.95 * k))
	Trazo.disco(l, c, 15.0 * k * tiembla, Color.WHITE)
	for i in 4:
		var d := Vector2.from_angle(i * PI / 2.0 + PI / 4.0)
		var n := d.orthogonal() * 3.4
		l.draw_colored_polygon(PackedVector2Array([c + n, c + d * 250.0 * k * tiembla, c - n]), Color(0.93, 0.97, 1.0, 0.36 * k))
	if salta > 0.0:
		l.draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.85 * salta))

func dibujar_telefono(l: Control) -> void:
	var f := telefono
	var cara: Texture2D = f.cara
	var entra: float = 1.0 - pow(1.0 - float(f.entra), 3.0)
	var w: float = f.ancho
	var h: float = w * cara.get_height() / cara.get_width()
	# A la derecha, entre el botón de pausa y los de disparo.
	var centro := Vector2(size.x - w * 0.5 - (54.0 if op.escena else 190.0), 124.0 + h * 0.5 + (1.0 - entra) * -(h + 160.0))
	var tiembla := Vector2(sin(_t * 1.7) * 1.6, sin(_t * 2.3) * 1.3)
	l.draw_set_transform(centro + tiembla, -0.025 + 0.008 * sin(_t * 1.1), Vector2.ONE)
	var r := Rect2(-w * 0.5, -h * 0.5, w, h)
	l.draw_style_box(_borde(Color(0, 0, 0, 0.5), 20), r.grow(15.0))
	l.draw_style_box(_borde(Color(0.055, 0.06, 0.065), 18), r.grow(11.0))
	l.draw_rect(r, Color.BLACK)
	if not f.negro:
		l.draw_texture_rect(cara, r, false, Color(0.96, 0.98, 1.0))
	for i in range(0, int(h), 5):
		l.draw_rect(Rect2(r.position + Vector2(0, i), Vector2(w, 1.0)), Color(0, 0, 0, 0.10))
	var fuente := ThemeDB.fallback_font
	if f.graba and fmod(_t, 1.2) < 0.75:
		Trazo.disco(l, r.position + Vector2(17, 17), 6.0, Color(0.90, 0.13, 0.10))
		l.draw_string(fuente, r.position + Vector2(29, 23), "REC", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
	if f.pie != "":
		l.draw_rect(Rect2(r.position + Vector2(0, h - 25.0), Vector2(w, 25.0)), Color(0, 0, 0, 0.55))
		l.draw_string(fuente, r.position + Vector2(8, h - 7.0), f.pie, HORIZONTAL_ALIGNMENT_LEFT, w - 16.0, 16, Estilo.HUESO)
	l.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _borde(c: Color, radio: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radio)
	return s

# Se añade después de los mandos y antes de la radio.
func tapa() -> Control:
	var e := Encima.new()
	e.p = self
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return e
