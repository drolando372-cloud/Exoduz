# Minimapa táctico; al abrirlo se convierte en el Centro de Killstreaks (Sección 2.1 y 2.2):
# columna lateral con sprites reales de cada apoyo, anillo de rango efectivo centrado en el jugador,
# zoom táctil, selección exacta de punto (y dirección en A-10) y confirmación directa con IA GEM-1.
extends Control

const Brillos := preload("res://scripts/operacion/brillos.gd")
const LADO := 216.0
const VISTA := 4200.0
const METRO := 25.6
# UX-05: metros de ancho que se ven al abrir (centrado en el jugador) y con el zoom al máximo.
const ANCHO_ABRE := 320.0
const ANCHO_CERCA := 80.0
const Mision := preload("res://scripts/operacion/mision.gd")
const TINTA := Color(0.09, 0.08, 0.06)
const AMBAR := Color("d99b38")
const CREMA := Color("ece6d4")

# Catálogo oficial de apoyos desplegables desde el minimapa (Sección 2.2 · OBS-02).
# rango_m = 0.0 indica rango global (Todo el mapa).
const APOYOS_MAPA := [
	{"id": "uav", "nombre": "UAV Recon", "rango_m": 260.0, "radio_m": 90.0, "eta": 2.0, "orientable": false, "arte": "res://arte/apoyos/uav_recon.png", "atlas": false},
	{"id": "jammer", "nombre": "Domo EW", "rango_m": 140.0, "radio_m": 30.0, "eta": 2.0, "orientable": false, "arte": "res://arte/apoyos/jammer_zona.png", "atlas": false},
	{"id": "mq9", "nombre": "MQ-9 Reaper", "rango_m": 340.0, "radio_m": 95.0, "eta": 6.0, "orientable": false, "arte": "res://arte/apoyos/ucav_mq9_reaper.png", "atlas": false},
	{"id": "geran3", "nombre": "Salva Geran-3", "rango_m": 320.0, "radio_m": 20.0, "eta": 6.5, "orientable": false, "arte": "res://arte/apoyos/geran_3.png", "atlas": false},
	{"id": "artilleria", "nombre": "Artillería 155", "rango_m": 420.0, "radio_m": 38.0, "eta": 7.5, "orientable": false, "arte": "res://arte/apoyos/vfx_artilleria_4x4.jpg", "atlas": true},
	{"id": "a10", "nombre": "CAS A-10", "rango_m": 0.0, "radio_m": 25.0, "eta": 6.5, "orientable": true, "arte": "res://arte/alto_avion.png", "atlas": false},
	{"id": "cbu105", "nombre": "CBU-105", "rango_m": 0.0, "radio_m": 19.0, "eta": 6.5, "orientable": false, "arte": "res://arte/apoyos/cbu_105_racimo.png", "atlas": false},
	{"id": "fab500", "nombre": "FAB-500 JDAM", "rango_m": 0.0, "radio_m": 16.0, "eta": 7.5, "orientable": false, "arte": "res://arte/apoyos/fab_500.png", "atlas": false},
	{"id": "hipersonico", "nombre": "Hipersónico", "rango_m": 0.0, "radio_m": 22.0, "eta": 5.5, "orientable": false, "arte": "res://arte/apoyos/misil_hipersonico.png", "atlas": false},
	{"id": "fab3000", "nombre": "FAB-3000", "rango_m": 0.0, "radio_m": 37.5, "eta": 7.5, "orientable": false, "arte": "res://arte/apoyos/fab_3000.png", "atlas": false},
	{"id": "nuke", "nombre": "Nuclear 0.5 kT", "rango_m": 0.0, "radio_m": 95.0, "eta": 9.0, "orientable": false, "arte": "res://arte/apoyos/vfx_nuclear_4x4.jpg", "atlas": true}
]

