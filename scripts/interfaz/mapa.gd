# Minimapa cuadrado; al tocarlo se abre el sector completo y el juego espera.
extends Control

const LADO := 176.0
const VISTA := 3300.0
var op: Node
var abierto := false
var _fondo: ColorRect
var _sombra: ColorRect
var _pintura: ShaderMaterial
var _plano: Image
var _textura: ImageTexture
var _desde := Vector2.ZERO
var _tramo := Vector2.ONE

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plano = op.mundo.plano()
	_textura = ImageTexture.create_from_image(_plano)
	_pintura = ShaderMaterial.new()
	_pintura.shader = load("res://scripts/operacion/mapa.gdshader")
	_pintura.set_shader_parameter("terreno", _textura)
	_pintura.set_shader_parameter("memoria", op.atmosfera.memoria)
	_sombra = ColorRect.new()
	_sombra.color = Color(0.02, 0.025, 0.03, 0.82)
	_sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sombra.show_behind_parent = true
	add_child(_sombra)
	_sombra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fondo = ColorRect.new()
	_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fondo.material = _pintura
	_fondo.show_behind_parent = true
	add_child(_fondo)

# Deja libre la cámara frontal del teléfono.
static func margen(nodo: Control) -> float:
	var ventana := Vector2(DisplayServer.window_get_size())
	var segura := DisplayServer.get_display_safe_area()
	var escala := nodo.get_viewport_rect().size.x / maxf(ventana.x, 1.0)
	return clampf(segura.position.x * escala, 24.0, 110.0)

func recuadro() -> Rect2:
	if abierto:
		var forma: Vector2 = op.atmosfera.zona.size
		var ajuste := minf(size.x * 0.92 / forma.x, (size.y - 190.0) / forma.y)
		var ancho := forma.x * ajuste
		var alto := forma.y * ajuste
		return Rect2((size - Vector2(ancho, alto)) * 0.5, Vector2(ancho, alto))
	return Rect2(margen(self), 20.0, LADO, LADO)

func roto(o: Dictionary) -> void:
	if op.mundo.TINTAS.has(o.tipo):
		op.mundo.en_plano(_plano, o, Color(0.21, 0.205, 0.19))
		_textura.update(_plano)

func _process(_delta: float) -> void:
	var zona: Rect2 = op.atmosfera.zona
	var r := recuadro()
	if abierto:
		_desde = Vector2.ZERO
		_tramo = Vector2.ONE
	else:
		_tramo = Vector2(VISTA, VISTA) / zona.size
		_desde = (op.tanque.position - zona.position) / zona.size - _tramo * 0.5
	_sombra.visible = abierto
	_fondo.position = r.position
	_fondo.size = r.size
	_pintura.set_shader_parameter("desde", _desde)
	_pintura.set_shader_parameter("tramo", _tramo)
	queue_redraw()

func _punto(p: Vector2, r: Rect2) -> Vector2:
	var zona: Rect2 = op.atmosfera.zona
	return r.position + ((p - zona.position) / zona.size - _desde) / _tramo * r.size

func _icono(clave: String, p: Vector2, color: Color, k: float) -> void:
	match clave:
		"puesto":
			draw_rect(Rect2(p - Vector2(6, 6) * k, Vector2(12, 12) * k), color)
			draw_rect(Rect2(p - Vector2(2.5, 2.5) * k, Vector2(5, 5) * k), Color(0.05, 0.06, 0.06))
		"grieta":
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -8) * k, p + Vector2(6, 0) * k, p + Vector2(0, 8) * k, p + Vector2(-6, 0) * k]), color)
		"estacion":
			draw_rect(Rect2(p - Vector2(7, 2.2) * k, Vector2(14, 4.4) * k), color)
			draw_rect(Rect2(p - Vector2(2.2, 7) * k, Vector2(4.4, 14) * k), color)
		"generador":
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -8) * k, p + Vector2(8, 6) * k, p + Vector2(-8, 6) * k]), color)

func _draw() -> void:
	var r := recuadro()
	var fuente := ThemeDB.fallback_font
	var k := 1.35 if abierto else 1.0
	var dentro := r.grow(-9.0)
	for hito: Array in op.hitos():
		var p := _punto(hito[1], r)
		if dentro.has_point(p):
			_icono(hito[0], p, hito[2], k)
			if abierto and hito[3] != "":
				draw_string(fuente, p + Vector2(-90, 32), hito[3], HORIZONTAL_ALIGNMENT_CENTER, 180, 17, Estilo.HUESO)
	# Objetivo: en el borde si queda fuera del recuadro.
	var meta := _punto(op.meta(), r)
	var sujeta := meta.clamp(dentro.position, dentro.end)
	draw_arc(sujeta, 9.0 * k, 0.0, TAU, 20, Estilo.SODIO, 2.5)
	var yo := _punto(op.tanque.position, r)
	# Hasta dónde te oyen ahora mismo.
	var oyen: float = op.manadas.oido() / (_tramo.x * op.atmosfera.zona.size.x) * r.size.x
	draw_circle(yo, oyen, Color(Estilo.SODIO, 0.07))
	draw_arc(yo, oyen, 0.0, TAU, 48, Color(Estilo.SODIO, 0.42), 1.5)
	var d: Vector2 = op.tanque.frente()
	var mira: Vector2 = op.tanque.mira()
	draw_line(yo, yo + mira * 22.0 * k, Color(1.0, 0.86, 0.6, 0.55), 2.0)
	draw_colored_polygon(PackedVector2Array([yo + d * 9.0 * k, yo - d * 6.0 * k + d.orthogonal() * 6.0 * k, yo - d * 6.0 * k - d.orthogonal() * 6.0 * k]), Color.WHITE)
	draw_rect(r, Color(Estilo.GRIS, 0.75), false, 2.0)
	if abierto:
		draw_string(fuente, Vector2(r.position.x, r.position.y - 26), str(op.mundo.datos.nombre).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Estilo.SODIO)
		draw_string(fuente, Vector2(r.position.x, r.end.y + 44), "Rojo: dónde viste a la horda. Círculo: hasta dónde te oyen.", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Estilo.HUESO)
		draw_string(fuente, Vector2(r.position.x, r.end.y + 44), "Toca para volver", HORIZONTAL_ALIGNMENT_RIGHT, r.size.x, 20, Estilo.SODIO)
