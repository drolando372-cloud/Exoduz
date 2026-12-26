# Iconos vectoriales de armas, piezas y vehículo.
extends Control

var kind := "bolt"
var color := Color.WHITE
var _time := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	_time += delta
	if kind == "vehiculo":
		queue_redraw()

func _line(a: Vector2, b: Vector2, width: float, tint: Color) -> void:
	draw_line(a * size.x, b * size.x, tint, width * size.x)

func _dot(at: Vector2, radius: float, tint: Color) -> void:
	draw_circle(at * size.x, radius * size.x, tint)

func _draw() -> void:
	var steel := Color("cbd5e1")
	if kind == "vehiculo":
		Art.vehicle(self, size * 0.5, 0.0, Vector2.from_angle(sin(_time) * 0.6), color, 0.0, "flotante", _time, minf(size.x / 110.0, size.y / 70.0))
		return
	match kind:
		"bolt":
			for y in [0.36, 0.64]:
				_line(Vector2(0.1, y), Vector2(0.6, y), 0.12, steel)
				_line(Vector2(0.68, y), Vector2(0.95, y), 0.07, color)
		"wave":
			_line(Vector2(0.08, 0.5), Vector2(0.4, 0.5), 0.22, steel)
			for r in [0.2, 0.36, 0.52]:
				draw_arc(Vector2(0.4, 0.5) * size.x, r * size.x, -0.9, 0.9, 16, color, 0.06 * size.x)
		"beam":
			_line(Vector2(0.05, 0.5), Vector2(0.35, 0.5), 0.26, steel)
			_line(Vector2(0.35, 0.5), Vector2(0.98, 0.5), 0.14, color)
			_line(Vector2(0.35, 0.5), Vector2(0.98, 0.5), 0.05, Color.WHITE)
		"nova":
			_line(Vector2(0.06, 0.7), Vector2(0.4, 0.5), 0.2, steel)
			_dot(Vector2(0.66, 0.4), 0.22, Color(color, 0.4))
			_dot(Vector2(0.66, 0.4), 0.11, color)
		"tesla":
			var points := PackedVector2Array([Vector2(0.15, 0.2), Vector2(0.5, 0.42), Vector2(0.38, 0.55), Vector2(0.85, 0.82)])
			for i in points.size() - 1:
				_line(points[i], points[i + 1], 0.09, color)
		"0":
			_dot(Vector2(0.5, 0.5), 0.34, steel)
			_dot(Vector2(0.5, 0.5), 0.15, color)
		"1":
			draw_colored_polygon(PackedVector2Array([Vector2(0.15, 0.15) * size.x, Vector2(0.85, 0.15) * size.x, Vector2(0.75, 0.65) * size.x, Vector2(0.5, 0.9) * size.x, Vector2(0.25, 0.65) * size.x]), color)
		"2":
			for x in [0.2, 0.42, 0.64]:
				_line(Vector2(x + 0.08, 0.15), Vector2(x + 0.08, 0.85), 0.14, color)
		"3":
			for y in [0.25, 0.5, 0.75]:
				_line(Vector2(0.15, y), Vector2(0.6, y), 0.08, steel)
			_dot(Vector2(0.75, 0.5), 0.2, color)
		"4":
			_line(Vector2(0.2, 0.8), Vector2(0.65, 0.35), 0.2, steel)
			_dot(Vector2(0.72, 0.28), 0.16, color)
		_:
			draw_arc(size * 0.5, size.x * 0.34, 0.0, TAU, 24, color, size.x * 0.08)
			_dot(Vector2(0.5, 0.5), 0.14, color)
