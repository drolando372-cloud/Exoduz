# Lectura de combate: vida, botín, bajas, objetivo, amenazas y radio.
extends Control

const Mapa := preload("res://scripts/interfaz/mapa.gd")
var op: Node
var _x := 240.0
var _radio: Label
var _pista: Label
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
	_objetivo = Estilo.texto("", 21)
	_x = Mapa.margen(self) + Mapa.LADO + 20.0
	_objetivo.position = Vector2(_x + 4.0, 20.0)
	add_child(_objetivo)
	_panel_gem1 = PanelGem1.new()
	_panel_gem1.sonido = op.principal.sonido
	# 40 px por debajo del título del modo.
	_panel_gem1.position = Vector2(_x + 2.0, 60.0)
	add_child(_panel_gem1)
	_placa = PanelContainer.new()
	_placa.visible = false
	var caja := Estilo.kit("panel", true)
	caja.set_content_margin_all(12)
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
	_retrato.draw.connect(_interferir)
	var letras := VBoxContainer.new()
	letras.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	letras.add_theme_constant_override("separation", 0)
	fila.add_child(letras)
	_quien = Estilo.texto("", 17, Estilo.SODIO)
	letras.add_child(_quien)
	_radio = Estilo.texto("", 22, Estilo.HUESO)
	_radio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_radio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_radio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_radio.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	letras.add_child(_radio)
	_pista = Estilo.texto("2 toques:\nsaltar", 15, Estilo.GRIS)
	_pista.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_pista.size_flags_vertical = Control.SIZE_SHRINK_END
	fila.add_child(_pista)

# Quién habla: indicativos militares neutrales (sin personajes ni retratos del prototipo anterior).
const VOCES := {
	"wilk": "CONDUCTOR", "acosta": "ARTILLERO", "mori": "COMUNICACIONES", "comandante": "COMANDANTE", "nora": "LOGÍSTICA", "kern": "ENLACE TÉCNICO",
	"control": "MANDO TÁCTICO", "operador": "OPERADOR", "operadora": "OPERADORA", "conductor": "CONDUCTOR", "piloto": "PILOTO · APOYO AÉREO", "halcon": "APOYO AÉREO", "tina": "CIVIL", "tina_puerta": "CIVIL", "andres": "CIVIL", "marisol": "TRANSPORTE", "ruiz": "JEFE DE PELOTÓN",
	"ibarra": "SANIDAD", "vega": "ESCOLTA", "radio": "RADIO", "sargento": "SARGENTO", "blindado": "BLINDADO DOS", "soldado": "SOLDADO", "pena": "INFANTERÍA", "chofer": "CHOFER", "hombre": "TESTIGO"}
const LEJOS := ["pena", "conductor", "piloto", "kern", "control", "tina", "tina_puerta", "marisol", "ruiz", "ibarra", "andres"]
const MARCADOS := ["wilk", "acosta", "mori"]
const SIN_RETRATO_VIEJO := ["wilk", "acosta", "mori", "control", "voss", "nora", "kern"]
var marcados := false
var _quien: Label
# Señal cortada: la cara se queda quieta y nadie dice qué pasó.
var _congelada := 0.0
var _al_aire := ""

func cortar(segundos: float = 3.5) -> void:
	_congelada = segundos
	_resto = maxf(_resto, segundos)
	op.sonido("radio", 0.0, 0.5)

func _interferir() -> void:
	if not _al_aire in LEJOS:
		return
	var t := _retrato.size
	for i in range(0, int(t.y), 4):
		_retrato.draw_rect(Rect2(0, i, t.x, 1.5), Color(0, 0, 0, 0.22))
	# Cuanto más espesa la niebla, más se rompe la imagen.
	var rota: float = 0.9 if _congelada > 0.0 else clampf(op.espesor - 0.55, 0.08, 0.8)
	for i in 6:
		if randf() < rota * 0.5:
			var y := randf() * t.y
			_retrato.draw_rect(Rect2(0, y, t.x, randf_range(1.0, 7.0)), Color(0.72, 0.80, 0.82, randf_range(0.08, 0.35)))
	_retrato.draw_rect(Rect2(Vector2.ZERO, t), Color(Estilo.SODIO, 0.55), false, 2.0)

