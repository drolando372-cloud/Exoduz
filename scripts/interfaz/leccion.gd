# El juego espera: se ilumina el control que toca y sigue en cuanto lo usas.
extends Control

var op: Node
var activa := false
var _foco := ""
var _orden := ""
var _t := 0.0
var _listo := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func mostrar(foco: String, orden: String) -> void:
	activa = true
	_foco = foco
	_orden = orden
	_t = 0.0
	_listo = 0.0
	op.mandos.soltar()

func _process(delta: float) -> void:
	if not activa:
		return
	_t += delta
	var usa := false
	match _foco:
		"mover":
			usa = op.mandos.mover.length() > 0.3
		"apuntar":
			usa = op.mandos.apuntando
		"fuego":
			usa = op.mandos.tiro > 0.0
		"artilleria":
			usa = op.artilleria < 1.0
	if usa:
		_listo += delta
	if _listo > 0.22 or (_foco == "fuego" and usa):
		cerrar()
	queue_redraw()

func cerrar() -> void:
	activa = false
	queue_redraw()

func _centro() -> Array:
	var m: Control = op.mandos
	match _foco:
		"mover":
			return [m._centro_mover(), 150.0]
		"apuntar":
			return [Vector2(size.x * 0.70, size.y * 0.52), 125.0]
		"fuego":
			return [m._centro_fuego(), 108.0] if not m.al_soltar else [Vector2(size.x * 0.70, size.y * 0.52), 125.0]
	return [m._centro_artilleria(), 84.0]

func _draw() -> void:
	if not activa:
		return
	var dato := _centro()
	var c: Vector2 = dato[0]
	var r: float = dato[1]
	var noche := Color(0.01, 0.015, 0.015, 0.62 * minf(1.0, _t * 4.0))
	# Cuatro franjas dejan un hueco cuadrado; el aro lo redondea a la vista.
	draw_rect(Rect2(0, 0, size.x, c.y - r), noche)
	draw_rect(Rect2(0, c.y + r, size.x, size.y - c.y - r), noche)
	draw_rect(Rect2(0, c.y - r, c.x - r, r * 2.0), noche)
	draw_rect(Rect2(c.x + r, c.y - r, size.x - c.x - r, r * 2.0), noche)
	var late := 0.5 + 0.5 * sin(_t * 5.0)
	Trazo.arco(self, c, r - 6.0 + 6.0 * late, 0.0, TAU, Color(Estilo.SODIO, 0.55 + 0.45 * late), 5.0)
	if _foco == "apuntar" or _foco == "artilleria":
		# Un punto que hace el gesto.
		var viaje := fposmod(_t * 0.7, 1.0)
		var d := Vector2(0.75, -0.65) if _foco == "apuntar" else Vector2(-1.0, 0.25)
		Trazo.disco(self, c + d * r * (0.8 if _foco == "apuntar" else 1.9) * viaje, 18.0, Color(Estilo.HUESO, 0.9 * (1.0 - viaje)))
	elif _foco == "mover":
		Trazo.disco(self, c + Vector2(r * 0.6 * fposmod(_t * 0.7, 1.0), 0), 18.0, Color(Estilo.HUESO, 0.8 * (1.0 - fposmod(_t * 0.7, 1.0))))
	var fuente := ThemeDB.fallback_font
	var y := size.y * 0.40
	for linea: String in _orden.split("\n"):
		var grande := linea == linea.to_upper()
		draw_string_outline(fuente, Vector2(0, y), linea, HORIZONTAL_ALIGNMENT_CENTER, size.x, 34 if grande else 25, 8, Color(0, 0, 0, 0.8))
		draw_string(fuente, Vector2(0, y), linea, HORIZONTAL_ALIGNMENT_CENTER, size.x, 34 if grande else 25, Estilo.SODIO if grande else Estilo.HUESO)
		y += 40.0
