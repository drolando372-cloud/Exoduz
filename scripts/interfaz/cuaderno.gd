# El cuaderno de Mori dibujado a mano: la tarjeta que entra al encontrar algo y la libreta abierta.
# Las medidas son las de los dibujos aprobados, en un lienzo de 1356 × 610.
extends Control

signal cerrado
const TINTA := Color("23262e")
const ROJA := Color("8d2a20")
const PAPEL := Color("e4d9bd")
const CUERO := Color("3a2c20")
const ESTA := 6.5
const FOTOS := {"arriba": preload("res://arte/libreta/arriba.png"), "dibujo": preload("res://arte/libreta/dibujo.png"), "cinco": preload("res://arte/libreta/cinco.jpg"), "kern": preload("res://arte/libreta/kern.jpg")}
var datos: Dictionary
# Con pieza es una tarjeta; sin ella, la libreta entera.
var pieza := ""
var hoja := 0
var _mano: FontVariation
var _gruesa: FontVariation
var _letra: Font
var _tiempo := 0.0
var _base := Transform2D.IDENTITY
var _zonas: Array[Rect2] = []

static func tarjeta(suyos: Dictionary, id: String) -> Control:
	var c: Control = load("res://scripts/interfaz/cuaderno.gd").new()
	c.datos = suyos
	c.pieza = id
	c.hoja = Libreta.hoja_de(id)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

static func abierta(suyos: Dictionary) -> Control:
	var c: Control = load("res://scripts/interfaz/cuaderno.gd").new()
	c.datos = suyos
	# Abre por la hoja más llena que todavía no está completa.
	var mejor := -1
	for i in Libreta.HOJAS.size():
		var n := Libreta.van(suyos, i)
		if n > mejor and not Libreta.completa(suyos, i):
			mejor = n
			c.hoja = i
	return c

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mano = _variante(500)
	_gruesa = _variante(700)
	_letra = load("res://arte/letra/maquina.ttf")
	set_process(pieza != "")
	if pieza == "":
		resized.connect(queue_redraw)

func _variante(peso: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = load("res://arte/letra/manuscrita.ttf")
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): peso}
	return f

func _process(delta: float) -> void:
	_tiempo += delta
	if _tiempo > ESTA:
		queue_free()
	queue_redraw()

func _gui_input(que: InputEvent) -> void:
	if pieza != "" or not (que is InputEventMouseButton and que.pressed):
		return
	for i in _zonas.size():
		if _zonas[i].has_point(que.position):
			get_tree().call_group("sonido", "tocar", "toque")
			if i < Libreta.HOJAS.size():
				hoja = i
				queue_redraw()
			else:
				cerrado.emit()
	accept_event()

func _tiene(id: String) -> bool:
	return datos.paginas.has(id)

func _draw() -> void:
	if pieza != "":
		_tarjeta()
	else:
		_libreta()

# --- Trazos ---

func _en(p: Vector2, giro: float = 0.0, centro: Vector2 = Vector2.ZERO) -> void:
	var t := _base * Transform2D(deg_to_rad(giro), p + centro) * Transform2D(0.0, -centro)
	draw_set_transform_matrix(t)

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

func _foto(o: Vector2, r: Rect2, giro: float, cual: String, pie: String, tam: int = 21) -> void:
	_en(o + r.position, giro, r.size * 0.5)
	_caja(Rect2(Vector2.ZERO, r.size), Color("f3efe4"), 0.0, Color.TRANSPARENT, 0, 6)
	var dentro := Rect2(8, 8, r.size.x - 16, r.size.y - 38)
	var t: Texture2D = FOTOS[cual]
	draw_rect(dentro, Color.WHITE)
	var k := minf(dentro.size.x / t.get_width(), dentro.size.y / t.get_height())
	draw_texture_rect(t, Rect2(dentro.get_center() - t.get_size() * k * 0.5, t.get_size() * k), false)
	_texto(Vector2(11, r.size.y - 29), r.size.x - 16, pie, tam, TINTA, _gruesa)
	_cinta_pegante(Vector2(r.size.x * 0.36, -12))

