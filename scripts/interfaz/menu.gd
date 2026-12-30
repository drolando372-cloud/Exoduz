# Portada y menú principal táctico moderno de Exterminio (Godot 4.7, GL Compatibility).
extends Papel

const Cuaderno := preload("res://scripts/interfaz/cuaderno.gd")
const PORTADA := preload("res://arte/menu/portada.jpg")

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

var principal: Node
var _abierta: Papel
var _t := 0.0

func _empieza() -> void:
	set_process(true)

func _process(delta: float) -> void:
	_t += delta
	# Pausa la animación de fondo mientras haya una hoja modal abierta para ahorrar batería en Android.
	if _abierta == null:
		queue_redraw()

func _draw() -> void:
	_zonas.clear()
	_dibujar_fondo()
	_dibujar_marco_pantalla()
	var datos: Dictionary = principal.datos
	var empezada := int(datos.empezada) == 1
	var avance := int(datos.get("avance", 0))
	var toca := Misiones.siguiente(datos)
	var balizas := Libreta.total(datos)
	var balizas_tot := Libreta.PIEZAS.size()

	# Panel principal blindado alineado a la izquierda en lienzo lógico 1356 × 610.
	var p := Vector2(36.0, 24.0)
	var ancho := 504.0
	var alto := 562.0
	_en(p)
	_dibujar_chasis(Rect2(Vector2.ZERO, Vector2(ancho, alto)))

	# Cabecera clasificada con LED de estado pulsante.
	draw_rect(Rect2(2, 2, ancho - 4, 34), Color(0.04, 0.048, 0.045, 0.96))
	draw_line(Vector2(2, 36), Vector2(ancho - 2, 36), ACERO_FINO, 1.5)
	var pulso := 0.55 + 0.45 * sin(_t * 3.1)
	draw_circle(Vector2(22, 19), 6.0, Color(AMBAR, 0.25 * pulso))
	draw_circle(Vector2(22, 19), 3.4, AMBAR.lerp(AMBAR_CLARO, pulso))
	_texto(Vector2(36, 10), 310, "CONFIDENCIAL // FORT IRWIN", 14, AMBAR_CLARO, _letra)
	_derecha(Vector2(ancho - 16, 11), "14-11-2031", 13, GRIS_T, _letra)

	# Título principal.
	draw_string(_letra, Vector2(28, 102), "EXTERMINIO", HORIZONTAL_ALIGNMENT_LEFT, ancho - 56, 56, Color(0, 0, 0, 0.72))
	draw_string(_letra, Vector2(26, 99), "EXTERMINIO", HORIZONTAL_ALIGNMENT_LEFT, ancho - 56, 56, CREMA)
	draw_rect(Rect2(26, 111, 140, 3), AMBAR)
	draw_rect(Rect2(170, 111, ancho - 196, 1), ACERO_FINO)
	_texto(Vector2(26, 120), ancho - 52, "OPERACIÓN DESIERTO · DEFENSA BLINDADA", 14, GRIS_T, _letra)

	# Tarjeta táctica de campaña y progreso.
	var r_camp := Rect2(26, 148, ancho - 52, 74)
	_caja(r_camp, INSET, 3.0, ACERO_FINO, 1)
	draw_rect(Rect2(r_camp.position, Vector2(4, r_camp.size.y)), AMBAR)
	var titulo_op := "PRÓLOGO · 16:30"
	var sub_op := "Despliegue inicial en Campo de Tiro"
	if empezada and not toca.is_empty() and toca.id == "mision_1":
		titulo_op = "MISIÓN 1 · 02:00"
		sub_op = "Evacuación y línea defensiva en Irwin"
	elif empezada and toca.is_empty():
		titulo_op = "SECTOR DESPEJADO · AMANECER"
		sub_op = "Campaña actual completada (Próx. Misión 2)"
	_texto(r_camp.position + Vector2(16, 9), 340, titulo_op, 18, AMBAR_CLARO, _letra)
	_texto(r_camp.position + Vector2(16, 35), 340, sub_op, 14, GRIS_T, _letra)
	# Indicadores de fase (P / M1 / M2) a la derecha.
	var fases := ["P", "M1", "M2"]
	for i in 3:
		var fr := Rect2(r_camp.end.x - 122 + i * 38, r_camp.position.y + 12, 32, 22)
		var hecha := (i == 0 and avance >= 1) or (i == 1 and empezada and toca.is_empty())
		var actual := (i == 0 and avance == 0) or (i == 1 and avance >= 1 and not toca.is_empty())
		_caja(fr, AMBAR if hecha else (Color(AMBAR, 0.22) if actual else Color(1, 1, 1, 0.04)), 2.0, AMBAR_CLARO if (hecha or actual) else ACERO_FINO, 1)
		_centro(fr, fases[i], 11, Color(0.06, 0.06, 0.05) if hecha else (CREMA if actual else GRIS_T), _letra)
	var info_rec := "BALIZAS %d/%d" % [balizas, balizas_tot]
	if empezada:
		info_rec += "  ·  CHATARRA %d" % int(datos.get("chatarra", 0))
	_texto(r_camp.position + Vector2(16, 54), r_camp.size.x - 32, info_rec, 11, Color(CREMA, 0.72), _letra)

	# Botones principales interactivos.
	_boton_tactico(Rect2(26, 238, ancho - 52, 68), "CONTINUAR OPERACIÓN" if empezada else "INICIAR OPERACIÓN", _continuar if empezada else _empezar, true, 24, "►")
	_boton_tactico(Rect2(26, 320, ancho - 52, 54), "INFORME DE INTELIGENCIA", _leer, false, 18, "", "%d/%d" % [balizas, balizas_tot])
	_boton_tactico(Rect2(26, 386, ancho - 52, 54), "LABORATORIO DE PRUEBAS", _laboratorio, false, 18, "", "TEST")
	_boton_tactico(Rect2(26, 452, 220, 52), "AJUSTES", _opciones, false, 17)
	_boton_tactico(Rect2(258, 452, 220, 52), "VER PRÓLOGO", principal.intro if empezada else _empezar, false, 17)

	# Pie del panel blindado.
	draw_line(Vector2(26, 520), Vector2(ancho - 26, 520), ACERO_FINO, 1.0)
	_texto(Vector2(26, 529), 300, "HASTA QUE AMANEZCA.", 15, Color(CREMA, 0.75), _letra)
	_derecha(Vector2(ancho - 26, 530), "PR #27 · RETOMAR/SALIR", 12, Color(GRIS_T, 0.72), _letra)

	# Ficha táctica derecha (retrato de Mori) alineada al borde de la pantalla real.
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var escala := _base.get_scale().x
	var fuera := (size.x - 1356.0 * escala) * 0.5 / escala
	_dibujar_ficha_radio(Vector2(fuera, 0), Rect2(1148, 392, 172, 194))

