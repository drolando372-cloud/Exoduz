# El taller de la escuadra en tres hojas: tu vehículo y sus piezas, el árbol de ramas y las misiones.
extends CanvasLayer

const Tanque := preload("res://scripts/operacion/tanque.gd")
const RAMAS := ["Ligero", "Medio", "Pesado", "Artillería"]
# Lo que cuesta levantar un vehículo: [experiencia, chatarra]. El otro monumento ya está en la base.
const COSTE := [[250, 600], [250, 600], [500, 1200], [500, 1200], [500, 1200]]
const DESPUES := {"Ligero": "PT-76 · M41 Walker Bulldog", "Medio": "T-54 · M48 Patton", "Pesado": "IS-3 · M103", "Artillería": "ISU-152 · M44"}
var principal: Node
var hoja := "taller"
var _raiz: Control
var _tanque: Node2D
var _t := 0.0

func _ready() -> void:
	var fondo := TextureRect.new()
	fondo.texture = load("res://arte/hangar.jpg")
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fondo.modulate = Color(0.42, 0.41, 0.40)
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if int(principal.datos.regalo) == 1:
		hoja = "arbol"
	_armar()

func _process(delta: float) -> void:
	_t += delta
	if is_instance_valid(_tanque):
		_tanque.torre = 0.10 * sin(_t * 0.5)
		_tanque.queue_redraw()

func _ir(cual: String) -> void:
	hoja = cual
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

func _poner(nodo: Control, p: Vector2) -> void:
	nodo.position = p
	_raiz.add_child(nodo)

# --- Arriba: las tres hojas y lo que tienes ---

func _cabecera(medida: Vector2) -> void:
	var datos: Dictionary = principal.datos
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	_poner(fila, Vector2(40, 20))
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
			var icono := TextureRect.new()
			icono.texture = Datos.arte(dato[0])
			icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icono.size = Vector2(52, 44)
			_poner(icono, Vector2(x, 28))
			_poner(Estilo.texto(str(int(dato[1])), 28), Vector2(x + 60.0, 31))
		else:
			_poner(Estilo.texto("EXP %d" % int(dato[1]), 28), Vector2(x, 31))
		x += 178.0

# Una frase de Kern que dice qué conviene hacer ahora.
func _consejo(texto: String, medida: Vector2) -> void:
	var placa := PanelContainer.new()
	var caja := Estilo.caja(Color(0.05, 0.05, 0.045, 0.92), Color(Estilo.SODIO, 0.7), 2)
	caja.set_content_margin_all(8)
	placa.add_theme_stylebox_override("panel", caja)
	placa.custom_minimum_size.x = medida.x - 80.0
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 14)
	placa.add_child(fila)
	var cara := TextureRect.new()
	cara.texture = Datos.arte("retrato_kern")
	cara.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cara.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cara.custom_minimum_size = Vector2(56, 56)
	fila.add_child(cara)
	var letra := Estilo.texto(texto, 22)
	letra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	letra.size_flags_vertical = Control.SIZE_EXPAND_FILL
	letra.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	letra.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fila.add_child(letra)
	_poner(placa, Vector2(40, 92))

# --- Taller ---

func _mejorado() -> bool:
	for i in 5:
		if int(principal.datos["piezas_%d" % i]) > 0:
			return true
	return false