func _hueco(o: Vector2, r: Rect2, id: String) -> void:
	_en(o + r.position)
	var gris := Color(TINTA, 0.36)
	var fin := r.size
	for borde: Array in [[Vector2.ZERO, Vector2(fin.x, 0)], [Vector2(fin.x, 0), fin], [fin, Vector2(0, fin.y)], [Vector2(0, fin.y), Vector2.ZERO]]:
		draw_dashed_line(borde[0], borde[1], gris, 3.0, 9.0)
	var letra := "? " + str(Libreta.PIEZAS[id][4])
	var alto := _gruesa.get_multiline_string_size(letra, HORIZONTAL_ALIGNMENT_CENTER, fin.x - 24, 26).y
	_texto(Vector2(12, (fin.y - alto) * 0.5), fin.x - 24, letra, 26, Color(TINTA, 0.56), _mano, 1.1, true)

func _papel(o: Vector2, p: Vector2, ancho: float, alto: float, giro: float, que: String, sello: String = "") -> void:
	_en(o + p, giro, Vector2(ancho, alto) * 0.5)
	_caja(Rect2(0, 0, ancho, alto), Color("efeadb"), 0.0, Color.TRANSPARENT, 0, 7)
	_cinta_pegante(Vector2(ancho * 0.36, -12))
	var baja := _texto(Vector2(18, 15), ancho - 36, que, 18, TINTA, _letra, 1.3)
	if sello != "":
		_en(o + p + Vector2(18, 24 + baja), giro - 5.0)
		var largo := _letra.get_string_size(sello, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		_caja(Rect2(0, 0, largo + 22, 32), Color.TRANSPARENT, 0.0, Color("a3352a"), 3)
		_texto(Vector2(11, 7), largo + 10, sello, 18, Color("a3352a"), _letra)

func _telefono(o: Vector2, p: Vector2, giro: float, nombre: String, mensajes: Array) -> void:
	_en(o + p, giro, Vector2(138, 150))
	_caja(Rect2(0, 0, 276, 300), Color("0b0c0e"), 24.0, Color("1d1e21"), 7, 8)
	var f := get_theme_default_font()
	_texto(Vector2(18, 20), 240, nombre, 13, Color("aaaaaa"), f, 1.2)
	var y := 45.0
	for m: String in mensajes:
		var mio := m.begins_with(">")
		var letra := m.trim_prefix(">")
		var alto := f.get_multiline_string_size(letra, HORIZONTAL_ALIGNMENT_LEFT, 188, 14).y + 12.0
		var x := 48.0 if mio else 17.0
		_caja(Rect2(x, y, 210, alto), Color("2f5d8a") if mio else Color("3b3d42"), 11.0)
		draw_multiline_string(f, Vector2(x + 11, y + 6 + f.get_ascent(14)), letra, HORIZONTAL_ALIGNMENT_LEFT, 188, 14, -1, Color("eeeeee"))
		y += alto + 7.0
	var raja := Color(1, 1, 1, 0.38)
	for linea: Array in [[262, 7, 205, 52, 230, 96, 178, 120, 160, 180], [205, 52, 150, 38, 120, 7], [230, 96, 268, 116]]:
		var pts := PackedVector2Array()
		for i in range(0, linea.size(), 2):
			pts.append(Vector2(linea[i], linea[i + 1]))
		draw_polyline(pts, raja, 1.2, true)

# --- Tarjeta ---

func _tarjeta() -> void:
	var k := size.y / 610.0
	var entra := ease(clampf(_tiempo / 0.38, 0.0, 1.0), 0.3) * (1.0 - ease(clampf((_tiempo - ESTA + 0.35) / 0.35, 0.0, 1.0), 2.4))
	var ancho := 500.0
	_base = Transform2D(deg_to_rad(-1.4 + (1.0 - entra) * 7.0), Vector2(k, k), 0.0, Vector2(size.x * 0.5 - ancho * 0.5 * k, lerpf(-230.0, 100.0, entra) * k))
	_en(Vector2.ZERO)
	_caja(Rect2(0, 0, ancho, 176), PAPEL, 6.0, Color.TRANSPARENT, 0, 14)
	for y in range(29, 176, 30):
		draw_line(Vector2(26, y), Vector2(ancho, y), Color(0.35, 0.48, 0.63, 0.15), 1.0)
	_caja(Rect2(0, 0, 26, 176), CUERO, 4.0)
	var suya: Array = Libreta.PIEZAS[pieza]
	match hoja:
		Libreta.RUIZ:
			_foto(Vector2.ZERO, Rect2(42, 24, 152, 122), -4.0, "cinco", "los cinco", 18)
		Libreta.AVISOS:
			_foto(Vector2.ZERO, Rect2(46, 16, 138, 146), -4.0, "kern", "Kern", 18)
		Libreta.PUEBLO:
			_en(Vector2(82, 14), -5.0)
			_caja(Rect2(0, 0, 76, 144), Color("0b0c0e"), 12.0, Color("1d1e21"), 4, 6)
			for m: Array in [[9, 24, 44, 14], [24, 45, 44, 24], [9, 76, 50, 18], [24, 101, 44, 14]]:
				_caja(Rect2(m[0], m[1], m[2], m[3]), Color("2f5d8a") if m[0] == 24 else Color("3b3d42"), 5.0)
			draw_polyline(PackedVector2Array([Vector2(70, 6), Vector2(48, 40), Vector2(58, 72), Vector2(34, 96)]), Color(1, 1, 1, 0.5), 1.2, true)
		_:
			_foto(Vector2.ZERO, Rect2(42, 14, 150, 132), -4.0, "arriba", "visto de arriba", 18)
	_en(Vector2.ZERO)
	var titulo := str(suya[2])
	_texto(Vector2(206, 8), 290, titulo, 34 if titulo.length() < 18 else 28, TINTA, _gruesa)
	_texto(Vector2(206, 47), 282, "«%s»" % suya[3], 24)
	_cuenta(Vector2(484, 137))

func _cuenta(fin: Vector2) -> void:
	var piezas: Array = Libreta.HOJAS[hoja].piezas
	var n := Libreta.van(datos, hoja)
	var x := fin.x - piezas.size() * 23.0
	for i in piezas.size():
		var c := Vector2(x + 14 + i * 23.0, fin.y + 15)
		if i < n:
			draw_polyline(PackedVector2Array([c + Vector2(-8, 0), c + Vector2(-2, 6), c + Vector2(9, -8)]), ROJA, 3.4, true)
		else:
			draw_arc(c, 6.0, 0.0, TAU, 20, TINTA, 1.8, true)
	_texto(Vector2(x - 78, fin.y), 80, "%d de %d" % [n, piezas.size()], 27, TINTA, _gruesa)

# --- Libreta abierta ---

func _libreta() -> void:
	draw_set_transform_matrix(Transform2D.IDENTITY)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.047, 0.04, 0.96))
	var k := minf(size.y / 610.0, size.x / 1424.0)
	_base = Transform2D(0.0, Vector2(k, k), 0.0, Vector2((size.x - 1424.0 * k) * 0.5, (size.y - 610.0 * k) * 0.5))
	_zonas.clear()
	# Las pestañas salen por el borde derecho, debajo de las hojas.
	for i in Libreta.HOJAS.size() + 1:
		var r := Rect2(1300, 34 + i * 108, 100, 98)
		if i == Libreta.HOJAS.size():
			r = Rect2(1300, 480, 100, 90)
		_en(Vector2.ZERO)
		var suya := i == hoja
		_caja(r, ROJA if i == 4 else (PAPEL if suya else PAPEL.darkened(0.28)), 10.0, Color.TRANSPARENT, 0, 5)
		_zonas.append(_base * r)
		if i == Libreta.HOJAS.size():
			_texto(Vector2(1331, 511), 68, "Volver", 23, Color("f3e9d0"), _gruesa, 1.0, true)
		else:
			_texto(Vector2(1331, r.position.y + 14), 68, ["Rastrea-\ndor", "Los de\nRuiz", "El\npueblo", "Los\navisos"][i], 20, TINTA, _gruesa, 1.0, true)
			_texto(Vector2(1331, r.position.y + 62), 68, "%d/%d" % [Libreta.van(datos, i), Libreta.HOJAS[i].piezas.size()], 20, ROJA if Libreta.completa(datos, i) else Color(TINTA, 0.75), _gruesa, 1.0, true)
	_en(Vector2.ZERO)
	_caja(Rect2(28, 16, 1300, 578), CUERO, 12.0, Color.TRANSPARENT, 0, 16)
	for x: float in [40.0, 678.0]:
		draw_rect(Rect2(x, 26, 638, 558), PAPEL)
		for y in range(29, 558, 30):
			draw_line(Vector2(x, 26 + y), Vector2(x + 638, 26 + y), Color(0.35, 0.48, 0.63, 0.15), 1.0)
	# La sombra del lomo.
	for lado: float in [-1.0, 1.0]:
		var a := Vector2(678, 26)
		draw_polygon(PackedVector2Array([a, a + Vector2(62 * lado, 0), a + Vector2(62 * lado, 558), a + Vector2(0, 558)]), PackedColorArray([Color(0, 0, 0, 0.38), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.38)]))
	var i_ := Vector2(40, 26)
	var d_ := Vector2(678, 26)
	_en(i_)
	_texto(Vector2(28, 14), 600, Libreta.HOJAS[hoja].titulo, 46, TINTA, _gruesa, 1.0)
	draw_line(Vector2(28, 71), Vector2(388, 70), TINTA, 2.4, true)
	match hoja:
		0: _rastreador(i_, d_)
		1: _ruiz(i_, d_)
		2: _pueblo(i_, d_)
		3: _avisos(i_, d_)
	_en(d_)
	_caja(Rect2(26, 492, 586, 48), Color.TRANSPARENT, 11.0, TINTA, 3)
	var faltan: int = Libreta.HOJAS[hoja].piezas.size() - Libreta.van(datos, hoja)
	_texto(Vector2(43, 502), 565, "Hoja completa: %s" % Libreta.HOJAS[hoja].premio if faltan == 0 else ("Falta 1 pieza" if faltan == 1 else "Faltan %d piezas" % faltan), 22, TINTA, _gruesa)

