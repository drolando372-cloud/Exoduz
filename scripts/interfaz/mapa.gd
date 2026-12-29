# Minimapa sobre un papel doblado; al tocarlo se abre el sector completo y el juego espera.
extends Control

const Brillos := preload("res://scripts/operacion/brillos.gd")
const LADO := 216.0
const VISTA := 2700.0
const Mision := preload("res://scripts/operacion/mision.gd")
# Tinta para quien lo lleva; la ruta va del color del objetivo.
const TINTA := Color(0.09, 0.08, 0.06)
var op: Node
var abierto := false
var _fondo: ColorRect
var _sombra: ColorRect
var _pintura: ShaderMaterial
var _plano: Image
var _textura: ImageTexture
var _desde := Vector2.ZERO
var _tramo := Vector2.ONE
var _papel: TextureRect
var _sucio := false
var _turno := 0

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
	_papel = TextureRect.new()
	_papel.texture = Datos.arte("mapa_papel")
	_papel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_papel.modulate = Color(0.86, 0.85, 0.82)
	_papel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_papel.show_behind_parent = true
	add_child(_papel)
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
		op.mundo.en_plano(_plano, o, op.mundo.CAMPO)
		_sucio = true

func _process(_delta: float) -> void:
	# A media cadencia basta: el mapa se mueve despacio.
	_turno += 1
	if _sucio and _turno % 30 == 0:
		_sucio = false
		_textura.update(_plano)
	if _turno % 2 == 1 and not abierto:
		return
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
	_pintura.set_shader_parameter("lado", r.size)
	# El papel sobra por los cuatro lados: 16 de cada 248 son sombra y borde roto.
	var sobra := r.size * 16.0 / 216.0
	_papel.position = r.position - sobra
	_papel.size = r.size + sobra * 2.0
	queue_redraw()

func _punto(p: Vector2, r: Rect2) -> Vector2:
	var zona: Rect2 = op.atmosfera.zona
	return r.position + ((p - zona.position) / zona.size - _desde) / _tramo * r.size

func _icono(clave: String, p: Vector2, color: Color, k: float) -> void:
	match clave:
		"puesto":
			draw_rect(Rect2(p - Vector2(8, 8) * k, Vector2(16, 16) * k), Color(0.05, 0.06, 0.06, 0.95))
			draw_rect(Rect2(p - Vector2(8, 8) * k, Vector2(16, 16) * k), color, false, 2.2)
			draw_line(p + Vector2(-3, 5) * k, p + Vector2(-3, -5) * k, color, 2.0 * k)
			Trazo.lamina(self, PackedVector2Array([p + Vector2(-3, -5) * k, p + Vector2(5, -2) * k, p + Vector2(-3, 1) * k]), color)
		"grieta":
			var late: float = Brillos.latido(op.tiempo + 0.2)
			Trazo.disco(self, p, (10.0 + 5.0 * late) * k, Color(color, 0.28 + 0.25 * late))
			Trazo.disco(self, p, 8.0 * k, Color(0.04, 0.08, 0.01, 0.95))
			Trazo.arco(self, p, 8.0 * k, 0.0, TAU, color, 2.2)
			Trazo.quebrada(self, PackedVector2Array([p + Vector2(-3, -5) * k, p + Vector2(1, -1) * k, p + Vector2(-1, 1) * k, p + Vector2(3, 5) * k]), Color(0.92, 1.0, 0.80), 2.2)
		"sellada":
			draw_line(p - Vector2(5, 5) * k, p + Vector2(5, 5) * k, color, 2.5)
			draw_line(p - Vector2(5, -5) * k, p + Vector2(5, -5) * k, color, 2.5)
		"estacion":
			draw_rect(Rect2(p - Vector2(8, 8) * k, Vector2(16, 16) * k), Color(0.05, 0.06, 0.06, 0.95))
			draw_rect(Rect2(p - Vector2(8, 8) * k, Vector2(16, 16) * k), color, false, 2.2)
			draw_line(p - Vector2(5, 0) * k, p + Vector2(5, 0) * k, color, 3.0 * k)
			draw_line(p - Vector2(0, 5) * k, p + Vector2(0, 5) * k, color, 3.0 * k)

func _conocida(p: Vector2) -> bool:
	var a: Node = op.atmosfera
	var c := Vector2i((p - a.zona.position) / a.CELDA)
	return a.bytes[(clampi(c.y, 0, a.filas - 1) * a.columnas + clampi(c.x, 0, a.columnas - 1)) * 3] > 60

