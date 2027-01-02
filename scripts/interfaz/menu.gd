# Portada y menú principal táctico moderno de Exterminio (Godot 4.7, GL Compatibility).
extends Papel

const Nucleo := preload("res://scripts/interfaz/nucleo_gem1.gd")
# La portada nueva (UI_HUD_MENUS) entra sola en cuanto esté en el proyecto.
const PORTADA_NUEVA := "res://arte/menu/exterminio_portada_kremlin.jpg"
static var PORTADA: Texture2D = load(PORTADA_NUEVA) if ResourceLoader.exists(PORTADA_NUEVA) else load("res://arte/menu/fondo_exterminio.jpg")

# Paleta táctica blindada (acento ámbar propio de Exterminio; sin verde veneno).
const PANEL := Color(0.075, 0.088, 0.084, 0.90)
const PANEL_ALTO := Color(0.115, 0.132, 0.125, 0.96)
const INSET := Color(0.045, 0.055, 0.052, 0.92)
const ACERO := Color(0.42, 0.46, 0.40, 0.72)
const ACERO_FINO := Color(0.28, 0.32, 0.28, 0.65)
const AMBAR := Color("d99b38")
const AMBAR_CLARO := Color("f0c46c")
const ROJO_OP := Color("962c22")
const ROJO_BORDE := Color("c4473a")
const CREMA := Color("ece6d4")
const GRIS_T := Color("9ca398")

# Cinemática de fondo (anexo 4D): sin audio, en bucle, por debajo de todo lo que dibuja el menú.
# Al salir del menú la hoja se libera y el vídeo con ella.
const CINEMATICA := "res://arte/ui/menu_new_york.ogv"
var _video: VideoStreamPlayer

var principal: Node
var _abierta: Papel
var _t := 0.0

func _empieza() -> void:
	set_process(true)
	if ResourceLoader.exists(CINEMATICA):
		_video = VideoStreamPlayer.new()
		_video.stream = load(CINEMATICA)
		_video.expand = true
		_video.loop = true
		_video.volume_db = -80.0
		_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_video.show_behind_parent = true
		_video.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(_video)
		move_child(_video, 0)
		_video.play()
	_nucleo = Nucleo.new()
	_nucleo.sonido = principal.sonido
	_nucleo.size = Vector2(150, 150)
	_encima.add_child(_nucleo)

func _process(delta: float) -> void:
	_t += delta
	# Pausa la animación de fondo mientras haya una hoja modal abierta para ahorrar batería en Android.
	if _abierta == null:
		queue_redraw()
	if _video != null:
		# Con una hoja encima el vídeo no se ve: se pausa para no gastar batería.
		_video.paused = _abierta != null
		_video.size = size

