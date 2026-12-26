# Lectura de combate: integridad, ruido, objetivo, avance y radio.
extends Control

var op: Node
var _radio: Label
var _objetivo: Label
var _resto := 0.0
var _alerta := 0.0
var _peligro := Vector2.ZERO

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objetivo = Estilo.texto("", 24)
	_objetivo.position = Vector2(48, 74)
	add_child(_objetivo)
	_radio = Estilo.texto("", 24, Color("b9d3c4"))
	_radio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_radio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	_barra(Vector2(48, 46), 260, vida, Estilo.ROJO if vida < 0.3 else Color("8fa36a"), "INTEGRIDAD %d" % ceili(t.integridad))
	_barra(Vector2(330, 46), 150, op.ruido / 100.0, Estilo.SODIO, "RUIDO")
	var fuente := ThemeDB.fallback_font
	if op.fase != op.Fase.CALMA:
		var estado: Array = [["CALMA", Color("8fb7a6")], ["ALGO SE ACERCA", Estilo.SODIO], ["OLEADA", Estilo.ROJO]][op.manadas.ritmo if op.fase < op.Fase.ASEDIO else 2]
		draw_string(fuente, Vector2(48, 122), estado[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, estado[1])
	var datos := "Marea %d   Abatidos %d   Sin asegurar: %d cr, %d al   FPS %d" % [op.marea.cantidad, op.bajas, op.botin.creditos, op.botin.aleacion, Engine.get_frames_per_second()]
	draw_string(fuente, Vector2(48, size.y - 14), datos, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Estilo.GRIS)
	# Avance por el Corredor.
	var ancho := size.x * 0.34
	var x0 := size.x * 0.5 - ancho * 0.5 + 60.0
	draw_line(Vector2(x0, 44), Vector2(x0 + ancho, 44), Color(1, 1, 1, 0.25), 4.0)
	for hito: Array in op.hitos():
		var p := Vector2(x0 + ancho * float(hito[0]), 44)
		draw_circle(p, 8.0, hito[1])
	var yo := x0 + ancho * clampf(t.position.x / op.mundo.largo, 0.0, 1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(yo - 9, 24), Vector2(yo + 9, 24), Vector2(yo, 39)]), Estilo.SODIO)
	# Recarga del cañón alrededor del vehículo.
	if t.recarga > 0.0:
		var centro: Vector2 = op.en_pantalla(t.position)
		draw_arc(centro, 86.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - t.recarga / t.v.recarga), 40, Color(Estilo.SODIO, 0.55), 4.0)
	# Cinta de la ametralladora.
	var bajo: Vector2 = op.en_pantalla(t.position) + Vector2(-46, 98)
	var llena: float = t.cinta / float(t.v.mg_cinta) if t.recarga_mg <= 0.0 else 1.0 - t.recarga_mg / t.v.mg_recarga
	draw_rect(Rect2(bajo, Vector2(92, 5)), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(bajo, Vector2(92.0 * llena, 5)), Color(Estilo.HUESO if t.recarga_mg <= 0.0 else Estilo.ROJO, 0.75))
	# Aviso del lado por donde llega la oleada.
	if _alerta > 0.0:
		var hacia: float = (_peligro - t.position).angle()
		var pulso := 0.45 + 0.4 * sin(_alerta * 9.0)
		for i in 3:
			draw_arc(op.en_pantalla(t.position), 190.0 + i * 16.0, hacia - 0.3, hacia + 0.3, 18, Color(Estilo.ROJO, pulso * (1.0 - i * 0.25)), 6.0)
	# Flecha hacia el objetivo cuando queda fuera de la vista.
	var meta: Vector2 = op.meta()
	var lejos: Vector2 = meta - t.position
	if lejos.length() > 500.0:
		var base: Vector2 = op.en_pantalla(t.position) + lejos.normalized() * 150.0
		var d := lejos.normalized()
		draw_colored_polygon(PackedVector2Array([base + d * 18.0, base + d.orthogonal() * 10.0, base - d.orthogonal() * 10.0]), Color(Estilo.SODIO, 0.8))
