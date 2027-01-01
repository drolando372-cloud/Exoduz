# Minimapa sobre un papel doblado; al tocarlo se abre el sector completo con zoom, paneo, nombres de zona y enemigos vivos.
extends Control

const Brillos := preload("res://scripts/operacion/brillos.gd")
const LADO := 216.0
const VISTA := 2700.0
const Mision := preload("res://scripts/operacion/mision.gd")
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
var _zoom_mapa := 1.0
var _centro_mapa := Vector2(0.5, 0.5)
var _toques := {}
var _pinza_dist := 0.0
var _pan_antes := Vector2.ZERO
var _btn_mas := Rect2()
var _btn_menos := Rect2()
var _btn_cerrar := Rect2()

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
	_sombra.color = Color(0.02, 0.025, 0.03, 0.86)
	_sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sombra.show_behind_parent = true
	add_child(_sombra)
	_sombra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_papel = TextureRect.new()
	_papel.texture = Datos.arte("mapa_papel")
	_papel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_papel.modulate = Color(0.90, 0.89, 0.85)
	_papel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_papel.show_behind_parent = true
	add_child(_papel)
	_fondo = ColorRect.new()
	_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fondo.material = _pintura
	_fondo.show_behind_parent = true
	add_child(_fondo)

static var _margen := 24.0
static var _margen_hasta := -1

# Preguntarle al teléfono por la cámara frontal es caro: con una vez cada dos segundos basta.
static func margen(nodo: Control) -> float:
	var ahora := Time.get_ticks_msec()
	if ahora > _margen_hasta:
		_margen_hasta = ahora + 2000
		var ventana := Vector2(DisplayServer.window_get_size())
		var segura := DisplayServer.get_display_safe_area()
		var escala := nodo.get_viewport_rect().size.x / maxf(ventana.x, 1.0)
		_margen = clampf(segura.position.x * escala, 24.0, 110.0)
	return _margen

func recuadro() -> Rect2:
	if abierto:
		var forma: Vector2 = op.atmosfera.zona.size
		var ajuste := minf(size.x * 0.90 / forma.x, (size.y - 190.0) / forma.y)
		var ancho := forma.x * ajuste
		var alto := forma.y * ajuste
		return Rect2((size - Vector2(ancho, alto)) * 0.5, Vector2(ancho, alto))
	return Rect2(margen(self), 20.0, LADO, LADO)

func roto(o: Dictionary) -> void:
	if op.mundo.TINTAS.has(o.tipo):
		op.mundo.en_plano(_plano, o, op.mundo.CAMPO)
		_sucio = true

func _ajustar_vista(nuevo_zoom: float, nuevo_centro: Vector2) -> void:
	_zoom_mapa = clampf(nuevo_zoom, 1.0, 3.2)
	var medio := 0.5 / _zoom_mapa
	_centro_mapa = Vector2(clampf(nuevo_centro.x, medio, 1.0 - medio), clampf(nuevo_centro.y, medio, 1.0 - medio))

func _input(event: InputEvent) -> void:
	if not abierto or op.panel.visible or op.terminado:
		_toques.clear()
		_pinza_dist = 0.0
		return
	var r := recuadro()
	if event is InputEventScreenTouch:
		var pos: Vector2 = event.position
		if event.pressed:
			if _btn_mas.has_point(pos):
				_ajustar_vista(_zoom_mapa * 1.35, _centro_mapa)
				get_viewport().set_input_as_handled()
				queue_redraw()
				return
			if _btn_menos.has_point(pos):
				_ajustar_vista(_zoom_mapa / 1.35, _centro_mapa)
				get_viewport().set_input_as_handled()
				queue_redraw()
				return
			if _btn_cerrar.has_point(pos):
				_toques.clear()
				_pinza_dist = 0.0
				op._ver_mapa()
				get_viewport().set_input_as_handled()
				return
			if r.has_point(pos):
				_toques[event.index] = pos
				if _toques.size() == 2:
					var ks := _toques.keys()
					_pinza_dist = (_toques[ks[0]] as Vector2).distance_to(_toques[ks[1]])
				elif _toques.size() == 1:
					_pan_antes = pos
				get_viewport().set_input_as_handled()
		else:
			_toques.erase(event.index)
			if _toques.size() < 2:
				_pinza_dist = 0.0
			if _toques.size() == 1:
				var k: int = _toques.keys()[0]
				_pan_antes = _toques[k]
	elif event is InputEventScreenDrag and _toques.has(event.index):
		_toques[event.index] = event.position
		if _toques.size() >= 2:
			var ks := _toques.keys()
			var dist := (_toques[ks[0]] as Vector2).distance_to(_toques[ks[1]])
			if _pinza_dist > 10.0:
				_ajustar_vista(_zoom_mapa * (dist / _pinza_dist), _centro_mapa)
			_pinza_dist = dist
			get_viewport().set_input_as_handled()
			queue_redraw()
		elif _zoom_mapa > 1.01:
			var delta_uv: Vector2 = ((event.position - _pan_antes) / r.size) * _tramo
			_pan_antes = event.position
			_ajustar_vista(_zoom_mapa, _centro_mapa - delta_uv)
			get_viewport().set_input_as_handled()
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		var mpos: Vector2 = event.position
		if event.button_index == MOUSE_BUTTON_LEFT:
			if _btn_mas.has_point(mpos):
				_ajustar_vista(_zoom_mapa * 1.35, _centro_mapa)
				get_viewport().set_input_as_handled()
				queue_redraw()
			elif _btn_menos.has_point(mpos):
				_ajustar_vista(_zoom_mapa / 1.35, _centro_mapa)
				get_viewport().set_input_as_handled()
				queue_redraw()
			elif _btn_cerrar.has_point(mpos):
				op._ver_mapa()
				get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and r.has_point(mpos):
			_ajustar_vista(_zoom_mapa * 1.25, _centro_mapa)
			get_viewport().set_input_as_handled()
			queue_redraw()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and r.has_point(mpos):
			_ajustar_vista(_zoom_mapa / 1.25, _centro_mapa)
			get_viewport().set_input_as_handled()
			queue_redraw()

