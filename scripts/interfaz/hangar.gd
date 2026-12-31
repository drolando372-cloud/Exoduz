# El taller entre misión y misión: el mismo libro con sus pestañas. Misiones en el mapa del mundo, el
# vehículo armado con sus piezas, el árbol de cada país, la libreta de Mori y los ajustes.
extends Papel

const Cuaderno := preload("res://scripts/interfaz/cuaderno.gd")
const CLASES := [["Ligero", "c_ligero"], ["Medio", "c_medio"], ["Pesado", "c_pesado"], ["Cazacarros", "c_cazacarros"], ["Artillería", "c_artilleria"]]
const PAISES := [
	["Estados Unidos", "EE. UU.", "b_eeuu"],
	["Rusia", "Rusia", "b_rusia"],
	["Alemania", "Alemania", ""],
	["Francia", "Francia", ""],
	["Reino Unido", "R. Unido", ""],
	["China", "China", "b_china"],
	["Latinoamérica", "LATAM", "b_latam"]]
# Árboles modernos 2025–2035 (Taller 2) por país y rama.
const DESPUES := {
	"Estados Unidos": {"Ligero": "Stryker Recon", "Medio": "M2A4 Bradley", "Pesado": "M1A2 SEPv3", "Cazacarros": "M10 Booker", "Artillería": "M109A7 Paladin"},
	"Rusia": {"Ligero": "Tigr-M Kornet", "Medio": "BMP-3M", "Pesado": "T-90M Proryv", "Cazacarros": "2S25 Sprut-SDM", "Artillería": "2S19 Msta-S"},
	"Alemania": {"Ligero": "Fennek Recon", "Medio": "Puma IFV", "Pesado": "Leopard 2A7+", "Cazacarros": "Wiesel 1 TOW", "Artillería": "PzH 2000"},
	"Francia": {"Ligero": "EBRC Jaguar", "Medio": "VBCI-2", "Pesado": "Leclerc XLR", "Cazacarros": "AMX-10 RC", "Artillería": "CAESAR 155"},
	"Reino Unido": {"Ligero": "Jackal 2", "Medio": "Ajax IFV", "Pesado": "Challenger 3", "Cazacarros": "Warrior MILAN", "Artillería": "AS-90 Braveheart"},
	"China": {"Ligero": "ZBD-04A", "Medio": "ZTQ-15", "Pesado": "ZTZ-99A", "Cazacarros": "ZTL-11", "Artillería": "PLZ-05"}}
# Latinoamérica: línea progresiva moderna de blindados.
const CAMINO := [["EE-9 Cascavel", "Ligero"], ["VBTP-MR Guarani", "Medio"], ["SK-105 Patagón", "Cazacarros"], ["VBC Cav 8×8", "Ligero"], ["TAM 2C-A2", "Medio"], ["VCA 155 Palmaria", "Artillería"], ["Tamoyo III", "Medio"], ["EE-T1 Osório", "Pesado"], ["Astros II MK6", "Artillería"], ["MBT Alianza", "Pesado"]]
const ROMANOS := ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]
const NOTAS := ["Wilk la probó contra un barril. Ya no hay barril.", "Suena peor y corre más. Wilk dice que es buena señal.", "Acosta le dio tres golpes con la llave. Se dañó la llave.", "Mori ya ve quién saluda desde la torre de agua."]
var principal: Node
var hoja := ""
# Vehículo abierto, pieza señalada [sistema, nivel], país del árbol y misión de la ficha.
var visto := ""
var estrenado := ""
var pieza := []
# En la hoja del vehículo: las piezas o la pintura, y el camuflaje que se está probando.
var pintando := false
var muestra := ""
var bandera := "Estados Unidos"
var ficha := 0
var _adjunto: Control

func _empieza() -> void:
	var datos: Dictionary = principal.datos
	visto = datos.vehiculo
	if datos.estrena != "":
		# Lo primero que ves al volver es el vehículo que acabas de recibir.
		estrenado = datos.estrena
		visto = estrenado
		datos.vehiculo = estrenado
		datos.estrena = ""
		Guardado.guardar(datos)
		if hoja == "":
			hoja = "vehiculo"
	bandera = str(Datos.vehiculo(visto).nacion)
	ficha = mini(int(datos.avance), Misiones.CAMPANA.size() - 1)
	if hoja == "":
		hoja = "vehiculo" if _es_primera() else "misiones"
	_ir(hoja)

func _ir(cual: String) -> void:
	hoja = cual
	pieza = []
	muestra = Camuflajes.cual(principal.datos, visto)
	if _adjunto != null:
		_adjunto.queue_free()
		_adjunto = null
	if cual == "libreta":
		_adjunto = Cuaderno.abierta(principal.datos)
		_adjunto.cerrado.connect(_ir.bind("misiones"))
	elif cual == "ajustes":
		_adjunto = Ajustes.abrir(principal, Callable(), _pestanas())
		_adjunto.cerrado.connect(principal.menu)
	if _adjunto != null:
		add_child(_adjunto)
	_armar()