func _draw() -> void:
	var r := recuadro()
	var fuente := ThemeDB.fallback_font
	var k := 1.5 if abierto else 1.0
	var dentro := r.grow(-14.0)
	var meta := _punto(op.meta(), r)
	# Camino hasta el objetivo.
	var senda := PackedVector2Array()
	for paso: Vector2 in op.guia.senda:
		var p := _punto(paso, r)
		if not r.has_point(p):
			senda.append(Geometry2D.get_closest_point_to_segment(p, dentro.get_center(), p).clamp(r.position, r.end))
			break
		senda.append(p)
	if senda.size() > 1 and not op.abierto:
		Trazo.quebrada(self, senda, Color(0.84, 0.80, 0.66, 0.55), 6.5)
		Trazo.quebrada(self, senda, (op.mision.tinte() as Color).darkened(0.18), 3.6)
	for hito: Array in op.hitos():
		var p := _punto(hito[1], r)
		var es_meta: bool = p.distance_to(meta) < 3.0
		# Una grieta solo figura si ya la viste o si es tu objetivo.
		if hito[0] == "grieta" and not es_meta and not _conocida(hito[1]):
			continue
		if dentro.has_point(p) or es_meta:
			p = p.clamp(dentro.position, dentro.end)
			_icono(hito[0], p, hito[2], k)
			if abierto and hito[3] != "":
				draw_string_outline(fuente, p + Vector2(-90, 34), hito[3], HORIZONTAL_ALIGNMENT_CENTER, 180, 18, 6, Color(0, 0, 0, 0.8))
				draw_string(fuente, p + Vector2(-90, 34), hito[3], HORIZONTAL_ALIGNMENT_CENTER, 180, 18, Estilo.HUESO)
	if op.meta() != Vector2.ZERO and op.abierto:
		# Solo el punto: lleno, amarillo y siempre dentro del recuadro.
		Trazo.disco(self, meta.clamp(dentro.position, dentro.end), 9.0 * k, Color(0.05, 0.05, 0.04, 0.9))
		Trazo.disco(self, meta.clamp(dentro.position, dentro.end), 6.5 * k, op.mision.tinte())
	elif op.meta() != Vector2.ZERO:
		Trazo.arco(self, meta.clamp(dentro.position, dentro.end), 13.0 * k, 0.0, TAU, (op.mision.tinte() as Color).darkened(0.18), 3.4)
	for t: Node2D in op.escuadra:
		var aqui := _punto(t.position, r)
		if t != op.tanque and dentro.has_point(aqui):
			Trazo.disco(self, aqui, 7.0 * k, Color(0, 0, 0, 0.9))
			Trazo.disco(self, aqui, 5.0 * k, Estilo.ROJO if t.caido else Estilo.HUESO)
	var yo := _punto(op.tanque.position, r)
	var d: Vector2 = op.tanque.frente()
	var mira: Vector2 = op.tanque.mira()
	var ancho := mira.orthogonal() * 12.0 * k
	Trazo.lamina(self, PackedVector2Array([yo, yo + mira * 40.0 * k + ancho, yo + mira * 40.0 * k - ancho]), Color(1.0, 0.97, 0.84, 0.34))
	var flecha := PackedVector2Array([yo + d * 14.0 * k, yo - d * 9.0 * k + d.orthogonal() * 9.0 * k, yo - d * 4.0 * k, yo - d * 9.0 * k - d.orthogonal() * 9.0 * k])
	Trazo.lamina(self, PackedVector2Array([flecha[0], flecha[1], flecha[2]]), TINTA)
	Trazo.lamina(self, PackedVector2Array([flecha[0], flecha[2], flecha[3]]), TINTA)
	flecha.append(flecha[0])
	Trazo.quebrada(self, flecha, Color(0.95, 0.92, 0.80, 0.95), 2.0)
	if abierto:
		draw_string(fuente, Vector2(r.position.x, r.position.y - 26), str(op.mundo.datos.nombre).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Estilo.HUESO)
		draw_string(fuente, Vector2(r.position.x, r.position.y - 28), "Toca para volver", HORIZONTAL_ALIGNMENT_RIGHT, r.size.x, 20, Estilo.SODIO)
		var x := r.position.x + 12.0
		var y := r.end.y + 40.0
		for dato: Array in [["mira", "Ir a mirar", Mision.MIRAR], ["rescata", "Rescatar", Mision.RESCATAR], ["cierra", "Terminar o cerrar", Mision.CERRAR], ["grieta", "Grieta", Estilo.VENENO], ["estacion", "Taller", Estilo.ROJO], ["puesto", "Puesto", Estilo.HUESO], ["horda", "Horda vista", Estilo.VENENO]]:
			match dato[0]:
				"mira", "rescata", "cierra":
					draw_line(Vector2(x - 10, y), Vector2(x + 12, y), dato[2], 4.0)
				"horda":
					Trazo.disco(self, Vector2(x, y), 9.0, Color(dato[2], 0.85))
				_:
					_icono(dato[0], Vector2(x, y), dato[2], 1.1)
			draw_string(fuente, Vector2(x + 22, y + 7), dato[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Estilo.HUESO)
			x += 48.0 + fuente.get_string_size(dato[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
