# El taller de la escuadra en tres hojas: el vehículo con sus piezas ramificadas, el árbol
# de cada nación y las misiones.
extends CanvasLayer

const Tanque := preload("res://scripts/operacion/tanque.gd")
const CLASES := [["Ligero", "c_ligero"], ["Medio", "c_medio"], ["Pesado", "c_pesado"], ["Cazacarros", "c_cazacarros"], ["Artillería", "c_artilleria"]]
const BANDERAS := [["Rusia", "b_rusia"], ["Estados Unidos", "b_eeuu"], ["China", "b_china"]]
# Tier II ya elegido. Lo que no aparece aquí todavía no tiene vehículo.
const DESPUES := {"Rusia": {"Ligero": "PT-76", "Medio": "T-54", "Pesado": "IS-3", "Artillería": "ISU-152"},
	"Estados Unidos": {"Ligero": "M41 Walker Bulldog", "Medio": "M48 Patton", "Pesado": "M103", "Artillería": "M44"}}
const MUDO := Control.MOUSE_FILTER_IGNORE
var principal: Node
var hoja := "taller"
# Vehículo abierto en el taller, pieza señalada [sistema, nivel] y bandera del árbol.
var visto := ""
var estrenado := ""
var pieza := []
var bandera := "Rusia"
var _raiz: Control
var _tanque: Node2D
var _t := 0.0

func _ready() -> void:
	var fondo := TextureRect.new()
	fondo.texture = load("res://arte/hangar.jpg")
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fondo.modulate = Color(0.34, 0.33, 0.32)
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visto = principal.datos.vehiculo
	if principal.datos.estrena != "":
		# Lo primero que ves al volver es el vehículo que acabas de recibir.
		estrenado = principal.datos.estrena
		visto = estrenado
		principal.datos.vehiculo = estrenado
		principal.datos.estrena = ""
		Guardado.guardar(principal.datos)
	bandera = str(Datos.vehiculo(visto).nacion)
	_armar()

func _process(delta: float) -> void:
	_t += delta
	if is_instance_valid(_tanque):
		_tanque.torre = 0.10 * sin(_t * 0.5)
		_tanque.queue_redraw()

func _ir(cual: String) -> void:
	hoja = cual
	pieza = []
	_armar.call_deferred()

func _armar() -> void:
	if _raiz != null:
		_raiz.queue_free()
	_raiz = Control.new()
	add_child(_raiz)
	_raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var medida := _raiz.get_viewport_rect().size
	_cabecera(medida)
	match hoja:
		"arbol":
			_arbol(medida)
		"misiones":
			_misiones(medida)
		_:
			_taller(medida)

# --- Piezas sueltas de dibujo ---

func _poner(nodo: Control, p: Vector2) -> void:
	nodo.position = p
	_raiz.add_child(nodo)

func _imagen(nombre: String, medida: Vector2, tinte: Color = Color.WHITE) -> TextureRect:
	var nodo := TextureRect.new()
	nodo.texture = Datos.arte(nombre)
	nodo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	nodo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	nodo.custom_minimum_size = medida
	nodo.size = medida
	nodo.modulate = tinte
	nodo.mouse_filter = MUDO
	return nodo

func _dentro(padre: Control, nodo: Control, p: Vector2) -> void:
	nodo.position = p
	nodo.mouse_filter = MUDO
	padre.add_child(nodo)

# Botón con forma de tarjeta: el contenido se coloca encima con `_dentro`.
func _tarjeta(medida: Vector2, fondo: Color, borde: Color, ancho: int, accion: Callable) -> Button:
	var nodo := Button.new()
	nodo.custom_minimum_size = medida
	nodo.size = medida
	nodo.focus_mode = Control.FOCUS_NONE
	nodo.add_theme_stylebox_override("normal", Estilo.caja(fondo, borde, ancho))
	nodo.add_theme_stylebox_override("hover", Estilo.caja(fondo, borde, ancho))
	nodo.add_theme_stylebox_override("pressed", Estilo.caja(fondo.lightened(0.08), Estilo.HUESO, ancho))
	nodo.add_theme_stylebox_override("disabled", Estilo.caja(fondo, borde, ancho))
	if accion.is_valid():
		nodo.pressed.connect(func() -> void: principal.sonido.tocar("toque"))
		nodo.pressed.connect(accion)
	else:
		nodo.disabled = true
	return nodo