func _pestanas() -> Array:
	return [["MISIONES", _ir.bind("misiones")], ["VEHÍCULO", _ir.bind("vehiculo")], ["ÁRBOL", _ir.bind("arbol")], ["LIBRETA", _ir.bind("libreta")], ["AJUSTES", _ir.bind("ajustes")]]

# Vuelve a poner los tanques de la hoja y pide el dibujo.
func _armar() -> void:
	for hijo in _encima.get_children():
		_encima.remove_child(hijo)
		hijo.queue_free()
	match hoja:
		"vehiculo":
			_montar_foto()
		"arbol":
			_montar_arbol()
	queue_redraw()

func _draw() -> void:
	match hoja:
		"vehiculo":
			_libro("VEHÍCULO", _pestanas())
			_vehiculo()
		"arbol":
			_libro("ÁRBOL", _pestanas())
			_arbol()
		"misiones":
			_libro("MISIONES", _pestanas())
			_misiones()
		_:
			return
	_en(HOJA)
	if hoja == "vehiculo":
		for i in 2:
			_boton(Rect2(620 + i * 150, 12, 140, 42), ["PIEZAS", "PINTURA"][i], _lado.bind(i == 1), LLENO if pintando == (i == 1) else TRAZO, 19)
	else:
		_boton_chico(Rect2(640, 14, 128, 38), "Portada")
	_recursos(principal.datos)

func _boton_chico(r: Rect2, que: String) -> void:
	_boton(r, que, principal.menu, TRAZO, 18)

func _lado(pintura: bool) -> void:
	pintando = pintura
	pieza = []
	muestra = Camuflajes.cual(principal.datos, visto)
	_armar()

# --- Misiones: el mundo y la ficha de la que toca ---

func _en_mapa(latitud: float, longitud: float) -> Vector2:
	return Vector2((longitud + 170.0) / 350.0 * 728.0 + 6.0, (80.0 - latitud) / 350.0 * 728.0 * 1.08 + 74.0)

func _misiones() -> void:
	_titulo("Operación Alba")
	draw_texture_rect(preload("res://arte/menu/mundo.png"), Rect2(0, 0, 740, 400), false)
	for g: Array in [["Nueva York", 40.7, -74.0, Vector2(14, -8)], ["Río", -22.9, -43.2, Vector2(14, -14)], ["París", 48.8, 2.3, Vector2(-62, -20)], ["Pekín", 39.9, 116.4, Vector2(-64, -28)], ["Tokio", 35.7, 139.7, Vector2(-16, 14)]]:
		var p := _en_mapa(g[1], g[2])
		for lado: float in [-1.0, 1.0]:
			draw_line(p + Vector2(-7, -7 * lado), p + Vector2(7, 7 * lado), ROJA, 4.0, true)
		_texto(p + g[3], 200, g[0], 25, ROJA, _gruesa)
	var aqui := _en_mapa(35.3, -116.7)
	var aro := PackedVector2Array()
	for i in 27:
		aro.append(aqui + Vector2.from_angle(-2.4 + i * 0.26) * Vector2(27.0 + i * 0.25, 20.0 + i * 0.2))
	draw_polyline(aro, ROJA, 4.0, true)
	_centro(Rect2(aqui.x - 80, aqui.y + 27, 160, 36), "Fort Irwin", 30)
	for k in 11:
		if k == 0:
			_marco(Rect2(34, 424, 118, 52), Color("f3ead2"), ROJA, 4)
			_centro(Rect2(34, 424, 118, 52), "1. Alba", 27)
		else:
			var r := Rect2(106 + k * 56, 424, 46, 52)
			_punteado(r)
			_centro(r, "?", 27, Color(TINTA, 0.6))
	_texto(Vector2(34, 488), 690, "Frentes activos del conflicto mundial entre potencias. Cada teatro de operaciones se desbloquea al asegurar el sector anterior.", 26)
	_ficha_mision()

func _pasar(cuanto: int) -> void:
	ficha = clampi(ficha + cuanto, 0, 2)
	queue_redraw()

