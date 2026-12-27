# Portada y elección de nación.
extends CanvasLayer

var principal: Node
var _raiz: Control
var _fondo: TextureRect
var _tiempo := 0.0

func _ready() -> void:
	_fondo = TextureRect.new()
	_fondo.texture = load("res://arte/portada.jpg")
	_fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(_fondo)
	_fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_portada()

func _process(delta: float) -> void:
	_tiempo += delta
	var brillo := 0.8 + 0.08 * sin(_tiempo * 0.9)
	_fondo.modulate = Color(brillo, brillo, brillo)

func _limpiar() -> void:
	if _raiz != null:
		_raiz.queue_free()
	_raiz = Control.new()
	add_child(_raiz)
	_raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _portada() -> void:
	_limpiar()
	var columna := VBoxContainer.new()
	columna.position = Vector2(64, 70)
	columna.custom_minimum_size.x = 600
	columna.add_theme_constant_override("separation", 14)
	_raiz.add_child(columna)
	columna.add_child(Estilo.texto("NEBLINA", 92))
	columna.add_child(Estilo.texto("El Corredor · Día 9", 24, Estilo.SODIO))
	var aire := Control.new()
	aire.custom_minimum_size.y = 30 if int(principal.datos.empezada) == 1 else 70
	columna.add_child(aire)
	if int(principal.datos.empezada) == 1:
		columna.add_child(Estilo.boton("CONTINUAR", _continuar, true))
		columna.add_child(Estilo.boton("Ver la introducción", principal.intro))
	else:
		columna.add_child(Estilo.boton("EMPEZAR", _elegir, true))
	columna.add_child(Ajustes.rejilla(principal, 293.0, _portada))

func _elegir() -> void:
	_limpiar()
	_fondo.self_modulate = Color(0.35, 0.35, 0.35)
	var margen := MarginContainer.new()
	_raiz.add_child(margen)
	margen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado: String in ["margin_left", "margin_right"]:
		margen.add_theme_constant_override(lado, 64)
	for lado: String in ["margin_top", "margin_bottom"]:
		margen.add_theme_constant_override(lado, 24)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 14)
	margen.add_child(columna)
	var cabecera := HBoxContainer.new()
	columna.add_child(cabecera)
	var titulo := Estilo.texto("¿Qué monumento arrancas?", 38)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabecera.add_child(titulo)
	var fila := HBoxContainer.new()
	fila.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fila.add_theme_constant_override("separation", 20)
	columna.add_child(fila)
	var lista := Datos.vehiculos().slice(0, 2)
	for i in lista.size():
		_ficha(fila, lista[i], i)
	var pie := HBoxContainer.new()
	pie.add_theme_constant_override("separation", 20)
	columna.add_child(pie)
	var volver := Estilo.boton("Volver", _volver)
	volver.custom_minimum_size.x = 220
	pie.add_child(volver)
	var salir := Estilo.boton("SACARLO DE LA BASE", _empezar, true)
	salir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pie.add_child(salir)

# Sin prólogo superado no hay taller al que volver.
func _continuar() -> void:
	if int(principal.datos.avance) == 0:
		principal.desplegar("prologo")
	else:
		principal.hangar()

func _empezar() -> void:
	principal.datos.empezada = 1
	Guardado.agregar(principal.datos, int(principal.datos.vehiculo))
	Guardado.guardar(principal.datos)
	principal.intro()

func _volver() -> void:
	_fondo.self_modulate = Color.WHITE
	_portada()

func _seleccionar(indice: int) -> void:
	principal.datos.vehiculo = indice
	principal.sonido.tocar("elegir")
	Guardado.guardar(principal.datos)
	_elegir()

func _ficha(fila: Container, v: Dictionary, indice: int) -> void:
	var elegido: bool = principal.datos.vehiculo == indice
	var ficha := PanelContainer.new()
	ficha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ficha.add_theme_stylebox_override("panel", Estilo.caja(Color(0.05, 0.065, 0.065, 0.92), Estilo.SODIO if elegido else Color(Estilo.GRIS, 0.35), 3))
	ficha.gui_input.connect(func(evento: InputEvent) -> void:
		if evento is InputEventMouseButton and evento.pressed and not elegido:
			_seleccionar.call_deferred(indice))
	fila.add_child(ficha)
	var columna := VBoxContainer.new()
	columna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna.add_theme_constant_override("separation", 6)
	ficha.add_child(columna)
	var origen := HBoxContainer.new()
	origen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	origen.add_theme_constant_override("separation", 10)
	columna.add_child(origen)
	for dato: Array in [["b_rusia" if v.nacion == "Rusia" else "b_eeuu", Vector2(48, 32), Color.WHITE], ["c_medio", Vector2(24, 32), Estilo.SODIO]]:
		var signo := TextureRect.new()
		signo.texture = Datos.arte(dato[0])
		signo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		signo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		signo.custom_minimum_size = dato[1]
		signo.modulate = dato[2]
		signo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		origen.add_child(signo)
	origen.add_child(Estilo.texto("%s · %s · Tier I" % [v.nacion, v.clase], 20, Estilo.GRIS))
	columna.add_child(Estilo.texto(v.nombre, 32, Estilo.SODIO if elegido else Estilo.HUESO))
	var vista := TextureRect.new()
	vista.texture = load("res://arte/%s.jpg" % v.tarjeta)
	vista.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vista.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	vista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vista.custom_minimum_size.y = 210
	vista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not elegido:
		vista.modulate = Color(0.55, 0.55, 0.55)
	columna.add_child(vista)
	columna.add_child(Estilo.texto("Cañón %s · recarga %.1f s" % [v.calibre, v.recarga], 21))
	columna.add_child(Estilo.texto("Integridad %d · velocidad %d · visión %d" % [int(v.integridad), int(v.velocidad), int(v.vision)], 21))
	var detalle := Estilo.texto(v.texto, 19, Estilo.GRIS)
	detalle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	columna.add_child(detalle)
