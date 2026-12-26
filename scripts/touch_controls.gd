# Joystick de conducción, joystick de torreta y apoyo orbital apuntable.
extends Control

signal action(id: String)
signal support_released(offset: Vector2)

const RADIUS := 90.0
const BUTTON_RADIUS := 62.0
const AIM_SCALE := 4.5
var move := Vector2.ZERO
var aim := Vector2.ZERO
var support_offset := Vector2.ZERO
var aiming_support := false
var labels := {"support": "", "pause": "PAUSA", "extract": ""}
var _ids := [-1, -1]
var _origin := [Vector2.ZERO, Vector2.ZERO]
var _knob := [Vector2.ZERO, Vector2.ZERO]
var _support_id := -1

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func reset() -> void:
	_ids = [-1, -1]
	_support_id = -1
	aiming_support = false
	move = Vector2.ZERO
	aim = Vector2.ZERO
	queue_redraw()

func _buttons() -> Dictionary:
	var view := get_viewport_rect().size
	return {
		"support": Vector2(view.x - 130.0, view.y * 0.45),
		"pause": Vector2(view.x - 90.0, 70.0),
		"extract": Vector2(view.x * 0.5, view.y - 80.0),
	}

func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index, event.position)
		else:
			_release(event.index)
		queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == _support_id:
			var center: Vector2 = _buttons()["support"]
			support_offset = ((event.position - center) * AIM_SCALE).limit_length(950.0)
		for side in 2:
			if _ids[side] == event.index:
				var offset: Vector2 = (event.position - _origin[side]).limit_length(RADIUS)
				_knob[side] = _origin[side] + offset
				_set_value(side, offset / RADIUS)
		queue_redraw()

func _press(index: int, at: Vector2) -> void:
	var buttons := _buttons()
	for id in buttons:
		var center: Vector2 = buttons[id]
		if labels[id] != "" and at.distance_to(center) <= BUTTON_RADIUS * 1.2:
			if id == "support":
				_support_id = index
				aiming_support = true
				support_offset = Vector2.ZERO
			else:
				action.emit(id)
			return
	var side := 0 if at.x < get_viewport_rect().size.x * 0.5 else 1
	if _ids[side] == -1:
		_ids[side] = index
		_origin[side] = at
		_knob[side] = at

func _release(index: int) -> void:
	if index == _support_id:
		_support_id = -1
		aiming_support = false
		# Soltar sin arrastrar cancela el apoyo.
		if support_offset.length() > 90.0:
			support_released.emit(support_offset)
	for side in 2:
		if _ids[side] == index:
			_ids[side] = -1
			_set_value(side, Vector2.ZERO)

func _set_value(side: int, value: Vector2) -> void:
	if value.length() < 0.15:
		value = Vector2.ZERO
	if side == 0:
		move = value
	else:
		aim = value

func _draw() -> void:
	for side in 2:
		if _ids[side] != -1:
			draw_arc(_origin[side], RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.35), 3.0)
			draw_circle(_knob[side], 34.0, Color(1, 1, 1, 0.3))
	var font := ThemeDB.fallback_font
	var buttons := _buttons()
	for id in buttons:
		if labels[id] == "":
			continue
		var center: Vector2 = buttons[id]
		draw_circle(center, BUTTON_RADIUS, Color(0, 0, 0, 0.55))
		draw_arc(center, BUTTON_RADIUS, 0.0, TAU, 40, Color("f59e0b"), 4.0)
		draw_string(font, center + Vector2(-BUTTON_RADIUS, 7), labels[id], HORIZONTAL_ALIGNMENT_CENTER, BUTTON_RADIUS * 2.0, 20)
