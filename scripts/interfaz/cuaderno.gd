# El cuaderno de Mori dibujado a mano: la tarjeta que entra al encontrar algo y la libreta abierta.
# Las medidas son las de los dibujos aprobados, en un lienzo de 1356 × 610.
extends Papel

const ESTA := 6.5
const FOTOS := {"rastreador": preload("res://arte/libreta/rastreador.jpg"), "cinco": preload("res://arte/libreta/cinco.jpg"), "caudillo": preload("res://arte/libreta/caudillo.jpg"), "puerta": preload("res://arte/libreta/puerta.jpg"), "plato": preload("res://arte/libreta/plato.jpg"), "cerco": preload("res://arte/libreta/cerco.jpg")}
var datos: Dictionary
# Con pieza es una tarjeta; sin ella, la libreta entera.
var pieza := ""
var hoja := 0
var _tiempo := 0.0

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

func _empieza() -> void:
	set_process(pieza != "")

func _process(delta: float) -> void:
	_tiempo += delta
	if _tiempo > ESTA:
		queue_free()
	queue_redraw()

func _hojear(i: int) -> void:
	if i < Libreta.HOJAS.size():
		hoja = i
		queue_redraw()
	else:
		cerrado.emit()

func _tiene(id: String) -> bool:
	return datos.paginas.has(id)

func _draw() -> void:
	if pieza != "":
		_tarjeta()
	else:
		_libreta()

# --- Trazos ---

func _hueco(o: Vector2, r: Rect2, id: String) -> void:
	_en(o + r.position)
	var gris := Color(TINTA, 0.36)
	var fin := r.size
	for borde: Array in [[Vector2.ZERO, Vector2(fin.x, 0)], [Vector2(fin.x, 0), fin], [fin, Vector2(0, fin.y)], [Vector2(0, fin.y), Vector2.ZERO]]:
		draw_dashed_line(borde[0], borde[1], gris, 3.0, 9.0)
	var letra := "? " + str(Libreta.PIEZAS[id][4])
	var alto := _gruesa.get_multiline_string_size(letra, HORIZONTAL_ALIGNMENT_CENTER, fin.x - 24, 26).y
	_texto(Vector2(12, (fin.y - alto) * 0.5), fin.x - 24, letra, 26, Color(TINTA, 0.56), _mano, 1.1, true)

# --- Tarjeta ---

func _tarjeta() -> void:
	var k := size.y / 610.0
	var entra := ease(clampf(_tiempo / 0.38, 0.0, 1.0), 0.3) * (1.0 - ease(clampf((_tiempo - ESTA + 0.35) / 0.35, 0.0, 1.0), 2.4))
	var ancho := 500.0
	_base = Transform2D(deg_to_rad(-1.4 + (1.0 - entra) * 7.0), Vector2(k, k), 0.0, Vector2(size.x * 0.5 - ancho * 0.5 * k, lerpf(-230.0, 100.0, entra) * k))
	_en(Vector2.ZERO)
	_caja(Rect2(0, 0, ancho, 176), Color("1f2523"), 4.0, Color("5a645a"), 2, 14)
	draw_rect(Rect2(24, 0, ancho - 24, 26), Color("2c3430"))
	_texto(Vector2(34, 4), 380, "INFORME DE INTELIGENCIA // BALIZA", 14, Color("c9b37b"), _letra)
	_caja(Rect2(0, 0, 24, 176), Color("7d2922"), 2.0)
	var suya: Array = Libreta.PIEZAS[pieza]
	_foto(Vector2.ZERO, Rect2(42, 14, 150, 140), -4.0, FOTOS[Libreta.INFORMES[pieza].foto], "", 18, true)
	_en(Vector2.ZERO)
	var titulo := str(suya[2])
	_texto(Vector2(206, 32), 290, titulo, 28 if titulo.length() < 18 else 23, Color("ebe6d6"), _letra)
	_texto(Vector2(206, 68), 282, "%s" % suya[3], 18, Color("c5ccc4"), _letra, 1.15)
	_cuenta(Vector2(484, 137))

func _cuenta(fin: Vector2) -> void:
	var piezas: Array = Libreta.HOJAS[hoja].piezas
	var n := Libreta.van(datos, hoja)
	var x := fin.x - piezas.size() * 23.0
	for i in piezas.size():
		var c := Vector2(x + 14 + i * 23.0, fin.y + 15)
		if i < n:
			draw_polyline(PackedVector2Array([c + Vector2(-8, 0), c + Vector2(-2, 6), c + Vector2(9, -8)]), Color("d15447"), 3.4, true)
		else:
			draw_arc(c, 6.0, 0.0, TAU, 20, Color("99a39b"), 1.8, true)
	_texto(Vector2(x - 78, fin.y + 3), 80, "%d/%d" % [n, piezas.size()], 22, Color("ebe6d6"), _letra)

# --- Informe de Inteligencia abierto ---