func _ficha_mision() -> void:
	var datos: Dictionary = principal.datos
	var m: Dictionary = Misiones.CAMPANA[ficha]
	var hecha := Misiones.superada(datos, m.id)
	var o := HOJA + Vector2(752, 74)
	_en(o, 0.8, Vector2(202, 235))
	_caja(Rect2(0, 0, 404, 470), FICHA, 0.0, Color.TRANSPARENT, 0, 12)
	var foto := Rect2(14, 14, 376, 144)
	if m.has("foto"):
		_imagen(Datos.foto(m.foto), foto, true)
	else:
		draw_rect(foto, Color("2a2824"))
		_centro(foto, "Todavía no hay foto", 26, Color(PAPEL, 0.6))
	_cinta_pegante(Vector2(150, -12))
	for lado: int in [-1, 1]:
		if ficha + lado < 0 or ficha + lado > 2:
			continue
		var r := Rect2(14 if lado < 0 else 338, 50, 52, 72)
		var hundida := _zona(r.grow(10), _pasar.bind(lado))
		draw_rect(r, Color(0, 0, 0, 0.75 if hundida else 0.5))
		var c := r.get_center()
		draw_polyline(PackedVector2Array([c + Vector2(-7 * lado, -15), c + Vector2(8 * lado, 0), c + Vector2(-7 * lado, 15)]), FICHA, 5.0, true)
	_texto(Vector2(18, 169), 374, "%s. %s" % [m.rotulo, m.donde] if m.has("donde") else str(m.rotulo), 18, ROJA, _letra)
	_texto(Vector2(18, 190), 374, m.nombre, 35, TINTA, _gruesa)
	var y := 232.0 + _texto(Vector2(18, 231), 376, m.texto, 23 if str(m.texto).length() < 125 else 22)
	y += 5.0
	var x := 18.0
	for meta: String in m.get("metas", []):
		var largo := _ancho(meta, 20, _gruesa) + 30.0
		if x > 18.0 and x + largo > 404.0:
			x = 18.0
			y += 24.0
		if hecha:
			_visto(Vector2(x + 9, y + 14), ROJA, 0.8)
		else:
			draw_arc(Vector2(x + 8, y + 14), 5.5, 0.0, TAU, 20, ROJA, 1.8, true)
		_texto(Vector2(x + 19, y + 1), 360, meta, 20, ROJA, _gruesa)
		x += largo
	var b := Rect2(16, 402, 372, 52)
	if not m.lista:
		_boton(b, "EN CONSTRUCCIÓN", Callable(), MUERTO, 23)
		return
	_imagen(Datos.arte("i_chatarra"), Rect2(16, 369, 34, 27))
	var paga: Array = m.repetir if hecha else m.premio
	var x2 := 56.0 + _ancho(str(paga[0]), 19, _letra)
	_texto(Vector2(54, 375), 100, str(paga[0]), 19, TINTA, _letra)
	var salen := Misiones.escuadra(datos, m.id)
	var trae := "por repetirla" if hecha else str(m.trae)
	if salen.size() > 1:
		trae += ", con %s" % " y ".join(salen.slice(1).map(func(id: String) -> String: return str(Datos.vehiculo(id).nombre)))
	_texto(Vector2(x2 + 8, 370), 390 - x2, trae, 22 if _ancho(trae, 22, _gruesa) < 388 - x2 else 18, TINTA, _gruesa)
	if int(datos.avance) < ficha:
		_boton(b, "ANTES, LA ANTERIOR", Callable(), MUERTO, 23)
	else:
		_boton(b, "REPETIR LA MISIÓN" if hecha else "SALIR A LA MISIÓN", principal.desplegar.bind(m.id, false), LLENO)

# --- Vehículo: la foto es el tanque de verdad, con lo que lleva puesto ---

func _es_primera() -> bool:
	var datos: Dictionary = principal.datos
	if int(datos.avance) != 1 or int(datos.chatarra) < int(Piezas.PRECIO[1][0]):
		return false
	return datos.garaje.values().all(func(niveles: Array) -> bool: return niveles.max() == 0)

func _abrir(id: String) -> void:
	visto = id
	if Guardado.tiene(principal.datos, id):
		principal.datos.vehiculo = id
		Guardado.guardar(principal.datos)
		principal.sonido.tocar("elegir")
	_ir("vehiculo")

# El anterior o el siguiente de los que tiene.
func _otro(paso: int) -> void:
	var mios := Datos.VEHICULOS.filter(func(id: String) -> bool: return Guardado.tiene(principal.datos, id))
	_abrir(mios[posmod(mios.find(visto) + paso, mios.size())])

# Los niveles con la pieza señalada ya montada.
func _probados() -> Array:
	var niveles := Guardado.piezas(principal.datos, visto)
	if not pieza.is_empty():
		niveles[pieza[0]] = maxi(int(niveles[pieza[0]]), int(pieza[1]))
	return niveles

const FOTO := Rect2(8, 8, 504, 228)
const AUMENTO := 0.7875

