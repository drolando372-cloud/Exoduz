# Joystick de conducción, joystick de torreta y artillería apuntable.
extends Control

signal pausa
signal mapa
signal artilleria(desplazamiento: Vector2)

const Mapa := preload("res://scripts/interfaz/mapa.gd")
const RADIO := 74.0
const BOTON := 60.0
const ESCALA_APUNTADO := 4.5
var mover := Vector2.ZERO
var apuntar := Vector2.ZERO
var marcando := false
var viendo_mapa := false
var marca := Vector2.ZERO
var carga := 1.0
var _dedos := [-1, -1]
var _origen := [Vector2.ZERO, Vector2.ZERO]
var _punto := [Vector2.ZERO, Vector2.ZERO]
var _dedo_marca := -1

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func soltar() -> void:
	_dedos = [-1, -1]
	_dedo_marca = -1
	marcando = false
	mover = Vector2.ZERO
	apuntar = Vector2.ZERO
	queue_redraw()

func _centro_artilleria() -> Vector2:
	var vista := get_viewport_rect().size
	return Vector2(vista.x - 130.0, vista.y * 0.42)

func _centro_pausa() -> Vector2:
	return Vector2(get_viewport_rect().size.x - 80.0, 62.0)

func _unhandled_input(evento: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if evento is InputEventScreenTouch:
		if evento.pressed:
			_tocar(evento.index, evento.position)
		else:
			_levantar(evento.index)
		queue_redraw()
	elif evento is InputEventScreenDrag:
		if evento.index == _dedo_marca:
			marca = ((evento.position - _centro_artilleria()) * ESCALA_APUNTADO).limit_length(1000.0)
		for lado in 2:
			if _dedos[lado] == evento.index:
				var desvio: Vector2 = evento.position - _origen[lado]
				if desvio.length() > RADIO:
					# La base sigue al dedo: cambiar de sentido no obliga a volver al centro.
					_origen[lado] = evento.position - desvio.limit_length(RADIO)
					desvio = desvio.limit_length(RADIO)
				_punto[lado] = _origen[lado] + desvio
				_asignar(lado, desvio / RADIO)
		queue_redraw()

func _tocar(dedo: int, donde: Vector2) -> void:
	if viendo_mapa or Rect2(0.0, 0.0, Mapa.margen(self) + Mapa.LADO + 12.0, Mapa.LADO + 32.0).has_point(donde):
		mapa.emit()
		return
	if donde.distance_to(_centro_pausa()) < 56.0:
		pausa.emit()
		return
	if donde.distance_to(_centro_artilleria()) < BOTON * 1.2:
		if carga >= 1.0:
			_dedo_marca = dedo
			marcando = true
			marca = Vector2.ZERO
		return
	var lado := 0 if donde.x < get_viewport_rect().size.x * 0.5 else 1
	if _dedos[lado] == -1:
		_dedos[lado] = dedo
		_origen[lado] = donde
		_punto[lado] = donde

func _levantar(dedo: int) -> void:
	if dedo == _dedo_marca:
		_dedo_marca = -1
		marcando = false
		# Soltar sin arrastrar cancela la petición.
		if marca.length() > 90.0:
			artilleria.emit(marca)
	for lado in 2:
		if _dedos[lado] == dedo:
			_dedos[lado] = -1
			_asignar(lado, Vector2.ZERO)

func _asignar(lado: int, valor: Vector2) -> void:
	if valor.length() < 0.12:
		valor = Vector2.ZERO
	if lado == 0:
		mover = valor
	else:
		apuntar = valor

func _draw() -> void:
	if viendo_mapa:
		return
	for lado in 2:
		if _dedos[lado] != -1:
			draw_arc(_origen[lado], RADIO, 0.0, TAU, 48, Color(1, 1, 1, 0.25), 3.0)
			draw_circle(_punto[lado], 32.0, Color(1, 1, 1, 0.22))
	var fuente := ThemeDB.fallback_font
	var a := _centro_artilleria()
	draw_circle(a, BOTON, Color(0.03, 0.04, 0.04, 0.6))
	draw_arc(a, BOTON, 0.0, TAU, 48, Color(1, 1, 1, 0.2), 4.0)
	draw_arc(a, BOTON, -PI / 2.0, -PI / 2.0 + TAU * clampf(carga, 0.0, 1.0), 48, Estilo.SODIO, 5.0)
	draw_string(fuente, a + Vector2(-BOTON, 6), "ARTILLERÍA", HORIZONTAL_ALIGNMENT_CENTER, BOTON * 2.0, 17, Estilo.HUESO if carga >= 1.0 else Estilo.GRIS)
	var p := _centro_pausa()
	draw_circle(p, 34.0, Color(0.03, 0.04, 0.04, 0.6))
	draw_rect(Rect2(p + Vector2(-11, -13), Vector2(7, 26)), Estilo.HUESO)
	draw_rect(Rect2(p + Vector2(4, -13), Vector2(7, 26)), Estilo.HUESO)