var op: Node
var abierto := false
var _fondo: ColorRect
var _sombra: ColorRect
var _pintura: ShaderMaterial
var _plano: Image
var _textura: ImageTexture
var _desde := Vector2.ZERO
var _tramo := Vector2.ONE
var _papel: ColorRect
var _sucio := false
var _turno := 0
var _zoom_mapa := 1.0
var _centro_mapa := Vector2(0.5, 0.5)
var _toques := {}
var _pinza_dist := 0.0
var _pan_antes := Vector2.ZERO
var _toque_inicio := Vector2.ZERO
var _arrastro := false
var _btn_mas := Rect2()
var _btn_menos := Rect2()
var _btn_cerrar := Rect2()
var _btn_confirmar := Rect2()
var _btn_cancelar := Rect2()
var _botones_ks: Array[Dictionary] = []
var _tex_ks := {}
var _ks_sel := ""
var _ks_blanco := Vector2.INF
var _ks_dir := Vector2.RIGHT

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plano = op.mundo.plano()
	_textura = ImageTexture.create_from_image(_plano)
	_pintura = ShaderMaterial.new()
	_pintura.shader = load("res://scripts/operacion/mapa.gdshader")
	_pintura.set_shader_parameter("terreno", _textura)
	_pintura.set_shader_parameter("memoria", op.atmosfera.memoria)
	for ap: Dictionary in APOYOS_MAPA:
		var ruta: String = str(ap.arte)
		if ResourceLoader.exists(ruta):
			_tex_ks[str(ap.id)] = load(ruta)
	_sombra = ColorRect.new()
	_sombra.color = Color(0.02, 0.025, 0.03, 0.88)
	_sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sombra.show_behind_parent = true
	add_child(_sombra)
	_sombra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_papel = ColorRect.new()
	_papel.color = Color(0.03, 0.038, 0.036, 0.94)
	_papel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_papel.show_behind_parent = true
	add_child(_papel)
	_fondo = ColorRect.new()
	_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fondo.material = _pintura
	_fondo.show_behind_parent = true
	add_child(_fondo)

static func margen(nodo: Control) -> float:
	var ventana := Vector2(DisplayServer.window_get_size())
	var segura := DisplayServer.get_display_safe_area()
	var escala := nodo.get_viewport_rect().size.x / maxf(ventana.x, 1.0)
	return clampf(segura.position.x * escala, 24.0, 110.0)

func recuadro() -> Rect2:
	if abierto:
		var forma: Vector2 = op.atmosfera.zona.size
		var panel_der := 396.0
		var disp_x := maxf(300.0, size.x - panel_der - 56.0)
		var ajuste := minf(disp_x / forma.x, (size.y - 140.0) / forma.y)
		var ancho := forma.x * ajuste
		var alto := forma.y * ajuste
		var x0 := (size.x - panel_der - ancho) * 0.5 + 14.0
		var y0 := (size.y - alto) * 0.5 + 10.0
		return Rect2(Vector2(x0, y0), Vector2(ancho, alto))
	return Rect2(margen(self), 20.0, LADO, LADO)

func roto(o: Dictionary) -> void:
	if op.mundo.TINTAS.has(o.tipo):
		op.mundo.en_plano(_plano, o, op.mundo.CAMPO)
		_sucio = true

func _zoom_de(ancho_m: float) -> float:
	var zona: Rect2 = op.atmosfera.zona
	return maxf(1.0, zona.size.x / (ancho_m * METRO))

# Al abrirse, siempre de cerca y con el jugador en el centro.
func centrar() -> void:
	_limpiar_seleccion()
	var zona: Rect2 = op.atmosfera.zona
	_ajustar_vista(_zoom_de(ANCHO_ABRE), (op.tanque.position - zona.position) / zona.size)

func _ajustar_vista(nuevo_zoom: float, nuevo_centro: Vector2) -> void:
	_zoom_mapa = clampf(nuevo_zoom, 1.0, _zoom_de(ANCHO_CERCA))
	# Entero, el mapa no se mueve; de cerca se puede centrar hasta el borde mismo.
	var medio := 0.5 / _zoom_mapa * clampf((1.4 - _zoom_mapa) * 2.5, 0.0, 1.0)
	_centro_mapa = Vector2(clampf(nuevo_centro.x, medio, 1.0 - medio), clampf(nuevo_centro.y, medio, 1.0 - medio))

func _a_mundo(pos_pantalla: Vector2, r: Rect2) -> Vector2:
	var zona: Rect2 = op.atmosfera.zona
	var uv := (pos_pantalla - r.position) / r.size
	var norm := _desde + uv * _tramo
	return zona.position + norm * zona.size

func _ficha_ks(id_ks: String) -> Dictionary:
	for ap: Dictionary in APOYOS_MAPA:
		if str(ap.id) == id_ks:
			return ap
	return {}

