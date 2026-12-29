# Lo que se arma antes de una batalla de prueba: un renglón por cada cosa que se puede cambiar.
class_name Laboratorio
extends Papel

var principal: Node

static func abrir(de: Node) -> Laboratorio:
	var l := Laboratorio.new()
	l.principal = de
	return l

static func salir(principal_: Node) -> void:
	principal_.desplegar("prueba_noche" if int(Misiones.ajuste("hora")) == 1 else "prueba_tarde", false)

static func _lee(fila: Array) -> String:
	var i: int = Misiones.lab.get(fila[0], fila[3])
	return Datos.vehiculo(fila[2][i]).nombre if fila[0] == "tanque" else str(fila[2][i])

func _cambiar(fila: Array, paso: int) -> void:
	var i: int = Misiones.lab.get(fila[0], fila[3])
	Misiones.lab[fila[0]] = posmod(i + paso, (fila[2] as Array).size())
	queue_redraw()

func _draw() -> void:
	_libro("PRUEBAS", [["PRUEBAS", queue_redraw], ["VOLVER", cerrado.emit]])
	_titulo("Laboratorio de pruebas")
	_texto(Vector2(626, 18), 530, "Arme su batalla en el campo de tiro. No da premios ni cambia su partida.", 24, ROJA)
	for n in Misiones.LAB.size():
		var fila: Array = Misiones.LAB[n]
		var o := Vector2(32 if n < 7 else 626, 88 + n % 7 * 56)
		_texto(o + Vector2(0, 8), 260, fila[1], 26, TINTA, _gruesa)
		_boton(Rect2(o + Vector2(252, 0), Vector2(56, 46)), "−", _cambiar.bind(fila, -1), TRAZO, 26)
		_centro(Rect2(o + Vector2(310, 0), Vector2(156, 46)), _lee(fila), 22, ROJA, _letra)
		_boton(Rect2(o + Vector2(468, 0), Vector2(56, 46)), "+", _cambiar.bind(fila, 1), TRAZO, 26)
	_boton(Rect2(626, 488, 530, 58), "PROBAR", salir.bind(principal), LLENO)
