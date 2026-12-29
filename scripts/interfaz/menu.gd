# Portada y libreta.
extends CanvasLayer

const Cuaderno := preload("res://scripts/interfaz/cuaderno.gd")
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
	columna.add_child(Estilo.texto("EXTERMINIO", 92))
	columna.add_child(Estilo.texto("Fort Irwin · Primera noche", 24, Estilo.SODIO))
	var aire := Control.new()
	aire.custom_minimum_size.y = 8 if int(principal.datos.empezada) == 1 else 70
	columna.add_child(aire)
	if int(principal.datos.empezada) == 1:
		columna.add_child(Estilo.boton("CONTINUAR", _continuar, true))
		# Siempre como la primera vez: no borra ni cambia nada de lo que ya tienes.
		var par := HBoxContainer.new()
		par.add_theme_constant_override("separation", 14)
		for boton: Button in [Estilo.boton("Jugar el prólogo", principal.intro), Estilo.boton("Libreta de Mori", _leer)]:
			boton.custom_minimum_size.x = 293
			par.add_child(boton)
		columna.add_child(par)
	else:
		columna.add_child(Estilo.boton("EMPEZAR", _empezar, true))
	var otros := HBoxContainer.new()
	otros.add_theme_constant_override("separation", 14)
	for boton: Button in [Estilo.boton("Opciones", _opciones), Estilo.boton("Laboratorio", _laboratorio)]:
		boton.custom_minimum_size.x = 293
		otros.add_child(boton)
	columna.add_child(otros)

func _opciones() -> void:
	_limpiar()
	_fondo.self_modulate = Color(0.25, 0.25, 0.25)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 14)
	_raiz.add_child(columna)
	columna.add_child(Estilo.texto("Opciones", 40))
	var hoja := Ajustes.panel(principal)
	columna.add_child(hoja)
	var pie := HBoxContainer.new()
	pie.add_theme_constant_override("separation", 14)
	for boton: Button in [Estilo.boton("Volver", _volver, true), Estilo.boton("Valores iniciales", hoja.de_fabrica)]:
		boton.custom_minimum_size.x = 293
		pie.add_child(boton)
	columna.add_child(pie)
	columna.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	columna.grow_horizontal = Control.GROW_DIRECTION_BOTH
	columna.grow_vertical = Control.GROW_DIRECTION_BOTH

func _laboratorio() -> void:
	_limpiar()
	_fondo.self_modulate = Color(0.25, 0.25, 0.25)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 14)
	_raiz.add_child(columna)
	columna.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 28)
	columna.add_child(Estilo.texto("Laboratorio de pruebas", 38))
	columna.add_child(Estilo.texto("Arme su batalla en la línea del campo de tiro. No da premios ni cambia su partida.", 21, Estilo.GRIS))
	columna.add_child(Laboratorio.panel())
	var pie := HBoxContainer.new()
	pie.add_theme_constant_override("separation", 14)
	for boton: Button in [Estilo.boton("PROBAR", Laboratorio.salir.bind(principal), true), Estilo.boton("Volver", _volver)]:
		boton.custom_minimum_size.x = 293
		pie.add_child(boton)
	columna.add_child(pie)

# Sin prólogo superado no hay taller al que volver.
func _continuar() -> void:
	if int(principal.datos.avance) == 0:
		principal.desplegar("prologo", principal.datos.puestos.has("prologo"))
	else:
		principal.hangar()

func _empezar() -> void:
	principal.datos.empezada = 1
	Guardado.guardar(principal.datos)
	principal.intro()

# Lo que Mori fue anotando.
func _leer() -> void:
	_limpiar()
	_fondo.self_modulate = Color(0.25, 0.25, 0.25)
	var hoja := Cuaderno.abierta(principal.datos)
	_raiz.add_child(hoja)
	hoja.cerrado.connect(_volver)

func _volver() -> void:
	_fondo.self_modulate = Color.WHITE
	_portada()