func _libreta() -> void:
	draw_set_transform_matrix(Transform2D.IDENTITY)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.045, 0.042, 0.97))
	var k := minf(size.y / 610.0, size.x / 1424.0)
	_base = Transform2D(0.0, Vector2(k, k), 0.0, Vector2((size.x - 1424.0 * k) * 0.5, (size.y - 610.0 * k) * 0.5))
	_zonas.clear()
	# Pestañas tácticas a la derecha de la carpeta.
	for i in Libreta.HOJAS.size() + 1:
		var volver := i == Libreta.HOJAS.size()
		if not volver and not Libreta.existe(datos, i):
			continue
		var r := Rect2(1300, 26 + i * 70, 108, 66)
		_en(Vector2.ZERO)
		var suya := i == hoja
		_caja(r, Color("8a2b22") if volver else (Color("dad2ba") if suya else Color("4a5048")), 6.0, Color("252925"), 2, 5)
		_zona(r, _hojear.bind(i))
		if volver:
			_centro(Rect2(1324, r.position.y, 78, 66), "CERRAR", 18, Color("f3e9d0"), _letra)
			continue
		var sola: bool = Libreta.HOJAS[i].piezas.is_empty()
		var color_tab := TINTA if suya else Color("e0ddd0")
		_texto(Vector2(1322, r.position.y + (16 if sola else 7)), 82, ["Rastrea-\ndor", "Caudi-\nllo", "Los de\nRuiz", "Ciudad\nfalsa", "Golds-\ntone", "El\nCerco", "Cía.\nAlba"][i], 15, color_tab, _letra, 1.05, true)
		if not sola:
			_texto(Vector2(1322, r.position.y + 44), 82, "%d/%d" % [Libreta.van(datos, i), Libreta.HOJAS[i].piezas.size()], 16, Color("992d22") if Libreta.completa(datos, i) else color_tab, _letra, 1.0, true)
	_en(Vector2.ZERO)
	# Carpeta militar rígida con cabecera oscura clasificada.
	_caja(Rect2(26, 12, 1304, 586), Color("242926"), 8.0, Color("49524b"), 3, 18)
	draw_rect(Rect2(40, 20, 1276, 40), Color("161a18"))
	_texto(Vector2(58, 28), 760, "INFORME DE INTELIGENCIA  ·  SECTOR FORT IRWIN", 21, Color("e6dfb8"), _letra)
	_en(Vector2(1015, 24))
	_caja(Rect2(0, 0, 286, 30), Color("7d261f"), 2.0, Color("b8443a"), 2)
	_centro(Rect2(0, 0, 286, 30), "CONFIDENCIAL // EXTERMINIO", 14, Color("f6eed8"), _letra)
	_en(Vector2.ZERO)
	for x: float in [40.0, 678.0]:
		draw_rect(Rect2(x, 62, 638, 522), Color("d9d2be"))
		for y in range(28, 522, 28):
			draw_line(Vector2(x, 62 + y), Vector2(x + 638, 62 + y), Color(0.24, 0.30, 0.28, 0.12), 1.0)
	# Sombra del pliegue central.
	for lado: float in [-1.0, 1.0]:
		var a := Vector2(678, 62)
		draw_polygon(PackedVector2Array([a, a + Vector2(54 * lado, 0), a + Vector2(54 * lado, 522), a + Vector2(0, 522)]), PackedColorArray([Color(0, 0, 0, 0.30), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.30)]))
	var i_ := Vector2(40, 32)
	var d_ := Vector2(678, 32)
	_en(i_)
	_texto(Vector2(28, 38), 600, Libreta.HOJAS[hoja].titulo.to_upper(), 30, TINTA, _letra, 1.0)
	draw_line(Vector2(28, 76), Vector2(598, 76), Color("2f3530"), 2.5, true)
	match hoja:
		Libreta.CERCO: _cerco(i_, d_)
		Libreta.COMPANIA: _compania(i_, d_)
		_: _informe(i_, d_, Libreta.HOJAS[hoja].piezas[0])
	_en(d_)
	_caja(Rect2(26, 492, 586, 48), Color.TRANSPARENT, 11.0, TINTA, 3)
	if Libreta.HOJAS[hoja].piezas.is_empty():
		var pie := "Vencido el 14 de noviembre. Bajas nuestras: ocho" if hoja == Libreta.CERCO else "Hasta que amanezca"
		_texto(Vector2(43, 502), 565, pie, 24, TINTA, _gruesa)
		return
	var faltan: int = Libreta.HOJAS[hoja].piezas.size() - Libreta.van(datos, hoja)
	_texto(Vector2(43, 502), 565, "Premio: %s" % Libreta.HOJAS[hoja].premio if faltan == 0 else "Falta la baliza", 22, TINTA, _gruesa)

