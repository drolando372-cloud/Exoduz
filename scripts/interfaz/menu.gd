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
	columna.add_child(Estilo.texto("Corredor de Cuarentena · Sector Norte", 24, Estilo.SODIO))
	var aire := Control.new()
	aire.custom_minimum_size.y = 70
	columna.add_child(aire)
	columna.add_child(Estilo.boton("ENTRAR AL CORREDOR", _elegir, true))
	var ajustes := GridContainer.new()
	ajustes.columns = 2
	ajustes.add_theme_constant_override("h_separation", 14)
	ajustes.add_theme_constant_override("v_separation", 14)
	columna.add_child(ajustes)
	for ajuste: Array in [
			["Sonido: %s" % ("sí" if principal.datos.sonido == 1 else "no"), _sonido],
			["Calidad: %s" % Calidad.nombre(principal.datos), _calidad],
			["Brillo: %s" % ("alto" if principal.datos.luz == 1 else "normal"), _luz],
			["Disparo: %s" % ("al soltar la mira" if principal.datos.disparo == 1 else "con botón"), _disparo]]:
		var boton := Estilo.boton(ajuste[0], ajuste[1])
		boton.custom_minimum_size.x = 293
		boton.add_theme_font_size_override("font_size", 22)
		ajustes.add_child(boton)

func _disparo() -> void:
	principal.datos.disparo = 1 - int(principal.datos.disparo)
	Guardado.guardar(principal.datos)
	_portada()

func _sonido() -> void:
	principal.datos.sonido = 1 - int(principal.datos.sonido)
	principal.sonido.activar(principal.datos.sonido == 1)
	Guardado.guardar(principal.datos)
	_portada()

func _calidad() -> void:
	# Automática vuelve a medir el teléfono en la siguiente operación.
	principal.datos.calidad = (int(principal.datos.calidad) + 1) % 4
	if principal.datos.calidad == Calidad.AUTOMATICA:
		principal.datos.medida = -1
	Calidad.aplicar(principal.datos)
	Guardado.guardar(principal.datos)
	_portada()

func _luz() -> void:
	principal.datos.luz = 1 - int(principal.datos.luz)
	Guardado.guardar(principal.datos)
	_portada()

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
	var titulo := Estilo.texto("Elige tu blindado", 38)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabecera.add_child(titulo)
	cabecera.add_child(Estilo.texto("Créditos %d    Aleación %d    XP %d" % [principal.datos.creditos, principal.datos.aleacion, principal.datos.xp], 22, Estilo.SODIO))
	var fila := HBoxContainer.new()
	fila.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fila.add_theme_constant_override("separation", 20)
	columna.add_child(fila)
	var lista := Datos.vehiculos()
	for i in lista.size():
		_ficha(fila, lista[i], i)
	var pie := HBoxContainer.new()
	pie.add_theme_constant_override("separation", 20)
	columna.add_child(pie)
	var volver := Estilo.boton("Volver", _volver)
	volver.custom_minimum_size.x = 220
	pie.add_child(volver)
	var salir := Estilo.boton("DESPLEGAR EN LA AUTOPISTA NORTE", principal.desplegar, true)
	salir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pie.add_child(salir)

func _volver() -> void:
	_fondo.self_modulate = Color.WHITE
	_portada()

func _seleccionar(indice: int) -> void:
	principal.datos.vehiculo = indice
	principal.sonido.tocar("recarga")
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
	columna.add_child(Estilo.texto("%s · %s · Tier I" % [v.nacion, v.clase], 20, Estilo.GRIS))
	columna.add_child(Estilo.texto(v.nombre, 32, Estilo.SODIO if elegido else Estilo.HUESO))
	var vista := Control.new()
	vista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vista.custom_minimum_size.y = 170
	vista.clip_contents = true
	vista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vista.draw.connect(_dibujar_tanque.bind(vista, v))
	columna.add_child(vista)
	columna.add_child(Estilo.texto("Cañón %s · recarga %.1f s" % [v.calibre, v.recarga], 21))
	columna.add_child(Estilo.texto("Integridad %d · velocidad %d · visión %d" % [int(v.integridad), int(v.velocidad), int(v.vision)], 21))
	var detalle := Estilo.texto(v.texto, 19, Estilo.GRIS)
	detalle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	columna.add_child(detalle)

func _dibujar_tanque(vista: Control, v: Dictionary) -> void:
	var casco := Datos.arte(v.casco)
	var torreta := Datos.arte(v.torreta)
	var escala := minf(vista.size.y / 270.0, vista.size.x / 640.0)
	var centro := vista.size * 0.5 - Vector2(40, 0) * escala
	vista.draw_set_transform(centro, 0.0, Vector2.ONE * escala)
	vista.draw_texture(casco, -casco.get_size() * 0.5)
	var anillo := Vector2(v.anillo[0], v.anillo[1])
	var pivote := Vector2(v.pivote[0], v.pivote[1])
	vista.draw_set_transform(centro + anillo * escala, 0.0, Vector2.ONE * escala * 0.9)
	vista.draw_texture(torreta, -torreta.get_size() * 0.5 - pivote)