func _renglones(contenido: String, tamano: int, color: Color, medida: Vector2, centro: bool = false) -> Label:
	var letra := Estilo.texto(contenido, tamano, color)
	letra.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	letra.custom_minimum_size = medida
	letra.size = medida
	letra.clip_text = true
	letra.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if centro:
		letra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return letra

func _icono_clase(rama: String) -> String:
	for dato: Array in CLASES:
		if dato[0] == rama:
			return dato[1]
	return "c_medio"

func _icono_bandera(nacion: String) -> String:
	for dato: Array in BANDERAS:
		if dato[0] == nacion:
			return dato[1]
	return "b_rusia"

func _apagar(boton: Button) -> void:
	boton.disabled = true
	boton.add_theme_color_override("font_disabled_color", Estilo.GRIS)
	boton.add_theme_stylebox_override("disabled", Estilo.caja(Color(0.05, 0.06, 0.06, 0.6), Color(Estilo.GRIS, 0.25)))

# --- Arriba: las tres hojas y lo que tienes ---

func _cabecera(medida: Vector2) -> void:
	var datos: Dictionary = principal.datos
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	_poner(fila, Vector2(40, 16))
	for dato: Array in [["TALLER", "taller"], ["ÁRBOL", "arbol"], ["MISIONES", "misiones"]]:
		var boton := Estilo.boton(dato[0], _ir.bind(dato[1]))
		boton.custom_minimum_size = Vector2(180, 60)
		if hoja == dato[1]:
			boton.add_theme_stylebox_override("normal", Estilo.caja(Color(0.17, 0.13, 0.07, 0.94), Estilo.SODIO, 3))
			for estado: String in ["font_color", "font_hover_color"]:
				boton.add_theme_color_override(estado, Estilo.SODIO)
		fila.add_child(boton)
	var x := medida.x - 560.0
	for dato: Array in [["i_chatarra", datos.chatarra], ["i_aleacion", datos.aleacion], ["", datos.xp]]:
		if dato[0] != "":
			_poner(_imagen(dato[0], Vector2(52, 44)), Vector2(x, 24))
			_poner(Estilo.texto(str(int(dato[1])), 28), Vector2(x + 60.0, 27))
		else:
			_poner(Estilo.texto("EXP %d" % int(dato[1]), 28), Vector2(x, 27))
		x += 178.0

# Una frase de Kern que dice qué conviene hacer ahora.
func _consejo(texto: String, p: Vector2, ancho: float) -> void:
	var placa := Panel.new()
	placa.add_theme_stylebox_override("panel", Estilo.caja(Color(0.05, 0.05, 0.045, 0.92), Color(Estilo.SODIO, 0.7), 2))
	placa.size = Vector2(ancho, 76)
	_poner(placa, p)
	_dentro(placa, _imagen("retrato_kern", Vector2(64, 64)), Vector2(6, 6))
	_dentro(placa, _renglones(texto, 21, Estilo.HUESO, Vector2(ancho - 100.0, 68)), Vector2(84, 4))

# --- Taller: un vehículo y sus cuatro líneas de piezas ---

func _mejorado() -> bool:
	for niveles: Array in principal.datos.garaje.values():
		if niveles.max() > 0:
			return true
	return false

func _es_primera() -> bool:
	var datos: Dictionary = principal.datos
	return int(datos.avance) == 1 and not _mejorado() and int(datos.chatarra) >= int(Piezas.PRECIO[1][0])

