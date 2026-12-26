# Piezas de interfaz con un mismo estilo.
class_name Kit

const GOLD := Color("f0b429")
const DIM := Color("8b9bb4")
const RARITY := [Color("94a3b8"), Color("34d399"), Color("38bdf8"), Color("c084fc"), Color("f59e0b")]

static func box(fill: Color, border: Color, width: int = 2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(12)
	return style

static func label(text: String, size: int = 22, color: Color = Color.WHITE) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	return node

static func button(text: String, action: Callable, accent: Color = GOLD, selected: bool = false, height: float = 68.0) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = Vector2(0, height)
	node.focus_mode = Control.FOCUS_NONE
	node.clip_text = true
	node.add_theme_font_size_override("font_size", 22)
	node.add_theme_stylebox_override("normal", box(Color(accent, 0.3) if selected else Color(0.04, 0.06, 0.11, 0.9), Color(accent, 1.0 if selected else 0.55), 3 if selected else 2))
	node.add_theme_stylebox_override("hover", box(Color(accent, 0.3) if selected else Color(0.07, 0.1, 0.17, 0.95), accent))
	node.add_theme_stylebox_override("pressed", box(Color(accent, 0.5), Color.WHITE))
	node.add_theme_stylebox_override("disabled", box(Color(0.03, 0.03, 0.05, 0.8), Color(0.3, 0.3, 0.35)))
	node.pressed.connect(action)
	return node

static func bar(name: String, ratio: float, color: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	var title := label(name, 20, DIM)
	title.custom_minimum_size.x = 130
	row.add_child(title)
	var meter := ProgressBar.new()
	meter.show_percentage = false
	meter.max_value = 1.0
	meter.step = 0.001
	meter.value = clampf(ratio, 0.0, 1.0)
	meter.custom_minimum_size = Vector2(0, 16)
	meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	meter.add_theme_stylebox_override("background", box(Color(1, 1, 1, 0.08), Color.TRANSPARENT, 0))
	meter.add_theme_stylebox_override("fill", box(color, color, 0))
	row.add_child(meter)
	return row