func _poner_cara(quien: String) -> void:
	_al_aire = quien
	var bloqueado: bool = quien in SIN_RETRATO_VIEJO
	var cara := quien + "_despues" if marcados and quien in MARCADOS else quien
	_retrato.visible = (not bloqueado) and ResourceLoader.exists("res://arte/retrato_%s.png" % cara)
	if _retrato.visible:
		_retrato.texture = Datos.arte("retrato_" + cara)
	var lejos := quien in LEJOS
	_retrato.custom_minimum_size = Vector2(142, 156) if lejos else Vector2(84, 92)
	_retrato.modulate = Color(0.86, 0.95, 1.0) if lejos else Color.WHITE
	_quien.text = VOCES.get(quien, "")
	_quien.visible = _quien.text != ""

# Los mensajes hacen cola: cada uno se queda lo que se tarda en leerlo.
var _cola: Array[Array] = []

func radio(mensaje: String, _quien: String = "control", _del_guion: bool = false) -> void:
	if mensaje.begins_with("GEM-1:"):
		gem1(mensaje, 2)

# La misión pasó a otra cosa: lo que el guion aún no dijo ya no viene al caso, y lo que está
# diciendo se corta. Los avisos de la partida se quedan.
func cambiar_tema() -> void:
	_cola = _cola.filter(func(dato: Array) -> bool: return not dato[2])
	if _del_guion and _resto > 0.5:
		_resto = 0.5
		# No se oyó entera: no cuenta como escuchada.
		_actual = ""

func hablando() -> bool:
	return not _cola.is_empty() or _resto > 0.35

# Doble toque sobre un diálogo que ya escuchaste: lo salta. En una escena salta también lo
# que quede de ella, hasta la primera frase nueva.
const DOBLE := 0.45
var saltando := false
# Se pidió saltar la escena entera: nadie habla ni espera hasta que termine.
var salta_todo := false
var _actual := ""
var _del_guion := false
var _oido := false
var _toque := -INF

func _marca(mensaje: String) -> String:
	return str(mensaje.hash())

func _input(evento: InputEvent) -> void:
	if not (evento is InputEventScreenTouch and evento.pressed) or _resto <= 0.0 or op.terminado or op.detenido():
		return
	if not _placa.get_global_rect().grow(12.0).has_point(evento.position):
		return
	get_viewport().set_input_as_handled()
	var ahora := Time.get_ticks_msec() / 1000.0
	if ahora - _toque > DOBLE:
		_toque = ahora
		return
	_toque = -INF
	if _oido:
		_saltar()

func _saltar() -> void:
	op.sonido("toque")
	_resto = 0.0
	saltando = op.escena
	while not _cola.is_empty() and _escuchado(_cola[0][0]):
		_cola.pop_front()

func _escuchado(mensaje: String) -> bool:
	return op.principal.datos.oidos.has(_marca(mensaje))

# La frase se da por escuchada cuando terminó de sonar entera.
func _anotar() -> void:
	if _actual != "" and _resto <= 0.35:
		if not _oido:
			op.principal.datos.oidos[_marca(_actual)] = 1
			Guardado.guardar(op.principal.datos)
		_actual = ""

func _atender() -> void:
	if salta_todo:
		_cola.clear()
		_resto = 0.0
		_actual = ""
		return
	_anotar()
	if not op.escena:
		saltando = false
	if _resto > 0.0 or _cola.is_empty():
		return
	var dato: Array = _cola.pop_front()
	_oido = _escuchado(dato[0])
	if saltando and _oido:
		return
	saltando = false
	_actual = dato[0]
	_del_guion = dato[2]
	_pista.visible = _oido
	_poner_cara(str(dato[1]))
	_radio.text = dato[0]
	_radio.add_theme_font_size_override("font_size", 27 if int(op.principal.datos.letra) == 1 else 22)
	_medir()
	_radio.visible_ratio = 0.0
	_resto = 1.9 + str(dato[0]).length() * 0.052
	op.sonido("radio", -3.0)

# La caja crece hacia arriba lo que pida el texto: con letra grande tampoco se corta.
func _medir() -> void:
	var letra := _radio.get_theme_font_size("font_size")
	var ancho := size.x * (_placa.anchor_right - _placa.anchor_left) - 14.0 - (_retrato.custom_minimum_size.x + 14.0 if _retrato.visible else 0.0) - (110.0 if _pista.visible else 0.0)
	var alto := ThemeDB.fallback_font.get_multiline_string_size(_radio.text, HORIZONTAL_ALIGNMENT_LEFT, ancho, letra).y
	var renglones := ceilf(alto / (letra * 1.2))
	_radio.custom_minimum_size.y = renglones * (letra * 1.42)
	_placa.offset_top = _placa.offset_bottom - maxf(_retrato.custom_minimum_size.y if _retrato.visible else 0.0, _radio.custom_minimum_size.y + (26.0 if _quien.visible else 0.0)) - 16.0