func _nota(o: Vector2, r: Rect2, id: String, titulo: String, que: String, roja: String = "") -> void:
	if not _tiene(id):
		_hueco(o, r, id)
		return
	_en(o)
	_texto(r.position, r.size.x, titulo, 28, TINTA, _gruesa)
	var baja := _texto(r.position + Vector2(0, 31), r.size.x, que)
	if roja != "":
		_texto(r.position + Vector2(0, 31 + baja), r.size.x, roja, 25, ROJA)

func _rastreador(i: Vector2, d: Vector2) -> void:
	_en(i)
	var t: Texture2D = FOTOS.dibujo
	if Libreta.van(datos, 0) > 0:
		draw_texture_rect(t, Rect2(18, 84, 420, 420.0 * t.get_height() / t.get_width()), false)
		_texto(Vector2(430, 276), 185, "Codos al revés. ¿Para trepar?")
	_nota(i, Rect2(430, 92, 185, 160), "rastreador_1", "1. La uña", "No es hueso ni metal. Nora la pasó por la lima y se gastó la lima.")
	_nota(i, Rect2(28, 448, 580, 88), "rastreador_2", "2. La claraboya", "Nos dejaron entrar al almacén. Después apagaron la luz.", "La apagaron ellos.")
	_nota(d, Rect2(28, 16, 580, 110), "rastreador_3", "3. La mano en la pared", "En la ciudad falsa hay marcas en cada puerta. Una raya: vacía. Dos rayas: hay gente. Llevaban la cuenta.")
	_nota(d, Rect2(28, 160, 580, 110), "rastreador_4", "4. El perro", "Estaba sentado en medio de la calle, moviendo la cola. Pasaron cientos. Le dieron la vuelta.")
	if _tiene("rastreador_4"):
		_huellas(d + Vector2(300, 268))
	if Libreta.van(datos, 0) > 1:
		_en(d)
		_texto(Vector2(28, 312), 250, "Un animal corre cuando tiene hambre o cuando tiene miedo.")
		_texto(Vector2(28, 420), 250, "Estos no tienen ninguna de las dos.", 25, TINTA, _gruesa)

