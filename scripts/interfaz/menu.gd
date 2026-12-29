# Portada y libreta.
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
	for boton: Button in [Estilo.boton("Opciones", _opciones), Estilo.boton("Escena de prueba", _elegir_hora)]:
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

# La misma batalla con dos luces, para comparar.
func _elegir_hora() -> void:
	_limpiar()
	var columna := VBoxContainer.new()
	columna.position = Vector2(64, 96)
	columna.custom_minimum_size.x = 600
	columna.add_theme_constant_override("separation", 18)
	_raiz.add_child(columna)
	columna.add_child(Estilo.texto("Escena de prueba", 52))
	var cuerpo := Estilo.texto("La línea del campo de tiro, sin niebla. Es para juzgar cómo se ve, cómo suena y cómo se siente. No da premios ni cambia tu partida. En la pausa puedes pasar de la tarde a la noche sin salir.", 23)
	cuerpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cuerpo.custom_minimum_size.x = 600
	columna.add_child(cuerpo)
	columna.add_child(Estilo.boton("DE TARDE", principal.desplegar.bind("prueba_tarde", false), true))
	columna.add_child(Estilo.boton("DE NOCHE", principal.desplegar.bind("prueba_noche", false), true))
	columna.add_child(Estilo.boton("Volver", _portada))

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

# Lo que Mori fue anotando, y cuántas criaturas van.
func _leer() -> void:
	_limpiar()
	_fondo.self_modulate = Color(0.25, 0.25, 0.25)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 12)
	_raiz.add_child(columna)
	columna.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 28)
	columna.add_child(Estilo.texto("La libreta de Mori", 38))
	var tengo: Dictionary = principal.datos.paginas
	columna.add_child(Estilo.texto("%d de %d páginas · %d bajas de la Horda" % [tengo.size(), Libreta.PAGINAS.size(), int(principal.datos.bajas)], 20, Estilo.SODIO))
	var rollo := ScrollContainer.new()
	rollo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rollo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columna.add_child(rollo)
	var hojas := VBoxContainer.new()
	hojas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hojas.add_theme_constant_override("separation", 14)
	rollo.add_child(hojas)
	if tengo.is_empty():
		hojas.add_child(Estilo.texto("Todavía en blanco. Las páginas están donde la gente dejó de escribir.", 23, Estilo.GRIS))
	for id: String in Libreta.PAGINAS:
		if tengo.has(id):
			hojas.add_child(Estilo.texto(Libreta.PAGINAS[id][0], 25, Estilo.SODIO))
			var cuerpo := Estilo.texto(Libreta.PAGINAS[id][1], 23)
			cuerpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cuerpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hojas.add_child(cuerpo)
	var volver := Estilo.boton("Volver", _volver)
	volver.custom_minimum_size.x = 220
	volver.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	columna.add_child(volver)

func _volver() -> void:
	_fondo.self_modulate = Color.WHITE
	_portada()
