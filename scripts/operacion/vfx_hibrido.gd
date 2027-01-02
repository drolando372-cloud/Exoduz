# VFX Híbrido (60 FPS Android · Godot 4.7):
# Estelas de cohetes/MLRS y ráfagas IFV/MG por Line2D + Tween, humo continuo por GPUParticles2D
# y animaciones mecánicas de brazos/palas para vehículos de ingenieros (Kodiak, EBG, Trojan AVRE).
class_name VfxHibrido

static func estela_cohete(padre: Node, desde: Vector2, hasta: Vector2, color: Color = Color(0.95, 0.86, 0.72, 0.85), grosor: float = 5.0, dura: float = 0.55) -> void:
	if padre == null:
		return
	var linea := Line2D.new()
	linea.width = grosor
	linea.default_color = color
	linea.begin_cap_mode = Line2D.LINE_CAP_ROUND
	linea.end_cap_mode = Line2D.LINE_CAP_ROUND
	linea.points = PackedVector2Array([desde, hasta])
	padre.add_child(linea)
	var tw := linea.create_tween()
	tw.tween_property(linea, "width", 0.5, dura).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(linea, "modulate:a", 0.0, dura)
	tw.tween_callback(linea.queue_free)

static func rafaga_ifv(padre: Node, desde: Vector2, hasta: Vector2, color: Color = Color(1.0, 0.78, 0.36, 0.94)) -> void:
	estela_cohete(padre, desde, hasta, color, 4.2, 0.09)

static var _tex_puff: Texture2D = null

static func _obtener_puff() -> Texture2D:
	if _tex_puff != null:
		return _tex_puff
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var dx: float = (float(x) - 31.5) / 31.5
			var dy: float = (float(y) - 31.5) / 31.5
			var r2: float = dx * dx + dy * dy
			var a: float = pow(maxf(0.0, 1.0 - r2), 2.3)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_tex_puff = ImageTexture.create_from_image(img)
	return _tex_puff

static func emisor_humo_continuo(padre: Node, pos: Vector2, color_humo: Color = Color(0.22, 0.21, 0.20, 0.48), dura: float = 14.0, escala: float = 1.0) -> GPUParticles2D:
	var gpu := GPUParticles2D.new()
	gpu.position = pos
	gpu.texture = _obtener_puff()
	gpu.amount = 20
	gpu.lifetime = 2.6
	gpu.preprocess = 0.35
	gpu.emitting = true
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mat.emission_sphere_radius = 18.0 * escala
	mat.direction = Vector3(0.35, -1.0, 0.0)
	mat.spread = 36.0
	mat.initial_velocity_min = 16.0 * escala
	mat.initial_velocity_max = 42.0 * escala
	mat.gravity = Vector3(10.0, -12.0, 0.0)
	mat.angle_min = -180.0
	mat.angle_max = 180.0
	mat.angular_velocity_min = -32.0
	mat.angular_velocity_max = 32.0
	mat.scale_min = 0.48 * escala
	mat.scale_max = 1.45 * escala
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.16, 0.68, 1.0])
	grad.colors = PackedColorArray([
		Color(color_humo.r, color_humo.g, color_humo.b, 0.0),
		color_humo,
		Color(color_humo.r, color_humo.g, color_humo.b, color_humo.a * 0.65),
		Color(color_humo.r, color_humo.g, color_humo.b, 0.0)
	])
	var rampa := GradientTexture1D.new()
	rampa.gradient = grad
	mat.color_ramp = rampa
	gpu.process_material = mat
	padre.add_child(gpu)
	if dura > 0.0:
		var tw := gpu.create_tween()
		tw.tween_interval(dura)
		tw.tween_callback(func() -> void: gpu.emitting = false)
		tw.tween_interval(2.8)
		tw.tween_callback(gpu.queue_free)
	return gpu

# Animación hidráulica procedural para palas frontales y brazos articulados (Kodiak, EBG, Trojan AVRE).
static func animar_ingeniero(brazo: Node2D, pala: Node2D, activo: bool, reloj: float) -> void:
	if pala != null:
		var meta_x: float = 10.0 + sin(reloj * 4.5) * 3.0 if activo else 0.0
		pala.position.x = lerpf(pala.position.x, meta_x, 0.18)
	if brazo != null:
		var meta_rot: float = sin(reloj * 2.4) * 0.28 if activo else 0.0
		brazo.rotation = lerpf(brazo.rotation, meta_rot, 0.15)

# Estela de una sola línea que envejece: antes cada tramo era un Line2D con su tween y una salva
# dejaba cientos de nodos vivos (PERF-01).
class Estela extends Line2D:
	var _edades := PackedFloat32Array()
	var dura := 0.9
	var suelta := false

	func alargar(p: Vector2) -> void:
		if get_point_count() > 0 and get_point_position(get_point_count() - 1).distance_to(p) < 14.0:
			return
		add_point(p)
		_edades.append(0.0)

	func _process(delta: float) -> void:
		for i in _edades.size():
			_edades[i] += delta
		while not _edades.is_empty() and _edades[0] > dura:
			_edades.remove_at(0)
			remove_point(0)
		if suelta and _edades.is_empty():
			queue_free()

static func estela(padre: Node, color: Color, grosor: float, dura: float) -> Estela:
	var e := Estela.new()
	e.dura = dura
	e.width = grosor
	e.joint_mode = Line2D.LINE_JOINT_ROUND
	e.begin_cap_mode = Line2D.LINE_CAP_ROUND
	e.end_cap_mode = Line2D.LINE_CAP_ROUND
	# Ancha y transparente donde ya se disipa; fina y densa junto a la tobera.
	var ancho := Curve.new()
	ancho.add_point(Vector2(0.0, 1.0))
	ancho.add_point(Vector2(1.0, 0.42))
	e.width_curve = ancho
	var tinta := Gradient.new()
	tinta.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	tinta.colors = PackedColorArray([Color(color, 0.0), Color(color, color.a * 0.55), color])
	e.gradient = tinta
	padre.add_child(e)
	return e
