# El cuaderno de Mori dibujado a mano: la tarjeta que entra al encontrar algo y la libreta abierta.
# Las medidas son las de los dibujos aprobados, en un lienzo de 1356 × 610.
extends Papel

const ESTA := 6.5
# El expediente de Mori es papel de verdad dentro de la historia: conserva su tinta.
const TINTA_VIEJA := Color("23262e")
const ROJA_VIEJA := Color("8d2a20")
const FICHA_VIEJA := Color("f3efe4")
const FOTOS := {"arriba": preload("res://arte/libreta/arriba.png"), "dibujo": preload("res://arte/libreta/dibujo.png"), "cinco": preload("res://arte/libreta/cinco.jpg"), "kern": preload("res://arte/libreta/kern.jpg"), "cerco": preload("res://arte/libreta/cerco.jpg")}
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
	tinta = TINTA_VIEJA
	ficha = FICHA_VIEJA
	_mano = letra(500)
	_gruesa = letra(700)
	_letra = letra(2)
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
	var gris := Color(TINTA_VIEJA, 0.36)
	var fin := r.size
	for borde: Array in [[Vector2.ZERO, Vector2(fin.x, 0)], [Vector2(fin.x, 0), fin], [fin, Vector2(0, fin.y)], [Vector2(0, fin.y), Vector2.ZERO]]:
		draw_dashed_line(borde[0], borde[1], gris, 3.0, 9.0)
	var letra := "? " + str(Libreta.PIEZAS[id][4])
	var alto := _gruesa.get_multiline_string_size(letra, HORIZONTAL_ALIGNMENT_CENTER, fin.x - 24, 26).y
	_texto(Vector2(12, (fin.y - alto) * 0.5), fin.x - 24, letra, 26, Color(TINTA_VIEJA, 0.56), _mano, 1.1, true)

func _papel(o: Vector2, p: Vector2, ancho: float, alto: float, giro: float, que: String, sello: String = "") -> void:
	_en(o + p, giro, Vector2(ancho, alto) * 0.5)
	_caja(Rect2(0, 0, ancho, alto), Color("efeadb"), 0.0, Color.TRANSPARENT, 0, 7)
	_cinta_pegante(Vector2(ancho * 0.36, -12))
	var baja := _texto(Vector2(18, 15), ancho - 36, que, 18, TINTA_VIEJA, _letra, 1.3)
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
	_caja(Rect2(0, 0, ancho, 176), Color("1f2523"), 4.0, Color("5a645a"), 2, 14)
	draw_rect(Rect2(24, 0, ancho - 24, 26), Color("2c3430"))
	_texto(Vector2(34, 4), 380, "INFORME DE INTELIGENCIA // BALIZA", 14, Color("c9b37b"), _letra)
	_caja(Rect2(0, 0, 24, 176), Color("7d2922"), 2.0)
	var suya: Array = Libreta.PIEZAS[pieza]
	match hoja:
		Libreta.RUIZ:
			_foto(Vector2.ZERO, Rect2(42, 24, 152, 122), -4.0, FOTOS.cinco, "los cinco", 18)
		Libreta.AVISOS:
			_foto(Vector2.ZERO, Rect2(46, 16, 138, 146), -4.0, FOTOS.kern, "Kern", 18)
		Libreta.PUEBLO:
			_en(Vector2(82, 14), -5.0)
			_caja(Rect2(0, 0, 76, 144), Color("0b0c0e"), 12.0, Color("1d1e21"), 4, 6)
			for m: Array in [[9, 24, 44, 14], [24, 45, 44, 24], [9, 76, 50, 18], [24, 101, 44, 14]]:
				_caja(Rect2(m[0], m[1], m[2], m[3]), Color("2f5d8a") if m[0] == 24 else Color("3b3d42"), 5.0)
			draw_polyline(PackedVector2Array([Vector2(70, 6), Vector2(48, 40), Vector2(58, 72), Vector2(34, 96)]), Color(1, 1, 1, 0.5), 1.2, true)
		_:
			_foto(Vector2.ZERO, Rect2(42, 14, 150, 132), -4.0, FOTOS.arriba, "visto de arriba", 18)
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
		var r := Rect2(1300, 32 + i * 78, 108, 70)
		_en(Vector2.ZERO)
		var suya := i == hoja
		_caja(r, Color("8a2b22") if volver else (Color("dad2ba") if suya else Color("4a5048")), 6.0, Color("252925"), 2, 5)
		_zona(r, _hojear.bind(i))
		if volver:
			_centro(Rect2(1324, r.position.y, 78, 70), "CERRAR", 18, Color("f3e9d0"), _letra)
			continue
		var sola: bool = Libreta.HOJAS[i].piezas.is_empty()
		var color_tab := TINTA_VIEJA if suya else Color("e0ddd0")
		_texto(Vector2(1322, r.position.y + (16 if sola else 7)), 82, ["Rastrea-\ndor", "Los de\nRuiz", "Pueblo\nfalso", "Golds-\ntone", "El\nCerco", "Cía.\nAlba"][i], 15, color_tab, _letra, 1.05, true)
		if not sola:
			_texto(Vector2(1322, r.position.y + 46), 82, "%d/%d" % [Libreta.van(datos, i), Libreta.HOJAS[i].piezas.size()], 16, Color("992d22") if Libreta.completa(datos, i) else color_tab, _letra, 1.0, true)
	_en(Vector2.ZERO)
	# Carpeta militar rígida con cabecera oscura clasificada.
	_caja(Rect2(26, 12, 1304, 586), Color("242926"), 8.0, Color("49524b"), 3, 18)
	draw_rect(Rect2(40, 20, 1276, 40), Color("161a18"))
	_texto(Vector2(58, 28), 760, "INFORME DE INTELIGENCIA  ·  SECTOR CENTRAL", 21, Color("e6dfb8"), _letra)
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
	_texto(Vector2(28, 38), 600, Libreta.HOJAS[hoja].titulo.to_upper(), 30, TINTA_VIEJA, _letra, 1.0)
	draw_line(Vector2(28, 76), Vector2(598, 76), Color("2f3530"), 2.5, true)
	match hoja:
		0: _rastreador(i_, d_)
		1: _ruiz(i_, d_)
		2: _pueblo(i_, d_)
		3: _avisos(i_, d_)
		4: _cerco(i_, d_)
		5: _compania(i_, d_)
	_en(d_)
	_caja(Rect2(26, 492, 586, 48), Color.TRANSPARENT, 11.0, TINTA_VIEJA, 3)
	if Libreta.HOJAS[hoja].piezas.is_empty():
		var pie := "Vencido el 14 de noviembre. Bajas nuestras: ocho" if hoja == Libreta.CERCO else ("Sin balizas negras en este sector" if hoja == Libreta.PUEBLO else "Hasta que amanezca")
		_texto(Vector2(43, 502), 565, pie, 24, TINTA_VIEJA, _gruesa)
		return
	var faltan: int = Libreta.HOJAS[hoja].piezas.size() - Libreta.van(datos, hoja)
	_texto(Vector2(43, 502), 565, "Registro completo: %s" % Libreta.HOJAS[hoja].premio if faltan == 0 else ("Falta 1 baliza" if faltan == 1 else "Faltan %d balizas" % faltan), 22, TINTA_VIEJA, _gruesa)

