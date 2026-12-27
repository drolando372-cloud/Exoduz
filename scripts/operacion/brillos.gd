# Lo que tiene luz propia: las venas de la grieta y el neón de los puestos.
# Va por encima de criaturas y cadáveres para que nada lo tape.
extends Node2D

const NEON := Color(0.16, 0.84, 1.0)
var op: Node
var _venas: Texture2D
var _redonda: Texture2D

func _ready() -> void:
	_venas = Datos.arte("grieta_brillo")
	_redonda = Datos.arte("luz")
	var suma := CanvasItemMaterial.new()
	suma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = suma

# Dos golpes y un silencio, como un corazón enfermo. Va de 0 a 1.
static func latido(t: float) -> float:
	var f := fposmod(t, 1.7)
	return clampf(exp(-pow((f - 0.16) / 0.10, 2.0)) + 0.62 * exp(-pow((f - 0.48) / 0.13, 2.0)), 0.0, 1.0)

# Con poca energía el neón titubea; sin energía se apaga.
static func energia(reserva: float, t: float) -> float:
	if reserva <= 0.0:
		return 0.0
	if reserva < 0.16 and fposmod(t * 1.9, 1.0) < 0.28 + 0.2 * sin(t * 13.0):
		return 0.25
	return 0.94 + 0.06 * sin(t * 47.0)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var t: float = op.tiempo
	for o: Dictionary in op.especiales:
		var p: Vector2 = o.p
		if not op.vista.grow(420.0).has_point(p):
			continue
		if o.tipo == "grieta" and o.vivo:
			var golpe := latido(t + p.x * 0.01)
			var lado: Vector2 = Vector2(o.t) * (1.0 + 0.035 * golpe)
			draw_set_transform(p, o.g, Vector2.ONE)
			draw_texture_rect(_venas, Rect2(-lado * 0.5, lado), false, Color(1, 1, 1, 0.42 + 0.58 * golpe))
			var boca: Vector2 = lado * (0.34 + 0.10 * golpe)
			draw_texture_rect(_redonda, Rect2(-boca * 0.5, boca), false, Color(1.0, 0.05, 0.12, 0.45 + 0.5 * golpe))
		elif o.tipo == "estacion":
			_neon(p, Vector2(o.t) * 0.54, o.g, energia(o.reserva, t), true)
		elif o.tipo == "puesto_control":
			_neon(p, Vector2(o.t) * 0.47, o.g, energia(1.0, t), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Tubos en las esquinas; la cruz dice que ahí se repara.
func _neon(p: Vector2, medio: Vector2, giro: float, fuerza: float, cruz: bool) -> void:
	if fuerza <= 0.0:
		return
	draw_set_transform(p, giro, Vector2.ONE)
	var largo := minf(medio.x, medio.y) * 0.55
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var e := Vector2(medio.x * sx, medio.y * sy)
			var tubo := PackedVector2Array([e - Vector2(largo * sx, 0), e, e - Vector2(0, largo * sy)])
			draw_polyline(tubo, Color(NEON, 0.22 * fuerza), 20.0)
			draw_polyline(tubo, Color(NEON, 0.55 * fuerza), 9.0)
			draw_polyline(tubo, Color(0.85, 1.0, 1.0, fuerza), 3.5)
	if cruz:
		draw_set_transform(p, 0.0, Vector2.ONE)
		draw_arc(Vector2.ZERO, 40.0, 0.0, TAU, 40, Color(NEON, 0.8 * fuerza), 6.0)
		for d: Vector2 in [Vector2(20, 0), Vector2(0, 20)]:
			draw_line(-d, d, Color(NEON, 0.35 * fuerza), 18.0)
			draw_line(-d, d, Color(0.85, 1.0, 1.0, fuerza), 8.0)
