# El taller de la escuadra: tu blindado visto desde arriba, sus cuatro piezas y la salida.
extends CanvasLayer

var principal: Node
var _raiz: Control
var _tanque: Node2D
var _t := 0.0

const Tanque := preload("res://scripts/operacion/tanque.gd")

func _ready() -> void:
	var fondo := TextureRect.new()
	fondo.texture = load("res://arte/hangar.jpg")
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fondo.modulate = Color(0.50, 0.49, 0.47)
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_armar()

func _process(delta: float) -> void:
	_t += delta
	if is_instance_valid(_tanque):
		_tanque.torre = 0.10 * sin(_t * 0.5)
		_tanque.queue_redraw()

func _armar() -> void:
	if _raiz != null:
		_raiz.queue_free()
	_raiz = Control.new()
	add_child(_raiz)
	_raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var datos: Dictionary = principal.datos
	var cual := int(datos.vehiculo)
	var niveles := Guardado.piezas(datos, cual)
	var base: Dictionary = Datos.vehiculos()[cual]
	var v := Piezas.montar(base, niveles)
	var ancho := _raiz.get_viewport_rect().size.x
	var alto := _raiz.get_viewport_rect().size.y
	# Tu tanque, con las piezas que lleva puestas.
	_tanque = Tanque.new()
	_tanque.preparar(v)
	_tanque.faros = false
	_tanque.position = Vector2(ancho * 0.265, alto * 0.47)
	_tanque.scale = Vector2.ONE * 2.7
	_raiz.add_child(_tanque)
	var nombre := Estilo.texto(str(v.nombre), 38, Estilo.HUESO)
	nombre.position = Vector2(56, 24)
	_raiz.add_child(nombre)
	var clase := Estilo.texto("%s · %s · Tier I" % [v.nacion, v.clase], 21, Estilo.GRIS)
	clase.position = Vector2(58, 72)
	_raiz.add_child(clase)
	var poder := Estilo.texto("PODER %d" % Piezas.poder(niveles), 32, Estilo.SODIO)
	poder.position = Vector2(56, alto * 0.76)
	_raiz.add_child(poder)
	var meta := Estilo.texto("El Cerco pide 140" if int(datos.cerco) == 0 else "Cerco roto", 21, Estilo.GRIS)
	meta.position = Vector2(58, alto * 0.76 + 40.0)
	_raiz.add_child(meta)
	# Recursos.
	var x := ancho - 420.0
	for dato: Array in [["i_chatarra", datos.chatarra], ["i_aleacion", datos.aleacion]]:
		var icono := TextureRect.new()
		icono.texture = Datos.arte(dato[0])
		icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icono.position = Vector2(x, 24)
		icono.size = Vector2(52, 44)
		_raiz.add_child(icono)
		var cifra := Estilo.texto(str(int(dato[1])), 30)
		cifra.position = Vector2(x + 62.0, 26)
		_raiz.add_child(cifra)
		x += 200.0
	# Las cuatro piezas.
	var lista := VBoxContainer.new()
	lista.position = Vector2(ancho * 0.53, 92)
	lista.custom_minimum_size.x = ancho * 0.47 - 40.0
	lista.add_theme_constant_override("separation", 10)
	_raiz.add_child(lista)
	for i in 4:
		lista.add_child(_ficha(i, int(niveles[i])))
	# Abajo: cambiar de tanque y salir.
	var pie := HBoxContainer.new()
	pie.add_theme_constant_override("separation", 14)
	_raiz.add_child(pie)
	pie.position = Vector2(40, alto - 96.0)
	pie.custom_minimum_size.x = ancho - 80.0
	var volver := Estilo.boton("Portada", principal.menu)
	volver.custom_minimum_size.x = 170
	pie.add_child(volver)
	var otro := Estilo.boton("Usar el " + str(Datos.vehiculos()[1 - cual].nombre).split(" ")[0], _cambiar)
	otro.custom_minimum_size.x = 300
	pie.add_child(otro)
	var base_boton := Estilo.boton("DESDE LA BASE", principal.desplegar.bind(false), int(datos.puesto) == 0)
	base_boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pie.add_child(base_boton)
	if int(datos.puesto) == 1:
		var cerco := Estilo.boton("AL CERCO", principal.desplegar.bind(true), true)
		cerco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pie.add_child(cerco)

func _ficha(i: int, nivel: int) -> PanelContainer:
	var datos: Dictionary = principal.datos
	var ficha := PanelContainer.new()
	var caja := Estilo.caja(Color(0.045, 0.055, 0.055, 0.90), Color(Estilo.GRIS, 0.35), 2)
	caja.set_content_margin_all(10)
	ficha.add_theme_stylebox_override("panel", caja)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 16)
	ficha.add_child(fila)
	var icono := TextureRect.new()
	icono.texture = Datos.arte(Piezas.ICONOS[i])
	icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icono.custom_minimum_size = Vector2(84, 84)
	fila.add_child(icono)
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.add_theme_constant_override("separation", 0)
	fila.add_child(textos)
	textos.add_child(Estilo.texto("%s · %s" % [Piezas.NOMBRES[i], Piezas.NIVELES[nivel]], 25, Estilo.HUESO if nivel == 0 else Estilo.SODIO))
	var detalle := Estilo.texto(("Siguiente: " + Piezas.efecto(i, nivel + 1)) if nivel < 2 else Piezas.efecto(i, 2), 19, Estilo.GRIS)
	detalle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	textos.add_child(detalle)
	if nivel < 2:
		var precio: Array = Piezas.PRECIO[nivel + 1]
		var alcanza: bool = int(datos.chatarra) >= int(precio[0]) and int(datos.aleacion) >= int(precio[1])
		var letra := "%d" % precio[0] + (" + %d al." % precio[1] if precio[1] > 0 else "")
		var boton := Estilo.boton(letra, _comprar.bind(i, nivel + 1), alcanza)
		boton.custom_minimum_size = Vector2(200, 84)
		boton.disabled = not alcanza
		if not alcanza:
			boton.add_theme_color_override("font_disabled_color", Estilo.GRIS)
			boton.add_theme_stylebox_override("disabled", Estilo.caja(Color(0.05, 0.06, 0.06, 0.6), Color(Estilo.GRIS, 0.25)))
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
	principal.sonido.tocar("taller")
	principal.sonido.tocar("recarga", 2.0, 0.8)
	_armar.call_deferred()

func _cambiar() -> void:
	principal.datos.vehiculo = 1 - int(principal.datos.vehiculo)
	Guardado.guardar(principal.datos)
	principal.sonido.tocar("recarga")
	_armar.call_deferred()