func _draw() -> void:
	_zonas.clear()
	_dibujar_fondo()
	_dibujar_marco_pantalla()
	var datos: Dictionary = principal.datos

	# Panel principal blindado alineado a la izquierda en lienzo lógico 1356 × 610.
	var p := Vector2(36.0, 24.0)
	var ancho := 504.0
	var alto := 562.0
	_en(p)
	_dibujar_chasis(Rect2(Vector2.ZERO, Vector2(ancho, alto)))

	# Cabecera táctica de mando global con LED de estado pulsante.
	draw_line(Vector2(2, 36), Vector2(ancho - 2, 36), ACERO_FINO, 1.5)
	var pulso := 0.55 + 0.45 * sin(_t * 3.1)
	draw_circle(Vector2(22, 19), 6.0, Color(AMBAR, 0.25 * pulso))
	draw_circle(Vector2(22, 19), 3.4, AMBAR.lerp(AMBAR_CLARO, pulso))
	_texto(Vector2(36, 10), 320, "MANDO GLOBAL // TEATRO DE OPERACIONES", 13, AMBAR_CLARO, _letra)
	_derecha(Vector2(ancho - 16, 11), "2031 · MODERNO", 12, GRIS_T, _letra)

	# Título principal.
	draw_string(_letra, Vector2(28, 102), "EXTERMINIO", HORIZONTAL_ALIGNMENT_LEFT, ancho - 56, 56, Color(0, 0, 0, 0.72))
	draw_string(_letra, Vector2(26, 99), "EXTERMINIO", HORIZONTAL_ALIGNMENT_LEFT, ancho - 56, 56, CREMA)
	draw_rect(Rect2(26, 111, 140, 3), AMBAR)
	draw_rect(Rect2(170, 111, ancho - 196, 1), ACERO_FINO)
	_texto(Vector2(26, 120), ancho - 52, "GUERRA MUNDIAL · ARMAS COMBINADAS", 14, GRIS_T, _letra)

	# Tarjeta táctica de fuerzas y recursos.
	var r_camp := Rect2(26, 144, ancho - 52, 84)
	_placa("panel", r_camp)
	_texto(r_camp.position + Vector2(16, 9), 340, "CAMPO DE MANIOBRAS · ACTIVO", 17, AMBAR_CLARO, _letra)
	_texto(r_camp.position + Vector2(16, 35), 340, "Campo propio de 480 × 360 m", 14, GRIS_T, _letra)
	# Indicadores de 7 naciones / bloques activos.
	var tags := ["OTAN", "ESTE", "LAT"]
	for i in 3:
		var fr := Rect2(r_camp.end.x - 134 + i * 42, r_camp.position.y + 12, 38, 22)
		_centro(fr, tags[i], 10, CREMA, _letra)
	var veh_actual := str(Datos.vehiculo(str(datos.vehiculo)).nombre)
	var info_rec := "VEHÍCULO: %s  ·  CHATARRA %d  ·  ALEACIÓN %d" % [veh_actual.to_upper(), int(datos.get("chatarra", 0)), int(datos.get("aleacion", 0))]
	_texto(r_camp.position + Vector2(16, 56), r_camp.size.x - 32, info_rec, 11, Color(CREMA, 0.78), _letra)

	# Botones principales interactivos.
	_boton_tactico(Rect2(26, 244, ancho - 52, 92), "CAMPO DE MANIOBRAS", _laboratorio, true, 24, "►")
	_boton_tactico(Rect2(26, 354, ancho - 52, 68), "TALLER Y 7 NACIONES", principal.hangar, false, 18, "", "7 PAÍSES")
	_boton_tactico(Rect2(26, 438, ancho - 52, 62), "AJUSTES", _opciones, false, 17)

	# Pie del panel blindado.
	draw_line(Vector2(26, 520), Vector2(ancho - 26, 520), ACERO_FINO, 1.0)
	_texto(Vector2(26, 529), 260, "ARMAS COMBINADAS · 2031", 14, Color(CREMA, 0.78), _letra)
	_derecha(Vector2(ancho - 26, 530), "7 NACIONES · IA UNIFICADA", 12, Color(GRIS_T, 0.75), _letra)

	# Ficha táctica derecha (enlace de radio) alineada al borde de la pantalla real.
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var escala := _base.get_scale().x
	var fuera := (size.x - 1356.0 * escala) * 0.5 / escala
	_dibujar_ficha_radio(Vector2(fuera, 0), Rect2(1120, 366, 204, 220))
	_dibujar_reproductor(Rect2(566, 530, 520, 56))

# --- Mini reproductor de la banda sonora: anterior, pausa, siguiente y la lista para quitar o
# volver a poner canciones. ---
var _lista := false