func alertar(donde: Vector2) -> void:
	_alerta = 4.5
	_peligro = donde

func _process(delta: float) -> void:
	_alerta -= delta
	_resto -= delta
	_atender()
	_retrato.queue_redraw()
	_congelada -= delta
	if _congelada > 0.0:
		_retrato.modulate = Color(0.45, 0.48, 0.50)
	_radio.visible_ratio = minf(1.0, _radio.visible_ratio + delta * 42.0 / maxf(1.0, _radio.text.length()))
	_placa.modulate.a = clampf(_resto / 0.25, 0.0, 1.0)
	_objetivo.text = op.objetivo()
	_objetivo.add_theme_color_override("font_color", Estilo.HUESO.lerp(op.mision.tinte(), 0.55))
	_seguir_amenazas(delta)
	_ubicar(delta)
	_sacude = maxf(0.0, _sacude - delta * 3.0)
	for i in 4:
		_destello[i] = maxf(0.0, _destello[i] - delta * 3.0)
	queue_redraw()

# --- Parte de guerra: vida, botín y lo que ya mataste ---

const ALTO := 96.0
# Icono de cada criatura; solo aparece después de matar al primero.
const CONTADAS := [["rastrero", "i_rastrero"], ["coloso", "i_coloso"]]
var _ancho := 0.0
var _sacude := 0.0
var _destello := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _sube := {}

func golpe(lado: int, fuerza: float) -> void:
	_sacude = minf(1.0, _sacude + 0.12 + fuerza * 0.02)
	_destello[lado] = 1.0

# Marco metálico estirado: las esquinas conservan sus tornillos.
func _marco(p: Vector2, ancho: float) -> void:
	var placa := Datos.arte("panel_senal")
	var k := placa.get_height() / ALTO
	var e := 40.0
	draw_texture_rect_region(placa, Rect2(p, Vector2(e, ALTO)), Rect2(0, 0, e * k, placa.get_height()))
	draw_texture_rect_region(placa, Rect2(p + Vector2(e, 0), Vector2(ancho - e * 2.0, ALTO)), Rect2(e * k, 0, 260.0, placa.get_height()))
	draw_texture_rect_region(placa, Rect2(p + Vector2(ancho - e, 0), Vector2(e, ALTO)), Rect2(placa.get_width() - e * k, 0, e * k, placa.get_height()))

func _dato(fuente: Font, clave: String, icono: String, p: Vector2, valor: int, lado: float) -> void:
	# La cifra da un salto cada vez que cambia.
	var antes: Array = _sube.get(clave, [valor, 0.0])
	if valor != antes[0]:
		antes = [valor, 1.0]
	antes[1] = maxf(0.0, antes[1] - get_process_delta_time() * 3.0)
	_sube[clave] = antes
	var dibujo := Datos.arte(icono)
	var t := Vector2(lado, lado * dibujo.get_height() / dibujo.get_width())
	draw_texture_rect(dibujo, Rect2(p + Vector2(0, -t.y * 0.5), t), false)
	_escribir(fuente, p + Vector2(lado + 9.0, 8.0), str(valor), 23 + int(3.0 * antes[1]), Estilo.HUESO.lerp(Estilo.SODIO, antes[1]))

func _dibujar_parte(fuente: Font) -> void:
	var t: Node2D = op.tanque
	var vida: float = t.integridad / t.maxima
	var muertos := []
	for dato: Array in CONTADAS:
		if int(op.muertes[dato[0]]) > 0:
			muertos.append(dato)
	var meta_ancho := 366.0 + (128.0 if not muertos.is_empty() else 0.0)
	_ancho = meta_ancho if _ancho == 0.0 else lerpf(_ancho, meta_ancho, 0.12)
	var p := Vector2(_x, 14.0)
	_marco(p, _ancho)
	_silueta(p + Vector2(78.0, ALTO * 0.5), vida)
	var grave := smoothstep(0.55, 0.15, vida)
	_escribir(fuente, p + Vector2(146.0, 57.0), "%d%%" % maxi(0, ceili(vida * 100.0)), 28, Estilo.HUESO.lerp(Color("d0604a"), grave))
	draw_rect(Rect2(p + Vector2(226.0, 20.0), Vector2(2, ALTO - 40.0)), Color(Estilo.GRIS, 0.4))
	_dato(fuente, "chatarra", "i_chatarra", p + Vector2(240.0, 32.0), int(op.botin.chatarra) + op.asegurado.chatarra, 34.0)
	_dato(fuente, "aleacion", "i_aleacion", p + Vector2(240.0, 65.0), op.botin.aleacion + op.asegurado.aleacion, 32.0)
	if _ancho > 470.0:
		draw_rect(Rect2(p + Vector2(352.0, 20.0), Vector2(2, ALTO - 40.0)), Color(Estilo.GRIS, 0.4))
		for i in muertos.size():
			_dato(fuente, muertos[i][0], muertos[i][1], p + Vector2(364.0, (32.0 + 33.0 * i) if muertos.size() > 1 else 48.0), op.muertes[muertos[i][0]], 38.0)

