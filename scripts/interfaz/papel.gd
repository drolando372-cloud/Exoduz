# El papel de la libreta: letras, fotos con cinta, botones de tinta y las pestañas del borde. De aquí
# salen el cuaderno de Mori y todos los menús. Se dibuja en un lienzo de 1356 × 610.
class_name Papel
extends Control

signal cerrado

const TINTA := Color("23262e")
const ROJA := Color("8d2a20")
const PAPEL := Color("e4d9bd")
const FICHA := Color("f3efe4")
const CUERO := Color("3a2c20")
const PIEL := Color("b7ab8c")
# Dónde empieza la hoja dentro del libro.
const HOJA := Vector2(28, 24)
enum {TRAZO, LLENO, MUERTO}
var _mano: Font
var _gruesa: Font
var _letra: Font
var _base := Transform2D.IDENTITY
var _suelto := Transform2D.IDENTITY
# Lo que se puede tocar: [dónde en la pantalla, qué hace].
var _zonas: Array[Array] = []
var _pulsada := Rect2()
# Los controles y los tanques que van encima del dibujo, a la misma escala.
var _encima: Control

static var _fuentes := {}
static func letra(cual: int) -> Font:
	if not _fuentes.has(cual):
		if cual == 0:
			_fuentes[cual] = load("res://arte/letra/maquina.ttf")
		else:
			var f := FontVariation.new()
			f.base_font = load("res://arte/letra/manuscrita.ttf")
			f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): cual}
			_fuentes[cual] = f
	return _fuentes[cual]

func _ready() -> void:
	_mano = letra(500)
	_gruesa = letra(700)
	_letra = letra(0)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_encima = Control.new()
	_encima.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_encima)
	resized.connect(_encajar)
	_encajar()
	_empieza()

# Lo propio de cada papel.
func _empieza() -> void:
	pass

func _encajar() -> void:
	var k := minf(size.y / 610.0, size.x / 1356.0)
	_base = Transform2D(0.0, Vector2(k, k), 0.0, (size - Vector2(1356, 610) * k) * 0.5)
	_encima.position = _base.origin
	_encima.scale = Vector2(k, k)
	queue_redraw()

func _gui_input(que: InputEvent) -> void:
	if not (que is InputEventMouseButton) or que.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if que.pressed:
		for i in range(_zonas.size() - 1, -1, -1):
			if _zonas[i][0].has_point(que.position):
				_pulsada = _zonas[i][0]
				queue_redraw()
				return
	elif _pulsada.has_area():
		var suya := _pulsada
		_pulsada = Rect2()
		queue_redraw()
		if not suya.grow(20.0).has_point(que.position):
			return
		for z: Array in _zonas:
			if z[0] == suya:
				get_tree().call_group("sonido", "tocar", "toque")
				z[1].call()
				return

# --- Trazos ---

func _en(p: Vector2, giro: float = 0.0, centro: Vector2 = Vector2.ZERO) -> void:
	_suelto = _base * Transform2D(deg_to_rad(giro), p + centro) * Transform2D(0.0, -centro)
	draw_set_transform_matrix(_suelto)

# Devuelve si la están tocando, para dibujarla hundida.
func _zona(r: Rect2, hace: Callable) -> bool:
	var suya := _suelto * r
	_zonas.append([suya, hace])
	return suya == _pulsada

func _texto(p: Vector2, ancho: float, que: String, tam: int = 25, color: Color = TINTA, letra: Font = null, aire: float = 1.08, centrado: bool = false) -> float:
	var f: Font = letra if letra != null else _mano
	var t := TextParagraph.new()
	t.width = ancho
	t.add_string(que, f, tam)
	t.line_spacing = tam * aire - f.get_height(tam)
	if centrado:
		t.alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.draw(get_canvas_item(), p, color)
	return t.get_size().y

func _caja(r: Rect2, color: Color, redondo: float = 0.0, borde: Color = Color.TRANSPARENT, grueso: int = 0, sombra: int = 0) -> void:
	var e := StyleBoxFlat.new()
	e.bg_color = color
	e.set_corner_radius_all(int(redondo))
	e.border_color = borde
	e.set_border_width_all(grueso)
	if sombra > 0:
		e.shadow_color = Color(0, 0, 0, 0.42)
		e.shadow_size = sombra
		e.shadow_offset = Vector2(0, sombra * 0.5)
	draw_style_box(e, r)