func _taller(medida: Vector2) -> void:
	var datos: Dictionary = principal.datos
	var cual := int(datos.vehiculo)
	var niveles := Guardado.piezas(datos, cual)
	var v := Piezas.montar(Datos.vehiculos()[cual], niveles)
	var primera := int(datos.avance) == 1 and not _mejorado() and int(datos.chatarra) >= int(Piezas.PRECIO[1][0])
	var alto := 92.0
	if primera:
		_consejo("Con lo que trajo alcanza para investigar una pieza. Elija qué reforzar primero: se la montan ahora mismo.", medida)
		alto = 176.0
	_tanque = Tanque.new()
	_tanque.preparar(v)
	_tanque.faros = false
	_tanque.position = Vector2(medida.x * 0.25, medida.y * 0.53)
	_tanque.scale = Vector2.ONE * 2.45
	_raiz.add_child(_tanque)
	_poner(Estilo.texto(str(v.nombre), 36), Vector2(56, alto + 4.0))
	_poner(Estilo.texto("%s · %s · Tier I" % [v.nacion, v.clase], 21, Estilo.GRIS), Vector2(58, alto + 50.0))
	_poner(Estilo.texto("PODER %d" % Piezas.poder(niveles), 28, Estilo.SODIO), Vector2(56, medida.y - 152.0))
	var lista := VBoxContainer.new()
	lista.custom_minimum_size.x = medida.x * 0.50 - 40.0
	lista.add_theme_constant_override("separation", 8)
	_poner(lista, Vector2(medida.x * 0.50, alto))
	for i in 4:
		lista.add_child(_ficha(i, int(niveles[i]), primera))
	var pie := HBoxContainer.new()
	pie.add_theme_constant_override("separation", 14)
	pie.custom_minimum_size.x = medida.x - 80.0
	_poner(pie, Vector2(40, medida.y - 94.0))
	var volver := Estilo.boton("Portada", principal.menu)
	volver.custom_minimum_size.x = 170
	pie.add_child(volver)
	var otro := _siguiente(cual)
	if otro != cual:
		var cambio := Estilo.boton("Usar el " + str(Datos.vehiculos()[otro].nombre).split(" ")[0], _usar.bind(otro))
		cambio.custom_minimum_size.x = 300
		pie.add_child(cambio)
	var salir: Button
	if primera:
		salir = Estilo.boton("Primero monta una pieza", _ir.bind("taller"))
		salir.disabled = true
		salir.add_theme_color_override("font_disabled_color", Estilo.GRIS)
		salir.add_theme_stylebox_override("disabled", Estilo.caja(Color(0.05, 0.06, 0.06, 0.7), Color(Estilo.GRIS, 0.3)))
	elif int(datos.avance) == 0:
		salir = Estilo.boton("PRÓLOGO: SALIR DE LA BASE", principal.desplegar.bind("prologo"), true)
	elif int(datos.control) == 1:
		salir = Estilo.boton("SEGUIR DESDE EL PUESTO", principal.desplegar.bind("mision_1", true), true)
	elif int(datos.avance) == 1:
		salir = Estilo.boton("MISIÓN 1: EL CORREDOR", principal.desplegar.bind("mision_1"), true)
	else:
		salir = Estilo.boton("ELEGIR MISIÓN", _ir.bind("misiones"), true)
	salir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pie.add_child(salir)

func _siguiente(cual: int) -> int:
	for paso in range(1, 6):
		var otro := (cual + paso) % 5
		if Guardado.tiene(principal.datos, otro):
			return otro
	return cual

func _apagar(boton: Button) -> void:
	boton.disabled = true
	boton.add_theme_color_override("font_disabled_color", Estilo.GRIS)
	boton.add_theme_stylebox_override("disabled", Estilo.caja(Color(0.05, 0.06, 0.06, 0.6), Color(Estilo.GRIS, 0.25)))

func _ficha(i: int, nivel: int, primera: bool) -> PanelContainer:
	var datos: Dictionary = principal.datos
	var ficha := PanelContainer.new()
	var caja := Estilo.caja(Color(0.045, 0.055, 0.055, 0.90), Color(Estilo.GRIS, 0.35), 2)
	caja.set_content_margin_all(6 if primera else 9)
	ficha.add_theme_stylebox_override("panel", caja)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 16)
	ficha.add_child(fila)
	var icono := TextureRect.new()
	icono.texture = Datos.arte(Piezas.ICONOS[i])
	icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icono.custom_minimum_size = Vector2(80, 76)
	fila.add_child(icono)
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.add_theme_constant_override("separation", 0)
	fila.add_child(textos)
	textos.add_child(Estilo.texto("%s · %s" % [Piezas.NOMBRES[i], Piezas.NIVELES[nivel]], 24, Estilo.HUESO if nivel == 0 else Estilo.SODIO))
	var detalle := Estilo.texto(("Siguiente: " + Piezas.efecto(i, nivel + 1)) if nivel < 2 else Piezas.efecto(i, 2), 19, Estilo.GRIS)
	detalle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	textos.add_child(detalle)
	if nivel < 2:
		var precio: Array = Piezas.PRECIO[nivel + 1]
		var alcanza: bool = int(datos.chatarra) >= int(precio[0]) and int(datos.aleacion) >= int(precio[1])
		var letra := "INVESTIGAR" if primera else "%d" % precio[0] + (" + %d al." % precio[1] if precio[1] > 0 else "")
		var boton := Estilo.boton(letra, _comprar.bind(i, nivel + 1), alcanza)
		boton.custom_minimum_size = Vector2(210, 76)
		if not alcanza:
			_apagar(boton)
		fila.add_child(boton)
	return ficha