func _abrir(id: String) -> void:
	visto = id
	pieza = []
	hoja = "taller"
	if Guardado.tiene(principal.datos, id):
		principal.datos.vehiculo = id
		Guardado.guardar(principal.datos)
		principal.sonido.tocar("elegir")
	_armar.call_deferred()

func _taller(medida: Vector2) -> void:
	var datos: Dictionary = principal.datos
	var v := Datos.vehiculo(visto)
	var mio := Guardado.tiene(datos, visto)
	var niveles := Guardado.piezas(datos, visto)
	var listo := Piezas.montar(v, niveles)
	var corte := medida.x * 0.34

	# Quién es: bandera, clase, tier y poder.
	_poner(_imagen(_icono_bandera(v.nacion), Vector2(84, 56)), Vector2(40, 94))
	_poner(Estilo.texto(str(v.nombre), 31 if str(v.nombre).length() < 14 else 26), Vector2(138, 86))
	_poner(_imagen(_icono_clase(v.rama), Vector2(28, 28), Estilo.SODIO), Vector2(138, 126))
	_poner(Estilo.texto("%s · Tier %s" % [v.rama, "I".repeat(int(v.tier))], 21, Estilo.GRIS), Vector2(174, 125))
	_poner(Estilo.texto("PODER %d" % Piezas.poder(niveles), 30, Estilo.SODIO), Vector2(40, 158))
	_tanque = Tanque.new()
	_tanque.preparar(listo)
	_tanque.faros = false
	_tanque.position = Vector2(corte * 0.52, 322.0)
	_tanque.scale = Vector2.ONE * minf(2.2, corte / 245.0)
	if not mio:
		_tanque.modulate = Color(0.42, 0.44, 0.45)
	_raiz.add_child(_tanque)
	var prueba := niveles.duplicate()
	if not pieza.is_empty():
		prueba[pieza[0]] = maxi(int(niveles[pieza[0]]), int(pieza[1]))
	_barras(listo, Piezas.montar(v, prueba), Vector2(40, 452), corte - 60.0)

	_ramas(v, niveles, mio, Vector2(corte + 20.0, 92.0), medida.x - corte - 60.0)
	_detalle(niveles, mio, Vector2(corte + 20.0, 540.0), medida.x - corte - 60.0)
	_pie(medida, mio)

# Lo que vale un vehículo en cada cosa, de 0 a 1 frente al mejor de todos.
func _valores(v: Dictionary) -> Array:
	return [float(v.dano) * float(v.radio) / float(v.recarga), float(v.velocidad), float(v.integridad) / (1.0 - float(v.blindaje)), float(v.vision) + float(v.alcance)]

func _barras(ahora: Dictionary, luego: Dictionary, p: Vector2, ancho: float) -> void:
	var tope := [0.0, 0.0, 0.0, 0.0]
	for otro in Datos.vehiculos():
		var suyo := _valores(Piezas.montar(otro, [2, 2, 2, 2]))
		for i in 4:
			tope[i] = maxf(tope[i], suyo[i])
	var a := _valores(ahora)
	var b := _valores(luego)
	for i in 4:
		var y := p.y + i * 42.0
		_poner(Estilo.texto(["Fuego", "Movilidad", "Aguante", "Visión"][i], 20, Estilo.GRIS), Vector2(p.x, y))
		var x := p.x + 122.0
		var largo := ancho - 122.0
		for dato: Array in [[1.0, Color(Estilo.GRIS, 0.22)], [b[i] / tope[i], Estilo.HUESO], [a[i] / tope[i], Estilo.SODIO]]:
			var tira := ColorRect.new()
			tira.color = dato[1]
			tira.size = Vector2(largo * float(dato[0]), 12.0)
			_poner(tira, Vector2(x, y + 9.0))

