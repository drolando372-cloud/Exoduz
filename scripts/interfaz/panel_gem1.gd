# Micro-panel de GEM-1 en combate: aparece cuando habla, se estira con el texto si los subtítulos
# están encendidos y se va medio segundo después de cerrar la transmisión.
extends Control

const Nucleo := preload("res://scripts/interfaz/nucleo_gem1.gd")
const LADO := 74.0
const SE_VA := 0.5
const TAM := 19

var sonido: Node
# {"texto", "alfa"} que pone el tablero; vacío, solo el núcleo.
var texto := ""
var _ancho := LADO
var _tope := INF
var _marco: Panel
var _nucleo: Control
var _letras: Control

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.0
	_marco = Panel.new()
	_marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marco.add_theme_stylebox_override("panel", Estilo.kit("panel", true))
	add_child(_marco)
	_nucleo = Nucleo.new()
	_nucleo.sonido = sonido
	_nucleo.position = Vector2(9, 9)
	_nucleo.size = Vector2(LADO - 18.0, LADO - 18.0)
	add_child(_nucleo)
	_letras = Control.new()
	_letras.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letras.draw.connect(_escribir)
	add_child(_letras)
	_marco.size = Vector2(LADO, LADO)

func avanzar(delta: float, tope: float) -> void:
	_tope = tope
	var activo: bool = texto != "" or sonido != null and sonido.gem1_en_el_aire()
	modulate.a = move_toward(modulate.a, 1.0 if activo else 0.0, delta / (0.16 if activo else SE_VA))
	visible = modulate.a > 0.0
	_nucleo.set_process(visible)
	if not visible:
		_ancho = LADO
		return
	var fuente := ThemeDB.fallback_font
	var quiere := LADO
	if texto != "":
		quiere = minf(tope, LADO + fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, TAM).x + 34.0)
	_ancho = lerpf(_ancho, quiere, 1.0 - exp(-14.0 * delta))
	_marco.size = Vector2(_ancho, LADO)
	_letras.queue_redraw()

func _escribir() -> void:
	if texto == "":
		return
	var fuente := ThemeDB.fallback_font
	var hueco := _ancho - LADO - 20.0
	if hueco < 40.0:
		return
	_letras.draw_string(fuente, Vector2(LADO + 2.0, 29.0), "[GEM-1]", HORIZONTAL_ALIGNMENT_LEFT, hueco, 15, Color("d99b38"))
	# En pantallas estrechas la letra se achica: la frase nunca se corta.
	var tam := TAM
	while tam > 12 and fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > _tope - LADO - 20.0:
		tam -= 1
	_letras.draw_string(fuente, Vector2(LADO + 2.0, 53.0), texto, HORIZONTAL_ALIGNMENT_LEFT, hueco, tam, Color("ece6d4"))