func _dibujar_fondo() -> void:
	draw_set_transform_matrix(Transform2D.IDENTITY)
	# Movimiento sutil continuo de cámara sobre portada.jpg sin mostrar bordes.
	var zoom := 1.05 + 0.025 * sin(_t * 0.16)
	var margen := size * (zoom - 1.0)
	var off := Vector2(sin(_t * 0.13) * 0.5 + 0.5, cos(_t * 0.10) * 0.5 + 0.5) * margen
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
	_caja(r, PANEL, 4.0, ACERO, 2, 24)
	# Líneas de escaneo muy sutiles dentro del blindaje.
	for y in range(40, int(r.size.y), 6):
		draw_line(Vector2(4, y), Vector2(r.size.x - 4, y), Color(1, 1, 1, 0.015), 1.0)
	# Esquinas reforzadas en ámbar y remaches metálicos.
	var b := 14.0
	for esq: Array in [
		[Vector2(0, 0), Vector2(b, 0), Vector2(0, b)],
		[Vector2(r.size.x, 0), Vector2(-b, 0), Vector2(0, b)],
		[Vector2(0, r.size.y), Vector2(b, 0), Vector2(0, -b)],
		[Vector2(r.size.x, r.size.y), Vector2(-b, 0), Vector2(0, -b)],
	]:
		draw_line(esq[0], esq[0] + esq[1], AMBAR, 3.0)
		draw_line(esq[0], esq[0] + esq[2], AMBAR, 3.0)
	for rm: Vector2 in [Vector2(10, 48), Vector2(r.size.x - 10, 48), Vector2(10, r.size.y - 10), Vector2(r.size.x - 10, r.size.y - 10)]:
		draw_circle(rm, 3.0, Color(0.03, 0.035, 0.032, 0.9))
		draw_circle(rm + Vector2(-0.6, -0.6), 1.8, Color(0.45, 0.49, 0.44, 0.85))