# Las cuatro líneas salen del vehículo y avanzan de izquierda a derecha.
func _ramas(v: Dictionary, niveles: Array, mio: bool, p: Vector2, ancho: float) -> void:
	var tronco := 34.0
	var hueco := 30.0
	var w := (ancho - tronco - hueco * 2.0) / 3.0
	var alto := 94.0
	var paso := 104.0
	var y0 := p.y + 30.0
	var lineas := Control.new()
	lineas.mouse_filter = MUDO
	lineas.draw.connect(func() -> void:
		var x := p.x + 6.0
		lineas.draw_line(Vector2(x, y0 + alto * 0.5), Vector2(x, y0 + paso * 3.0 + alto * 0.5), Color(Estilo.SODIO, 0.8), 4.0)
		lineas.draw_line(Vector2(x - 22.0, y0 + paso * 1.5 + alto * 0.5), Vector2(x, y0 + paso * 1.5 + alto * 0.5), Color(Estilo.SODIO, 0.8), 4.0)
		for i in 4:
			var y := y0 + paso * i + alto * 0.5
			lineas.draw_line(Vector2(x, y), Vector2(p.x + tronco, y), Color(Estilo.SODIO, 0.8), 4.0)
			for n in 2:
				var desde := p.x + tronco + w * (n + 1) + hueco * n
				var hecha: bool = int(niveles[i]) > n
				lineas.draw_line(Vector2(desde, y), Vector2(desde + hueco, y), Color(Estilo.SODIO, 0.8) if hecha else Color(Estilo.GRIS, 0.4), 4.0))
	_poner(lineas, Vector2.ZERO)
	for n in 3:
		_poner(_renglones(["DE SERIE", "REFORZADA", "ÚLTIMA GENERACIÓN"][n], 18, Estilo.GRIS, Vector2(w, 26), true), Vector2(p.x + tronco + (w + hueco) * n, p.y))
	for i in 4:
		for n in 3:
			_poner(_nodo(v, i, n, int(niveles[i]), mio, Vector2(w, alto)), Vector2(p.x + tronco + (w + hueco) * n, y0 + paso * i))

func _nodo(v: Dictionary, i: int, n: int, nivel: int, mio: bool, medida: Vector2) -> Button:
	var puesta := mio and n == nivel or not mio and n == 0
	var pasada := n < nivel
	var sigue := mio and n == nivel + 1
	var elegida: bool = pieza == [i, n]
	var fondo := Color(0.23, 0.165, 0.075, 0.95) if puesta else (Color(0.075, 0.085, 0.085, 0.95) if sigue or pasada else Color(0.035, 0.042, 0.043, 0.88))
	var borde := Estilo.HUESO if elegida else (Estilo.SODIO if puesta else (Color(Estilo.HUESO, 0.55) if sigue else Color(Estilo.GRIS, 0.28)))
	var boton := _tarjeta(medida, fondo, borde, 3 if puesta or elegida else 2, _senalar.bind(i, n))
	var viva := puesta or sigue
	# La pieza de verdad si ya tiene dibujo; si no, el icono del sistema.
	var propia := "%s_%s_%d" % [v.sello, ["canon", "escape", "placa", "foco"][i], n]
	var dibujo: String = propia if n > 0 and ResourceLoader.exists("res://arte/%s.png" % propia) else str(Piezas.ICONOS[i])
	_dentro(boton, _imagen(dibujo, Vector2(68, 58), Color(1, 1, 1, 1.0 if viva else 0.42)), Vector2(8, 18))
	var ancho := medida.x - 88.0
	_dentro(boton, _renglones(Piezas.TITULOS[i][n], 19, Estilo.HUESO if viva else Estilo.GRIS, Vector2(ancho, 52)), Vector2(84, 6))
	var letra := "Instalada" if puesta else ("Superada" if pasada else "")
	var tinte := Estilo.SODIO if puesta else Estilo.GRIS
	if letra != "":
		_dentro(boton, _imagen("c_hecho", Vector2(20, 20), tinte), Vector2(84, 62))
		_dentro(boton, Estilo.texto(letra, 18, tinte), Vector2(110, 58))
	else:
		var precio: Array = Piezas.PRECIO[n]
		if not sigue:
			_dentro(boton, _imagen("c_candado", Vector2(20, 20), Estilo.GRIS), Vector2(84, 62))
		var costo := str(precio[0]) + (" + %d al." % precio[1] if int(precio[1]) > 0 else "")
		_dentro(boton, Estilo.texto(costo, 18, Estilo.HUESO if sigue and _alcanza(n) else Estilo.GRIS), Vector2(84 if sigue else 110, 58))
	return boton

