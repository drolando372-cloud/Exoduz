class_name Estilo

# Lo nuestro: ámbar para todo lo que funciona.
const SODIO := Color("d99c46")
const HUESO := Color("d3cfbf")
const GRIS := Color("8d9694")
const ROJO := Color("a8483c")
# Lo de la Herida: un solo verde veneno. Nada nuestro usa este color.
const VENENO := Color("84e222")
const VENENO_HONDO := Color("224e04")

static func caja(fondo: Color, borde: Color, ancho: int = 2) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fondo
	estilo.border_color = borde
	estilo.set_border_width_all(ancho)
	estilo.set_corner_radius_all(12)
	estilo.set_content_margin_all(14)
	return estilo

# Interfaz metálica del kit de la terminal (UX-06). "panel": marco con fondo; "ambar": botón primario;
# "acero": secundario. `chico` usa esquinas a media escala, para cajas bajas.
const KIT := {
	"panel": [preload("res://arte/ui/kit_panel.png"), 48, 48, preload("res://arte/ui/kit_panel_chico.png"), 27, 27],
	"ambar": [preload("res://arte/ui/kit_ambar.png"), 42, 21, preload("res://arte/ui/kit_ambar_chico.png"), 26, 13],
	"acero": [preload("res://arte/ui/kit_acero.png"), 42, 21, preload("res://arte/ui/kit_acero_chico.png"), 26, 13]}

static func kit(cual: String, chico: bool = false, tinte: Color = Color.WHITE) -> StyleBoxTexture:
	var k: Array = KIT[cual]
	var i := 3 if chico else 0
	var e := StyleBoxTexture.new()
	e.texture = k[i]
	e.texture_margin_left = k[i + 1]
	e.texture_margin_right = k[i + 1]
	e.texture_margin_top = k[i + 2]
	e.texture_margin_bottom = k[i + 2]
	e.modulate_color = tinte
	e.set_content_margin_all(14)
	return e

static func texto(contenido: String, tamano: int, color: Color = HUESO) -> Label:
	var nodo := Label.new()
	nodo.text = contenido
	nodo.add_theme_font_size_override("font_size", tamano)
	nodo.add_theme_color_override("font_color", color)
	nodo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	nodo.add_theme_constant_override("outline_size", 5)
	return nodo

static func boton(contenido: String, accion: Callable, principal: bool = false) -> Button:
	var nodo := Button.new()
	nodo.text = contenido
	nodo.custom_minimum_size = Vector2(0, 76)
	nodo.focus_mode = Control.FOCUS_NONE
	nodo.add_theme_font_size_override("font_size", 26)
	var tinta := Color("14100a") if principal else HUESO
	for estado: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		nodo.add_theme_color_override(estado, tinta)
	var cual := "ambar" if principal else "acero"
	nodo.add_theme_stylebox_override("normal", kit(cual, true))
	nodo.add_theme_stylebox_override("hover", kit(cual, true, Color(1.12, 1.12, 1.12)))
	nodo.add_theme_stylebox_override("pressed", kit(cual, true, Color(0.72, 0.68, 0.62)))
	nodo.pressed.connect(func() -> void: nodo.get_tree().call_group("sonido", "tocar", "toque"))
	nodo.pressed.connect(accion)
	return nodo
