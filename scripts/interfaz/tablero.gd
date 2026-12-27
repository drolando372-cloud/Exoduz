# Lectura de combate: integridad, ruido, objetivo, avance y radio.
extends Control

const Mapa := preload("res://scripts/interfaz/mapa.gd")
var op: Node
var _x := 240.0
var _radio: Label
var _placa: PanelContainer
var _retrato: TextureRect
var _objetivo: Label
var _resto := 0.0
var _alerta := 0.0
var _peligro := Vector2.ZERO
var _garras := {}
var _rumbo := Vector2.RIGHT

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objetivo = Estilo.texto("", 23)
	_x = Mapa.margen(self) + Mapa.LADO + 20.0
	_objetivo.position = Vector2(_x, 66)
	add_child(_objetivo)
	_placa = PanelContainer.new()
	var caja := Estilo.caja(Color(0.03, 0.04, 0.04, 0.78), Color(Estilo.GRIS, 0.35), 1)
	caja.set_content_margin_all(7)
	_placa.add_theme_stylebox_override("panel", caja)
	_placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_placa)
	_placa.anchor_left = 0.25
	_placa.anchor_right = 0.73
	_placa.anchor_top = 1.0
	_placa.anchor_bottom = 1.0
	_placa.offset_top = -122.0
	_placa.offset_bottom = -32.0
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 14)
	_placa.add_child(fila)
	_retrato = TextureRect.new()
	_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_retrato.custom_minimum_size = Vector2(76, 76)
	fila.add_child(_retrato)
	_radio = Estilo.texto("", 22, Color("b9d3c4"))
	_radio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_radio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_radio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_radio.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fila.add_child(_radio)

func radio(mensaje: String, quien: String = "control") -> void:
	_retrato.texture = Datos.arte("retrato_" + quien)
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
	_placa.modulate.a = clampf(_resto, 0.0, 1.0)
	_objetivo.text = op.objetivo()
	_seguir_amenazas(delta)
	queue_redraw()

func _barra(donde: Vector2, ancho: float, valor: float, color: Color, nombre: String) -> void:
	draw_rect(Rect2(donde, Vector2(ancho, 16)), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(donde + Vector2(2, 2), Vector2((ancho - 4.0) * clampf(valor, 0.0, 1.0), 12)), color)
	draw_string(ThemeDB.fallback_font, donde + Vector2(0, -5), nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Estilo.HUESO)