# Siluetas numeradas 1-2-3 de los camiones de convoy con su vida % y aviso de freno ante grietas.
func _dibujar_convoy(fuente: Font) -> void:
	if op.mision == null or not op.mision.has_method("convoy_estado"):
		return
	var camiones: Array = op.mision.convoy_estado()
	if camiones.is_empty():
		return
	# En campo abierto va bajo el rótulo del sector, a la derecha de GEM-1 y lejos del contador de bajas.
	var base := Vector2(_x + 92.0, 56.0) if op.abierto else Vector2(_x + 4.0, 152.0)
	if op.abierto and _panel_gem1.texto != "" and _panel_gem1.visible:
		# Con subtítulo, la franja de GEM-1 ocupa ese sitio: el convoy baja un renglón.
		base.y = PARTE_Y + 46.0
	var paso := 96.0
	for i in camiones.size():
		var c: Dictionary = camiones[i]
		var r := Rect2(base + Vector2(i * paso, 0.0), Vector2(88.0, 38.0))
		var caido := bool(c.caido)
		var pct := 0.0 if caido else clampf(float(c.vida) / float(c.maxima), 0.0, 1.0)
		var fondo := Color(0.06, 0.06, 0.05, 0.80)
		var borde := Color(0.45, 0.22, 0.20, 0.85) if caido else (Estilo.SODIO if bool(c.frenado) else Color(Estilo.GRIS, 0.65))
		draw_rect(r, fondo)
		draw_rect(r, borde, false, 1.5)
		# Silueta simple de camión (caja + cabina).
		var col_sil := Color(0.42, 0.24, 0.22, 0.7) if caido else Estilo.HUESO.lerp(Color("d0604a"), smoothstep(0.55, 0.15, pct))
		draw_rect(Rect2(r.position + Vector2(8.0, 8.0), Vector2(20.0, 12.0)), col_sil)
		draw_rect(Rect2(r.position + Vector2(29.0, 11.0), Vector2(9.0, 9.0)), col_sil)
		draw_circle(r.position + Vector2(14.0, 22.0), 2.5, col_sil)
		draw_circle(r.position + Vector2(33.0, 22.0), 2.5, col_sil)
		var etiq := str(c.num)
		_escribir(fuente, r.position + Vector2(9.0 if etiq.length() > 1 else 11.0, 19.0), etiq, 10 if etiq.length() > 1 else 13, Color(0.05, 0.05, 0.05, 0.95))
		var txt := "BAJA" if caido else "%d%%" % ceili(pct * 100.0)
		_escribir(fuente, r.position + Vector2(42.0, 20.0), txt, 14, col_sil)
		# Barra inferior de integridad.
		var bar := Rect2(r.position + Vector2(6.0, 28.0), Vector2(r.size.x - 12.0, 5.0))
		draw_rect(bar, Color(0.0, 0.0, 0.0, 0.65))
		if pct > 0.0:
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * pct, bar.size.y)), col_sil)
	if bool(camiones[0].frenado):
		_escribir(fuente, base + Vector2(camiones.size() * paso + 4.0, 24.0), "FRENO", 14, Estilo.SODIO)