func _montar_foto() -> void:
	var v := Datos.vehiculo(visto)
	var niveles := Guardado.piezas(principal.datos, visto)
	var nuevos := _probados()
	var marco := Panel.new()
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var papel := StyleBoxFlat.new()
	papel.bg_color = FICHA
	papel.shadow_color = Color(0, 0, 0, 0.4)
	papel.shadow_size = 8
	marco.add_theme_stylebox_override("panel", papel)
	marco.size = Vector2(520, 266)
	marco.position = HOJA + Vector2(28, 82)
	marco.pivot_offset = marco.size * 0.5
	marco.rotation_degrees = -1.0
	_encima.add_child(marco)
	var ventana := Control.new()
	ventana.clip_contents = true
	ventana.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ventana.position = FOTO.position
	ventana.size = FOTO.size
	marco.add_child(ventana)
	var piso := TextureRect.new()
	var trozo := AtlasTexture.new()
	trozo.atlas = preload("res://arte/hangar.jpg")
	trozo.region = Rect2(0, 470, 900, 394)
	piso.texture = trozo
	piso.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	piso.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	piso.size = FOTO.size
	piso.modulate = Color(1.2, 1.2, 1.2)
	piso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ventana.add_child(piso)
	var t := _tanque(v, nuevos, Rect2(0, 0, 410, 228), ventana, AUMENTO, muestra if pintando else Camuflajes.cual(principal.datos, visto))
	if nuevos != niveles:
		t.marcada = pieza[0]
	var cinta := ColorRect.new()
	cinta.color = Color(0.85, 0.79, 0.54, 0.8)
	cinta.size = Vector2(86, 24)
	cinta.position = Vector2(187, -12)
	cinta.rotation_degrees = -4.0
	marco.add_child(cinta)
	if pintando:
		var nota := rotulo(_nombre_pintura(muestra) + ("" if muestra == Camuflajes.cual(principal.datos, visto) else ": así queda"), 24, TINTA)
		nota.position = Vector2(16, 234)
		marco.add_child(nota)
		return
	# Cada pieza que no es de serie lleva su etiqueta y su raya hasta donde va.
	var k := AUMENTO / float(v.get("escala", 0.31))
	var c := Vector2(205, 114)
	var costados: Array = v.get("costados", [-128, 128])
	if v.has("orugas"):
		costados = v.orugas.map(func(y: float) -> float: return y - 256.0)
	var sitios := [
		[c + Vector2(float(v.anillo[0]) + float(v.boca) * 0.72, 0) * AUMENTO, Vector2(506, 14), true],
		[c + Vector2(float(v.get("escape", [-52, 0])[0]) - 14.0, 8.0) * k, Vector2(14, 236), false],
		[c + Vector2(20.0 * k, float(costados[1]) * AUMENTO), Vector2(170, 236), false],
		[c + Vector2(float(v.get("foco", 54.0)) + 10.0, -14.0) * k, Vector2(506, 236), true]]
	for i in 4:
		if int(nuevos[i]) == 0:
			continue
		var roja: bool = int(nuevos[i]) != int(niveles[i])
		_etiqueta(marco, str(Piezas.CORTOS[i][int(nuevos[i])]) + (": así queda" if roja else ""), sitios[i][1], (sitios[i][0] + FOTO.position).min(Vector2(500, 230)), ROJA if roja else TINTA, sitios[i][2])

func _etiqueta(padre: Control, que: String, p: Vector2, hasta: Vector2, color: Color, derecha: bool) -> void:
	var ancho := _ancho(que, 22, _gruesa) + 20.0
	var x := p.x - ancho if derecha else p.x
	var raya := Line2D.new()
	var sale := Vector2(clampf(hasta.x, x + 14.0, x + ancho - 14.0), p.y + (28.0 if p.y < 100.0 else 2.0))
	raya.points = PackedVector2Array([sale, hasta])
	raya.width = 3.0
	raya.default_color = color.lightened(0.0 if color == ROJA else 0.75)
	raya.antialiased = true
	padre.add_child(raya)
	var fondo := ColorRect.new()
	fondo.color = FICHA
	fondo.position = Vector2(x, p.y)
	fondo.size = Vector2(ancho, 30)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(fondo)
	var letra_ := rotulo(que, 22, color)
	letra_.position = Vector2(10, 0)
	fondo.add_child(letra_)

# Lo que vale un vehículo en cada cosa, de 0 a 1 frente al mejor de todos.
func _valores(v: Dictionary) -> Array:
	return [float(v.dano) * float(v.radio) / float(v.recarga), float(v.velocidad), float(v.integridad) / (1.0 - float(v.blindaje)), float(v.vision) + float(v.alcance)]

func _barras(ahora: Dictionary, luego: Dictionary) -> void:
	var tope := [0.0, 0.0, 0.0, 0.0]
	for otro in Datos.vehiculos():
		var suyo := _valores(Piezas.montar(otro, [2, 2, 2, 2]))
		for i in 4:
			tope[i] = maxf(tope[i], suyo[i])
	var a := _valores(ahora)
	var b := _valores(luego)
	for i in 4:
		var y := 374.0 + i * 33.0
		_texto(Vector2(34, y), 130, ["Fuego", "Movilidad", "Aguante", "Visión"][i], 27, TINTA, _gruesa)
		var r := Rect2(170, y + 6, 340, 20)
		for dato: Array in [[b[i] / tope[i], ROJA], [a[i] / tope[i], TINTA]]:
			var fin: float = r.position.x + r.size.x * float(dato[0])
			draw_rect(Rect2(r.position, Vector2(fin - r.position.x, 20)), Color(dato[1], 0.8))
			# Rayado de lápiz.
			var x := r.position.x + 9.0
			while x < fin:
				draw_line(Vector2(x, y + 7), Vector2(x - 8, y + 25), dato[1], 4.0)
				x += 7.0
		_marco(r, Color.TRANSPARENT, TINTA)