func _cinta_pegante(p: Vector2, ancho: float = 86.0) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, 4), p + Vector2(ancho, -2), p + Vector2(ancho + 2, 20), p + Vector2(1, 26)]), Color(0.85, 0.79, 0.54, 0.80))

# Con `lleno` la foto tapa todo el marco; si no, se ve entera.
func _foto(o: Vector2, r: Rect2, giro: float, t: Texture2D, pie: String, tam: int = 21, lleno: bool = false) -> void:
	_en(o + r.position, giro, r.size * 0.5)
	_caja(Rect2(Vector2.ZERO, r.size), FICHA, 0.0, Color.TRANSPARENT, 0, 6)
	var dentro := Rect2(8, 8, r.size.x - 16, r.size.y - 38)
	draw_rect(dentro, Color.WHITE)
	_imagen(t, dentro, lleno)
	_texto(Vector2(11, r.size.y - 29), r.size.x - 16, pie, tam, TINTA, _gruesa)
	_cinta_pegante(Vector2(r.size.x * 0.36, -12))

# Entera dentro del hueco, o llenándolo y recortando lo que sobra.
func _imagen(t: Texture2D, r: Rect2, lleno: bool = false, tinte: Color = Color.WHITE) -> void:
	if t == null:
		return
	var m := t.get_size()
	if lleno:
		var k := maxf(r.size.x / m.x, r.size.y / m.y)
		draw_texture_rect_region(t, r, Rect2((m - r.size / k) * 0.5, r.size / k), tinte)
	else:
		var k := minf(r.size.x / m.x, r.size.y / m.y)
		draw_texture_rect(t, Rect2(r.get_center() - m * k * 0.5, m * k), false, tinte)

