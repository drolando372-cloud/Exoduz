# Mapa táctil de la campaña lunar.
extends Control

signal picked(index: int)

var unlocked := 0
var selected := 0
var _time := 0.0

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _point(i: int) -> Vector2:
	var column := i % 5
	if int(i / 5.0) == 1:
		column = 4 - column
	var x := size.x * (0.1 + 0.2 * column)
	var y := size.y * (0.3 if i < 5 else 0.72) + (24.0 if i % 2 == 0 else -24.0)
	return Vector2(x, y)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		for i in Config.SECTORS.size():
			if i <= unlocked and event.position.distance_to(_point(i)) < 55.0:
				picked.emit(i)

func _draw() -> void:
	var font := ThemeDB.fallback_font
	for i in Config.SECTORS.size() - 1:
		draw_line(_point(i), _point(i + 1), Kit.GOLD if i < unlocked else Color(1, 1, 1, 0.2), 4.0)
	for i in Config.SECTORS.size():
		var p := _point(i)
		var is_boss: bool = Config.SECTORS[i].boss > 0
		var radius := 36.0 if is_boss else 28.0
		var color := Color("ef4444") if is_boss else Kit.GOLD
		if i > unlocked:
			color = Color(0.35, 0.37, 0.42)
		if i == selected:
			draw_circle(p, radius + 12.0 + 4.0 * sin(_time * 5.0), Color(color, 0.3))
		draw_circle(p, radius, Color(0.03, 0.05, 0.09))
		draw_arc(p, radius, 0.0, TAU, 40, color, 4.0)
		draw_string(font, p + Vector2(-radius, 8), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, 24, color)