func _vehiculo() -> void:
	var datos: Dictionary = principal.datos
	var v := Datos.vehiculo(visto)
	var mio := Guardado.tiene(datos, visto)
	var niveles := Guardado.piezas(datos, visto)
	var nuevos := _probados()
	var fin := _titulo(str(v.nombre))
	if mio and datos.garaje.size() > 1:
		for paso: int in [-1, 1]:
			var r := Rect2(fin + (24 if paso < 0 else 84), 14, 50, 46)
			_boton(r, "", _otro.bind(paso))
			var c := r.get_center()
			draw_polyline(PackedVector2Array([c + Vector2(-5 * paso, -10), c + Vector2(6 * paso, 0), c + Vector2(-5 * paso, 10)]), TINTA, 4.0, true)
	_barras(Piezas.montar(v, niveles), Piezas.montar(v, nuevos))
	var ya := Piezas.poder(v, niveles)
	var sera := Piezas.poder(v, nuevos)
	_texto(Vector2(34, 520), 300, "PODER %d" % ya, 18, TINTA, _letra)
	if sera > ya:
		_texto(Vector2(46 + _ancho("PODER %d" % ya, 18, _letra), 520), 400, "+%d con la pieza marcada" % (sera - ya), 18, ROJA, _letra)
	if pintando:
		_pinturas(mio)
		return
	for n in 3:
		_centro(Rect2(620 + n * 182, 66, 170, 26), ["DE SERIE", "REFORZADA", "ÚLTIMA"][n], 17, TINTA, _letra)
	for i in 4:
		for n in 2:
			var p := Vector2(792 + n * 182, 140 + i * 94)
			draw_polyline(PackedVector2Array([p, p + Vector2(11, 0), p + Vector2(5, -5), p + Vector2(11, 0), p + Vector2(5, 6)]), TINTA, 3.0, true)
		for n in 3:
			_pieza(v, i, n, int(niveles[i]), mio)
	_pie(v, niveles, mio)

func _nombre_pintura(id: String) -> String:
	for c: Array in Camuflajes.LISTA:
		if c[0] == id:
			return c[1]
	return "De fábrica"

func _probar_pintura(id: String) -> void:
	muestra = id
	principal.sonido.tocar("elegir")
	_armar()

# Diez muestras: la de fábrica y los nueve camuflajes. Debajo, el botón de la que está señalada.
func _pinturas(mio: bool) -> void:
	var datos: Dictionary = principal.datos
	var puesta := Camuflajes.cual(datos, visto)
	var lista: Array = [["", "De fábrica", 0]] + Camuflajes.LISTA
	var precio := 0
	for i in lista.size():
		var c: Array = lista[i]
		var r := Rect2(620 + i % 5 * 110, 74 + i / 5 * 194, 104, 184)
		var hundida := _zona(r, _probar_pintura.bind(c[0]))
		var suya: bool = muestra == c[0]
		if suya:
			precio = c[2]
		_marco(r, Color("f3ead2") if suya else Color(FICHA, 0.25 if hundida else 0.6), ROJA if suya else TINTA, 4 if suya else 3)
		var m := Rect2(r.position + Vector2(8, 8), Vector2(88, 88))
		if c[0] == "":
			draw_rect(m, Color("5d6147"))
		else:
			draw_texture_rect_region(Datos.arte("camu/" + str(c[0])), m, Rect2(60, 60, 330, 330))
		draw_rect(m, Color(TINTA, 0.7), false, 2.0)
		_centro(Rect2(r.position + Vector2(2, 100), Vector2(100, 30)), c[1], 21)
		var pie := "puesta" if puesta == c[0] else "suya" if Camuflajes.tiene(datos, c[0]) else str(c[2]) if c[2] > 0 else "El Cerco"
		_centro(Rect2(r.position + Vector2(2, 140), Vector2(100, 26)), pie, 17, ROJA if puesta == c[0] else TINTA, _letra)
	var titulo := _nombre_pintura(muestra)
	var texto := "Solo cambia el aspecto. Lo que compre sirve para todos sus vehículos."
	var boton := ["", Callable(), TRAZO]
	if not Camuflajes.tiene(datos, muestra):
		if precio == 0:
			texto = "No se vende. Se gana al vencer a El Cerco en la misión 1."
			boton = ["SIN GANAR", Callable(), MUERTO]
		elif int(datos.chatarra) < precio:
			boton = ["FALTA CHATARRA", Callable(), MUERTO]
		else:
			boton = ["%d · COMPRAR" % precio, _pintar.bind(precio), LLENO]
	elif not mio:
		texto = "Primero hace falta tener el vehículo."
	elif muestra != puesta:
		boton = ["PINTAR", _pintar.bind(0), LLENO]
	else:
		boton = ["A LA MISIÓN", _ir.bind("misiones"), LLENO]
	_texto(Vector2(622, 474), 320, titulo, 28, ROJA, _gruesa)
	_texto(Vector2(622, 504), 322, texto, 21)
	if boton[0] != "":
		_boton(Rect2(954, 484, 208, 58), boton[0], boton[1], boton[2], 22)

func _pintar(precio: int) -> void:
	var datos: Dictionary = principal.datos
	if precio > 0:
		if int(datos.chatarra) < precio or Camuflajes.tiene(datos, muestra):
			return
		datos.chatarra -= precio
		datos.camuflajes.append(muestra)
	if Guardado.tiene(datos, visto):
		Camuflajes.poner(datos, visto, muestra)
	Guardado.guardar(datos)
	principal.sonido.tocar("montar")
	_armar()