# Las pisadas del perro, y las otras que se abren para no tocarlo.
func _huellas(o: Vector2) -> void:
	_en(o)
	for k: int in [0, 2, 4]:
		var p := Vector2(134 + k * 15, 74 + (k % 2) * 12)
		draw_circle(p + Vector2(-4, 0), 5.5, TINTA)
		for y: float in [-7.0, -2.5, 2.5, 7.0]:
			draw_circle(p + Vector2(4.0 if absf(y) > 5.0 else 7.5, y), 2.6, TINTA)
	for lado: float in [-1.0, 1.0]:
		for j in 2:
			for k in 8:
				var x := 16.0 + k * 41.0
				var b := (26.0 + j * 22.0) + 34.0 * exp(-pow((x - 165.0) / 62.0, 2.0))
				var g := lado * 30.0 * exp(-pow((x - 215.0) / 36.0, 2.0)) - lado * 30.0 * exp(-pow((x - 115.0) / 36.0, 2.0)) - 90.0
				var p := Vector2(x, 78.0 + lado * (b - 6.0))
				for punta: Vector2 in [Vector2(-7, -8), Vector2(0, -11), Vector2(7, -8)]:
					draw_line(p + Vector2(0, 8).rotated(deg_to_rad(g)), p + punta.rotated(deg_to_rad(g)), TINTA, 2.4, true)