func _disponible_ks(id_ks: String) -> bool:
	return bool(op.permite.get(id_ks, false))

func _carga_ks(id_ks: String) -> float:
	return op.carga_apoyo(id_ks)

func _resta_ks(id_ks: String) -> int:
	return op.resta_apoyo(id_ks)

func _manejar_toque_ui(pos: Vector2, r: Rect2) -> bool:
	if _btn_mas.has_point(pos):
		_ajustar_vista(_zoom_mapa * 1.35, _centro_mapa)
		queue_redraw()
		return true
	if _btn_menos.has_point(pos):
		_ajustar_vista(_zoom_mapa / 1.35, _centro_mapa)
		queue_redraw()
		return true
	if _btn_cerrar.has_point(pos):
		_limpiar_seleccion()
		op._ver_mapa()
		return true
	if _ks_sel != "" and _ks_blanco != Vector2.INF and _btn_confirmar.has_point(pos):
		var id_lanzar := _ks_sel
		var p_lanzar := _ks_blanco
		var d_lanzar := _ks_dir
		_limpiar_seleccion()
		op._ver_mapa()
		op.lanzar_killstreak_mapa(id_lanzar, p_lanzar, d_lanzar)
		return true
	if _ks_sel != "" and _btn_cancelar.has_point(pos):
		_limpiar_seleccion()
		queue_redraw()
		return true
	for bk: Dictionary in _botones_ks:
		var br: Rect2 = bk.rect as Rect2
		if br.has_point(pos):
			var id_k: String = str(bk.id)
			if _disponible_ks(id_k) and _carga_ks(id_k) >= 1.0:
				_ks_sel = id_k
				_ks_blanco = Vector2.INF
				_ks_dir = op.tanque.mira()
				queue_redraw()
			return true
	if r.has_point(pos) and _ks_sel != "":
		var mundo_p := _a_mundo(pos, r)
		var ficha := _ficha_ks(_ks_sel)
		var rango_m: float = float(ficha.get("rango_m", 0.0))
		if rango_m > 0.0 and mundo_p.distance_to(op.tanque.position) > rango_m * METRO:
			op.tablero.gem1("GEM-1: Coordenada fuera de rango efectivo.", 3)
			op.principal.sonido.gem1_voz("fuera_rango")
			queue_redraw()
			return true
		if bool(ficha.get("orientable", false)) and _ks_blanco != Vector2.INF and _ks_blanco.distance_to(mundo_p) > 80.0:
			_ks_dir = (_ks_blanco.direction_to(mundo_p)).normalized()
		else:
			_ks_blanco = mundo_p
			var v_dir: Vector2 = mundo_p - op.tanque.position
			_ks_dir = v_dir.normalized() if v_dir.length() > 10.0 else Vector2.RIGHT
		queue_redraw()
		return true
	return false

func _limpiar_seleccion() -> void:
	_ks_sel = ""
	_ks_blanco = Vector2.INF
	_toques.clear()
	_pinza_dist = 0.0
	_arrastro = false

