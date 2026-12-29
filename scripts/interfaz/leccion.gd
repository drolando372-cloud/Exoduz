# El juego espera: se ilumina el control que toca y sigue en cuanto lo usas.
extends Control

signal cerrada
# Estas no piden usar un control: solo leer y tocar para seguir.
const LEER := ["mapa", "vida", "botin", "bajas", "orden", "cambiar", "texto"]
# Estas piden acertar: el mundo sigue vivo, para ver girar la torreta y dónde cae el tiro.
const LIBRES := ["apuntar", "fuego", "artilleria"]
const ACIERTO := 150.0
var op: Node
var _donde := Callable()
var activa := false
var _foco := ""
var _orden := ""
var _t := 0.0
var _listo := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func libre() -> bool:
	return LIBRES.has(_foco)

func _objetivo() -> Vector2:
	return _donde.call() if _donde.is_valid() else Vector2.INF

# La salva de práctica solo sale si va a caer donde se pide.
func acepta(p: Vector2) -> bool:
	if _foco != "artilleria" or _objetivo() == Vector2.INF or p.distance_to(_objetivo()) < ACIERTO:
		return true
	_orden = "TODAVÍA NO\nArrastre hasta que el círculo quede encima de la marca"
	op.sonido("toque")
	return false

func mostrar(foco: String, orden: String, donde: Callable = Callable()) -> void:
	activa = true
	_donde = donde
	_foco = foco
	_orden = orden
	_t = 0.0
	_listo = 0.0
	op.mandos.soltar()

func _process(delta: float) -> void:
	if not activa:
		return
	_t += delta
	if LEER.has(_foco):
		queue_redraw()
		return
	var usa := false
	match _foco:
		"mover":
			usa = op.mandos.mover.length() > 0.3
		"apuntar":
			var h: Vector2 = _objetivo() - op.tanque.position
			if not h.is_finite():
				# Ya no hay a quién apuntar: la ametralladora se adelantó.
				cerrar()
				return
			usa = op.mandos.apuntando and op.tanque.alineada(h, 0.14) and absf(angle_difference(op.punteria.angle(), h.angle())) < 0.14
			if not usa:
				_listo = 0.0
		"fuego":
			usa = op.mandos.tiro > 0.0
		"artilleria":
			usa = op.artilleria < 1.0
		"apagar":
			usa = op.motor_parado
		"encender":
			usa = not op.motor_parado or op._arranca > 0.0
	if usa:
		_listo += delta
	if _listo > 0.22 or (_foco == "fuego" and usa):
		cerrar()
	queue_redraw()

func cerrar() -> void:
	if not activa:
		return
	activa = false
	queue_redraw()
	op.mandos.soltar()
	cerrada.emit()

func _input(evento: InputEvent) -> void:
	if activa and LEER.has(_foco) and evento is InputEventScreenTouch:
		get_viewport().set_input_as_handled()
		if evento.pressed and _t > 0.6:
			op.sonido("toque")
			cerrar()

func _marco() -> Rect2:
	if _foco == "texto":
		return Rect2(size.x * 0.5, 0, 0, 0)
	if _foco == "mapa":
		return (op.mapa.recuadro() as Rect2).grow(8.0)
	if _foco == "cambiar":
		return op.mandos.zona_cambiar()
	return op.tablero.zona(_foco)

func _centro() -> Array:
	var m: Control = op.mandos
	match _foco:
		"mover":
			return [m.centro("palanca"), m.radio("palanca") * 1.2]
		"apuntar":
			return [Vector2(size.x * 0.70, size.y * 0.52), 125.0]
		"fuego":
			return [m.centro("fuego"), m.radio("fuego") * 1.26] if not m.al_soltar else [Vector2(size.x * 0.70, size.y * 0.52), 125.0]
		"apagar", "encender":
			return [m.centro("motor"), 66.0]
	return [m.centro("salva"), m.radio("salva") * 1.35]

