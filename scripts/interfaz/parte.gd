# El parte del final de una misión: la foto, el sello, las cuentas y lo que se gana.
extends Papel

var principal: Node
var victoria := false
var titulo := ""
var frase := ""
# Chatarra, aleación y experiencia.
var pago := [0, 0, 0]
var filas := []
var letra_chica := ""

func _pestanas() -> Array:
	return [["MISIONES", principal.hangar.bind("misiones")], ["VEHÍCULO", principal.hangar.bind("vehiculo")], ["ÁRBOL", principal.hangar.bind("arbol")], ["LIBRETA", principal.hangar.bind("libreta")], ["AJUSTES", principal.hangar.bind("ajustes")]]

func _draw() -> void:
	var datos: Dictionary = principal.datos
	var m := Misiones.ficha(principal.mision)
	_libro("MISIONES", _pestanas())
	_titulo("Parte de la noche" if m.id != "prologo" else "Parte del día")
	_foto(HOJA, Rect2(32, 86, 510, 290), -1.2, Datos.foto(str(m.get("foto_final" if victoria else "foto", "cine_luces"))), str(m.get("pie", "")) if victoria else "Lo último que se supo.", 21, true)
	# El sello, más chico si el título es largo.
	var tam := 44
	while _ancho(titulo, tam, _letra) > 440.0:
		tam -= 1
	_en(HOJA + Vector2(42, 398), -2.0)
	_caja(Rect2(0, 0, _ancho(titulo, tam, _letra) + 40, tam + 20), Color.TRANSPARENT, 0.0, Color("a3352a"), 4)
	_texto(Vector2(20, 12), 700, titulo, tam, Color("a3352a"), _letra)
	_en(HOJA)
	_texto(Vector2(40, 470), 510, frase, 27 if frase.length() < 90 else 23)
	var y := 74.0
	for f: Array in filas:
		_imagen(Datos.arte(f[0]), Rect2(626, y, 50, 46), f[0] == "retrato_nora")
		_texto(Vector2(692, y + 7), 300, f[1], 30, TINTA, _gruesa)
		_derecha(Vector2(1156, y + 12), f[2], 25, ROJA)
		y += 58.0
	_premio(datos)
	_en(HOJA)
	# Lo que mide el teléfono, para poder contarlo.
	_texto(Vector2(626, 446), 545, letra_chica, 15, Color(TINTA, 0.8), _mano, 1.0)
	_en(HOJA)
	var seguir: Callable = principal.hangar
	if victoria:
		_boton(Rect2(626, 496, 200, 54), "Repetir", principal.desplegar.bind(m.id, false))
		_boton(Rect2(842, 496, 314, 54), "CONTINUAR", seguir, LLENO)
	elif datos.puestos.has(m.id):
		_boton(Rect2(626, 496, 200, 54), "Al taller", seguir)
		_boton(Rect2(842, 496, 314, 54), "SEGUIR DESDE AQUÍ", principal.desplegar.bind(m.id, true), LLENO, 23)
	else:
		_boton(Rect2(626, 496, 200, 54), "Al taller", seguir)
		_boton(Rect2(842, 496, 314, 54), "OTRA VEZ", principal.desplegar.bind(m.id, false), LLENO)

func _premio(datos: Dictionary) -> void:
	_en(HOJA + Vector2(626, 312), -0.7, Vector2(265, 66))
	_caja(Rect2(0, 0, 530, 132), FICHA, 0.0, Color.TRANSPARENT, 0, 7)
	_cinta_pegante(Vector2(190, -12))
	var x := 20.0
	if datos.estrena != "":
		var v := Datos.vehiculo(datos.estrena)
		_imagen(Datos.foto(v.tarjeta), Rect2(12, 12, 170, 108), true)
		x = 196.0
		_texto(Vector2(x, 10), 326, "Vehículo nuevo: " + str(v.nombre), 28, TINTA, _gruesa)
		_texto(Vector2(x, 42), 322, v.texto, 21)
	else:
		_texto(Vector2(x, 12), 480, "Lo que trajo de vuelta" if victoria else "Lo que alcanzó a guardar", 30, TINTA, _gruesa)
		_texto(Vector2(x, 46), 480, "Ya está en el taller." if victoria else "El resto se quedó en el camino.", 24)
	for i in 3:
		var n := "+%d" % int(pago[i])
		if i < 2:
			_imagen(Datos.arte(["i_chatarra", "i_aleacion"][i]), Rect2(x, 94, 36, 30))
			x += 40.0
		else:
			n += " exp."
		_texto(Vector2(x, 100), 200, n, 20, TINTA, _letra)
		x += _ancho(n, 20, _letra) + 18.0