func _process(_delta: float) -> void:
	_turno += 1
	if _sucio and _turno % 30 == 0:
		_sucio = false
		_textura.update(_plano)
	if _turno % 2 == 1 and not abierto:
		return
	var zona: Rect2 = op.atmosfera.zona
	var r := recuadro()
	if abierto:
		_ajustar_vista(_zoom_mapa, _centro_mapa)
		_tramo = Vector2.ONE / _zoom_mapa
		_desde = _centro_mapa - _tramo * 0.5
		_btn_cerrar = Rect2(r.end.x - 134.0, r.position.y - 54.0, 134.0, 44.0)
		_btn_mas = Rect2(minf(r.end.x + 34.0, size.x - 70.0), r.end.y - 136.0, 56.0, 56.0)
		_btn_menos = Rect2(minf(r.end.x + 34.0, size.x - 70.0), r.end.y - 68.0, 56.0, 56.0)
	else:
		_zoom_mapa = 1.0
		_centro_mapa = Vector2(0.5, 0.5)
		_tramo = Vector2(VISTA, VISTA) / zona.size
		_desde = (op.tanque.position - zona.position) / zona.size - _tramo * 0.5
	_sombra.visible = abierto
	_fondo.position = r.position
	_fondo.size = r.size
	_pintura.set_shader_parameter("desde", _desde)
	_pintura.set_shader_parameter("tramo", _tramo)
	_pintura.set_shader_parameter("lado", r.size)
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
			Trazo.disco(self, p, (10.0 + 5.0 * late) * k, Color(color, 0.34 + 0.25 * late))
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

func _boton_mapa(rect: Rect2, texto: String, acento: Color, tam: int) -> void:
	draw_rect(rect, Color(0.09, 0.08, 0.07, 0.92))
	draw_rect(rect, acento, false, 2.4)
	var fuente := ThemeDB.fallback_font
	draw_string(fuente, rect.position + Vector2(0, rect.size.y * 0.5 + tam * 0.34), texto, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, tam, Estilo.HUESO)