func _pieza(v: Dictionary, i: int, n: int, nivel: int, mio: bool) -> void:
	var r := Rect2(620 + n * 182, 96 + i * 94, 170, 86)
	var puesta := mio and n == nivel
	var lejos := n > nivel + 1 or not mio and n > 0
	_zona(r, _senalar.bind(i, n))
	if pieza == [i, n]:
		_marco(r, Color("f3ead2"), ROJA, 4)
	elif lejos:
		_punteado(r)
	else:
		_marco(r, Color("d9cfae") if puesta else Color(FICHA, 0.55), TINTA)
	var apagada := 0.45 if lejos else 1.0
	var propia := "%s_%s_%d" % [v.sello, ["canon", "escape", "placa", "foco"][i], n]
	var t := Datos.arte(propia if n > 0 and ResourceLoader.exists("res://arte/%s.png" % propia) else str(Piezas.ICONOS[i]))
	var k := minf(62.0 / t.get_width(), 42.0 / t.get_height())
	draw_texture_rect(t, Rect2(r.position + Vector2(9, 29.0 - t.get_height() * k * 0.5), t.get_size() * k), false, Color(1, 1, 1, apagada))
	var letra_: String = Piezas.CORTOS[i][n]
	var tam := 22
	while _ancho(letra_, tam, _gruesa) > 156.0:
		tam -= 1
	_texto(r.position + Vector2(9, 55), 200, letra_, tam, Color(TINTA, apagada), _gruesa)
	var fin := r.position + Vector2(160, 10)
	if puesta:
		_derecha(fin + Vector2(-22, -2), "puesta", 25, TINTA, _gruesa)
		_visto(fin + Vector2(-10, 13), TINTA, 0.8)
	elif n > nivel:
		var precio: Array = Piezas.PRECIO[n]
		_derecha(fin, str(precio[0]), 17, Color(TINTA, apagada))
		if int(precio[1]) > 0:
			_derecha(fin + Vector2(0, 20), "+%d al." % precio[1], 17, Color(TINTA, apagada))

func _alcanza(nivel: int) -> bool:
	return int(principal.datos.chatarra) >= int(Piezas.PRECIO[nivel][0]) and int(principal.datos.aleacion) >= int(Piezas.PRECIO[nivel][1])

func _senalar(i: int, n: int) -> void:
	pieza = [i, n]
	_armar()

# Abajo a la derecha: qué hace lo señalado y el botón que toca.
func _pie(v: Dictionary, niveles: Array, mio: bool) -> void:
	var titulo := ""
	var texto := ""
	var boton := ["", Callable(), TRAZO]
	if not mio:
		titulo = "Todavía no es suyo"
		texto = str(v.texto)
		var motivo := _espera_a(v)
		boton = [motivo, Callable(), MUERTO] if motivo != "" else ["%d · ARMAR" % int(v.coste), _levantar.bind(visto), LLENO if int(principal.datos.chatarra) >= int(v.coste) else MUERTO]
	if not pieza.is_empty():
		var i: int = pieza[0]
		var n: int = pieza[1]
		var nivel := int(niveles[i])
		titulo = Piezas.TITULOS[i][n]
		texto = Piezas.efecto(i, n) + "."
		if mio and n == nivel + 1:
			var falta := "FALTA CHATARRA" if int(principal.datos.chatarra) < int(Piezas.PRECIO[n][0]) else "FALTA ALEACIÓN"
			boton = ["INVESTIGAR", _comprar.bind(i, n), LLENO] if _alcanza(n) else [falta, Callable(), MUERTO]
		elif mio and n > nivel + 1:
			texto = "Antes hace falta la reforzada."
		elif mio and n == nivel and n > 0:
			titulo = "Montada"
			texto = NOTAS[i]
	elif mio:
		boton = ["A LA MISIÓN", _ir.bind("misiones"), LLENO]
		if niveles.min() == 2:
			titulo = "Al máximo"
			texto = "Nora dice que ya parece un tanque de museo: del museo del futuro."
		elif visto == estrenado:
			titulo = "Es suyo"
			texto = str(v.texto)
		elif _es_primera():
			titulo = "Le alcanza para una pieza"
			texto = "Toque una de la columna REFORZADA y mire cómo le queda."
			boton = ["", Callable(), TRAZO]
		else:
			titulo = "Toque una pieza"
			texto = "Se la probamos al tanque antes de pagarla."
	_texto(Vector2(622, 474), 320 if boton[0] != "" else 530, titulo, 28, ROJA, _gruesa)
	_texto(Vector2(622, 504), 322 if boton[0] != "" else 530, texto, 24 if texto.length() < 76 or boton[0] == "" else 20)
	if boton[0] != "":
		_boton(Rect2(954, 484, 208, 58), boton[0], boton[1], boton[2], 24)

func _comprar(i: int, nivel: int) -> void:
	var datos: Dictionary = principal.datos
	var precio: Array = Piezas.PRECIO[nivel]
	if not _alcanza(nivel) or not Guardado.tiene(datos, visto):
		return
	datos.chatarra -= int(precio[0])
	datos.aleacion -= int(precio[1])
	Guardado.poner_pieza(datos, visto, i, nivel)
	Guardado.guardar(datos)
	principal.sonido.tocar("montar")
	pieza = [i, nivel]
	_armar()

