# Portada: recorre los mundos de EXODUS.
extends Control

signal start

const SCENES := [
	["res://art/title_bg.jpg", "La Tierra ya no está a salvo."],
	["res://art/planet_luna.jpg", "LUNA · La instalación minera dejó de responder."],
	["res://art/planet_marte.jpg", "MARTE · Las colonias yacen bajo la tormenta."],
	["res://art/planet_nemesis.jpg", "NÉMESIS · Aquí nació la colmena."],
]
const SECONDS := 5.0
var _textures: Array[Texture2D] = []
var _time := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	for scene in SCENES:
		_textures.append(load(scene[0]) as Texture2D)

func _process(delta: float) -> void:
	if visible:
		_time += delta
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and not event.pressed and _time > 0.6:
		start.emit()

func _picture(index: int, alpha: float, progress: float) -> void:
	var texture := _textures[index]
	if texture == null:
		return
	var image := texture.get_size()
	var fit := maxf(size.x / image.x, size.y / image.y) * (1.02 + 0.08 * progress)
	draw_texture_rect(texture, Rect2((size - image * fit) * 0.5, image * fit), false, Color(1, 1, 1, alpha))

func _draw() -> void:
	var index := int(_time / SECONDS) % SCENES.size()
	var local := fmod(_time, SECONDS)
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	_picture(index, 1.0, local / SECONDS)
	if local > SECONDS - 1.0:
		_picture((index + 1) % SCENES.size(), local - (SECONDS - 1.0), 0.0)
	for i in 40:
		var speck := Vector2(fmod(i * 197.0 + _time * (8.0 + i % 5 * 4.0), size.x), fmod(i * 131.0 + sin(_time + i) * 14.0, size.y))
		draw_circle(speck, 1.0 + i % 3, Color(0.6, 1.0, 0.8, 0.25))
	for i in 12:
		draw_rect(Rect2(0, size.y - 240.0 + i * 20.0, size.x, 20.0), Color(0, 0, 0, i * 0.075))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(0, 130), "E X O D U S", HORIZONTAL_ALIGNMENT_CENTER, size.x, 96, Color.WHITE)
	draw_string(font, Vector2(0, size.y - 110), SCENES[index][1], HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, Color(0.85, 0.9, 1.0))
	draw_string(font, Vector2(0, size.y - 48), "TOCA PARA COMENZAR", HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, Color(0.96, 0.72, 0.2, 0.65 + 0.35 * sin(_time * 3.0)))
