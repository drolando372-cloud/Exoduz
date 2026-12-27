class_name Estilo

# Lo nuestro: ámbar para el mando, menta para reparar y fósforo verde para el camino.
const SODIO := Color("d99c46")
const HUESO := Color("d3cfbf")
const GRIS := Color("8d9694")
const ROJO := Color("a8483c")
const RUTA := Color("a8c070")
const TALLER := Color("52c9a4")
const PUESTO := Color("dba04c")
# Lo de Umbral: azul cuando escucha, violeta cuando carga y carmín cuando golpea.
const ESCUCHA := Color("6fb2ff")
const CARGA := Color("a04cf0")
const GOLPE := Color("d8335f")
const BRECHA := GOLPE

static func caja(fondo: Color, borde: Color, ancho: int = 2) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fondo
	estilo.border_color = borde
	estilo.set_border_width_all(ancho)
	estilo.set_corner_radius_all(3)
	estilo.set_content_margin_all(14)
	return estilo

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
	var fondo := SODIO if principal else Color(0.06, 0.08, 0.08, 0.9)
	nodo.add_theme_stylebox_override("normal", caja(fondo, SODIO if principal else Color(GRIS, 0.6)))
	nodo.add_theme_stylebox_override("hover", caja(fondo.lightened(0.08), SODIO))
	nodo.add_theme_stylebox_override("pressed", caja(fondo.darkened(0.2), HUESO))
	nodo.pressed.connect(accion)
	return nodo