func _ancho(que: String, tam: int, letra_: Font) -> float:
	return letra_.get_string_size(que, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x

# Un renglón centrado en su caja; si no cabe, se achica.
func _centro(r: Rect2, que: String, tam: int, color: Color = TINTA, letra_: Font = null) -> void:
	var f: Font = letra_ if letra_ != null else _gruesa
	while tam > 12 and _ancho(que, tam, f) > r.size.x - 8.0:
		tam -= 1
	var baja := 0.36 if f == _letra else 0.30
	draw_string(f, Vector2(r.position.x, r.get_center().y + tam * baja), que, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, tam, color)

func _derecha(fin: Vector2, que: String, tam: int, color: Color = TINTA, letra_: Font = null) -> void:
	var f: Font = letra_ if letra_ != null else _letra
	_texto(fin - Vector2(_ancho(que, tam, f) + 2.0, 0), 600, que, tam, color, f)

# Marco de tinta con las esquinas desparejas, como hecho a mano.
func _marco(r: Rect2, fondo: Color, borde: Color, grueso: int = 3) -> void:
	var e := StyleBoxFlat.new()
	e.bg_color = fondo
	e.border_color = borde
	e.set_border_width_all(grueso)
	e.corner_radius_top_left = 9
	e.corner_radius_top_right = 13
	e.corner_radius_bottom_right = 8
	e.corner_radius_bottom_left = 14
	draw_style_box(e, r)

func _punteado(r: Rect2, color: Color = Color(TINTA, 0.4), grueso: float = 2.5) -> void:
	var a := r.position
	var b := r.end
	for lado: Array in [[a, Vector2(b.x, a.y)], [Vector2(b.x, a.y), b], [b, Vector2(a.x, b.y)], [Vector2(a.x, b.y), a]]:
		draw_dashed_line(lado[0], lado[1], color, grueso, 8.0)

func _boton(r: Rect2, que: String, hace: Callable, modo: int = TRAZO, tam: int = 25) -> void:
	var hundido := false
	if modo != MUERTO:
		hundido = _zona(r, hace)
	if hundido:
		r.position.y += 3.0
	match modo:
		LLENO:
			if not hundido:
				_marco(Rect2(r.position + Vector2(0, 4), r.size), Color("571710"), Color("571710"), 0)
			_marco(r, ROJA.darkened(0.12) if hundido else ROJA, Color("6b1d15"))
		MUERTO:
			_marco(r, Color(TINTA, 0.06), Color(TINTA, 0.3))
		_:
			_marco(r, Color(TINTA, 0.16) if hundido else Color(FICHA, 0.35), TINTA)
	_centro(r, que, tam, Color("f8eed6") if modo == LLENO else (Color(TINTA, 0.55) if modo == MUERTO else TINTA), _letra)

func _visto(p: Vector2, color: Color = TINTA, k: float = 1.0) -> void:
	draw_polyline(PackedVector2Array([p + Vector2(-8, 0) * k, p + Vector2(-2, 6) * k, p + Vector2(9, -8) * k]), color, 3.4 * k, true)

func _titulo(que: String) -> float:
	_texto(Vector2(28, 12), 800, que, 44, TINTA, _gruesa, 1.0)
	var largo := _ancho(que, 44, _gruesa)
	draw_line(Vector2(28, 65), Vector2(30 + largo, 64), TINTA, 2.6, true)
	return 28.0 + largo

# El libro abierto. Cada pestaña es [nombre, qué hace]; la roja es donde está.
func _libro(activa: String, pestanas: Array) -> void:
	_zonas.clear()
	draw_set_transform_matrix(Transform2D.IDENTITY)
	draw_rect(Rect2(Vector2.ZERO, size), Color("14130f"))
	_en(Vector2.ZERO)
	var y := 30.0
	for p: Array in pestanas:
		var suya: bool = p[0] == activa
		var r := Rect2(1200, y, 148 if suya else 142, 84)
		var hundida := _zona(Rect2(1222, y - 10, 134, 104), p[1])
		_caja(r, ROJA if suya else (PIEL.darkened(0.15) if hundida else PIEL), 12.0, Color.TRANSPARENT, 0, 5)
		_centro(Rect2(1223, y, r.end.x - 1225, 84), p[0], 19, Color("f6ecd2") if suya else TINTA, _letra)
		y += 108.0
	_caja(Rect2(16, 14, 1206, 582), CUERO, 12.0, Color.TRANSPARENT, 0, 14)
	_en(HOJA)
	draw_rect(Rect2(0, 0, 1182, 562), PAPEL)
	for m: Array in [[Vector2(1040, 517), 330.0, 0.25], [Vector2(94, 505), 270.0, 0.16]]:
		_mancha(m[0], m[1], Color(0.69, 0.54, 0.31, m[2]))
	for i in range(29, 562, 30):
		draw_line(Vector2(0, i), Vector2(1182, i), Color(0.35, 0.48, 0.63, 0.13), 1.0)
	for lado: float in [-1.0, 1.0]:
		var a := Vector2(591, 0)
		draw_polygon(PackedVector2Array([a, a + Vector2(50 * lado, 0), a + Vector2(50 * lado, 562), a + Vector2(0, 562)]), PackedColorArray([Color(0, 0, 0, 0.36), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.36)]))

# Café viejo: una mancha que se deshace hacia el borde, sin salirse de la hoja.
func _mancha(c: Vector2, radio: float, color: Color) -> void:
	var r := Rect2(c - Vector2(radio, radio), Vector2(radio, radio) * 2.0).intersection(Rect2(0, 0, 1182, 562))
	var t := _borron()
	var k := t.get_width() / (radio * 2.0)
	draw_texture_rect_region(t, r, Rect2((r.position - c + Vector2(radio, radio)) * k, r.size * k), color)

static var _suave: GradientTexture2D
static func _borron() -> GradientTexture2D:
	if _suave == null:
		_suave = GradientTexture2D.new()
		_suave.width = 128
		_suave.height = 128
		_suave.fill = GradientTexture2D.FILL_RADIAL
		_suave.fill_from = Vector2(0.5, 0.5)
		_suave.fill_to = Vector2(1.0, 0.5)
		var g := Gradient.new()
		g.set_color(0, Color.WHITE)
		g.set_color(1, Color(1, 1, 1, 0))
		_suave.gradient = g
	return _suave

# La plaquita de arriba con lo que tiene.
func _recursos(datos: Dictionary) -> void:
	var n := [str(int(datos.chatarra)), str(int(datos.aleacion))]
	var ancho := 134.0 + _ancho(n[0], 23, _letra) + _ancho(n[1], 23, _letra)
	_en(HOJA + Vector2(1162 - ancho, 12), 0.6)
	_caja(Rect2(0, 0, ancho, 42), FICHA, 0.0, Color.TRANSPARENT, 0, 4)
	var x := 14.0
	for i in 2:
		_imagen(Datos.arte(["i_chatarra", "i_aleacion"][i]), Rect2(x, 5, 40, 32))
		_texto(Vector2(x + 46, 10), 200, n[i], 23, TINTA, _letra)
		x += 62.0 + _ancho(n[i], 23, _letra)
	_en(HOJA)