# Un informe: a la izquierda la foto y de dónde salió; a la derecha, lo que se sabe.
func _informe(i: Vector2, d: Vector2, id: String) -> void:
	if not _tiene(id):
		_hueco(i, Rect2(30, 92, 570, 400), id)
		_en(d)
		_texto(Vector2(28, 38), 576, "Sin recuperar", 30, Color(TINTA, 0.5), _letra)
		for y in 5:
			draw_rect(Rect2(28, 104 + y * 62, 560 - (y % 3) * 70, 24), Color(TINTA, 0.10))
		return
	var suyo: Dictionary = Libreta.INFORMES[id]
	_foto(i, Rect2(64, 100, 500, 330), -1.2, FOTOS[suyo.foto], suyo.pie, 24, true)
	_en(i)
	draw_circle(Vector2(40, 462), 6.0, ROJA)
	_texto(Vector2(56, 450), 550, "%s · %s" % [Libreta.PIEZAS[id][2], suyo.lugar], 19, TINTA, _letra)
	_en(d)
	var y := 44.0 + _texto(Vector2(28, 44), 576, suyo.titulo, 25, TINTA, _letra, 1.05)
	draw_line(Vector2(28, y + 8), Vector2(600, y + 8), TINTA, 2.0, true)
	y += 22.0
	for linea: String in suyo.lineas:
		_texto(Vector2(28, y), 20, "–", 20, TINTA, _letra)
		y += _texto(Vector2(50, y), 552, linea, 20, TINTA, _letra, 1.15) + 10.0
	if id == "ruiz_1" and datos.oidos.has("06:41"):
		y += _texto(Vector2(50, y), 552, "06:41. Martes y Última Cuota perdidos: la grieta se abrió debajo.", 20, ROJA, _letra, 1.15) + 10.0
	_texto(Vector2(28, maxf(y + 8.0, 410.0)), 576, "Mori: «%s»" % suyo.cierre, 30, ROJA)

func _cerco(i: Vector2, d: Vector2) -> void:
	_foto(i, Rect2(34, 88, 560, 338), -1.2, FOTOS.cerco, "06:41. Desde el dron, dos segundos antes de perderlo.", 21, true)
	_en(i)
	_texto(Vector2(34, 440), 580, "Siete dedos. Los conté tres veces, porque las dos primeras quería que me dieran cinco.")
	_en(d)
	for t: Array in [[38, "LO QUE HIZO", "Se abrió debajo de la calle y esperó a que pasara toda la columna. Agarró a los dos últimos: Martes y Última Cuota."],
		[154, "CÓMO SE LE PEGA", "Los dedos se rompen uno por uno. Con todos rotos, el centro queda abierto."],
		[270, "LO QUE DEJÓ", "Un metal que nadie conoce. Seguía tibio una hora después."]]:
		_caja(Rect2(28, t[0], _ancho(t[1], 22, _letra) + 28, 27), Color("cfd2c4"), 0.0, Color.TRANSPARENT, 0, 3)
		_texto(Vector2(42, float(t[0]) + 4), 400, t[1], 22, TINTA, _letra)
		_texto(Vector2(28, float(t[0]) + 34), 580, t[2])
	_texto(Vector2(28, 372), 575, "Wilk dice que no estaba peleando. Que tanteaba, como quien busca las llaves en la oscuridad. ¿Qué buscaba?", 25, ROJA)

func _compania(i: Vector2, d: Vector2) -> void:
	_quien(i, 92, -2.0, "retrato_wilk_despues", "Wilk, conductor", "Le habla al motor en polaco. A nosotros nos habla menos.")
	_quien(i, 246, 1.5, "retrato_acosta_despues", "Acosta, artillero", "Si habla mucho, tiene miedo. Si se calla, téngalo usted.")
	_quien(i, 400, -1.0, "retrato_mori_despues", "Mori, radio", "Yo. Odio esta foto. Es la única que hay.")
	_en(d)
	_texto(Vector2(28, 40), 390, "Los que se nos pegaron", 32, TINTA, _gruesa)
	_texto(Vector2(28, 78), 390, "El dibujo es de Tina. Dice que es un sol que apenas se asoma.")
	# El sol de crayón.
	_en(d + Vector2(432, 20))
	var crayon := Color("b23a28")
	draw_polyline(PackedVector2Array([Vector2(8, 92), Vector2(46, 89), Vector2(85, 88), Vector2(124, 90), Vector2(162, 92)]), crayon, 5.0, true)
	draw_arc(Vector2(85, 86), 45.0, PI, TAU, 24, crayon, 5.0, true)
	for r: Array in [[85, 26, 85, 8], [49, 38, 37, 22], [121, 38, 133, 22], [26, 62, 8, 54], [144, 62, 162, 54]]:
		draw_line(Vector2(r[0], r[1]), Vector2(r[2], r[3]), crayon, 5.0, true)
	_quien(d, 152, 1.6, "retrato_nora", "Nora", "Cuidó treinta años los tanques del museo. Ahora los regaña por radio.")
	if datos.oidos.has("ruiz"):
		_quien(d, 310, -1.4, "retrato_ruiz", "Ruiz", "Le quedan tres tanques de cinco. Los sigue contando de cinco en cinco." if datos.oidos.has("cerco") else "Cinco tanques y ni un proyectil. Los cuenta en voz alta para que nadie se duerma.")

func _quien(o: Vector2, y: float, giro: float, cara: String, nombre: String, que: String) -> void:
	_foto(o, Rect2(30, y, 116, 130), giro, Datos.arte(cara), "", 18, true)
	_en(o)
	_texto(Vector2(170, y + 6), 410, nombre, 31, TINTA, _gruesa)
	_texto(Vector2(170, y + 44), 410, que)