func _escribir(fuente: Font, p: Vector2, letra: String, tamano: int, color: Color, ancho: float = -1.0, como: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string_outline(fuente, p, letra, como, ancho, tamano, 6, Color(0, 0, 0, 0.75 * color.a))
	draw_string(fuente, p, letra, como, ancho, tamano, color)

# Plano del vehículo que llevas, siempre quieto. El costado golpeado se tiñe de rojo.
func _silueta(centro: Vector2, vida: float) -> void:
	var c := centro + Vector2(randf_range(-5.0, 5.0), randf_range(-5.0, 5.0)) * _sacude
	var grave := smoothstep(0.55, 0.15, vida)
	var tinta := Estilo.HUESO.lerp(Color(0.86, 0.34, 0.24), grave)
	if vida < 0.3:
		tinta = tinta.lerp(Color(0.45, 0.12, 0.09), 0.5 + 0.5 * sin(op.tiempo * 7.0))
	var plano := Datos.arte(Datos.plano(op.tanque.v))
	var t := Vector2(124.0, 124.0 * plano.get_height() / plano.get_width())
	for i in 4:
		var d := Vector2.RIGHT.rotated(i * PI / 2.0)
		var dano: float = op.tanque.lados[i]
		var brillo: float = maxf(minf(0.65, dano * 0.8), 0.9 * _destello[i])
		if brillo > 0.03:
			var p := c + Vector2(d.x * t.x * 0.40 - 8.0 * absf(d.y), d.y * t.y * 0.42)
			Trazo.halo(self, p, 25.0, Color(0.95, 0.20, 0.10, brillo))
	draw_texture_rect(plano, Rect2(c - t * 0.5, t), false, tinta)

# --- Vida de lo que hay que derribar ---

var _jefe := ""
var _parte := 1.0
var _rastro := 1.0

func _dibujar_jefe(fuente: Font) -> void:
	if op.mision == null:
		_jefe = ""
		return
	var dato: Dictionary = op.mision.jefe()
	if dato.is_empty():
		_jefe = ""
		return
	if dato.nombre != _jefe:
		_jefe = dato.nombre
		_parte = 0.0
		_rastro = 0.0
	# Se llena al aparecer; después, lo que pierde deja una estela que tarda en irse.
	_parte = lerpf(_parte, float(dato.parte), 0.14)
	_rastro = maxf(_parte, _rastro - 0.004)
	var x0 := _x + _ancho + 34.0
	var ancho := size.x - 150.0 - x0
	var r := Rect2(x0, 56.0, ancho, 18.0)
	_escribir(fuente, Vector2(x0, 44.0), _jefe, 27, Estilo.HUESO)
	_escribir(fuente, Vector2(x0, 44.0), "%d%%" % ceili(float(dato.parte) * 100.0), 23, Estilo.VENENO, ancho, HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(r.grow(4.0), Color(0.02, 0.025, 0.02, 0.85))
	draw_rect(Rect2(r.position, Vector2(ancho * _rastro, r.size.y)), Color(0.85, 0.80, 0.62, 0.55))
	draw_rect(Rect2(r.position, Vector2(ancho * _parte, r.size.y)), Estilo.VENENO_HONDO.lerp(Estilo.VENENO, 0.62))
	draw_rect(Rect2(r.position, Vector2(ancho * _parte, 5.0)), Color(Estilo.VENENO, 0.55))
	for corte: float in dato.cortes:
		draw_rect(Rect2(x0 + ancho * corte - 2.0, r.position.y - 4.0, 4.0, r.size.y + 8.0), Color(0.02, 0.025, 0.02))
	draw_rect(r.grow(4.0), Color(Estilo.GRIS, 0.7), false, 2.0)

# Dónde está cada cosa, para señalarla en el tutorial.
func zona(cual: String) -> Rect2:
	var p := Vector2(_x, 14.0)
	match cual:
		"vida":
			return Rect2(p, Vector2(252.0, ALTO))
		"botin":
			return Rect2(p + Vector2(256.0, 0.0), Vector2(142.0, ALTO))
		"bajas":
			return Rect2(p + Vector2(398.0, 0.0), Vector2(172.0, ALTO))
	return Rect2(_x - 6.0, 112.0, maxf(260.0, _objetivo.size.x + 18.0), 40.0)

# --- IA Central Única «GEM-1» (IA-01 · Cola de prioridades 1/2/3, colores literales #d99b38 y #ece6d4) ---
const GEM1_AMBAR := Color("d99b38")
const GEM1_CREMA := Color("ece6d4")
const PanelGem1 := preload("res://scripts/interfaz/panel_gem1.gd")
var _panel_gem1: Control
var _gem1_cola: Array[Dictionary] = []
var _gem1_actual: Dictionary = {}
var _gem1_t: float = 0.0
var _alerta_critica_dada: bool = false

func gem1(texto: String, prioridad: int = 2, dura_custom: float = -1.0) -> void:
	# La voz manda; el rótulo solo aparece con «Subtítulos GEM-1» encendido en Ajustes.
	if int(op.principal.datos.get("subtitulos", 0)) == 0:
		_gem1_actual = {}
		_gem1_cola.clear()
		return
	var cuerpo: String = texto.strip_edges()
	if cuerpo.begins_with("GEM-1:"):
		cuerpo = cuerpo.substr(6).strip_edges()
	var dura: float = dura_custom if dura_custom > 0.0 else (1.15 if prioridad == 1 else (3.5 if prioridad == 2 else 2.5))
	var item := {"texto": cuerpo, "prio": prioridad, "dura": dura}
	if prioridad == 1:
		# Prioridad 1 interrumpe de inmediato avisos menores (P2/P3).
		if not _gem1_actual.is_empty() and int(_gem1_actual.prio) > 1:
			_gem1_actual = item
			_gem1_t = dura
			return
		_gem1_actual = item
		_gem1_t = dura
		return
	if _gem1_actual.is_empty():
		_gem1_actual = item
		_gem1_t = dura
	else:
		_gem1_cola.append(item)
		_gem1_cola.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.prio) < int(b.prio))

