# La pantalla para acomodar los botones: se tocan para elegirlos, se arrastran para moverlos y abajo se
# cambia su tamaño y su transparencia. Nada queda guardado hasta tocar GUARDAR.
class_name Botones
extends CanvasLayer

const Mandos := preload("res://scripts/interfaz/mandos.gd")
const Mapa := preload("res://scripts/interfaz/mapa.gd")
var principal: Node
var al_cerrar: Callable
var _mandos: Control
var _hoja: PanelContainer
var _nombre: Label
var _tamano: HSlider
var _opaco: HSlider
var _dedo := -1
var _agarre := Vector2.ZERO
var _poniendo := false

static func abrir(de: Node, cierra: Callable) -> void:
	var b := Botones.new()
	b.principal = de
	b.al_cerrar = cierra
	de.add_child(b)

func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	var fondo := ColorRect.new()
	fondo.color = Color(0.10, 0.11, 0.11)
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mandos = Mandos.new()
	_mandos.permite = {"canon": true, "artilleria": false, "a10": false, "geran3": false, "nuke": false}
	_mandos.hay_remolque = true
	_mandos.puestos = (principal.datos.botones as Dictionary).duplicate(true)
	_mandos.elegido = "fuego"
	for id: String in ["abrams_sepv3", "bradley_m2a4"]:
		var v := Datos.vehiculo(id)
		_mandos.aliados.append({"nombre": str(v.nombre).get_slice(" ", 0), "plano": v.casco, "vida": 1.0, "caido": false, "auxilio": 0.0})
	add_child(_mandos)
	_hoja = PanelContainer.new()
	var caja := Estilo.caja(Color(0.05, 0.06, 0.06, 0.94), Color(Estilo.GRIS, 0.4), 1)
	caja.set_corner_radius_all(14)
	_hoja.add_theme_stylebox_override("panel", caja)
	add_child(_hoja)
	var columna := VBoxContainer.new()
	columna.custom_minimum_size.x = 560
	columna.add_theme_constant_override("separation", 8)
	_hoja.add_child(columna)
	columna.add_child(Estilo.texto("Toque un botón y arrástrelo (Killstreaks van en el Minimapa)", 18, Estilo.GRIS))
	_nombre = Estilo.texto("", 25, Estilo.SODIO)
	columna.add_child(_nombre)
	_tamano = Ajustes.deslizador(columna, "Tamaño", 60, 170)
	_opaco = Ajustes.deslizador(columna, "Visibilidad", 20, 100)
	for s: HSlider in [_tamano, _opaco]:
		s.value_changed.connect(func(_v: float) -> void:
			if not _poniendo:
				_anotar(_mandos.centro(_mandos.elegido)))
	var pie := HBoxContainer.new()
	pie.add_theme_constant_override("separation", 10)
	columna.add_child(pie)
	for boton: Button in [Estilo.boton("GUARDAR", _guardar, true), Estilo.boton("De fábrica", _de_fabrica), Estilo.boton("Cancelar", _cerrar)]:
		boton.custom_minimum_size.y = 56
		boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pie.add_child(boton)
	_hoja.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_hoja.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hoja.grow_vertical = Control.GROW_DIRECTION_BOTH
	_elegir("fuego")

func _elegir(cual: String) -> void:
	_mandos.elegido = cual
	_nombre.text = _mandos.NOMBRES[cual]
	_poniendo = true
	_tamano.value = _mandos.radio(cual) / float(_mandos.RADIOS[cual]) * 100.0
	_opaco.value = _mandos.opacidad(cual) * 100.0
	_poniendo = false

func _anotar(donde: Vector2) -> void:
	var v := _mandos.get_viewport_rect().size
	_mandos.puestos[_mandos.elegido] = [donde.x / v.x, donde.y / v.y, _tamano.value / 100.0, _opaco.value / 100.0]

func _input(evento: InputEvent) -> void:
	if evento is InputEventScreenTouch:
		if not evento.pressed:
			if evento.index == _dedo:
				_dedo = -1
				_hoja.modulate.a = 1.0
			return
		if _hoja.get_global_rect().has_point(evento.position):
			return
		for cual: String in _mandos.NOMBRES:
			if cual in ["salva", "a10", "geran3", "nuke"]:
				continue
			if evento.position.distance_to(_mandos.centro(cual)) < _mandos.radio(cual) + 8.0:
				_elegir(cual)
				_dedo = evento.index
				_agarre = _mandos.centro(cual) - evento.position
	elif evento is InputEventScreenDrag and evento.index == _dedo:
		# Mientras se arrastra, la hoja se aparta de la vista: un botón puede ir en cualquier sitio.
		_hoja.modulate.a = 0.35
		_anotar(evento.position + _agarre)

func _de_fabrica() -> void:
	_mandos.puestos = {}
	_elegir(_mandos.elegido)

func _guardar() -> void:
	principal.datos.botones = _mandos.puestos
	Guardado.guardar(principal.datos)
	_cerrar()

func _cerrar() -> void:
	queue_free()
	if al_cerrar.is_valid():
		al_cerrar.call()