# Vacío si ya se puede comprar; si no, por qué todavía no.
func _espera_a(v: Dictionary) -> String:
	if not Misiones.superada(principal.datos, "mision_1"):
		return "Tras la misión 1"
	return "" if v.has("coste") else "Se une en campaña"

func _levantar(id: String) -> void:
	var coste := int(Datos.vehiculo(id).get("coste", 0))
	if coste == 0 or int(principal.datos.chatarra) < coste or Guardado.tiene(principal.datos, id):
		return
	principal.datos.chatarra -= coste
	Guardado.agregar(principal.datos, id)
	principal.sonido.tocar("montar")
	_abrir(id)

# --- Árbol: un país, cinco clases y los talleres hacia abajo ---

func _izar(nacion: String) -> void:
	bandera = nacion
	_armar()

func _suyo(rama: String) -> Dictionary:
	for v in Datos.vehiculos():
		if v.rama == rama and v.nacion == bandera:
			return v
	return {}

func _montar_arbol() -> void:
	if bandera == "Latinoamérica":
		_tanque(_suyo("Ligero"), [0, 0, 0, 0], Rect2(HOJA + Vector2(196, 122), Vector2(150, 78)), _encima, 0.0, Camuflajes.cual(principal.datos, _suyo("Ligero").id))
		return
	for c in CLASES.size():
		var v := _suyo(CLASES[c][0])
		if not v.is_empty():
			_tanque(v, Guardado.piezas(principal.datos, v.id), Rect2(HOJA + Vector2(220 + c * 192, 160), Vector2(172, 84)), _encima, 0.0, Camuflajes.cual(principal.datos, v.id))

func _dibujar_bandera(nacion: String, arte_bandera: String, r: Rect2) -> void:
	if arte_bandera != "":
		_imagen(Datos.arte(arte_bandera), r, false, Color.WHITE if nacion == "Latinoamérica" else Color(0.95, 0.90, 0.82))
		return
	var p := r.position
	var s := r.size
	match nacion:
		"Alemania":
			draw_rect(Rect2(p.x, p.y, s.x, s.y / 3.0), Color("1a1a1a"))
			draw_rect(Rect2(p.x, p.y + s.y / 3.0, s.x, s.y / 3.0), Color("b82020"))
			draw_rect(Rect2(p.x, p.y + s.y * 2.0 / 3.0, s.x, s.y / 3.0), Color("e0b224"))
		"Francia":
			draw_rect(Rect2(p.x, p.y, s.x / 3.0, s.y), Color("1b3f8b"))
			draw_rect(Rect2(p.x + s.x / 3.0, p.y, s.x / 3.0, s.y), Color("ece9df"))
			draw_rect(Rect2(p.x + s.x * 2.0 / 3.0, p.y, s.x / 3.0, s.y), Color("c42828"))
		"Reino Unido":
			draw_rect(r, Color("142c66"))
			draw_line(p, p + s, Color("ece9df"), 5.0)
			draw_line(Vector2(p.x + s.x, p.y), Vector2(p.x, p.y + s.y), Color("ece9df"), 5.0)
			draw_rect(Rect2(p.x, p.y + s.y * 0.36, s.x, s.y * 0.28), Color("ece9df"))
			draw_rect(Rect2(p.x + s.x * 0.40, p.y, s.x * 0.20, s.y), Color("ece9df"))
			draw_rect(Rect2(p.x, p.y + s.y * 0.42, s.x, s.y * 0.16), Color("c42424"))
			draw_rect(Rect2(p.x + s.x * 0.44, p.y, s.x * 0.12, s.y), Color("c42424"))
	draw_rect(r, Color(TINTA, 0.45), false, 1.5)

func _arbol() -> void:
	_titulo("Fuerzas Blindadas · " + bandera)
	for i in PAISES.size():
		var r := Rect2(20, 80 + i * 66, 132, 60)
		var suya: bool = PAISES[i][0] == bandera
		var hundida := _zona(r, _izar.bind(PAISES[i][0]))
		_marco(r, Color("f3ead2") if suya else Color(FICHA, 0.25 if hundida else 0.6), ROJA if suya else TINTA, 4 if suya else 2)
		_dibujar_bandera(str(PAISES[i][0]), str(PAISES[i][2]), Rect2(28, 86 + i * 66, 42, 30))
		_texto(Vector2(76, 92 + i * 66), 72, str(PAISES[i][1]), 15, ROJA if suya else TINTA, _letra)
		_texto(Vector2(28, 120 + i * 66), 116, "MODERNO · 5 RAMAS", 10, Color(TINTA, 0.62), _letra)
	if bandera == "Latinoamérica":
		_camino()
		return
	for t: Array in [["I", 224.0], ["II", 397.0], ["III", 508.0]]:
		_centro(Rect2(152, float(t[1]) - 20.0, 60, 40), t[0], 30, ROJA, _letra)
	for c in CLASES.size():
		var rama: String = CLASES[c][0]
		var x := 214.0 + c * 192.0
		var largo := _ancho(rama, 28, _gruesa) + 36.0
		_imagen(Datos.arte(CLASES[c][1]), Rect2(x + 92 - largo * 0.5, 86, 28, 28), false, TINTA)
		_texto(Vector2(x + 128 - largo * 0.5, 84), 200, rama, 28, TINTA, _gruesa)
		var r := Rect2(x, 124, 184, 190)
		var v := _suyo(rama)
		if v.is_empty():
			_punteado(r)
			_centro(Rect2(x + 4, 132, 176, 30), "Por descubrir", 26, Color(TINTA, 0.6))
			_imagen(Datos.arte(CLASES[c][1]), Rect2(x + 60, 176, 64, 64), false, Color(TINTA, 0.25))
		else:
			_del_arbol(r, v)
		var m := x + 92.0
		draw_polyline(PackedVector2Array([Vector2(m, 317), Vector2(m + 2, 330), Vector2(m, 344), Vector2(m - 7, 335), Vector2(m, 344), Vector2(m + 8, 334)]), TINTA, 3.0, true)
		draw_dashed_line(Vector2(m, 449), Vector2(m, 474), Color(TINTA, 0.5), 3.0, 6.0)
		var luego: String = DESPUES.get(bandera, {}).get(rama, "")
		var q := Rect2(x, 348, 184, 98)
		_punteado(q)
		_centro(Rect2(x, 374 if luego != "" else 382, 184, 30), luego if luego != "" else "Por descubrir", 25, Color(TINTA, 0.6))
		if luego != "":
			_centro(Rect2(x, 402, 184, 22), "Taller 2", 17, Color(TINTA, 0.6), _letra)
	_punteado(Rect2(214, 476, 952, 64))
	_centro(Rect2(214, 476, 952, 64), "Taller 3: sus planos están en algún lugar de la guerra", 27, Color(TINTA, 0.6), _mano)