func _nota(o: Vector2, r: Rect2, id: String, titulo: String, que: String, roja: String = "") -> void:
	if not _tiene(id):
		_hueco(o, r, id)
		return
	_en(o)
	_texto(r.position, r.size.x, titulo, 28, TINTA_VIEJA, _gruesa)
	var baja := _texto(r.position + Vector2(0, 31), r.size.x, que)
	if roja != "":
		_texto(r.position + Vector2(0, 31 + baja), r.size.x, roja, 25, ROJA_VIEJA)

func _rastreador(i: Vector2, d: Vector2) -> void:
	_en(i)
	var t: Texture2D = FOTOS.dibujo
	if Libreta.van(datos, 0) > 0:
		draw_texture_rect(t, Rect2(18, 84, 420, 420.0 * t.get_height() / t.get_width()), false)
		_texto(Vector2(430, 276), 185, "Articulación invertida. Uso confirmado en escalada vertical.")
	_nota(i, Rect2(430, 92, 185, 165), "rastreador_1", "ALPHA-1 · Museo", "Espécimen de clase ligera. Tejido queratinizado de densidad anómala; melló herramienta de corte de taller.")
	_nota(i, Rect2(28, 434, 580, 98), "rastreador_2", "BRAVO-2 · Depósito", "Corte eléctrico coordinado en sector de munición. Emboscada sobre accesos y claraboyas.", "Aislamiento intencional.")
	_nota(d, Rect2(28, 16, 580, 128), "rastreador_3", "CHARLIE-3 · Pueblo Falso", "Marcaje táctico en puertas de práctica. Una raya: vacío. Dos rayas: personal en interior. Cuentan antes de entrar.")
	if Libreta.van(datos, 0) > 1:
		_en(d)
		_texto(Vector2(28, 224), 560, "EVALUACIÓN DE INTELIGENCIA: No muestran huida ante fuego ni pérdida de cohesión tras bajas. Operan por reconocimiento previo.")
		_texto(Vector2(28, 340), 560, "PRIORIDAD ALTA: Despejar rutas elevadas antes de avanzar.", 25, ROJA_VIEJA, _gruesa)