func _alcanza(nivel: int) -> bool:
	return int(principal.datos.chatarra) >= int(Piezas.PRECIO[nivel][0]) and int(principal.datos.aleacion) >= int(Piezas.PRECIO[nivel][1])

func _senalar(i: int, n: int) -> void:
	pieza = [i, n]
	_armar.call_deferred()

# Qué hace la pieza señalada y el botón para montarla.
func _detalle(niveles: Array, mio: bool, p: Vector2, ancho: float) -> void:
	if pieza.is_empty():
		if visto == estrenado:
			_consejo("Lo levantamos con los restos de la base. Es rápido, hace la mitad de ruido y ve más lejos, pero no aguanta que lo rodeen. Es suyo.", p, ancho)
		elif _es_primera():
			_consejo("Con lo que trajo alcanza para una pieza. Toque una de la columna REFORZADA y se la montan ahora mismo.", p, ancho)
		elif not mio:
			_consejo("Todavía no es suyo. Estas son las piezas que podrá investigar cuando lo levante.", p, ancho)
		else:
			_consejo("Toque una pieza para ver qué cambia. Cada línea se investiga de izquierda a derecha.", p, ancho)
		return
	var i: int = pieza[0]
	var n: int = pieza[1]
	var nivel := int(niveles[i])
	var placa := Panel.new()
	placa.add_theme_stylebox_override("panel", Estilo.caja(Color(0.05, 0.055, 0.05, 0.94), Color(Estilo.HUESO, 0.5), 2))
	placa.size = Vector2(ancho, 76)
	_poner(placa, p)
	var compra := mio and n == nivel + 1
	var libre := ancho - (290.0 if compra else 30.0)
	_dentro(placa, Estilo.texto("%s: %s" % [Piezas.NOMBRES[i], str(Piezas.TITULOS[i][n]).to_lower()], 21, Estilo.SODIO), Vector2(14, 6))
	var efecto := Piezas.efecto(i, n) + ("." if n == 0 else " que de serie.")
	if n > nivel + 1:
		efecto += " Antes hace falta la reforzada."
	_dentro(placa, _renglones(efecto, 19, Estilo.HUESO, Vector2(libre, 36)), Vector2(14, 36))
	if compra:
		var precio: Array = Piezas.PRECIO[n]
		var puede := _alcanza(n)
		var boton := Estilo.boton("INVESTIGAR" if puede else "FALTA CHATARRA" if int(principal.datos.chatarra) < int(precio[0]) else "FALTA ALEACIÓN", _comprar.bind(i, n), true)
		boton.custom_minimum_size = Vector2(250, 60)
		boton.add_theme_font_size_override("font_size", 23)
		boton.size = Vector2(250, 60)
		if not puede:
			_apagar(boton)
		boton.position = Vector2(ancho - 260.0, 8)
		placa.add_child(boton)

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
	_armar.call_deferred()