func _boton_tactico(r: Rect2, texto: String, hace: Callable, primario: bool = false, tam: int = 18, prefijo: String = "", insignia: String = "") -> void:
	var hundido := _zona(r, hace)
	var dib := Rect2(r.position + Vector2(0, 2.0 if hundido else 0.0), r.size)
	if primario:
		var fondo := ROJO_OP.darkened(0.22) if hundido else ROJO_OP
		if not hundido:
			_caja(Rect2(dib.position + Vector2(0, 4), dib.size), Color(0.22, 0.05, 0.04, 0.92), 3.0)
		_caja(dib, fondo, 3.0, ROJO_BORDE.lightened(0.15 if not hundido else 0.0), 2)
		draw_rect(Rect2(dib.position + Vector2(2, 2), Vector2(dib.size.x - 4, 2)), Color(1, 0.82, 0.65, 0.25))
		draw_rect(Rect2(dib.position, Vector2(6, dib.size.y)), AMBAR_CLARO)
		var etiqueta := (prefijo + "  " + texto) if prefijo != "" else texto
		_centro(dib, etiqueta, tam, Color("fff6e3"), _letra)
		return
	var fondo_s := PANEL_ALTO.lightened(0.09) if hundido else PANEL_ALTO
	_caja(dib, fondo_s, 3.0, AMBAR if hundido else ACERO, 1)
	draw_rect(Rect2(dib.position, Vector2(4, dib.size.y)), AMBAR_CLARO if hundido else Color(AMBAR, 0.65))
	if insignia != "":
		var ancho_ins := _ancho(insignia, 13, _letra) + 18.0
		_texto(dib.position + Vector2(18, (dib.size.y - tam * 1.1) * 0.5), dib.size.x - ancho_ins - 34.0, texto, tam, CREMA, _letra)
		var ir := Rect2(dib.end.x - ancho_ins - 12.0, dib.get_center().y - 12.0, ancho_ins, 24.0)
		_caja(ir, INSET, 2.0, Color(AMBAR, 0.55), 1)
		_centro(ir, insignia, 12, AMBAR_CLARO, _letra)
	else:
		_centro(dib, texto, tam, CREMA, _letra)

func _dibujar_ficha_radio(o: Vector2, r: Rect2) -> void:
	_en(o + r.position)
	_caja(Rect2(Vector2.ZERO, r.size), PANEL, 3.0, ACERO, 2, 16)
	draw_rect(Rect2(0, 0, r.size.x, 3), AMBAR)
	var dentro := Rect2(8, 10, r.size.x - 16, r.size.y - 44)
	_imagen(Datos.arte("retrato_mori"), dentro, true)
	# Líneas sutiles de transmisión de radio sobre el retrato.
	for y in range(int(dentro.position.y), int(dentro.end.y), 4):
		draw_line(Vector2(dentro.position.x, y), Vector2(dentro.end.x, y), Color(0, 0, 0, 0.16), 1.0)
	draw_rect(dentro, Color(AMBAR, 0.45), false, 1.0)
	_texto(Vector2(10, r.size.y - 29), r.size.x - 20, "MORI · RADIO", 13, AMBAR_CLARO, _letra, 1.0, true)
	_texto(Vector2(10, r.size.y - 14), r.size.x - 20, "ENLACE ACTIVO", 10, GRIS_T, _letra, 1.0, true)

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

# Informe de Inteligencia recuperado de balizas negras.
func _leer() -> void:
	_abrir_hoja(Cuaderno.abierta(principal.datos))

# Sin prólogo superado no hay taller al que volver.
func _continuar() -> void:
	if int(principal.datos.avance) == 0:
		principal.desplegar("prologo", principal.datos.puestos.has("prologo"))
	else:
		principal.hangar()

func _empezar() -> void:
	principal.datos.empezada = 1
	Guardado.guardar(principal.datos)
	principal.intro()