func _input(event: InputEvent) -> void:
	if not abierto or op.panel.visible or op.terminado:
		_limpiar_seleccion()
		return
	var r := recuadro()
	if event is InputEventScreenTouch:
		var pos: Vector2 = event.position
		if event.pressed:
			if not r.has_point(pos):
				if _manejar_toque_ui(pos, r):
					get_viewport().set_input_as_handled()
				return
			_toques[event.index] = pos
			_toque_inicio = pos
			_arrastro = false
			if _toques.size() == 2:
				var ks := _toques.keys()
				_pinza_dist = (_toques[ks[0]] as Vector2).distance_to(_toques[ks[1]])
			elif _toques.size() == 1:
				_pan_antes = pos
			get_viewport().set_input_as_handled()
		else:
			var era_solo_un_dedo := _toques.size() == 1 and _toques.has(event.index)
			_toques.erase(event.index)
			if _toques.size() < 2:
				_pinza_dist = 0.0
			if _toques.size() == 1:
				var k: int = _toques.keys()[0]
				_pan_antes = _toques[k]
			if era_solo_un_dedo and not _arrastro and r.has_point(pos):
				if _manejar_toque_ui(pos, r):
					get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and _toques.has(event.index):
		_toques[event.index] = event.position
		if event.position.distance_to(_toque_inicio) > 14.0:
			_arrastro = true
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
		# El clic izquierdo llega también como toque (emulate_touch_from_mouse): atenderlo aquí lo duplicaba.
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and r.has_point(mpos):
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
	var zona: Rect2 = op.atmosfera.zona
	var r := recuadro()
	if abierto:
		_ajustar_vista(_zoom_mapa, _centro_mapa)
		_tramo = Vector2.ONE / _zoom_mapa
		_desde = _centro_mapa - _tramo * 0.5
		_btn_cerrar = Rect2(r.end.x - 134.0, r.position.y - 52.0, 134.0, 42.0)
		_btn_mas = Rect2(r.end.x - 62.0, r.end.y - 118.0, 48.0, 46.0)
		_btn_menos = Rect2(r.end.x - 62.0, r.end.y - 64.0, 48.0, 46.0)
		var sx: float = r.end.x + 20.0
		var sw_tot: float = minf(368.0, size.x - sx - 12.0)
		var col_w: float = (sw_tot - 10.0) * 0.5
		_botones_ks.clear()
		var idx_b := 0
		for ap: Dictionary in APOYOS_MAPA:
			var id_a: String = str(ap.id)
			if _disponible_ks(id_a):
				var col_i: int = idx_b % 2
				var row_i: int = idx_b / 2
				var bx: float = sx + col_i * (col_w + 10.0)
				var by: float = r.position.y + 28.0 + row_i * 68.0
				_botones_ks.append({"id": id_a, "ap": ap, "rect": Rect2(bx, by, col_w, 60.0)})
				idx_b += 1
		_btn_confirmar = Rect2(sx, r.end.y - 98.0, sw_tot, 46.0)
		_btn_cancelar = Rect2(sx, r.end.y - 44.0, sw_tot, 40.0)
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
	# Cuadrícula de 50 m de cerca y de 200 m cuando se ve mucho terreno.
	var ancho_m: float = zona.size.x * _tramo.x / METRO
	_pintura.set_shader_parameter("cuadro", Vector2.ONE * (50.0 if ancho_m < 700.0 else 200.0) * METRO / zona.size if abierto else Vector2.ZERO)
	var sobra := Vector2.ONE * (8.0 if abierto else 6.0)
	_papel.position = r.position - sobra
	_papel.size = r.size + sobra * 2.0
	queue_redraw()

func _punto(p: Vector2, r: Rect2) -> Vector2:
	var zona: Rect2 = op.atmosfera.zona
	return r.position + ((p - zona.position) / zona.size - _desde) / _tramo * r.size

func _escala_px(r: Rect2) -> float:
	var zona: Rect2 = op.atmosfera.zona
	return r.size.x / maxf(1.0, zona.size.x * _tramo.x)

func _icono(clave: String, p: Vector2, color: Color, k: float) -> void:
	match clave:
		"puesto":
			draw_rect(Rect2(p - Vector2(8, 8) * k, Vector2(16, 16) * k), Color(0.05, 0.06, 0.06, 0.95))
			draw_rect(Rect2(p - Vector2(8, 8) * k, Vector2(16, 16) * k), color, false, 2.2)
		"estacion":
			draw_rect(Rect2(p - Vector2(9, 9) * k, Vector2(18, 18) * k), Color(0.05, 0.06, 0.06, 0.95))
			draw_rect(Rect2(p - Vector2(9, 9) * k, Vector2(18, 18) * k), AMBAR, false, 2.2)
			draw_line(p - Vector2(5, 0) * k, p + Vector2(5, 0) * k, CREMA, 3.0 * k)
			draw_line(p - Vector2(0, 5) * k, p + Vector2(0, 5) * k, CREMA, 3.0 * k)

var _metales := {}
func _metal(cual: String, tinte: Color) -> StyleBoxTexture:
	var clave := [cual, tinte]
	if not _metales.has(clave):
		_metales[clave] = Estilo.kit(cual, true, tinte)
	return _metales[clave]