# Abajo: tus vehículos y la salida.
func _pie(medida: Vector2, mio: bool) -> void:
	var datos: Dictionary = principal.datos
	var pie := HBoxContainer.new()
	pie.add_theme_constant_override("separation", 12)
	pie.custom_minimum_size.x = medida.x - 80.0
	_poner(pie, Vector2(40, medida.y - 88.0))
	var volver := Estilo.boton("Portada", principal.menu)
	volver.custom_minimum_size = Vector2(150, 72)
	pie.add_child(volver)
	for v in Datos.vehiculos():
		if Guardado.tiene(datos, v.id):
			var suya: bool = v.id == visto
			var boton := _tarjeta(Vector2(132, 72), Color(0.17, 0.13, 0.07, 0.94) if suya else Color(0.05, 0.06, 0.06, 0.9), Estilo.SODIO if suya else Color(Estilo.GRIS, 0.4), 3 if suya else 2, _abrir.bind(v.id))
			_dentro(boton, _imagen(v.plano, Vector2(108, 50), Estilo.SODIO if suya else Estilo.HUESO), Vector2(12, 11))
			pie.add_child(boton)
	var salir: Button
	if not mio:
		salir = _boton_levantar(visto)
	elif _es_primera():
		salir = Estilo.boton("Primero monta una pieza", _ir.bind("taller"))
		_apagar(salir)
	else:
		salir = _boton_salir()
	salir.custom_minimum_size.y = 72
	salir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pie.add_child(salir)

# La misión que toca; si hay un puesto asegurado, se sigue desde él.
func _boton_salir() -> Button:
	var toca := Misiones.siguiente(principal.datos)
	if toca.is_empty():
		return Estilo.boton("ELEGIR MISIÓN", _ir.bind("misiones"), true)
	if principal.datos.puestos.has(toca.id):
		return Estilo.boton("SEGUIR DESDE EL PUESTO", principal.desplegar.bind(toca.id, true), true)
	return Estilo.boton("%s: %s" % [toca.rotulo, str(toca.nombre).to_upper()], principal.desplegar.bind(toca.id), true)

# --- Conseguir un vehículo ---

# Vacío si ya se puede comprar; si no, por qué todavía no.
func _espera_a(v: Dictionary) -> String:
	if v.has("llega"):
		return "Llega en la %s" % str(Misiones.ficha(v.llega).rotulo).to_lower()
	return "" if Misiones.superada(principal.datos, "mision_1") else "Tras la misión 1"

func _boton_levantar(id: String) -> Button:
	var v := Datos.vehiculo(id)
	var motivo := _espera_a(v)
	var boton: Button
	if motivo != "":
		boton = Estilo.boton(motivo, _ir.bind("arbol"))
		_apagar(boton)
		return boton
	boton = Estilo.boton("LEVANTAR: %d de chatarra" % int(v.coste), _levantar.bind(id), true)
	if int(principal.datos.chatarra) < int(v.coste):
		_apagar(boton)
	return boton

func _levantar(id: String) -> void:
	var coste := int(Datos.vehiculo(id).coste)
	if int(principal.datos.chatarra) < coste or Guardado.tiene(principal.datos, id):
		return
	principal.datos.chatarra -= coste
	Guardado.agregar(principal.datos, id)
	principal.sonido.tocar("montar")
	_abrir(id)

# --- Árbol: una bandera, cinco clases y los tiers hacia abajo ---

func _izar(nacion: String) -> void:
	bandera = nacion
	_armar.call_deferred()