func _rotulo(o: Vector2, y: float, giro: float, id: String, nombre: String, que: String) -> void:
	if not _tiene(id):
		_hueco(o, Rect2(30, y + 2, 570, 78), id)
		return
	_en(o + Vector2(30, y), giro)
	var largo := _letra.get_string_size(nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	_caja(Rect2(0, 0, largo + 28, 27), Color("cfd2c4"), 0.0, Color.TRANSPARENT, 0, 3)
	_texto(Vector2(14, 4), largo + 20, nombre, 22, TINTA, _letra)
	_en(o + Vector2(30, y))
	if datos.oidos.has("06:41") and (id == "ruiz_3" or id == "ruiz_5"):
		_texto(Vector2(largo + 44, 2), 90, "06:41", 23, ROJA, _gruesa)
	_texto(Vector2(0, 31), 575, que)

func _ruiz(i: Vector2, d: Vector2) -> void:
	_foto(i, Rect2(34, 84, 560, 250), -1.2, "cinco", "La última foto de los cinco juntos. Jueves.")
	_en(i)
	_texto(Vector2(34, 356), 580, "Los tanquistas le ponen nombre a su tanque:", 25, TINTA, _gruesa)
	_rotulo(i, 392, -1.0, "ruiz_1", "TANQUE 1: ABUELA", "El de Ruiz. En la escotilla lleva una foto de ella con cara de regaño. «Si ella no se asustó con nada, este tampoco».")
	_rotulo(d, 18, 1.0, "ruiz_4", "TANQUE 2: SIN FRENOS", "Los frenos sirven. El que no sirve es Dawson, su conductor.")
	_rotulo(d, 106, -1.0, "ruiz_2", "TANQUE 3: DOÑA ROSA", "Su tripulación hace café en el motor. Está malísimo. Todos se lo toman.")
	_rotulo(d, 194, -0.6, "ruiz_3", "TANQUE 4: MARTES", "Lo iban a dar de baja un martes. Van seis martes. Tiene fotos de los seis.")
	_rotulo(d, 282, 0.8, "ruiz_5", "TANQUE 5: ÚLTIMA CUOTA", "En el casillero de Ellis, su artillero: el recibo de su casa. Le faltaba un pago.")
	if datos.oidos.has("06:41") and _tiene("ruiz_3") and _tiene("ruiz_5"):
		_en(d)
		_texto(Vector2(30, 382), 575, "Los dos tanques iban de últimos en la columna. Ruiz preguntó por ellos en la radio hasta que nos quedamos sin señal. Pagamos la cuota entre todos.", 25, ROJA)

func _pueblo(i: Vector2, d: Vector2) -> void:
	for t: Array in [
		[i, 24, 86, -2.0, "pueblo_1", "Mamá · 02:51", ["¿Otra vez te toca hacer de muerta hoy?", ">jaja sí. 14 dólares la hora por estar acostada", ">ma, hay ruido afuera", ">creo que esto no es el ejercicio"]],
		[i, 328, 100, 1.5, "pueblo_2", "Grupo: Actores Turno Noche", ["Los del panadero escóndanse YA", ">¿es simulacro?", "NO TIENEN CHALECO DE SEGURIDAD", ">quién", "ELLOS"]],
		[d, 24, 16, 1.6, "pueblo_4", "Andrés · nota de voz 0:22", ["«Cacahuate, soy papá. Voy por ayuda. No le abras a nadie. Si alguien dice que soy yo, pregúntale cómo te digo»"]],
		[d, 328, 26, -1.6, "pueblo_3", "Recordatorio · 06:00", ["Cumpleaños de Tina", "Torta: la de fresa, NO la de chocolate", "Decirle a todos que lleguen disfrazados"]]]:
		if _tiene(t[4]):
			_telefono(t[0], Vector2(t[1], t[2]), t[3], t[5], t[6])
		else:
			_hueco(t[0], Rect2(t[1], t[2], 276, 300), t[4])
	if _tiene("pueblo_1") or _tiene("pueblo_2"):
		_en(i)
		_texto(Vector2(28, 414), 580, "A esta gente le pagaban por fingir una guerra. Tenían disfraz, guion y hora de salida. Tina creció aquí. Creía que era un pueblo.")
	if _tiene("pueblo_3"):
		_en(d)
		_texto(Vector2(28, 342), 580, "Cumple nueve hoy. Acosta consiguió una galleta y le puso un fósforo. Contó como torta.", 25, ROJA)

func _avisos(i: Vector2, d: Vector2) -> void:
	if _tiene("avisos_1"):
		_papel(i, Vector2(26, 88), 360, 252, -1.5, "DE: Dra. E. Kern, Goldstone\nAVISO 7 DE 11\n\nLa señal se repite. No viene de una estrella. Viene de aquí.\nPor favor, que alguien me llame.", "RECIBIDO. ARCHIVAR")
		_en(i)
		_texto(Vector2(28, 372), 580, "Estaba en el puesto de mando del museo, debajo de un café. Alguien lo leyó, lo selló y siguió con su día.\n\nFaltan los otros diez. Alguien se los llevó.")
	else:
		_hueco(i, Rect2(26, 88, 360, 252), "avisos_1")
	_foto(i, Rect2(408, 92, 196, 218), 3.0, "kern", "Kern")
	if _tiene("avisos_2"):
		_papel(d, Vector2(24, 20), 300, 188, 1.2, "ORDEN DE RECOGIDA\n13 NOV, 09:00\n\n40 cajas vacías, forradas.\nRecoger llenas el 14.\nAutoriza: V.")
		_en(d)
		_texto(Vector2(28, 226), 580, "¿Quién pide cajas el día antes? ¿Llenas de qué?\nY ¿quién es V?")
	else:
		_hueco(d, Rect2(24, 20, 296, 188), "avisos_2")
	if _tiene("avisos_3"):
		_papel(d, Vector2(338, 26), 276, 178, -1.4, "PATRULLA 12, AUDIO\n\n«Dos camiones negros, sin placas. Les hice señas. Me saludaron.»")
	else:
		_hueco(d, Rect2(338, 26, 272, 182), "avisos_3")
	if _tiene("avisos_4"):
		_papel(d, Vector2(60, 312), 480, 108, 0.6, "Cuaderno de Kern: «Once avisos en once meses. Hoy me contestaron, por fin. Fue la señal.»")
	else:
		_hueco(d, Rect2(60, 304, 480, 108), "avisos_4")