# Habla y subtitula lo mismo: el texto sale del clip que suena, no de una plantilla aparte.
func gem1_dice(familia: String, prioridad: int = 2, cabe: float = INF, manda: bool = false) -> void:
	var son: Node = op.principal.sonido
	var letra: String = son.gem1_voz(familia, cabe, manda)
	if letra == "":
		return
	if son.gem1_resta() <= 0.0:
		gem1(letra, prioridad)
		return
	# Con voz, el rótulo entra con ella y dura lo que dura la frase.
	_gem1_actual = {}
	gem1(letra, prioridad, son.gem1_resta() + 0.5)

# --- Contador de bajas (BUG-38): silueta de la clase y ×N, acumulado y a la vista toda la partida ---
const ICONOS := preload("res://arte/ui/iconos_hud.png")
# En reposo queda discreto; al sumar, la fila se enciende un instante.
const BAJA_BRILLO := 0.7
const BAJA_FILAS := 6
var _bajas: Array[Dictionary] = []
var _poca_municion := false
# «Impacto confirmado · Bajas: N», breve, cuando golpea un apoyo.
var _parte_n := 0
var _parte_t := 0.0

# Bajo el panel de GEM-1 (60 + 74 px) con 12 de aire.
const PARTE_Y := 146.0

func parte_impacto(n: int) -> void:
	_parte_n = n
	_parte_t = 2.6

