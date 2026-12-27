# Izquierda: conducir. Derecha: arrastrar para apuntar. El cañón solo dispara
# con el botón FUEGO (o al soltar la mira, según el ajuste del menú).
extends Control

signal pausa
signal mapa
signal artilleria(desplazamiento: Vector2)

const Mapa := preload("res://scripts/interfaz/mapa.gd")
const RADIO := 78.0
const RADIO_MIRA := 100.0
const BOTON := 58.0
const FUEGO := 84.0
const ESCALA_APUNTADO := 4.5
var mover := Vector2.ZERO
var apuntar := Vector2.ZERO
var apuntando := false
# FUEGO mantenido y petición de disparo que espera a la recarga o a la torreta.
var fuego := false
var tiro := 0.0
var al_soltar := false
var recarga := 1.0
var marcando := false
var viendo_mapa := false
var marca := Vector2.ZERO
var carga := 1.0
var _dedos := [-1, -1]
var _origen := [Vector2.ZERO, Vector2.ZERO]
var _punto := [Vector2.ZERO, Vector2.ZERO]
var _dedo_marca := -1
var _dedo_fuego := -1
var _origen_fuego := Vector2.ZERO

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func soltar() -> void:
	_dedos = [-1, -1]
	_dedo_marca = -1
	_dedo_fuego = -1
	marcando = false
	apuntando = false
	fuego = false
	tiro = 0.0
	mover = Vector2.ZERO
	apuntar = Vector2.ZERO
	queue_redraw()

func _process(_delta: float) -> void:
	queue_redraw()

func _centro_artilleria() -> Vector2:
	var vista := get_viewport_rect().size
	return Vector2(vista.x - 118.0, vista.y * 0.36)

func _centro_fuego() -> Vector2:
	var vista := get_viewport_rect().size
	return Vector2(vista.x - 168.0, vista.y - 158.0)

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
	elif evento is InputEventScreenDrag:
		_arrastrar(evento.index, evento.position)

func _arrastrar(dedo: int, donde: Vector2) -> void:
	if dedo == _dedo_marca:
		marca = ((donde - _centro_artilleria()) * ESCALA_APUNTADO).limit_length(1000.0)
	if dedo == _dedo_fuego and _dedos[1] == -1:
		# Sin levantar el dedo de FUEGO también se corrige la puntería.
		var corre := donde - _origen_fuego
		# Margen amplio: rodar el pulgar al pulsar no debe mover la mira.
		if corre.length() > 46.0 or apuntando:
			apuntando = corre.length() > 30.0
			apuntar = _limpio((corre - corre.normalized() * 26.0) / RADIO_MIRA) if apuntando else Vector2.ZERO
	for lado in 2:
		if _dedos[lado] == dedo:
			var tope := RADIO if lado == 0 else RADIO_MIRA
			var desvio: Vector2 = donde - _origen[lado]
			if desvio.length() > tope:
				# La base sigue al dedo: cambiar de sentido no obliga a volver al centro.
				_origen[lado] = donde - desvio.limit_length(tope)
				desvio = desvio.limit_length(tope)
			_punto[lado] = _origen[lado] + desvio
			if lado == 0:
				mover = _limpio(desvio / tope)
			else:
				apuntar = _limpio(desvio / tope)
				apuntando = apuntar != Vector2.ZERO

func _limpio(valor: Vector2) -> Vector2:
	var largo := minf(valor.length(), 1.0)
	if largo < 0.12:
		return Vector2.ZERO
	return valor.normalized() * (largo - 0.12) / 0.88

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
	if not al_soltar and donde.distance_to(_centro_fuego()) < FUEGO * 1.15:
		_dedo_fuego = dedo
		_origen_fuego = donde
		fuego = true
		tiro = 1.3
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
	if dedo == _dedo_fuego:
		_dedo_fuego = -1
		fuego = false
		if _dedos[1] == -1:
			apuntando = false
			apuntar = Vector2.ZERO
	if _dedos[0] == dedo:
		_dedos[0] = -1
		mover = Vector2.ZERO
	if _dedos[1] == dedo:
		_dedos[1] = -1
		if al_soltar and apuntar.length() > 0.1:
			tiro = 1.8
		apuntando = false
		apuntar = Vector2.ZERO

func _boton(centro: Vector2, radio: float, nombre: String, parte: float, pulsado: bool, letra: int) -> void:
	var lista := parte >= 1.0
	draw_circle(centro, radio, Color(0.03, 0.04, 0.04, 0.62) if not pulsado else Color(Estilo.SODIO, 0.35))
	draw_arc(centro, radio, 0.0, TAU, 56, Color(1, 1, 1, 0.16), 5.0)
	draw_arc(centro, radio, -PI / 2.0, -PI / 2.0 + TAU * clampf(parte, 0.0, 1.0), 56, Estilo.SODIO if lista else Color(Estilo.SODIO, 0.65), 6.0)
	draw_string(ThemeDB.fallback_font, centro + Vector2(-radio, letra * 0.36), nombre, HORIZONTAL_ALIGNMENT_CENTER, radio * 2.0, letra, Estilo.HUESO if lista else Estilo.GRIS)

func _draw() -> void:
	if viendo_mapa:
		return
	for lado in 2:
		if _dedos[lado] != -1:
			draw_arc(_origen[lado], RADIO if lado == 0 else RADIO_MIRA, 0.0, TAU, 48, Color(1, 1, 1, 0.22), 3.0)
			draw_circle(_punto[lado], 32.0, Color(1, 1, 1, 0.22))
	_boton(_centro_artilleria(), BOTON, "ARTILLERÍA", carga, marcando, 16)
	if not al_soltar:
		_boton(_centro_fuego(), FUEGO, "FUEGO", recarga, fuego, 26)
	var p := _centro_pausa()
	draw_circle(p, 34.0, Color(0.03, 0.04, 0.04, 0.6))
	draw_rect(Rect2(p + Vector2(-11, -13), Vector2(7, 26)), Estilo.HUESO)
	draw_rect(Rect2(p + Vector2(4, -13), Vector2(7, 26)), Estilo.HUESO)
