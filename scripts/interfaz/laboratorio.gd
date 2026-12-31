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
	_libro("MANIOBRAS", [["MANIOBRAS", queue_redraw], ["VOLVER", cerrado.emit]])
	_titulo("Campo de Maniobras")
	_texto(Vector2(626, 16), 530, "Mapa completo (Ciudad, Base, Línea Norte, Goldstone) · Armas Combinadas y Apoyos 2031.", 18, ROJA)
	_texto(Vector2(32, 58), 520, "SECTOR, VEHÍCULO Y FUERZA ALIADA", 15, Color(TINTA, 0.72), _letra)
	_texto(Vector2(626, 58), 520, "APOYOS, FUERZA ENEMIGA Y CLIMA", 15, Color(TINTA, 0.72), _letra)
	var mitad := 8
	for n in Misiones.LAB.size():
		var fila: Array = Misiones.LAB[n]
		var col := 0 if n < mitad else 1
		var ren := n if n < mitad else n - mitad
		var o := Vector2(32 if col == 0 else 626, 84 + ren * 48)
		_texto(o + Vector2(0, 7), 248, fila[1], 21, TINTA, _gruesa)
		_boton(Rect2(o + Vector2(246, 1), Vector2(54, 36)), "−", _cambiar.bind(fila, -1), TRAZO, 22)
		_centro(Rect2(o + Vector2(302, 1), Vector2(170, 36)), _lee(fila), 18, ROJA, _letra)
		_boton(Rect2(o + Vector2(474, 1), Vector2(54, 36)), "+", _cambiar.bind(fila, 1), TRAZO, 22)
	_boton(Rect2(32, 488, 220, 56), "VALORES INICIALES", _reiniciar, TRAZO, 18)
	_texto(Vector2(268, 494), 344, "Sin grietas ni monstruos: blindados, infantería, taller móvil, Geran-3, 155 mm y A-10.", 15, Color(TINTA, 0.75))
	_boton(Rect2(626, 488, 530, 56), "DESPLEGAR", salir.bind(principal), LLENO)