func _dibujar_reproductor(r: Rect2) -> void:
	var son: Node = principal.sonido
	if son.banda.is_empty():
		return
	_en(r.position)
	_placa("panel", Rect2(Vector2.ZERO, r.size))
	for b: Array in [[10.0, "◄", son.banda_pasar.bind(-1)], [58.0, "▶" if son.banda_pausa else "❚❚", son.banda_pausar], [106.0, "►", son.banda_pasar.bind(1)]]:
		_boton(Rect2(float(b[0]), 9, 44, 38), str(b[1]), b[2], TRAZO, 16)
	_texto(Vector2(162, 8), 240, "BANDA SONORA", 11, AMBAR_CLARO, _letra)
	var titulo: String = son.banda_titulo()
	var tam := 18
	while tam > 11 and _ancho(titulo, tam, _letra) > 236.0:
		tam -= 1
	_texto(Vector2(162, 22), 240, titulo, tam, CREMA, _letra)
	draw_rect(Rect2(162, 45, 236, 3), Color(ACERO_FINO, 0.8))
	draw_rect(Rect2(162, 45, 236.0 * son.banda_avance(), 3), AMBAR)
	_boton(Rect2(r.size.x - 108, 9, 98, 38), "CERRAR" if _lista else "LISTA", func() -> void: _lista = not _lista, LLENO if _lista else TRAZO, 14)
	if not _lista:
		return
	var filas: int = son.banda.size()
	var alto := 12.0 + filas * 40.0
	_en(r.position + Vector2(0, -alto - 6.0))
	_placa("panel", Rect2(0, 0, r.size.x, alto))
	for i in filas:
		var c: Dictionary = son.banda[i]
		var y := 8.0 + i * 40.0
		var suena: bool = i == son.banda_sonando
		var hundida := _zona(Rect2(8, y, r.size.x - 130, 36), son.banda_elegir.bind(i))
		draw_rect(Rect2(8, y, r.size.x - 130, 36), Color(AMBAR, 0.16) if suena or hundida else Color(0, 0, 0, 0.0))
		_texto(Vector2(18, y + 8), r.size.x - 150, ("► " if suena else "") + str(c.titulo), 15, (AMBAR_CLARO if suena else CREMA) if c.activa else Color(GRIS_T, 0.6), _letra)
		_boton(Rect2(r.size.x - 116, y + 2, 106, 32), "EN LISTA" if c.activa else "QUITADA", son.banda_alternar.bind(i), LLENO if c.activa else TRAZO, 12)

func _dibujar_fondo() -> void:
	draw_set_transform_matrix(Transform2D.IDENTITY)
	# Movimiento sutil continuo de cámara sobre la portada sin mostrar bordes.
	var zoom := 1.05 + 0.025 * sin(_t * 0.16)
	var margen := size * (zoom - 1.0)
	var off := Vector2(sin(_t * 0.13) * 0.5 + 0.5, cos(_t * 0.10) * 0.5 + 0.5) * margen
	if _video != null:
		# Sombra suave a la izquierda, donde van los botones.
		var negro := Color(0.02, 0.024, 0.024, 0.62)
		var nada := Color(negro, 0.0)
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x * 0.46, 0), Vector2(size.x * 0.46, size.y), Vector2(0, size.y)]), PackedColorArray([negro, nada, nada, negro]))
		return
	_imagen(PORTADA, Rect2(-off, size * zoom), true, Color(0.92, 0.90, 0.86))

	# Capas suaves de niebla desértica en movimiento horizontal.
	for i in 3:
		var vel := 18.0 + i * 11.0
		var largo := size.x * 0.75
		var x := fposmod(_t * vel + i * (size.x * 0.43), size.x + largo) - largo
		var y := size.y * (0.58 + i * 0.14)
		var alto := size.y * (0.28 + i * 0.08)
		var alfa := 0.08 + i * 0.03
		var c0 := Color(0.76, 0.72, 0.62, 0.0)
		var c1 := Color(0.76, 0.72, 0.62, alfa)
		draw_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + largo * 0.5, y), Vector2(x + largo * 0.5, y + alto), Vector2(x, y + alto)]), PackedColorArray([c0, c1, c1, c0]))
		draw_polygon(PackedVector2Array([Vector2(x + largo * 0.5, y), Vector2(x + largo, y), Vector2(x + largo, y + alto), Vector2(x + largo * 0.5, y + alto)]), PackedColorArray([c1, c0, c0, c1]))

	# Degradado izquierdo para contraste limpio y viñeta perimetral cinematográfica.
	draw_polygon(
		PackedVector2Array([Vector2.ZERO, Vector2(size.x * 0.68, 0), Vector2(size.x * 0.68, size.y), Vector2(0, size.y)]),
		PackedColorArray([Color(0.02, 0.025, 0.024, 0.82), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.0), Color(0.02, 0.025, 0.024, 0.86)])
	)
	draw_polygon(
		PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, size.y * 0.16), Vector2(0, size.y * 0.16)]),
		PackedColorArray([Color(0, 0, 0, 0.42), Color(0, 0, 0, 0.42), Color(0, 0, 0, 0), Color(0, 0, 0, 0)])
	)
	draw_polygon(
		PackedVector2Array([Vector2(0, size.y * 0.82), Vector2(size.x, size.y * 0.82), Vector2(size.x, size.y), Vector2(0, size.y)]),
		PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.55)])
	)