func _draw() -> void:
	var t: Node2D = op.tanque
	var vida: float = t.integridad / t.maxima
	var fuente := ThemeDB.fallback_font
	draw_rect(Rect2(_x - 10.0, 18.0, 640.0, 80.0), Color(0.03, 0.04, 0.04, 0.42))
	_barra(Vector2(_x, 40), 260, vida, Estilo.ROJO if vida < 0.3 else Color("8fa36a"), "INTEGRIDAD %d" % maxi(0, ceili(t.integridad)))
	_barra(Vector2(_x + 282.0, 40), 150, op.ruido / 100.0, Estilo.SODIO, "RUIDO · te oyen a %d m" % roundi(op.manadas.oido() / 25.0))
	if op.fase != op.Fase.CALMA:
		var estado: Array = [["CALMA", Color("8fb7a6")], ["ALGO SE ACERCA", Estilo.SODIO], ["OLEADA", Estilo.ROJO]][op.manadas.ritmo if op.fase < op.Fase.ASEDIO else 2]
		draw_string(fuente, Vector2(_x + 454.0, 55), estado[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, estado[1])
	var ajuste := "%s%s" % [Calidad.NIVELES[Calidad.nivel].nombre, " −%d" % Calidad.recorte if Calidad.recorte > 0 else ""]
	var datos := "Marea %d   Abatidos %d   Sin asegurar: %d cr, %d al   %s   FPS %d" % [op.marea.cantidad, op.bajas, op.botin.creditos, op.botin.aleacion, ajuste, Engine.get_frames_per_second()]
	draw_string(fuente, Vector2(48, size.y - 8), datos, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Estilo.GRIS)
	# Cinta de la ametralladora.
	var bajo: Vector2 = op.en_pantalla(t.position) + Vector2(-46, 128.0 * op.zoom)
	var llena: float = t.cinta / float(t.v.mg_cinta) if t.recarga_mg <= 0.0 else 1.0 - t.recarga_mg / t.v.mg_recarga
	draw_rect(Rect2(bajo, Vector2(92, 5)), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(bajo, Vector2(92.0 * llena, 5)), Color(Estilo.HUESO if t.recarga_mg <= 0.0 else Estilo.ROJO, 0.75))
	_dibujar_amenazas()
	_dibujar_flecha()

# Flecha que sigue el camino real, no la línea recta.
func _dibujar_flecha() -> void:
	var t: Node2D = op.tanque
	if op.guia.senda.size() < 2 or op.guia.largo < 560.0:
		return
	var dato: Array = op.guia.punto(210.0)
	if dato.is_empty():
		return
	var hacia: Vector2 = (dato[0] - t.position).normalized()
	_rumbo = _rumbo.slerp(hacia, 0.16).normalized() if _rumbo.dot(hacia) > -0.98 else hacia
	var d := _rumbo
	var centro: Vector2 = op.en_pantalla(t.position)
	var r: float = 262.0 * op.zoom
	# Si la mira pasa por ahí, la marca se aparta a un segundo plano.
	var junto: float = (centro + d * r).distance_to(op.en_pantalla(t.position + op.punteria))
	var alfa := 0.3 if op.sin_apuntar < 1.0 and junto < 90.0 else 0.85
	# Marca de brújula grabada: un tramo de limbo, tres rayas y un índice pequeño.
	var a := d.angle()
	var tinta := Color(Estilo.RUTA, alfa)
	var filo := Color(0.02, 0.03, 0.02, alfa * 0.75)
	Trazo.arco(self, centro, r, a - 0.20, a + 0.20, filo, 7.0)
	Trazo.arco(self, centro, r, a - 0.20, a + 0.20, tinta, 3.0)
	for lado: float in [-0.20, 0.20]:
		var e := Vector2.from_angle(a + lado)
		draw_line(centro + e * (r - 9.0), centro + e * (r + 1.0), tinta, 3.0)
	var punta := centro + d * (r + 24.0)
	var n := d.orthogonal()
	Trazo.lamina(self, PackedVector2Array([punta + d * 5.0, punta - d * 21.0 + n * 16.0, punta - d * 21.0 - n * 16.0]), filo)
	Trazo.lamina(self, PackedVector2Array([punta, punta - d * 18.0 + n * 12.0, punta - d * 18.0 - n * 12.0]), tinta)
	var letra := "%d m" % roundi(op.guia.largo / 25.0)
	var sitio := centro + d * (r + 46.0) + Vector2(-50, 7)
	draw_string_outline(ThemeDB.fallback_font, sitio, letra, HORIZONTAL_ALIGNMENT_CENTER, 100, 19, 6, filo)
	draw_string(ThemeDB.fallback_font, sitio, letra, HORIZONTAL_ALIGNMENT_CENTER, 100, 19, tinta)

# --- Amenazas fuera de la vista ---

func _seguir_amenazas(delta: float) -> void:
	var tanque: Vector2 = op.tanque.position
	var ahora := {}
	var marea: Node = op.marea
	for g in marea.MANADAS:
		if marea.vivos[g] < 14 or (marea.modo[g] != marea.ATACA and marea.modo[g] != marea.RODEA):
			continue
		var donde: Vector2 = marea.centro[g]
		var lejos := tanque.distance_to(donde)
		if lejos < 330.0 or lejos > 2300.0 or (op.vista.grow(-90.0).has_point(donde) and op.atmosfera.ve(donde)):
			continue
		ahora[g] = [donde, lejos, marea.vivos[g], false]
	if _alerta > 0.0:
		ahora[-1] = [_peligro, tanque.distance_to(_peligro), 260, true]
	for clave: int in ahora:
		var dato: Array = ahora[clave]
		var rumbo: float = (dato[0] - tanque).angle()
		if not _garras.has(clave):
			_garras[clave] = {"a": rumbo, "f": 0.0, "t": 0.0}
		var garra: Dictionary = _garras[clave]
		garra.a = lerp_angle(garra.a, rumbo, minf(1.0, 7.0 * delta))
		garra.f = move_toward(garra.f, 1.0, delta * 2.6)
		garra.t += delta
		garra.d = dato[1]
		garra.n = dato[2]
		garra.aviso = dato[3]
	for clave: int in _garras.keys():
		if not ahora.has(clave):
			_garras[clave].f -= delta * 2.0
			if _garras[clave].f <= 0.0:
				_garras.erase(clave)

func _dibujar_amenazas() -> void:
	var centro: Vector2 = op.en_pantalla(op.tanque.position)
	var orden := _garras.values()
	orden.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.n) / float(a.d) > float(b.n) / float(b.d))
	var puestas: Array[float] = []
	for garra: Dictionary in orden:
		var tapada := false
		for otra in puestas:
			if absf(angle_difference(otra, garra.a)) < 0.42:
				tapada = true
		if tapada or puestas.size() >= 5:
			continue
		puestas.append(garra.a)
		var cerca := clampf(1.0 - (float(garra.d) - 350.0) / 1500.0, 0.0, 1.0)
		var ancho := lerpf(0.17, 0.42, clampf(float(garra.n) / 420.0, 0.0, 1.0))
		var color: Color = Estilo.SODIO if garra.aviso else Color("8f8aa8").lerp(Color("b23a66"), 0.25 + 0.75 * cerca)
		# Entra desde cerca del tanque y se asienta en el borde, latiendo.
		var entra := ease(float(garra.f), 0.35)
		var radio := lerpf(size.y * 0.20, size.y * 0.375, entra)
		var latido := pow(absf(sin(float(garra.t) * lerpf(2.6, 5.2, cerca))), 4.0)
		var alfa := float(garra.f) * (0.42 + 0.38 * latido)
		_garra(centro, radio, garra.a, ancho, 13.0 + 20.0 * cerca + 7.0 * latido, Color(color, alfa))
		var eco := fposmod(float(garra.t) * 0.75, 1.0)
		_garra(centro, radio + 12.0 + eco * 46.0, garra.a, ancho * (0.92 - eco * 0.3), 7.0, Color(color, float(garra.f) * 0.45 * (1.0 - eco)))
		var punta := centro + Vector2.from_angle(garra.a) * (radio - 20.0)
		draw_string(ThemeDB.fallback_font, punta + Vector2(-40, 6), "%d m" % roundi(float(garra.d) / 25.0), HORIZONTAL_ALIGNMENT_CENTER, 80, 16, Color(Estilo.HUESO, float(garra.f) * 0.9))

# Media luna afilada con el borde interior encendido.
func _garra(centro: Vector2, radio: float, rumbo: float, ancho: float, grosor: float, color: Color) -> void:
	var puntos := PackedVector2Array()
	var colores := PackedColorArray()
	var indices := PackedInt32Array()
	for i in 17:
		var u := i / 8.0 - 1.0
		var perfil := pow(1.0 - u * u, 1.4)
		var d := Vector2.from_angle(rumbo + u * ancho)
		puntos.append(centro + d * (radio - 2.0 * perfil))
		puntos.append(centro + d * (radio + grosor * 0.35 * perfil))
		puntos.append(centro + d * (radio + grosor * perfil + 0.5))
		colores.append(Color(color, color.a * 0.25 * perfil))
		colores.append(Color(color, color.a * perfil))
		colores.append(Color(color, 0.0))
		if i > 0:
			for j in 2:
				var a := (i - 1) * 3 + j
				indices.append_array(PackedInt32Array([a, a + 1, a + 3, a + 1, a + 4, a + 3]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, puntos, colores)