func _dibujar_parte_impacto(fuente: Font) -> void:
	if _parte_t <= 0.0:
		return
	var alfa := clampf(_parte_t / 0.5, 0.0, 1.0) * clampf((2.6 - _parte_t) / 0.15, 0.0, 1.0)
	var letra := "Impacto confirmado · Bajas: %d" % _parte_n
	var ancho := fuente.get_string_size(letra, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	# Siempre por debajo de la franja de GEM-1, que llega hasta PARTE_Y.
	var r := Rect2((size.x - ancho) * 0.5 - 20.0, PARTE_Y, ancho + 40.0, 38.0)
	draw_rect(r, Color(0.055, 0.067, 0.078, 0.74 * alfa))
	draw_rect(Rect2(r.position, Vector2(3, r.size.y)), Color(GEM1_AMBAR, alfa))
	draw_string(fuente, r.position + Vector2(20.0, 27.0), letra, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(GEM1_CREMA, alfa))

func baja(clase: String, ficha: Dictionary) -> void:
	for b in _bajas:
		if b.clase == clase:
			b.n += 1
			b.t = 0.0
			return
	# Cada clase conserva su sitio desde la primera baja.
	_bajas.append({"clase": clase, "ficha": ficha, "n": 1, "t": 0.0})

# Pegado al costado derecho del minimapa, de arriba abajo.
func _dibujar_bajas(fuente: Font) -> void:
	# En dos columnas si hay muchas clases: nunca baja hasta la palanca.
	var p0 := Vector2(_x - 8.0, 156.0)
	for i in _bajas.size():
		var b := _bajas[i]
		var p := p0 + Vector2(floorf(i / float(BAJA_FILAS)) * 142.0, (i % BAJA_FILAS) * 40.0)
		var viva := clampf(1.0 - float(b.t) / BAJA_BRILLO, 0.0, 1.0)
		var letra := "×%d" % int(b.n)
		var ancho := fuente.get_string_size(letra, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		draw_rect(Rect2(p + Vector2(0, -18), Vector2(ancho + 86.0, 36)), Color(0.055, 0.067, 0.078, 0.58 + 0.22 * viva))
		draw_rect(Rect2(p + Vector2(0, -18), Vector2(3, 36)), GEM1_AMBAR.lerp(GEM1_CREMA, viva))
		Miniatura.maquina(self, b.ficha, Rect2(p + Vector2(8, -16), Vector2(62, 32)), Color.WHITE)
		draw_string(fuente, p + Vector2(78.0, 9), letra, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, GEM1_AMBAR.lerp(GEM1_CREMA, viva))

func _actualizar_gem1(delta: float) -> void:
	# Menos del 20 % de la munición: un aviso por vaciado.
	if op != null and op.tanque != null and int(op.tanque.municion_max) > 0:
		var carga := float(op.tanque.municion) / float(op.tanque.municion_max)
		if carga < 0.2 and not _poca_municion:
			_poca_municion = true
			gem1_dice("municion_baja", 3)
		elif carga > 0.5:
			_poca_municion = false
	for b in _bajas:
		b.t += delta
	_parte_t = maxf(0.0, _parte_t - delta)
	if op != null and op.tanque != null and not op.tanque.caido:
		var pct_hp: float = float(op.tanque.integridad) / maxf(1.0, float(op.tanque.maxima))
		if pct_hp < 0.25 and not _alerta_critica_dada:
			_alerta_critica_dada = true
			gem1_dice("dano_critico", 3)
		elif pct_hp >= 0.40:
			_alerta_critica_dada = false
	if not _gem1_actual.is_empty():
		_gem1_t -= delta
		if _gem1_t <= 0.0:
			_gem1_actual = {}
	if _gem1_actual.is_empty() and not _gem1_cola.is_empty():
		_gem1_actual = _gem1_cola.pop_front()
		_gem1_t = float(_gem1_actual.dura)
	_panel_gem1.texto = str(_gem1_actual.get("texto", ""))
	_panel_gem1.avanzar(delta, size.x - _x - 130.0)

# --- Rótulos que se teclean solos ---

var _rotulo := ""
var _escrito := 0.0
var _lugar := ""
var _mirar := 0.0

func anunciar(letra: String) -> void:
	if letra.begins_with("GEM-1:"):
		gem1(letra, 2)
		return
	_rotulo = letra
	_escrito = 0.0

func _ubicar(delta: float) -> void:
	_actualizar_gem1(delta)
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
	var ancho := fuente.get_string_size(_rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	var p := Vector2((size.x - ancho) * 0.5, maxf(size.y * 0.24, PARTE_Y + 38.0 + 36.0))
	_escribir(fuente, p, _rotulo.left(letras) + ("_" if letras < _rotulo.length() or fposmod(_escrito, 0.5) < 0.25 else ""), 28, Color(Estilo.HUESO, alfa))

# Durante una ilustración no hay instrumentos.
var solo_voz := false

func _draw() -> void:
	_objetivo.visible = not solo_voz
	if solo_voz:
		_dibujar_rotulo(ThemeDB.fallback_font)
		return
	var t: Node2D = op.tanque
	var fuente := ThemeDB.fallback_font
	# BUG-13: Oculto el panel redundante de aleación/porcentaje genérico junto al minimapa.
	_dibujar_bajas(fuente)
	_dibujar_parte_impacto(fuente)
	_dibujar_convoy(fuente)
	_dibujar_rotulo(fuente)
	_dibujar_jefe(fuente)
	var ajuste := "%s%s" % [Calidad.NIVELES[Calidad.nivel].nombre, " −%d" % Calidad.recorte if Calidad.recorte > 0 else ""]
	var hp_pct := maxi(0, ceili(float(t.integridad) / maxf(1.0, float(t.maxima)) * 100.0))
	var datos := "Integridad %d%%   %s   FPS %d" % [hp_pct, ajuste, Engine.get_frames_per_second()]
	draw_string(fuente, Vector2(48, size.y - 8), datos, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(Estilo.GRIS, 0.72))
	# Cinta de la ametralladora.
	var bajo: Vector2 = op.en_pantalla(t.position) + Vector2(-46, 128.0 * op.zoom)
	var llena: float = t.cinta / float(t.v.mg_cinta) if t.recarga_mg <= 0.0 else 1.0 - t.recarga_mg / t.v.mg_recarga
	if not t.v.has("sin_mg"):
		draw_rect(Rect2(bajo, Vector2(92, 5)), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(bajo, Vector2(92.0 * llena, 5)), Color(Estilo.HUESO if t.recarga_mg <= 0.0 else Estilo.ROJO, 0.75))
		draw_texture_rect_region(ICONOS, Rect2(bajo + Vector2(-26, -10), Vector2(24, 24)), Rect2(128, 0, 128, 128), Color(GEM1_AMBAR, 0.85))
	if not op.escena:
		if not op.abierto:
			_dibujar_amenazas()
		_dibujar_flecha()

var _meta_antes := Vector2.INF
# Flecha que sigue el camino real, no la línea recta.
func _dibujar_flecha() -> void:
	var t: Node2D = op.tanque
	var hacia := Vector2.ZERO
	var lejos := 0.0
	var meta_actual: Vector2 = op.meta()
	if op.abierto:
		# Derecha al sitio y con la distancia de verdad. Solo si un muro o el monte cierran el
		# paso apunta a la esquina por donde se rodea.
		if meta_actual == Vector2.ZERO or t.position.distance_to(meta_actual) < 230.0:
			return
		hacia = t.position.direction_to(meta_actual)
		lejos = t.position.distance_to(meta_actual)
		if op.guia.senda.size() > 2:
			var esquina: Array = op.guia.punto(380.0)
			if not esquina.is_empty():
				var desvio: Vector2 = t.position.direction_to(esquina[0])
				if hacia.dot(desvio) > -0.2:
					hacia = desvio
	else:
		if op.guia.senda.size() < 2 or op.guia.largo < 560.0:
			return
		var dato: Array = op.guia.punto(210.0)
		if dato.is_empty():
			return
		hacia = (dato[0] - t.position).normalized()
		lejos = op.guia.largo
	if not _meta_antes.is_finite() or _meta_antes.distance_to(meta_actual) > 120.0 or _rumbo.dot(hacia) < -0.5:
		_rumbo = hacia
	else:
		_rumbo = _rumbo.slerp(hacia, 0.22).normalized()
	_meta_antes = meta_actual
	var d := _rumbo
	var centro: Vector2 = op.en_pantalla(t.position)
	var r: float = maxf(262.0 * op.zoom, 140.0)
	# Si la mira pasa por ahí, la flecha se aparta a un segundo plano.
	var junto: float = (centro + d * r).distance_to(op.en_pantalla(t.position + op.punteria))
	var alfa := 0.35 if op.sin_apuntar < 1.0 and junto < 90.0 else 0.95
	var tinta := Color(op.mision.tinte(), alfa)
	var filo := Color(0.02, 0.02, 0.02, alfa * 0.8)
	var n := d.orthogonal()
	var punta := centro + d * (r + 16.0 + 5.0 * sin(op.tiempo * 4.0))
	# Una sola punta de flecha, con una muesca detrás.
	for capa: Array in [[4.0, filo], [0.0, tinta]]:
		var g: float = capa[0]
		var cola := punta - d * 20.0
		Trazo.lamina(self, PackedVector2Array([punta + d * g * 1.6, punta - d * (32.0 + g) + n * (21.0 + g), cola]), capa[1])
		Trazo.lamina(self, PackedVector2Array([punta + d * g * 1.6, cola, punta - d * (32.0 + g) - n * (21.0 + g)]), capa[1])
	var letra := "%d m" % roundi(lejos / 25.6)
	var sitio := centro + d * (r + 46.0) + Vector2(-50, 7)
	draw_string_outline(ThemeDB.fallback_font, sitio, letra, HORIZONTAL_ALIGNMENT_CENTER, 100, 19, 6, filo)
	draw_string(ThemeDB.fallback_font, sitio, letra, HORIZONTAL_ALIGNMENT_CENTER, 100, 19, tinta)

# --- Amenazas fuera de la vista ---

func _seguir_amenazas(delta: float) -> void:
	var tanque: Vector2 = op.tanque.position
	var ahora := {}
	var marea: Node = op.marea
	for g in marea.MANADAS:
		# Las que dan la vuelta a oscuras no se anuncian hasta que entran.
		if marea.papel[g] == marea.CIERRA or marea.vivos[g] < 14 or (marea.modo[g] != marea.ATACA and marea.modo[g] != marea.RODEA):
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
		var alfa := float(garra.f) * (0.28 + 0.26 * latido)
		_garra(centro, radio, garra.a, ancho, 13.0 + 20.0 * cerca + 7.0 * latido, Color(color, alfa))
		var eco := fposmod(float(garra.t) * 0.75, 1.0)
		_garra(centro, radio + 12.0 + eco * 46.0, garra.a, ancho * (0.92 - eco * 0.3), 7.0, Color(color, float(garra.f) * 0.28 * (1.0 - eco)))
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
