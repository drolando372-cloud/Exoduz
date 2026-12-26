# Lectura de combate: integridad, ruido, objetivo, avance y radio.
extends Control

const Mapa := preload("res://scripts/interfaz/mapa.gd")
var op: Node
var _x := 240.0
var _radio: Label
var _objetivo: Label
var _resto := 0.0
var _alerta := 0.0
var _peligro := Vector2.ZERO

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objetivo = Estilo.texto("", 24)
	_x = Mapa.margen(self) + Mapa.LADO + 20.0
	_objetivo.position = Vector2(_x, 66)
	add_child(_objetivo)
	_radio = Estilo.texto("", 24, Color("b9d3c4"))
	_radio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_radio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var placa := Estilo.caja(Color(0.03, 0.04, 0.04, 0.72), Color(Estilo.GRIS, 0.35), 1)
	placa.set_content_margin_all(10)
	_radio.add_theme_stylebox_override("normal", placa)
	_radio.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_radio)
	_radio.anchor_left = 0.24
	_radio.anchor_right = 0.76
	_radio.anchor_top = 1.0
	_radio.anchor_bottom = 1.0
	_radio.offset_top = -100.0
	_radio.offset_bottom = -20.0

func radio(mensaje: String) -> void:
	_radio.text = mensaje
	_radio.visible_ratio = 0.0
	_resto = 3.0 + mensaje.length() * 0.055

func alertar(donde: Vector2) -> void:
	_alerta = 4.5
	_peligro = donde

func _process(delta: float) -> void:
	_alerta -= delta
	_resto -= delta
	_radio.visible_ratio = minf(1.0, _radio.visible_ratio + delta * 1.4)
	_radio.modulate.a = clampf(_resto, 0.0, 1.0)
	_objetivo.text = op.objetivo()
	queue_redraw()

func _barra(donde: Vector2, ancho: float, valor: float, color: Color, nombre: String) -> void:
	draw_rect(Rect2(donde, Vector2(ancho, 16)), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(donde + Vector2(2, 2), Vector2((ancho - 4.0) * clampf(valor, 0.0, 1.0), 12)), color)
	draw_string(ThemeDB.fallback_font, donde + Vector2(0, -5), nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Estilo.HUESO)

func _draw() -> void:
	var t: Node2D = op.tanque
	var vida: float = t.integridad / t.maxima
	_barra(Vector2(_x, 40), 260, vida, Estilo.ROJO if vida < 0.3 else Color("8fa36a"), "INTEGRIDAD %d" % ceili(t.integridad))
	_barra(Vector2(_x + 282.0, 40), 150, op.ruido / 100.0, Estilo.SODIO, "RUIDO")
	var fuente := ThemeDB.fallback_font
	if op.fase != op.Fase.CALMA:
		var estado: Array = [["CALMA", Color("8fb7a6")], ["ALGO SE ACERCA", Estilo.SODIO], ["OLEADA", Estilo.ROJO]][op.manadas.ritmo if op.fase < op.Fase.ASEDIO else 2]
		draw_string(fuente, Vector2(_x + 454.0, 55), estado[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, estado[1])
	var ajuste := "%s%s" % [Calidad.NIVELES[Calidad.nivel].nombre, " −%d" % Calidad.recorte if Calidad.recorte > 0 else ""]
	var datos := "Marea %d   Abatidos %d   Sin asegurar: %d cr, %d al   %s   FPS %d" % [op.marea.cantidad, op.bajas, op.botin.creditos, op.botin.aleacion, ajuste, Engine.get_frames_per_second()]
	draw_string(fuente, Vector2(48, size.y - 8), datos, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Estilo.GRIS)
	# Recarga del cañón alrededor del vehículo.
	if t.recarga > 0.0:
		var centro: Vector2 = op.en_pantalla(t.position)
		draw_arc(centro, 112.0 * op.zoom, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - t.recarga / t.v.recarga), 40, Color(Estilo.SODIO, 0.55), 4.0)
	# Cinta de la ametralladora.
	var bajo: Vector2 = op.en_pantalla(t.position) + Vector2(-46, 128.0 * op.zoom)
	var llena: float = t.cinta / float(t.v.mg_cinta) if t.recarga_mg <= 0.0 else 1.0 - t.recarga_mg / t.v.mg_recarga
	draw_rect(Rect2(bajo, Vector2(92, 5)), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(bajo, Vector2(92.0 * llena, 5)), Color(Estilo.HUESO if t.recarga_mg <= 0.0 else Estilo.ROJO, 0.75))
	# Aviso del lado por donde llega la oleada.
	if _alerta > 0.0:
		var hacia: float = (_peligro - t.position).angle()
		var pulso := 0.45 + 0.4 * sin(_alerta * 9.0)
		for i in 3:
			draw_arc(op.en_pantalla(t.position), 250.0 * op.zoom + i * 16.0, hacia - 0.3, hacia + 0.3, 18, Color(Estilo.ROJO, pulso * (1.0 - i * 0.25)), 6.0)
	# Flecha hacia el objetivo cuando queda fuera de la vista.
	var meta: Vector2 = op.meta()
	var lejos: Vector2 = meta - t.position
	if lejos.length() > 500.0:
		var base: Vector2 = op.en_pantalla(t.position) + lejos.normalized() * 200.0 * op.zoom
		var d := lejos.normalized()
		draw_colored_polygon(PackedVector2Array([base + d * 18.0, base + d.orthogonal() * 10.0, base - d.orthogonal() * 10.0]), Color(Estilo.SODIO, 0.8))