func _comprar(i: int, nivel: int) -> void:
	var datos: Dictionary = principal.datos
	var precio: Array = Piezas.PRECIO[nivel]
	if int(datos.chatarra) < int(precio[0]) or int(datos.aleacion) < int(precio[1]):
		return
	datos.chatarra -= int(precio[0])
	datos.aleacion -= int(precio[1])
	Guardado.poner_pieza(datos, int(datos.vehiculo), i, nivel)
	Guardado.guardar(datos)
	principal.sonido.tocar("montar")
	_armar.call_deferred()

func _usar(cual: int) -> void:
	principal.datos.vehiculo = cual
	Guardado.guardar(principal.datos)
	principal.sonido.tocar("elegir")
	_ir("taller")

# --- Árbol: cuatro ramas, un vehículo tras otro ---

func _arbol(medida: Vector2) -> void:
	var datos: Dictionary = principal.datos
	var regalo := int(datos.regalo) == 1
	if regalo:
		_consejo("Con los restos de la columna podemos levantar un vehículo entero. Elija la rama: ese no le cuesta nada.", medida)
	elif int(datos.avance) < 2:
		_consejo("Al abrir la salida, en la misión 1, su escuadra podrá levantar un segundo vehículo y usted elegirá la rama.", medida)
	else:
		_consejo("Cada rama pelea distinto. Para levantar otro vehículo hacen falta experiencia y chatarra.", medida)
	var tabla := HBoxContainer.new()
	tabla.add_theme_constant_override("separation", 14)
	_poner(tabla, Vector2(40, 180))
	var ancho := (medida.x - 80.0 - 14.0 * 4.0) / 5.0
	var lista := Datos.vehiculos()
	for rama: String in RAMAS:
		var columna := VBoxContainer.new()
		columna.add_theme_constant_override("separation", 10)
		tabla.add_child(columna)
		columna.add_child(Estilo.texto(rama.to_upper(), 24, Estilo.SODIO))
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 14)
		columna.add_child(fila)
		var cuantos := 0
		for i in lista.size():
			if lista[i].rama == rama:
				cuantos += 1
				fila.add_child(_tarjeta(lista[i], i, ancho, medida.y - 400.0, regalo))
		var luego := PanelContainer.new()
		var caja := Estilo.caja(Color(0.04, 0.05, 0.05, 0.72), Color(Estilo.GRIS, 0.22), 2)
		caja.set_content_margin_all(10)
		luego.add_theme_stylebox_override("panel", caja)
		luego.custom_minimum_size = Vector2(ancho * cuantos + 14.0 * (cuantos - 1), 92)
		var letra := Estilo.texto("Tier II, más adelante\n" + DESPUES[rama], 18, Estilo.GRIS)
		letra.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		luego.add_child(letra)
		columna.add_child(luego)