func _arbol(medida: Vector2) -> void:
	var y := 96.0
	for dato: Array in BANDERAS:
		var activa: bool = dato[0] == bandera
		var hay: bool = dato[0] != "China"
		var boton := _tarjeta(Vector2(176, 150), Color(0.17, 0.13, 0.07, 0.94) if activa else Color(0.05, 0.06, 0.06, 0.9), Estilo.SODIO if activa else Color(Estilo.GRIS, 0.35), 3 if activa else 2, _izar.bind(dato[0]) if hay else Callable())
		_dentro(boton, _imagen(dato[1], Vector2(138, 92), Color.WHITE if hay else Color(0.42, 0.42, 0.42)), Vector2(19, 12))
		_dentro(boton, _renglones(dato[0] if hay else "Próximamente", 18, Estilo.SODIO if activa else (Estilo.HUESO if hay else Estilo.GRIS), Vector2(168, 34), true), Vector2(4, 109))
		_poner(boton, Vector2(40, y))
		y += 162.0
	var x0 := 278.0
	var hueco := 14.0
	var ancho := (medida.x - x0 - 40.0 - hueco * 4.0) / 5.0
	var alto := 262.0
	var y1 := 142.0
	var y2 := y1 + alto + 34.0
	var alto2 := 128.0
	for dato: Array in [["I", y1 + alto * 0.5], ["II", y2 + alto2 * 0.5]]:
		_poner(_renglones(dato[0], 32, Estilo.GRIS, Vector2(44, 44), true), Vector2(226, float(dato[1]) - 22.0))
	var lista := Datos.vehiculos()
	for c in CLASES.size():
		var rama: String = CLASES[c][0]
		var x := x0 + (ancho + hueco) * c
		_poner(_imagen(CLASES[c][1], Vector2(30, 30), Estilo.SODIO), Vector2(x + 2.0, 100))
		_poner(Estilo.texto(rama, 22, Estilo.SODIO), Vector2(x + 42.0, 99))
		var union := ColorRect.new()
		union.color = Color(Estilo.GRIS, 0.4)
		union.size = Vector2(4, 34)
		_poner(union, Vector2(x + ancho * 0.5 - 2.0, y1 + alto))
		var cual := {}
		for v in lista:
			if v.rama == rama and v.nacion == bandera:
				cual = v
		_poner(_vehiculo(cual, Vector2(ancho, alto)) if not cual.is_empty() else _vacio("", CLASES[c][1], Vector2(ancho, alto)), Vector2(x, y1))
		_poner(_vacio(str((DESPUES[bandera] as Dictionary).get(rama, "")), CLASES[c][1], Vector2(ancho, alto2)), Vector2(x, y2))
	var consejo := "Cada clase pelea distinto. Toque un vehículo para ver sus piezas."
	if not Misiones.superada(principal.datos, "mision_1"):
		consejo = "Al terminar la misión 1, su taller levantará un vehículo ligero. Toque cualquiera para conocerlo."
	_consejo(consejo, Vector2(x0, medida.y - 88.0), medida.x - x0 - 40.0)

func _vehiculo(v: Dictionary, medida: Vector2) -> Button:
	var datos: Dictionary = principal.datos
	var mio := Guardado.tiene(datos, v.id)
	var uso: bool = mio and datos.vehiculo == v.id
	var motivo := _espera_a(v)
	var borde := Estilo.SODIO if mio else Color(Estilo.HUESO, 0.4)
	var boton := _tarjeta(medida, Color(0.17, 0.13, 0.07, 0.95) if uso else Color(0.05, 0.06, 0.06, 0.94), borde, 3 if mio else 2, _abrir.bind(v.id))
	var w := medida.x - 24.0
	_dentro(boton, _renglones(v.nombre, 21, Estilo.HUESO, Vector2(w, 52)), Vector2(12, 6))
	_dentro(boton, _imagen(v.plano, Vector2(w, 96), Estilo.SODIO if mio else Color(Estilo.HUESO, 0.8)), Vector2(12, 62))
	_dentro(boton, Estilo.texto("PODER %d" % Piezas.poder(Guardado.piezas(datos, v.id)), 21, Estilo.HUESO), Vector2(12, 172))
	var letra: String = "En uso" if uso else ("En tu taller" if mio else (motivo if motivo != "" else "%d de chatarra" % int(v.coste)))
	var tinte := Estilo.SODIO if mio else Estilo.GRIS
	var marca := "c_hecho" if mio else ("c_candado" if motivo != "" else "")
	if marca != "":
		_dentro(boton, _imagen(marca, Vector2(22, 22), tinte), Vector2(12, 218))
	_dentro(boton, _renglones(letra, 18, tinte, Vector2(w - (28.0 if marca != "" else 0.0), 46)), Vector2(40 if marca != "" else 12, 206))
	return boton