func _dibujar_marco_pantalla() -> void:
	# Marcas discretas de visor táctico en las esquinas derechas de la pantalla.
	var c := Color(AMBAR_CLARO, 0.28)
	var m := 18.0
	var l := 26.0
	for esq: Array in [
		[Vector2(size.x - m, m), Vector2(-l, 0), Vector2(0, l)],
		[Vector2(size.x - m, size.y - m), Vector2(-l, 0), Vector2(0, -l)],
	]:
		draw_line(esq[0], esq[0] + esq[1], c, 2.0)
		draw_line(esq[0], esq[0] + esq[2], c, 2.0)

func _dibujar_chasis(r: Rect2) -> void:
	_placa("panel", r.grow(10.0))

func _boton_tactico(r: Rect2, texto: String, hace: Callable, primario: bool = false, tam: int = 18, prefijo: String = "", insignia: String = "") -> void:
	var hundido := _zona(r, hace)
	var dib := Rect2(r.position + Vector2(0, 2.0 if hundido else 0.0), r.size)
	if primario:
		_placa("ambar", dib, Color(0.76, 0.72, 0.66) if hundido else Color.WHITE)
		var etiqueta := (prefijo + "  " + texto) if prefijo != "" else texto
		_centro(dib, etiqueta, tam, Color("14100a"), _letra)
		return
	_placa("acero", dib, Color(1.75, 1.22, 0.58) if hundido else Color.WHITE)
	if insignia != "":
		var ancho_ins := _ancho(insignia, 13, _letra) + 18.0
		_texto(dib.position + Vector2(30, (dib.size.y - tam * 1.1) * 0.5), dib.size.x - ancho_ins - 58.0, texto, tam, CREMA, _letra)
		_centro(Rect2(dib.end.x - ancho_ins - 24.0, dib.get_center().y - 12.0, ancho_ins, 24.0), insignia, 13, AMBAR_CLARO, _letra)
	else:
		_centro(dib, texto, tam, CREMA, _letra)

# El panel de GEM-1: marco metálico y, encima, el núcleo holográfico vivo.
var _nucleo: Control
func _dibujar_ficha_radio(o: Vector2, r: Rect2) -> void:
	_en(o + r.position)
	_placa("panel", Rect2(Vector2.ZERO, r.size))
	_texto(Vector2(10, r.size.y - 54), r.size.x - 20, "GEM-1 · COMANDO CENTRAL", 12, AMBAR_CLARO, _letra, 1.0, true)
	_texto(Vector2(10, r.size.y - 37), r.size.x - 20, "ENLACE TÁCTICO ACTIVO", 10, GRIS_T, _letra, 1.0, true)
	_nucleo.position = o + r.position + Vector2((r.size.x - 150.0) * 0.5, 9.0)
	_nucleo.visible = _abierta == null

func _abrir_hoja(hoja: Papel) -> void:
	_volver()
	_abierta = hoja
	add_child(hoja)
	hoja.cerrado.connect(_volver)

func _volver() -> void:
	if _abierta != null:
		_abierta.queue_free()
		_abierta = null

func _opciones() -> void:
	_abrir_hoja(Ajustes.abrir(principal))

func _laboratorio() -> void:
	_abrir_hoja(Laboratorio.abrir(principal))