# Las pisadas del perro, y las otras que se abren para no tocarlo.
func _huellas(o: Vector2) -> void:
	_en(o)
	for k: int in [0, 2, 4]:
		var p := Vector2(134 + k * 15, 74 + (k % 2) * 12)
		draw_circle(p + Vector2(-4, 0), 5.5, TINTA_VIEJA)
		for y: float in [-7.0, -2.5, 2.5, 7.0]:
			draw_circle(p + Vector2(4.0 if absf(y) > 5.0 else 7.5, y), 2.6, TINTA_VIEJA)
	for lado: float in [-1.0, 1.0]:
		for j in 2:
			for k in 8:
				var x := 16.0 + k * 41.0
				var b := (26.0 + j * 22.0) + 34.0 * exp(-pow((x - 165.0) / 62.0, 2.0))
				var g := lado * 30.0 * exp(-pow((x - 215.0) / 36.0, 2.0)) - lado * 30.0 * exp(-pow((x - 115.0) / 36.0, 2.0)) - 90.0
				var p := Vector2(x, 78.0 + lado * (b - 6.0))
				for punta: Vector2 in [Vector2(-7, -8), Vector2(0, -11), Vector2(7, -8)]:
					draw_line(p + Vector2(0, 8).rotated(deg_to_rad(g)), p + punta.rotated(deg_to_rad(g)), TINTA_VIEJA, 2.4, true)