func _estado(v: Dictionary) -> String:
	if Guardado.tiene(principal.datos, v.id):
		return "En uso" if principal.datos.vehiculo == v.id else "En su taller"
	var motivo := _espera_a(v)
	return motivo if motivo != "" else "%d de chatarra" % int(v.coste)

func _del_arbol(r: Rect2, v: Dictionary) -> void:
	var datos: Dictionary = principal.datos
	var uso: bool = datos.vehiculo == v.id and Guardado.tiene(datos, v.id)
	_carta(r, v, "", uso, _abrir.bind(v.id))
	_centro(Rect2(r.position + Vector2(4, 124), Vector2(r.size.x - 8, 26)), _estado(v), 17, ROJA if uso else TINTA, _letra)
	_centro(Rect2(r.position + Vector2(4, 151), Vector2(r.size.x - 8, 30)), "Poder %d" % Piezas.poder(v, Guardado.piezas(datos, v.id)), 24)

func _camino() -> void:
	for i in CAMINO.size():
		var r := Rect2(172 + i % 5 * 200, 100 + i / 5 * 218, 188, 190)
		if i % 5 < 4:
			draw_line(r.position + Vector2(190, 95), r.position + Vector2(198, 95), TINTA, 3.0, true)
		if i == 0:
			var v := _suyo("Ligero")
			var uso: bool = principal.datos.vehiculo == v.id and Guardado.tiene(principal.datos, v.id)
			_marco(r, Color("f3ead2") if uso else Color(FICHA, 0.35 if _zona(r, _abrir.bind(v.id)) else 0.6), ROJA if uso else TINTA, 4 if uso else 3)
			_centro(Rect2(r.position + Vector2(4, 104), Vector2(180, 30)), v.nombre, 26)
			_centro(Rect2(r.position + Vector2(4, 132), Vector2(180, 24)), "Poder %d" % Piezas.poder(v, Guardado.piezas(principal.datos, v.id)), 23)
			_centro(Rect2(r.position + Vector2(4, 158), Vector2(180, 22)), _estado(v), 17, ROJA if uso else TINTA, _letra)
			_texto(r.position + Vector2(10, 9), 80, ROMANOS[i], 22, ROJA, _letra)
			continue
		_punteado(r)
		_texto(r.position + Vector2(10, 9), 80, ROMANOS[i], 22, ROJA, _letra)
		var icono := ""
		for c: Array in CLASES:
			if c[0] == CAMINO[i][1]:
				icono = c[1]
		_imagen(Datos.arte(icono), Rect2(r.position + Vector2(62, 32), Vector2(64, 60)), false, Color(TINTA, 0.3))
		_centro(Rect2(r.position + Vector2(4, 104), Vector2(180, 30)), CAMINO[i][0], 26, Color(TINTA, 0.65))
		_centro(Rect2(r.position + Vector2(4, 132), Vector2(180, 24)), "Lanzacohetes" if i == 8 else CAMINO[i][1], 21, Color(TINTA, 0.65), _mano)
		_centro(Rect2(r.position + Vector2(4, 158), Vector2(180, 22)), "Expansión" if i > 6 else "", 17, Color(TINTA, 0.8), _letra)
	var pts := [Vector2(1066, 292), Vector2(1066, 304), Vector2(266, 304), Vector2(266, 316)]
	for i in 3:
		draw_dashed_line(pts[i], pts[i + 1], TINTA, 3.0, 7.0)
	draw_polyline(PackedVector2Array([Vector2(258, 308), Vector2(266, 317), Vector2(274, 308)]), TINTA, 3.0, true)
