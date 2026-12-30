# Lo que se arma antes de una batalla de prueba: dos columnas (aliados / grietas y enemigos).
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
	var i: int = clampi(int(Misiones.lab.get(fila[0], fila[3])), 0, (fila[2] as Array).size() - 1)
	return Datos.vehiculo(fila[2][i]).nombre if fila[0] == "tanque" else str(fila[2][i])

func _cambiar(fila: Array, paso: int) -> void:
	var i: int = int(Misiones.lab.get(fila[0], fila[3]))
	Misiones.lab[fila[0]] = posmod(i + paso, (fila[2] as Array).size())
	queue_redraw()

func _reiniciar() -> void:
	Misiones.lab.clear()
	queue_redraw()

func _draw() -> void:
	_libro("PRUEBAS", [["PRUEBAS", queue_redraw], ["VOLVER", cerrado.emit]])
	_titulo("Laboratorio de pruebas")
	_texto(Vector2(626, 16), 530, "Configure grietas cerrables, oleadas y aliados reales. No afecta su campaña ni da premios.", 20, ROJA)
	_texto(Vector2(32, 62), 520, "VEHÍCULO Y ALIADOS", 15, Color(TINTA, 0.72), _letra)
	_texto(Vector2(626, 62), 520, "GRIETAS, ENEMIGOS Y CAMPO", 15, Color(TINTA, 0.72), _letra)
	var mitad := 8
	for n in Misiones.LAB.size():
		var fila: Array = Misiones.LAB[n]
		var col := 0 if n < mitad else 1
		var ren := n if n < mitad else n - mitad
		var o := Vector2(32 if col == 0 else 626, 86 + ren * 48)
		_texto(o + Vector2(0, 9), 248, fila[1], 23, TINTA, _gruesa)
		_boton(Rect2(o + Vector2(246, 2), Vector2(54, 40)), "−", _cambiar.bind(fila, -1), TRAZO, 24)
		_centro(Rect2(o + Vector2(302, 2), Vector2(170, 40)), _lee(fila), 20, ROJA, _letra)
		_boton(Rect2(o + Vector2(474, 2), Vector2(54, 40)), "+", _cambiar.bind(fila, 1), TRAZO, 24)
	_boton(Rect2(32, 488, 220, 56), "VALORES INICIALES", _reiniciar, TRAZO, 18)
	_texto(Vector2(270, 496), 340, "Solo incluye grietas y enemigos existentes (Rastreadores y Caudillos).", 16, Color(TINTA, 0.75))
	_boton(Rect2(626, 488, 530, 56), "PROBAR", salir.bind(principal), LLENO)