func _rotulo(o: Vector2, y: float, giro: float, id: String, nombre: String, que: String) -> void:
	if not _tiene(id):
		_hueco(o, Rect2(30, y + 2, 570, 78), id)
		return
	_en(o + Vector2(30, y), giro)
	var largo := _letra.get_string_size(nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	_caja(Rect2(0, 0, largo + 28, 27), Color("cfd2c4"), 0.0, Color.TRANSPARENT, 0, 3)
	_texto(Vector2(14, 4), largo + 20, nombre, 22, TINTA_VIEJA, _letra)
	_en(o + Vector2(30, y))
	if datos.oidos.has("06:41") and id == "ruiz_1":
		_texto(Vector2(largo + 44, 2), 90, "06:41", 23, ROJA_VIEJA, _gruesa)
	_texto(Vector2(0, 31), 575, que)

func _ruiz(i: Vector2, d: Vector2) -> void:
	_foto(i, Rect2(34, 84, 560, 250), -1.2, FOTOS.cinco, "Columna Ruiz · último registro conjunto antes del despliegue.")
	_en(i)
	_texto(Vector2(34, 356), 580, "Parte consolidado de los cinco blindados:", 25, TINTA_VIEJA, _gruesa)
	_rotulo(i, 392, -0.8, "ruiz_1", "BALIZA DELTA-4 · COLUMNA RUIZ", "5 unidades M1/M60 sin munición de cañón. Defienden el pasillo de heridos.")
	if _tiene("ruiz_1"):
		_en(d)
		for fila: Array in [
			[22, "1 · ABUELA", "Vehículo de mando (Sargento Ruiz). Mantiene enlace de radio."],
			[104, "2 · SIN FRENOS", "Transmisión operativa; conductor Dawson en turno continuo."],
			[186, "3 · DOÑA ROSA", "Blindaje frontal dañado; sostienen flanco oeste."],
			[268, "4 · MARTES", "Cierre de columna. Baja programada suspendida por emergencia."],
			[350, "5 · ÚLTIMA CUOTA", "Cierre de columna junto a MARTES. Artillero: Ellis."]]:
			_caja(Rect2(28, fila[0], _ancho(fila[1], 20, _letra) + 24, 26), Color("cfd2c4"), 0.0, Color.TRANSPARENT, 0, 3)
			_texto(Vector2(40, float(fila[0]) + 4), 400, fila[1], 20, TINTA_VIEJA, _letra)
			_texto(Vector2(28, float(fila[0]) + 32), 575, fila[2], 22)
		if datos.oidos.has("06:41"):
			_texto(Vector2(28, 434), 575, "06:41 — Unidades 4 y 5 perdidas tras colapso de la avenida por excavación de El Cerco.", 23, ROJA_VIEJA)
	else:
		_hueco(d, Rect2(30, 36, 570, 380), "ruiz_1")

func _pueblo(i: Vector2, d: Vector2) -> void:
	_en(i)
	_texto(Vector2(30, 120), 570, "SECTOR: CIUDAD DE PRÁCTICA (SECTOR CENTRAL)", 26, TINTA_VIEJA, _gruesa)
	_texto(Vector2(30, 168), 570, "No hay balizas negras asignadas a esta carpeta. Las pruebas de marcaje táctico del pueblo falso están consolidadas en la baliza CHARLIE-3 (hoja Rastreador).")
	_en(d)
	_texto(Vector2(30, 120), 570, "NOTA DE RADIO: Se mantiene vigilancia sobre el cable de campaña civil y las familias evacuadas.", 24, Color(TINTA_VIEJA, 0.85))

func _avisos(i: Vector2, d: Vector2) -> void:
	_foto(i, Rect2(408, 92, 196, 218), 3.0, FOTOS.kern, "Dra. E. Kern")
	if _tiene("avisos_1"):
		_papel(i, Vector2(26, 88), 360, 262, -1.5, "BALIZA ECHO-5 · GOLDSTONE\nREMITENTE: Dra. E. Kern\n\nOnce avisos de señal orbital enviados en once meses. Un pulso de guía de once segundos precede a cada descenso.", "ARCHIVADO SIN RESPUESTA")
		_en(i)
		_texto(Vector2(28, 378), 580, "Registros de Goldstone verificados. Se activó alerta temprana de apertura sísmica en consola táctica.")
		_papel(d, Vector2(28, 28), 576, 190, 0.6, "RESUMEN DE INTERCEPTACIÓN\n\n1. Orden logística previa al evento: 40 contenedores sellados.\n2. Dos camiones sin identificación en perímetro norte.\n3. La señal responde a la masa blindada en superficie.")
		_en(d)
		_texto(Vector2(28, 262), 576, "ESTADO DE LA RED: Con las antenas en pie, Kern puede anticipar cada descenso o brecha con dos segundos de margen.", 24, ROJA_VIEJA, _gruesa)
	else:
		_hueco(i, Rect2(26, 88, 360, 262), "avisos_1")
		_hueco(d, Rect2(28, 28, 576, 220), "avisos_1")

func _cerco(i: Vector2, d: Vector2) -> void:
	_foto(i, Rect2(34, 88, 560, 338), -1.2, FOTOS.cerco, "06:41. Desde el dron, dos segundos antes de perderlo.", 21, true)
	_en(i)
	_texto(Vector2(34, 440), 580, "Siete dedos. Los conté tres veces, porque las dos primeras quería que me dieran cinco.")
	_en(d)
	for t: Array in [[22, "LO QUE HIZO", "Excavó debajo de la calle y esperó a que pasara toda la columna. Agarró a los dos últimos: Martes y Última Cuota."],
		[142, "CÓMO SE LE PEGA", "Los dedos se rompen uno por uno. Con todos rotos, el centro queda abierto."],
		[262, "LO QUE DEJÓ", "Un metal que nadie conoce. Seguía tibio una hora después."]]:
		_caja(Rect2(28, t[0], _ancho(t[1], 22, _letra) + 28, 27), Color("cfd2c4"), 0.0, Color.TRANSPARENT, 0, 3)
		_texto(Vector2(42, float(t[0]) + 4), 400, t[1], 22, TINTA_VIEJA, _letra)
		_texto(Vector2(28, float(t[0]) + 34), 580, t[2])
	_texto(Vector2(28, 372), 575, "Wilk dice que no estaba peleando. Que tanteaba, como quien busca las llaves en la oscuridad. ¿Qué buscaba?", 25, ROJA_VIEJA)

func _compania(i: Vector2, d: Vector2) -> void:
	_quien(i, 92, -2.0, "retrato_wilk_despues", "Wilk, conductor", "Le habla al motor en polaco. A nosotros nos habla menos.")
	_quien(i, 246, 1.5, "retrato_acosta_despues", "Acosta, artillero", "Si habla mucho, tiene miedo. Si se calla, téngalo usted.")
	_quien(i, 400, -1.0, "retrato_wilk_despues", "Enlace Táctico", "Comunicaciones activas en todo el sector.")
	_en(d)
	_texto(Vector2(28, 26), 390, "Los que se nos pegaron", 32, TINTA_VIEJA, _gruesa)
	_texto(Vector2(28, 64), 390, "El dibujo es de Tina. Dice que es un sol que apenas se asoma.")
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
	_texto(Vector2(170, y + 6), 410, nombre, 31, TINTA_VIEJA, _gruesa)
	_texto(Vector2(170, y + 44), 410, que)