# Un puesto del árbol que todavía no tiene vehículo jugable.
func _vacio(nombre: String, icono: String, medida: Vector2) -> Button:
	var boton := _tarjeta(medida, Color(0.03, 0.036, 0.037, 0.80), Color(Estilo.GRIS, 0.20), 2, Callable())
	var lado := minf(84.0, medida.y * 0.42)
	_dentro(boton, _imagen(icono, Vector2(lado, lado), Color(Estilo.GRIS, 0.20)), Vector2((medida.x - lado) * 0.5, medida.y * 0.36 - lado * 0.5))
	var letra := "Próximamente" if nombre == "" else nombre + "\nPróximamente"
	_dentro(boton, _renglones(letra, 18, Color(Estilo.GRIS, 0.85), Vector2(medida.x - 12.0, 54), true), Vector2(6, medida.y - 60.0))
	return boton

# --- Misiones ---

func _misiones(medida: Vector2) -> void:
	var datos: Dictionary = principal.datos
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 12)
	lista.custom_minimum_size.x = medida.x - 100.0
	var rollo := ScrollContainer.new()
	rollo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rollo.custom_minimum_size = Vector2(medida.x - 80.0, medida.y - 116.0)
	rollo.add_child(lista)
	_poner(rollo, Vector2(40, 104))
	for i in Misiones.CAMPANA.size():
		var ficha: Dictionary = Misiones.CAMPANA[i]
		var hecha := Misiones.superada(datos, ficha.id)
		var retoma: bool = datos.puestos.has(ficha.id)
		var botones := []
		if ficha.lista and int(datos.avance) >= i:
			botones.append(["Repetir" if hecha else "EMPEZAR", principal.desplegar.bind(ficha.id), not hecha and not retoma])
			if retoma:
				botones.append(["DESDE EL PUESTO", principal.desplegar.bind(ficha.id, true), true])
		var aviso := "Bloqueada" if ficha.lista else "En construcción"
		lista.add_child(_renglon("%s · %s" % [ficha.rotulo, ficha.nombre], ficha.texto + (" Repetirla paga menos." if hecha else "") + _compania(ficha.id), botones, hecha, aviso))

func _compania(id: String) -> String:
	var salen := Misiones.escuadra(principal.datos, id)
	if salen.size() < 2:
		return ""
	var nombres := salen.map(func(cual: String) -> String: return "el " + str(Datos.vehiculo(cual).nombre))
	return "\nSales con %s y %s." % [", ".join(nombres.slice(0, -1)), nombres[-1]]

func _renglon(titulo: String, texto: String, botones: Array, hecha: bool, espera: String) -> PanelContainer:
	var ficha := PanelContainer.new()
	var caja := Estilo.caja(Color(0.045, 0.055, 0.055, 0.92 if not botones.is_empty() else 0.62), Color(Estilo.SODIO if hecha else Estilo.GRIS, 0.6 if hecha else 0.35), 2)
	ficha.add_theme_stylebox_override("panel", caja)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 14)
	ficha.add_child(fila)
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(textos)
	textos.add_child(Estilo.texto(titulo + ("  ·  Completada" if hecha else ""), 27, Estilo.HUESO if not botones.is_empty() else Estilo.GRIS))
	var cuerpo := Estilo.texto(texto, 20, Estilo.GRIS)
	cuerpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	textos.add_child(cuerpo)
	if botones.is_empty():
		var aviso := Estilo.texto(espera, 22, Estilo.GRIS)
		aviso.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fila.add_child(aviso)
	for dato: Array in botones:
		var boton := Estilo.boton(dato[0], dato[1], dato[2])
		boton.custom_minimum_size = Vector2(260, 80)
		fila.add_child(boton)
	return ficha