# --- Vehículos de verdad, armados con lo que llevan puesto ---

const TanqueVivo := preload("res://scripts/operacion/tanque.gd")

# Un tanque visto desde arriba, centrado en el hueco. `escala` 0 lo ajusta a lo que quepa.
func _tanque(v: Dictionary, niveles: Array, r: Rect2, padre: Control, escala: float = 0.0, pinta: String = "") -> Node2D:
	var t: Node2D = TanqueVivo.new()
	t.preparar(Piezas.montar(v, niveles).merged({"pinta": pinta}, true))
	t.faros = false
	var largo := float(v.get("escala", 0.31))
	var delante := maxf(236.0, float(v.anillo[0]) + float(v.boca) * float(v.get("torre_escala", 0.9)) * 1.1)
	var k := escala if escala > 0.0 else minf(r.size.x / (240.0 + delante), r.size.y / 290.0)
	t.scale = Vector2.ONE * k / largo
	t.position = r.get_center() + (Vector2.ZERO if escala > 0.0 else Vector2((240.0 - delante) * 0.5 * k, 0))
	padre.add_child(t)
	return t

# La carta de un vehículo en el árbol y en el museo.
func _carta(r: Rect2, v: Dictionary, abajo: String, elegida: bool, hace: Callable) -> void:
	var hundida := _zona(r, hace)
	_marco(r, Color("f3ead2") if elegida else Color(FICHA, 0.25 if hundida else 0.6), ROJA if elegida else TINTA, 4 if elegida else 3)
	_centro(Rect2(r.position + Vector2(4, 8), Vector2(r.size.x - 8, 30)), str(v.nombre), 26)
	_centro(Rect2(r.position + Vector2(4, r.size.y - 38), Vector2(r.size.x - 8, 26)), abajo, 17, ROJA if elegida else TINTA, _letra)

# Un nodo de texto y un botón con esta misma tinta, para los paneles hechos con cajas.
static func rotulo(que: String, tam: int, color: Color = TINTA, maquina: bool = false) -> Label:
	var n := Label.new()
	n.text = que
	n.add_theme_font_override("font", letra(0 if maquina else 700))
	n.add_theme_font_size_override("font_size", tam)
	n.add_theme_color_override("font_color", color)
	return n

static func pulsador(que: String, hace: Callable, lleno: bool = false, tam: int = 26) -> Button:
	var b := Button.new()
	b.text = que
	b.custom_minimum_size = Vector2(0, 68)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", letra(0))
	b.add_theme_font_size_override("font_size", tam)
	for estado: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(estado, Color("f8eed6") if lleno else TINTA)
	for estado: String in ["normal", "hover", "pressed"]:
		var e := StyleBoxFlat.new()
		e.bg_color = ROJA if lleno else Color(FICHA, 0.35)
		if estado == "pressed":
			e.bg_color = ROJA.darkened(0.2) if lleno else Color(TINTA, 0.2)
		e.border_color = Color("6b1d15") if lleno else TINTA
		e.set_border_width_all(3)
		e.border_width_bottom = 6 if lleno and estado != "pressed" else 3
		e.corner_radius_top_left = 9
		e.corner_radius_top_right = 13
		e.corner_radius_bottom_right = 8
		e.corner_radius_bottom_left = 14
		e.set_content_margin_all(12)
		b.add_theme_stylebox_override(estado, e)
	b.pressed.connect(func() -> void: b.get_tree().call_group("sonido", "tocar", "toque"))
	b.pressed.connect(hace)
	return b

# La hoja suelta de los paneles: papel con el lomo de cuero.
static func hoja_suelta() -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = PAPEL
	e.border_color = CUERO
	e.border_width_left = 24
	e.set_corner_radius_all(6)
	e.shadow_color = Color(0, 0, 0, 0.6)
	e.shadow_size = 22
	e.set_content_margin_all(26)
	e.content_margin_left = 48
	return e