func _draw() -> void:
	if not activa:
		return
	var noche := Color(0.01, 0.015, 0.015, 0.66 * minf(1.0, _t * 4.0))
	if LEER.has(_foco):
		_senalar(_marco(), noche)
		return
	var dato := _centro()
	var c: Vector2 = dato[0]
	var r: float = dato[1]
	var late := 0.5 + 0.5 * sin(_t * 5.0)
	if libre():
		_marcar(late)
	else:
		# Cuatro franjas dejan un hueco cuadrado; el aro lo redondea a la vista.
		draw_rect(Rect2(0, 0, size.x, c.y - r), noche)
		draw_rect(Rect2(0, c.y + r, size.x, size.y - c.y - r), noche)
		draw_rect(Rect2(0, c.y - r, c.x - r, r * 2.0), noche)
		draw_rect(Rect2(c.x + r, c.y - r, size.x - c.x - r, r * 2.0), noche)
	Trazo.arco(self, c, r - 6.0 + 6.0 * late, 0.0, TAU, Color(Estilo.SODIO, 0.55 + 0.45 * late), 5.0)
	if _foco == "fuego":
		Trazo.arco(self, c, r + 6.0 + 14.0 * late, 0.0, TAU, Color(Estilo.SODIO, 0.45 * (1.0 - late)), 3.0)
	if _foco == "apuntar" or _foco == "artilleria":
		# Un punto que hace el gesto.
		var viaje := fposmod(_t * 0.7, 1.0)
		var d := Vector2(0.75, -0.65) if _foco == "apuntar" else Vector2(-1.0, 0.25)
		Trazo.disco(self, c + d * r * (0.8 if _foco == "apuntar" else 1.9) * viaje, 18.0, Color(Estilo.HUESO, 0.9 * (1.0 - viaje)))
	elif _foco == "mover":
		Trazo.disco(self, c + Vector2(r * 0.6 * fposmod(_t * 0.7, 1.0), 0), 18.0, Color(Estilo.HUESO, 0.8 * (1.0 - fposmod(_t * 0.7, 1.0))))
	_textos(size.y * (0.20 if libre() else 0.40), false)

# El blanco de la práctica: un aro que se cierra sobre lo que hay que apuntar.
func _marcar(late: float) -> void:
	var p := _objetivo()
	if not p.is_finite():
		return
	var c: Vector2 = op.en_pantalla(p)
	var r: float = (ACIERTO if _foco == "artilleria" else 72.0) * op.zoom + 8.0 * late
	Trazo.arco(self, c, r, 0.0, TAU, Color(0, 0, 0, 0.6), 7.0)
	Trazo.arco(self, c, r, 0.0, TAU, Color(Estilo.SODIO, 0.75 + 0.25 * late), 3.5)
	for d: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		draw_line(c + d * (r + 12.0), c + d * maxf(14.0, r - 10.0), Color(0, 0, 0, 0.7), 6.0)
		draw_line(c + d * (r + 12.0), c + d * maxf(14.0, r - 10.0), Color(Estilo.SODIO, 0.95), 2.8)

# Deja encendido el instrumento y une el texto con una línea.
func _senalar(r: Rect2, noche: Color) -> void:
	draw_rect(Rect2(0, 0, size.x, r.position.y), noche)
	draw_rect(Rect2(0, r.end.y, size.x, size.y - r.end.y), noche)
	draw_rect(Rect2(0, r.position.y, r.position.x, r.size.y), noche)
	draw_rect(Rect2(r.end.x, r.position.y, size.x - r.end.x, r.size.y), noche)
	var late := 0.5 + 0.5 * sin(_t * 5.0)
	if r.has_area():
		draw_rect(r.grow(3.0 + 3.0 * late), Color(Estilo.SODIO, 0.6 + 0.4 * late), false, 4.0)
	_textos(size.y * 0.46, true)

func _textos(y: float, tocar: bool) -> void:
	var fuente := ThemeDB.fallback_font
	var ancho := size.x
	for linea: String in _orden.split("\n"):
		var grande := linea == linea.to_upper()
		draw_string_outline(fuente, Vector2(0, y), linea, HORIZONTAL_ALIGNMENT_CENTER, ancho, 36 if grande else 27, 8, Color(0, 0, 0, 0.8))
		draw_string(fuente, Vector2(0, y), linea, HORIZONTAL_ALIGNMENT_CENTER, ancho, 36 if grande else 27, Estilo.SODIO if grande else Estilo.HUESO)
		y += 42.0
	if tocar and _t > 0.6:
		var alfa := 0.55 + 0.45 * sin(_t * 4.0)
		draw_string(fuente, Vector2(0, y + 34.0), "Toque para seguir", HORIZONTAL_ALIGNMENT_CENTER, size.x, 23, Color(Estilo.GRIS.lightened(0.25), alfa))
