# Lectura de combate: señal de ruido, silueta del tanque, objetivo, amenazas y radio.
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
	_objetivo.position = Vector2(_x + 4.0, 146.0)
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
	_radio = Estilo.texto("", 22, Estilo.HUESO)
	_radio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_radio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_radio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_radio.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fila.add_child(_radio)

func radio(mensaje: String, quien: String = "kern") -> void:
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
	_radio.visible_ratio = minf(1.0, _radio.visible_ratio + delta * 34.0 / maxf(1.0, _radio.text.length()))
	_placa.modulate.a = clampf(_resto, 0.0, 1.0)
	_objetivo.text = op.objetivo()
	_seguir_amenazas(delta)
	_sintonizar(delta)
	_ubicar(delta)
	_sacude = maxf(0.0, _sacude - delta * 3.0)
	for i in 4:
		_destello[i] = maxf(0.0, _destello[i] - delta * 3.0)
	queue_redraw()

# --- Señal de ruido ---

const MUESTRAS := 64
const PANEL := Vector2(330.0, 102.0)
const VENTANA := Rect2(16.0, 11.5, 256.0, 80.0)
var _onda := PackedFloat32Array()
var _oida := PackedByteArray()
var _tic := 0.0
var _pico := 0.0
var _ruido_antes := 0.0
var _oyen := false
var _escucha := 0.0

# La línea avanza como el papel de un receptor: quieta en silencio, salta con cada disparo.
func _sintonizar(delta: float) -> void:
	_pico = maxf(_pico * exp(-5.0 * delta), clampf((op.ruido - _ruido_antes) * 0.075, 0.0, 1.0))
	_ruido_antes = op.ruido
	_escucha -= delta
	if _escucha <= 0.0:
		_escucha = 0.2
		_oyen = op.manadas.te_oyen()
	_tic += delta
	while _tic > 0.03:
		_tic -= 0.03
		var fuerza := 0.03 + 0.62 * pow(op.ruido / 100.0, 1.25) + 0.6 * _pico
		if op.manadas.ritmo == 1 and op.fase < op.Fase.ASEDIO:
			# Antes de una oleada la señal tiembla sola: algo se acerca.
			fuerza += 0.16 * absf(sin(op.tiempo * 9.0))
		var signo := 1.0 if _onda.is_empty() or _onda[-1] < 0.0 else -1.0
		_onda.append(minf(fuerza, 1.0) * signo * randf_range(0.45, 1.0))
		_oida.append(1 if _oyen else 0)
		if _onda.size() > MUESTRAS:
			_onda.remove_at(0)
			_oida.remove_at(0)

func _dibujar_senal(fuente: Font) -> void:
	var p := Vector2(_x, 14.0)
	draw_texture_rect(Datos.arte("panel_senal"), Rect2(p, PANEL), false)
	var v := Rect2(p + VENTANA.position, VENTANA.size)
	var medio := v.get_center().y
	draw_line(Vector2(v.position.x + 4.0, medio), Vector2(v.end.x - 4.0, medio), Color(Estilo.HUESO, 0.10), 1.0)
	var paso := (v.size.x - 12.0) / (MUESTRAS - 1.0)
	for i in range(1, _onda.size()):
		var a := Vector2(v.position.x + 6.0 + (i - 1) * paso, medio + _onda[i - 1] * v.size.y * 0.44)
		var b := Vector2(v.position.x + 6.0 + i * paso, medio + _onda[i] * v.size.y * 0.44)
		var gasto := 0.35 + 0.65 * float(i) / MUESTRAS
		if _oida[i] == 1:
			draw_line(a, b, Color(Estilo.VENENO, 0.22 * gasto), 7.0)
			draw_line(a, b, Color(Estilo.VENENO, gasto), 2.4)
		else:
			draw_line(a, b, Color(Estilo.HUESO, 0.85 * gasto), 2.0)
	var letra := ("TE OYEN A %d m" if _oyen else "RUIDO HASTA %d m") % roundi(op.manadas.oido() / 25.0)
	_escribir(fuente, Vector2(_x + 6.0, 138.0), letra, 20, Estilo.VENENO if _oyen else Estilo.HUESO)
	# Botín que todavía puedes perder.
	var q := p + Vector2(PANEL.x + 14.0, 6.0)
	for dato: Array in [["i_chatarra", op.botin.chatarra], ["i_aleacion", op.botin.aleacion]]:
		var dibujo := Datos.arte(dato[0])
		draw_texture_rect(dibujo, Rect2(q, Vector2(44.0, 44.0 * dibujo.get_height() / dibujo.get_width())), false)
		_escribir(fuente, q + Vector2(52.0, 26.0), str(dato[1]), 22, Estilo.HUESO)
		q.y += 46.0

func _escribir(fuente: Font, p: Vector2, letra: String, tamano: int, color: Color, ancho: float = -1.0, como: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string_outline(fuente, p, letra, como, ancho, tamano, 6, Color(0, 0, 0, 0.75 * color.a))
	draw_string(fuente, p, letra, como, ancho, tamano, color)

# --- Silueta del tanque ---

const MARCO := Vector2(104.0, 124.0)
var _sacude := 0.0
var _destello := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])

func golpe(lado: int, fuerza: float) -> void:
	_sacude = minf(1.0, _sacude + 0.12 + fuerza * 0.02)
	_destello[lado] = 1.0