func _boton_mapa(rect: Rect2, texto: String, acento: Color, tam: int, lleno: bool = false) -> void:
	draw_style_box(_metal("ambar" if lleno else "acero", Color.WHITE), rect)
	var fuente := ThemeDB.fallback_font
	draw_string(fuente, rect.position + Vector2(0, rect.size.y * 0.5 + tam * 0.34), texto, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, tam, TINTA if lleno else CREMA)

func _dibujar_sidebar_ks(fuente: Font, r: Rect2) -> void:
	var sx: float = r.end.x + 20.0
	draw_string(fuente, Vector2(sx, r.position.y + 16.0), "APOYOS TÁCTICOS · GEM-1", HORIZONTAL_ALIGNMENT_LEFT, 368.0, 16, AMBAR)
	for bk: Dictionary in _botones_ks:
		var br: Rect2 = bk.rect as Rect2
		var id_k: String = str(bk.id)
		var ap: Dictionary = bk.ap as Dictionary
		var carga_k: float = _carga_ks(id_k)
		var listo: bool = carga_k >= 1.0
		var sel: bool = _ks_sel == id_k
		draw_style_box(_metal("acero", Color(1.75, 1.22, 0.58) if sel else Color.WHITE if listo else Color(0.62, 0.62, 0.62)), br)
		if not listo:
			draw_rect(Rect2(br.position.x + 12.0, br.end.y - 7.0, (br.size.x - 24.0) * carga_k, 3.0), AMBAR)
		var ir := Rect2(br.position + Vector2(9.0, 6.0), Vector2(46.0, 46.0))
		if _tex_ks.has(id_k):
			var tex: Texture2D = _tex_ks[id_k]
			var tinte_i: Color = Color.WHITE if listo else Color(0.45, 0.45, 0.45, 0.75)
			if bool(ap.atlas):
				var fw: float = tex.get_width() * 0.25
				var fh: float = tex.get_height() * 0.25
				draw_texture_rect_region(tex, ir.grow(-3.0), Rect2(fw, fh, fw, fh), tinte_i)
			else:
				# Entero y con su proporción: la CBU-105 es mucho más larga que ancha.
				var mide := Vector2(tex.get_size())
				mide *= 44.0 / maxf(mide.x, mide.y)
				draw_texture_rect(tex, Rect2(ir.get_center() - mide * 0.5, mide), false, tinte_i)
		draw_string(fuente, br.position + Vector2(60.0, 24.0), str(ap.nombre), HORIZONTAL_ALIGNMENT_LEFT, br.size.x - 61.0, 13, CREMA if listo else Color(CREMA, 0.55))
		var rango_txt := "GLOBAL" if float(ap.rango_m) <= 0.0 else ("%d m" % int(ap.rango_m))
		var est_txt := ("LISTO·%s" % rango_txt) if listo else ("REC %ds" % _resta_ks(id_k))
		draw_string(fuente, br.position + Vector2(60.0, 43.0), est_txt, HORIZONTAL_ALIGNMENT_LEFT, br.size.x - 61.0, 12, AMBAR if listo else Color(0.68, 0.68, 0.64, 0.85))
	if _ks_sel != "":
		var ficha := _ficha_ks(_ks_sel)
		if _ks_blanco == Vector2.INF:
			draw_string(fuente, Vector2(sx, r.end.y - 112.0), "Toque el objetivo dentro del rango", HORIZONTAL_ALIGNMENT_LEFT, 368.0, 13, CREMA)
		else:
			if bool(ficha.get("orientable", false)):
				draw_string(fuente, Vector2(sx, r.end.y - 112.0), "Toque otro punto para orientar barrido", HORIZONTAL_ALIGNMENT_LEFT, 368.0, 13, AMBAR)
			_boton_mapa(_btn_confirmar, "CONFIRMAR APOYO", AMBAR, 18, true)
		_boton_mapa(_btn_cancelar, "CANCELAR", Color(0.75, 0.72, 0.66), 15, false)