func _tarjeta(v: Dictionary, i: int, ancho: float, alto: float, regalo: bool) -> PanelContainer:
	var datos: Dictionary = principal.datos
	var mio := Guardado.tiene(datos, i)
	var ficha := PanelContainer.new()
	var caja := Estilo.caja(Color(0.045, 0.055, 0.055, 0.92), Estilo.SODIO if mio else Color(Estilo.GRIS, 0.4), 3 if mio else 2)
	caja.set_content_margin_all(12)
	ficha.add_theme_stylebox_override("panel", caja)
	ficha.custom_minimum_size = Vector2(ancho, alto)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 6)
	ficha.add_child(columna)
	columna.add_child(Estilo.texto(v.nombre, 22 if str(v.nombre).length() < 13 else 19, Estilo.HUESO))
	var plano := TextureRect.new()
	plano.texture = Datos.arte(v.plano)
	plano.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plano.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	plano.custom_minimum_size = Vector2(ancho - 30.0, 96)
	plano.modulate = Estilo.SODIO if mio else Color(Estilo.HUESO, 0.75)
	columna.add_child(plano)
	var texto := Estilo.texto(v.texto, 17, Estilo.GRIS)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	texto.clip_text = true
	columna.add_child(texto)
	var boton: Button
	if mio:
		boton = Estilo.boton("EN USO" if int(datos.vehiculo) == i else "USAR", _usar.bind(i))
	elif regalo and v.rama != "Medio":
		boton = Estilo.boton("ELEGIR", _elegir_rama.bind(i), true)
	elif int(datos.avance) < 2:
		boton = Estilo.boton("Bloqueado", _ir.bind("arbol"))
		_apagar(boton)
	else:
		var alcanza: bool = not regalo and int(datos.xp) >= COSTE[i][0] and int(datos.chatarra) >= COSTE[i][1]
		boton = Estilo.boton("%d exp + %d" % COSTE[i], _levantar.bind(i), alcanza)
		if not alcanza:
			_apagar(boton)
	boton.custom_minimum_size.y = 62
	boton.add_theme_font_size_override("font_size", 21)
	columna.add_child(boton)
	return ficha

func _elegir_rama(i: int) -> void:
	principal.datos.regalo = 0
	_recibir(i)

func _levantar(i: int) -> void:
	principal.datos.xp -= COSTE[i][0]
	principal.datos.chatarra -= COSTE[i][1]
	_recibir(i)

func _recibir(i: int) -> void:
	Guardado.agregar(principal.datos, i)
	principal.datos.vehiculo = i
	Guardado.guardar(principal.datos)
	principal.sonido.tocar("montar")
	_ir("taller")

# --- Misiones ---

func _misiones(medida: Vector2) -> void:
	var datos: Dictionary = principal.datos
	var avance := int(datos.avance)
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 12)
	lista.custom_minimum_size.x = medida.x - 80.0
	_poner(lista, Vector2(40, 104))
	var uno := [["Repetir" if avance >= 2 else "EMPEZAR", principal.desplegar.bind("mision_1"), int(datos.control) == 0]]
	if int(datos.control) == 1:
		uno.append(["DESDE EL PUESTO", principal.desplegar.bind("mision_1", true), true])
	lista.add_child(_renglon("PRÓLOGO · La salida de la base", "Aprende a manejar el tanque y cierra tu primera grieta.", [["Repetir" if avance >= 1 else "EMPEZAR", principal.desplegar.bind("prologo"), avance == 0]], avance >= 1))
	lista.add_child(_renglon("MISIÓN 1 · El Corredor", "Llega al puesto de control y abre la salida.", uno if avance >= 1 else [], avance >= 2))
	lista.add_child(_renglon("MISIÓN 2 · El peaje", "Alguien sigue vivo en una garita. Primera salida con dos vehículos.", [], false))
	lista.add_child(_renglon("MISIÓN 3 · El apagón", "Algo está cazando las luces. Tu tercer vehículo.", [], false))

func _renglon(titulo: String, texto: String, botones: Array, hecha: bool) -> PanelContainer:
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
	textos.add_child(Estilo.texto(texto, 20, Estilo.GRIS))
	if botones.is_empty():
		var aviso := Estilo.texto("Bloqueada" if titulo.begins_with("MISIÓN 1") else "En construcción", 22, Estilo.GRIS)
		aviso.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fila.add_child(aviso)
	for dato: Array in botones:
		var boton := Estilo.boton(dato[0], dato[1], dato[2])
		boton.custom_minimum_size = Vector2(260, 80)
		fila.add_child(boton)
	return ficha