func _dibujar_silueta(fuente: Font, vida: float) -> void:
	var t: Node2D = op.tanque
	var p := Vector2(size.x - 216.0, 14.0)
	draw_texture_rect(Datos.arte("panel_silueta"), Rect2(p, MARCO), false)
	var c := p + Vector2(MARCO.x * 0.5, 64.0) + Vector2(randf_range(-6.0, 6.0), randf_range(-6.0, 6.0)) * _sacude
	var grave := smoothstep(0.55, 0.15, vida)
	var tinta := Color(1.9, 1.85, 1.65).lerp(Color(1.5, 0.52, 0.36), grave)
	if vida < 0.3:
		tinta = tinta.lerp(Color(0.6, 0.15, 0.1), 0.5 + 0.5 * sin(op.tiempo * 7.0))
	var k := 0.178
	draw_set_transform(c, -PI / 2.0, Vector2(k, k))
	draw_texture(t._casco, -t._casco.get_size() * 0.5, tinta)
	# Por debajo de un tercio la torreta se descuelga del anillo.
	var cae := smoothstep(0.34, 0.12, vida)
	draw_set_transform(c + Vector2(float(t.v.anillo[1]), -float(t.v.anillo[0])) * k + Vector2(5.0, 4.0) * cae, -PI / 2.0 + angle_difference(t.rumbo, t.torre) + 0.35 * cae, Vector2(k, k) * 0.9)
	draw_texture(t._torreta, -t._torreta.get_size() * 0.5 - Vector2(t.v.pivote[0], t.v.pivote[1]), tinta.darkened(0.12 + 0.4 * cae))
	# Cada lado se agrieta con los golpes que recibe.
	for i in 4:
		var d := Vector2.UP.rotated(i * PI / 2.0)
		var lejos := 40.0 if i % 2 == 0 else 21.0
		var dano: float = op.lados[i]
		draw_set_transform(c, 0.0, Vector2.ONE)
		if _destello[i] > 0.0:
			Trazo.halo(self, d * lejos, 26.0, Color(1.0, 0.35, 0.2, 0.8 * _destello[i]))
		if dano > 0.03:
			Trazo.halo(self, d * lejos, 20.0, Color(0.75, 0.16, 0.08, minf(0.75, dano)))
			for n in clampi(ceili(dano * 4.0), 1, 4):
				var x := (n - 1.5) * 8.0 * (1.0 if i % 2 == 0 else 1.8)
				var a := d * (lejos + 3.0) + d.orthogonal() * x
				var quiebre := PackedVector2Array([a, a - d * 8.0 + d.orthogonal() * 4.0, a - d * 13.0 - d.orthogonal() * 3.0, a - d * (17.0 + 9.0 * dano) + d.orthogonal() * 2.0])
				Trazo.quebrada(self, quiebre, Color(0.02, 0.02, 0.02, 0.95), 2.4)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_escribir(fuente, p + Vector2(0, MARCO.y + 22.0), "%d %%" % maxi(0, ceili(vida * 100.0)), 22, Estilo.HUESO.lerp(Color("d0604a"), grave), MARCO.x, HORIZONTAL_ALIGNMENT_CENTER)

# --- Rótulos que se teclean solos ---

var _rotulo := ""
var _escrito := 0.0
var _lugar := ""
var _mirar := 0.0

func anunciar(letra: String) -> void:
	_rotulo = letra
	_escrito = 0.0

func _ubicar(delta: float) -> void:
	_escrito += delta
	_mirar -= delta
	if _mirar > 0.0:
		return
	_mirar = 0.4
	for l: Array in op.mundo.datos.get("lugares", []):
		if Rect2(l[1], l[2], float(l[3]) - float(l[1]), float(l[4]) - float(l[2])).has_point(op.tanque.position):
			if str(l[0]) != _lugar:
				_lugar = str(l[0])
				anunciar(_lugar)
			return

func _dibujar_rotulo(fuente: Font) -> void:
	if _rotulo == "" or _escrito > 4.0:
		return
	var letras := int(_escrito * 26.0)
	var alfa := clampf((4.0 - _escrito) * 1.4, 0.0, 1.0)
	var ancho := fuente.get_string_size(_rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	var p := Vector2((size.x - ancho) * 0.5, size.y * 0.21)
	_escribir(fuente, p, _rotulo.left(letras) + ("_" if letras < _rotulo.length() or fposmod(_escrito, 0.5) < 0.25 else ""), 30, Color(Estilo.HUESO, alfa))

func _draw() -> void:
	var t: Node2D = op.tanque
	var fuente := ThemeDB.fallback_font
	_dibujar_senal(fuente)
	_dibujar_silueta(fuente, t.integridad / t.maxima)
	_dibujar_rotulo(fuente)
	var ajuste := "%s%s" % [Calidad.NIVELES[Calidad.nivel].nombre, " −%d" % Calidad.recorte if Calidad.recorte > 0 else ""]
	var datos := "Marea %d   Abatidos %d   %s   FPS %d" % [op.marea.cantidad, op.bajas, ajuste, Engine.get_frames_per_second()]
	draw_string(fuente, Vector2(48, size.y - 8), datos, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(Estilo.GRIS, 0.6))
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
	var tinta := Color(Estilo.SODIO, alfa)
	var filo := Color(0.02, 0.02, 0.02, alfa * 0.75)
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
		var color: Color = Estilo.VENENO_HONDO.lerp(Estilo.VENENO, 0.45 + 0.55 * cerca)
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
