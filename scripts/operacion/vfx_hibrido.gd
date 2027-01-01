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

static func emisor_humo_continuo(padre: Node, pos: Vector2, color_humo: Color = Color(0.18, 0.17, 0.16, 0.55), dura: float = 14.0, escala: float = 1.0) -> GPUParticles2D:
	var gpu := GPUParticles2D.new()
	gpu.position = pos
	gpu.amount = 24
	gpu.lifetime = 2.6
	gpu.preprocess = 0.4
	gpu.emitting = true
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mat.emission_sphere_radius = 28.0 * escala
	mat.direction = Vector3(0.35, -1.0, 0.0)
	mat.spread = 32.0
	mat.initial_velocity_min = 18.0 * escala
	mat.initial_velocity_max = 46.0 * escala
	mat.gravity = Vector3(12.0, -14.0, 0.0)
	mat.scale_min = 8.0 * escala
	mat.scale_max = 22.0 * escala
	mat.color = color_humo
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