func _draw() -> void:
	var r := recuadro()
	var fuente := ThemeDB.fallback_font
	var k := 1.4 if abierto else 1.0
	var dentro := r.grow(-14.0)
	var meta := _punto(op.meta(), r)
	# Nombres de zona del mapa (cuando está expandido).
	if abierto:
		for lug: Variant in op.mundo.datos.get("lugares", []):
			if lug is Array and lug.size() >= 5:
				var p_lug := _punto(Vector2(float(lug[1]) + float(lug[3]), float(lug[2]) + float(lug[4])) * 0.5, r)
				if r.grow(-8.0).has_point(p_lug):
					var nom := str(lug[0]).to_upper()
					draw_string_outline(fuente, p_lug + Vector2(-110, 0), nom, HORIZONTAL_ALIGNMENT_CENTER, 220, 17, 5, Color(0.06, 0.05, 0.04, 0.82))
					draw_string(fuente, p_lug + Vector2(-110, 0), nom, HORIZONTAL_ALIGNMENT_CENTER, 220, 17, Color(0.96, 0.90, 0.74, 0.92))
		if _zoom_mapa >= 1.8:
			for rot: Array in op.mundo.datos.get("rotulos", []):
				var p_rot := _punto(Vector2(float(rot[1]), float(rot[2])), r)
				if r.grow(-8.0).has_point(p_rot):
					draw_string_outline(fuente, p_rot + Vector2(-110, 0), rot[0], HORIZONTAL_ALIGNMENT_CENTER, 220, 14, 5, Color(0.06, 0.05, 0.04, 0.82))
					draw_string(fuente, p_rot + Vector2(-110, 0), rot[0], HORIZONTAL_ALIGNMENT_CENTER, 220, 14, Color(0.90, 0.88, 0.80, 0.9))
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
	# Horda viva (manadas activas) y Caudillos visibles con claridad.
	var color_horda := Color(0.90, 0.24, 0.14)
	for g in op.marea.MANADAS:
		if op.marea.vivos[g] > 0 and op.marea.modo[g] != op.marea.EMBOSCA:
			var cp: Vector2 = op.marea.centro[g]
			if op.abierto or op.atmosfera.ve(cp):
				var pg := _punto(cp, r)
				if dentro.has_point(pg):
					var rad := clampf(4.0 + sqrt(float(op.marea.vivos[g])) * 0.55, 4.5, 13.0) * (1.2 if abierto else 0.9)
					Trazo.disco(self, pg, rad, Color(color_horda, 0.36))
					Trazo.disco(self, pg, rad * 0.52, Color(color_horda, 0.90))
	# Y uno de cada tantos, suelto: así se ve por dónde viene la masa.
	if op.abierto:
		var marea: Node = op.marea
		var lado := 4.0 if abierto else 3.0
		var salto := maxi(1, ceili(marea.cantidad / 90.0))
		for i in range(0, marea.cantidad, salto):
			if marea.modo[marea.grupo[i]] != marea.EMBOSCA:
				var pi_ := _punto(marea.pos[i], r)
				if dentro.has_point(pi_):
					draw_rect(Rect2(pi_ - Vector2(lado, lado) * 0.5, Vector2(lado, lado)), color_horda)
	for c: Dictionary in op.colosos.lista:
		if op.abierto or op.atmosfera.ve(c.p):
			var pc := _punto(c.p, r)
			if dentro.has_point(pc):
				Trazo.disco(self, pc, 8.5 * k, Color(0.05, 0.03, 0.02, 0.95))
				Trazo.disco(self, pc, 5.8 * k, Color(1.0, 0.38, 0.16))
	for hito: Array in op.hitos():
		var p := _punto(hito[1], r)
		var es_meta: bool = p.distance_to(meta) < 3.0
		if hito[0] == "grieta" and not es_meta and not op.abierto and not _conocida(hito[1]):
			continue
		if dentro.has_point(p) or es_meta:
			p = p.clamp(dentro.position, dentro.end)
			_icono(hito[0], p, hito[2], k)
			if abierto and hito[3] != "":
				draw_string_outline(fuente, p + Vector2(-90, 34), hito[3], HORIZONTAL_ALIGNMENT_CENTER, 180, 17, 6, Color(0, 0, 0, 0.85))
				draw_string(fuente, p + Vector2(-90, 34), hito[3], HORIZONTAL_ALIGNMENT_CENTER, 180, 17, Estilo.HUESO)
	if op.meta() != Vector2.ZERO and op.abierto:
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
	if dentro.has_point(yo):
		Trazo.lamina(self, PackedVector2Array([yo, yo + mira * 40.0 * k + ancho, yo + mira * 40.0 * k - ancho]), Color(1.0, 0.97, 0.84, 0.34))
		var flecha := PackedVector2Array([yo + d * 14.0 * k, yo - d * 9.0 * k + d.orthogonal() * 9.0 * k, yo - d * 4.0 * k, yo - d * 9.0 * k - d.orthogonal() * 9.0 * k])
		Trazo.lamina(self, PackedVector2Array([flecha[0], flecha[1], flecha[2]]), TINTA)
		Trazo.lamina(self, PackedVector2Array([flecha[0], flecha[2], flecha[3]]), TINTA)
		flecha.append(flecha[0])
		Trazo.quebrada(self, flecha, Color(0.95, 0.92, 0.80, 0.95), 2.0)
	if abierto:
		draw_string(fuente, Vector2(r.position.x, r.position.y - 24), "%s  ·  %.1fx" % [str(op.mundo.datos.nombre).to_upper(), _zoom_mapa], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Estilo.HUESO)
		_boton_mapa(_btn_cerrar, "CERRAR", Estilo.SODIO, 21)
		_boton_mapa(_btn_mas, "+", Estilo.HUESO, 30)
		_boton_mapa(_btn_menos, "-", Estilo.HUESO, 30)
		var x := r.position.x + 12.0
		var y := r.end.y + 40.0
		for dato: Array in [["mira", "Ir a mirar", Mision.MIRAR], ["rescata", "Rescatar", Mision.RESCATAR], ["cierra", "Cerrar", Mision.CERRAR], ["grieta", "Grieta", Estilo.VENENO], ["estacion", "Taller", Estilo.ROJO], ["puesto", "Puesto", Estilo.HUESO], ["horda", "Horda", color_horda]]:
			match dato[0]:
				"mira", "rescata", "cierra":
					draw_line(Vector2(x - 10, y), Vector2(x + 12, y), dato[2], 4.0)
				"horda":
					Trazo.disco(self, Vector2(x, y), 9.0, Color(dato[2], 0.90))
				_:
					_icono(dato[0], Vector2(x, y), dato[2], 1.1)
			draw_string(fuente, Vector2(x + 22, y + 7), dato[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Estilo.HUESO)
			x += 48.0 + fuente.get_string_size(dato[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
