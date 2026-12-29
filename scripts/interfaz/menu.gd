# La portada: la libreta cerrada sobre el atardecer del catorce de noviembre.
extends Papel

const Cuaderno := preload("res://scripts/interfaz/cuaderno.gd")
var principal: Node
var _abierta: Papel

func _empieza() -> void:
	pass

func _draw() -> void:
	_zonas.clear()
	draw_set_transform_matrix(Transform2D.IDENTITY)
	_imagen(preload("res://arte/menu/portada.jpg"), Rect2(Vector2.ZERO, size), true)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x * 0.6, 0), Vector2(size.x * 0.6, size.y), Vector2(0, size.y)]), PackedColorArray([Color(0, 0, 0, 0.6), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.6)]))
	var datos: Dictionary = principal.datos
	var empezada := int(datos.empezada) == 1
	var o := Vector2(44, 26)
	_en(o, -1.2, Vector2(250, 280))
	_caja(Rect2(0, 0, 500, 560), CUERO, 6.0, Color.TRANSPARENT, 0, 26)
	draw_rect(Rect2(24, 0, 476, 560), PAPEL)
	for y in range(29, 560, 30):
		draw_line(Vector2(24, y), Vector2(500, y), Color(0.35, 0.48, 0.63, 0.15), 1.0)
	_texto(Vector2(54, 34), 440, "EXTERMINIO", 62, ROJA, _letra)
	_texto(Vector2(56, 100), 420, "Fort Irwin, 14 de noviembre de 2031", 25)
	_boton(Rect2(54, 146, 420, 78), "CONTINUAR" if empezada else "EMPEZAR", _continuar if empezada else _empezar, LLENO, 32)
	var toca := Misiones.siguiente(datos)
	var dice := "Prólogo. Son las 16:30."
	if empezada and not toca.is_empty() and toca.id == "mision_1":
		dice = "Misión 1. Son las 02:00."
	elif empezada and toca.is_empty():
		dice = "Amaneció. Falta la misión 2."
	_texto(Vector2(58, 240), 420, dice, 25, ROJA, _gruesa)
	_boton(Rect2(54, 286, 420, 58), "Libreta de Mori", _leer)
	_boton(Rect2(54, 358, 420, 58), "Laboratorio de pruebas", _laboratorio)
	_boton(Rect2(54, 430, 204, 58), "Ajustes", _opciones)
	_boton(Rect2(270, 430, 204, 58), "Ver el prólogo", principal.intro if empezada else _empezar, TRAZO, 21)
	_texto(Vector2(56, 506), 420, "Hasta que amanezca.", 27)
	# Mori, pegada en la esquina.
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var fuera := (size.x - 1356.0 * _base.get_scale().x) * 0.5 / _base.get_scale().x
	_foto(Vector2(fuera, 0), Rect2(1140, 372, 168, 200), 3.0, Datos.arte("retrato_mori"), "Mori", 21, true)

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

# Lo que Mori fue anotando.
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