func _draw() -> void:
	var r := recuadro()
	var fuente := ThemeDB.fallback_font
	var k := 1.4 if abierto else 1.0
	var dentro := r.grow(-10.0)
	var esc_mapa: float = _escala_px(r)
	draw_rect(r, Color(AMBAR, 0.75), false, 2.0)
	if abierto:
		for lug: Variant in op.mundo.datos.get("lugares", []):
			if lug is Array and lug.size() >= 3:
				var p_lug := _punto(Vector2(float(lug[1]), float(lug[2])), r)
				if r.grow(-8.0).has_point(p_lug):
					var nom := str(lug[0]).to_upper()
					draw_string_outline(fuente, p_lug + Vector2(-110, 0), nom, HORIZONTAL_ALIGNMENT_CENTER, 220, 16, 4, Color(0.06, 0.05, 0.04, 0.82))
					draw_string(fuente, p_lug + Vector2(-110, 0), nom, HORIZONTAL_ALIGNMENT_CENTER, 220, 16, Color(0.96, 0.90, 0.74, 0.90))
	# Anillos activos de UAV Recon (90 m) y Domo EW (30 m) visibles en tiempo real en el minimapa.
	if op.aviacion != null:
		for uav_z: Dictionary in op.aviacion._uavs_activos:
			if bool(uav_z.get("en_orbita", false)):
				var pu_z := _punto(uav_z.centro as Vector2, r)
				if dentro.grow(80.0).has_point(pu_z):
					var rad_u: float = maxf(8.0, float(uav_z.radio) * esc_mapa)
					Trazo.disco(self, pu_z, rad_u, Color(AMBAR, 0.08))
					Trazo.arco(self, pu_z, rad_u, 0.0, TAU, Color(AMBAR, 0.65), 1.8)
		for jam_z: Dictionary in op.aviacion._jammers_activos:
			if bool(jam_z.get("activo", false)):
				var pj_z := _punto(jam_z.p as Vector2, r)
				if dentro.grow(60.0).has_point(pj_z):
					var rad_j: float = maxf(6.0, float(jam_z.radio) * esc_mapa)
					Trazo.disco(self, pj_z, rad_j, Color(0.35, 0.78, 0.88, 0.14))
					Trazo.arco(self, pj_z, rad_j, 0.0, TAU, Color(0.45, 0.86, 0.95, 0.82), 2.0)
	# Unidades aliadas y enemigas reales visibles en el minimapa táctico.
	for u: Node2D in op.unidades.lista:
		if not is_instance_valid(u) or u.caido or u.agoniza >= 0.0:
			continue
		var pu := _punto(u.position, r)
		if u.bando == "enemigo":
			if not op.enemigo_detectado(u):
				continue
			if not abierto and not dentro.has_point(pu):
				# Fuera del recuadro: una muesca en el borde, hacia donde está.
				var c_r: Vector2 = r.get_center()
				var v_r: Vector2 = pu - c_r
				var al_borde: float = dentro.size.x * 0.5 / maxf(absf(v_r.x), absf(v_r.y))
				draw_rect(Rect2(c_r + v_r * al_borde - Vector2.ONE * 2.0, Vector2.ONE * 4.0), Color(0.92, 0.24, 0.16, 0.60))
		if dentro.has_point(pu):
			if u.bando == "enemigo":
				var tam_e := 7.8 * (1.25 if abierto else 0.95)
				var revelado: bool = op.aviacion != null and op.aviacion.en_zona_uav(u.position)
				draw_rect(Rect2(pu - Vector2.ONE * tam_e * 0.5, Vector2.ONE * tam_e), Color(1.0, 0.58, 0.16, 0.98) if revelado else Color(0.92, 0.24, 0.16, 0.92))
				draw_rect(Rect2(pu - Vector2.ONE * tam_e * 0.5, Vector2.ONE * tam_e), Color(0.05, 0.03, 0.02, 0.85), false, 1.3)
			else:
				Trazo.disco(self, pu, 4.5 * k, Color(0.45, 0.76, 0.96, 0.92))
	# ARCA y LEVIATHAN: rombo grande, porque no son un blanco de suelo.
	if op.horda != null:
		for g: Dictionary in op.horda.en_el_aire():
			var pg := _punto(g.p as Vector2, r)
			if dentro.has_point(pg):
				var w := 9.0 * k
				var rombo := PackedVector2Array([pg + Vector2(0, -w), pg + Vector2(w, 0), pg + Vector2(0, w), pg + Vector2(-w, 0), pg + Vector2(0, -w)])
				Trazo.quebrada(self, rombo, Color("d94336"), 2.6)
	for hito: Array in op.hitos():
		var p := _punto(hito[1], r)
		if dentro.has_point(p):
			_icono(hito[0], p, hito[2], k)
	for t: Node2D in op.escuadra:
		var aqui := _punto(t.position, r)
		if t != op.tanque and dentro.has_point(aqui):
			Trazo.disco(self, aqui, 6.5 * k, Color(0, 0, 0, 0.9))
			Trazo.disco(self, aqui, 4.5 * k, Estilo.ROJO if t.caido else Estilo.HUESO)
	var yo := _punto(op.tanque.position, r)
	var d: Vector2 = op.tanque.frente()
	var mira: Vector2 = op.tanque.mira()
	var ancho := mira.orthogonal() * 12.0 * k
	if dentro.has_point(yo):
		Trazo.lamina(self, PackedVector2Array([yo, yo + mira * 40.0 * k + ancho, yo + mira * 40.0 * k - ancho]), Color(1.0, 0.97, 0.84, 0.34))
		var flecha := PackedVector2Array([yo + d * 14.0 * k, yo - d * 9.0 * k + d.orthogonal() * 9.0 * k, yo - d * 4.0 * k, yo - d * 9.0 * k - d.orthogonal() * 9.0 * k])
		Trazo.lamina(self, PackedVector2Array([flecha[0], flecha[1], flecha[2]]), AMBAR)
		Trazo.lamina(self, PackedVector2Array([flecha[0], flecha[2], flecha[3]]), AMBAR)
		flecha.append(flecha[0])
		Trazo.quebrada(self, flecha, Color(0.02, 0.03, 0.03, 0.95), 2.0)
	if abierto:
		# Anillo de rango efectivo centrado en el jugador cuando hay un killstreak seleccionado.
		if _ks_sel != "":
			var ficha := _ficha_ks(_ks_sel)
			var rango_m: float = float(ficha.get("rango_m", 0.0))
			var esc_px: float = esc_mapa
			if rango_m > 0.0:
				var rad_px: float = rango_m * METRO * esc_px
				Trazo.disco(self, yo, rad_px, Color(AMBAR, 0.09))
				Trazo.arco(self, yo, rad_px, 0.0, TAU, Color(AMBAR, 0.88), 2.8)
			else:
				draw_rect(r.grow(-2.0), Color(AMBAR, 0.85), false, 3.2)
			if _ks_blanco != Vector2.INF:
				var pb := _punto(_ks_blanco, r)
				if r.has_point(pb):
					if bool(ficha.get("orientable", false)):
						var largo_s: float = 50.0 * METRO * esc_px * 0.5
						var ancho_s: float = 12.0 * METRO * esc_px * 0.5
						var ort := _ks_dir.orthogonal()
						var franja := PackedVector2Array([
							pb - _ks_dir * largo_s - ort * ancho_s,
							pb + _ks_dir * largo_s - ort * ancho_s,
							pb + _ks_dir * largo_s + ort * ancho_s,
							pb - _ks_dir * largo_s + ort * ancho_s,
							pb - _ks_dir * largo_s - ort * ancho_s
						])
						Trazo.quebrada(self, franja, Color(1.0, 0.42, 0.22, 0.95), 3.0)
						draw_line(pb - _ks_dir * largo_s, pb + _ks_dir * (largo_s + 18.0), AMBAR, 3.0)
					else:
						var rad_ef: float = float(ficha.get("radio_m", 20.0)) * METRO * esc_px
						Trazo.disco(self, pb, maxf(8.0, rad_ef), Color(1.0, 0.35, 0.18, 0.22))
						Trazo.arco(self, pb, maxf(8.0, rad_ef), 0.0, TAU, Color(1.0, 0.45, 0.22, 0.95), 2.4)
					draw_line(pb - Vector2(12, 0), pb + Vector2(12, 0), CREMA, 2.2)
					draw_line(pb - Vector2(0, 12), pb + Vector2(0, 12), CREMA, 2.2)
		draw_string(fuente, Vector2(r.position.x, r.position.y - 16), "CENTRO TÁCTICO · %d m" % roundi(op.atmosfera.zona.size.x * _tramo.x / METRO), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, CREMA)
		_boton_mapa(_btn_cerrar, "CERRAR", AMBAR, 18)
		_boton_mapa(_btn_mas, "+", CREMA, 28)
		_boton_mapa(_btn_menos, "-", CREMA, 28)
		_dibujar_sidebar_ks(fuente, r)
