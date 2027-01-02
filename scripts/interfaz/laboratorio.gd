# Configuración del Campo de Maniobras: 7 naciones, 28 vehículos modernos, sectores y apoyos.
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
	var arr: Array = fila[2]
	var i: int = clampi(int(Misiones.lab.get(fila[0], fila[3])), 0, arr.size() - 1)
	if fila[0] == "tanque":
		return str(Datos.vehiculo(str(arr[i])).get("nombre", arr[i]))
	return str(arr[i])

func _cambiar(fila: Array, paso: int) -> void:
	var clave: String = str(fila[0])
	var arr: Array = fila[2]
	var i: int = int(Misiones.lab.get(clave, fila[3]))
	var nuevo: int = posmod(i + paso, arr.size())
	Misiones.lab[clave] = nuevo
	if clave == "nacion":
		# Al cambiar de nación aliada, selecciona automáticamente su MBT insignia.
		var flota_n: Array = Datos.de_nacion(str(Datos.NACIONES[nuevo]))
		var idx_t: int = Datos.VEHICULOS.find(str(flota_n[0])) if not flota_n.is_empty() else 0
		Misiones.lab["tanque"] = maxi(0, idx_t)
	elif clave == "tanque":
		# Mantiene sincronizada la nación aliada con el vehículo elegido.
		var v_nac: String = str(Datos.vehiculo(str(arr[nuevo])).get("nacion", "Estados Unidos"))
		var idx_n: int = Datos.NACIONES.find(v_nac)
		if idx_n >= 0:
			Misiones.lab["nacion"] = idx_n
	queue_redraw()

func _alternar_dano() -> void:
	Misiones.lab["dano"] = 0 if int(Misiones.lab.get("dano", 0)) == 1 else 1
	queue_redraw()

func _reiniciar() -> void:
	Misiones.lab.clear()
	queue_redraw()

func _draw() -> void:
	_libro("MANIOBRAS", [["MANIOBRAS", queue_redraw], ["VOLVER", cerrado.emit]])
	_titulo("Campo de Maniobras")
	var vid: String = str(Misiones.ajuste("tanque"))
	var vd: Dictionary = Datos.vehiculo(vid)
	var resumen := "%s · %s · %s (%s)" % [str(vd.get("nombre", vid)), str(vd.get("rama", "MBT")), str(vd.get("calibre", "120 mm")), str(vd.get("nacion", ""))]
	_texto(Vector2(510, 18), 648, resumen, 17, ROJA, _gruesa)
	# Encabezados de columnas con franja sutil.
	draw_rect(Rect2(28, 52, 552, 26), Color(TINTA, 0.08))
	draw_rect(Rect2(604, 52, 552, 26), Color(TINTA, 0.08))
	_texto(Vector2(38, 56), 532, "TU FUERZA BLINDADA Y SECTOR", 15, ROJA, _letra)
	_texto(Vector2(614, 56), 532, "FUERZA ENEMIGA, APOYOS Y CLIMA", 15, ROJA, _letra)
	var mitad: int = ceili(Misiones.LAB.size() * 0.5)
	for n in Misiones.LAB.size():
		var fila: Array = Misiones.LAB[n]
		var col := 0 if n < mitad else 1
		var ren := n if n < mitad else n - mitad
		var x0 := 28.0 if col == 0 else 604.0
		var y0 := 84.0 + ren * 48.0
		if ren % 2 == 1:
			draw_rect(Rect2(x0, y0 - 2.0, 552.0, 42.0), Color(TINTA, 0.04))
		_texto(Vector2(x0 + 10.0, y0 + 8.0), 218.0, str(fila[1]), 19, TINTA, _gruesa)
		_boton(Rect2(x0 + 230.0, y0 + 1.0, 46.0, 36.0), "−", _cambiar.bind(fila, -1), TRAZO, 22)
		_centro(Rect2(x0 + 278.0, y0 + 1.0, 222.0, 36.0), _lee(fila), 17 if str(fila[0]) == "tanque" else 18, ROJA, _letra)
		_boton(Rect2(x0 + 502.0, y0 + 1.0, 46.0, 36.0), "+", _cambiar.bind(fila, 1), TRAZO, 22)
	var invul := int(Misiones.ajuste("dano")) == 1
	_boton(Rect2(28, 486, 210, 56), "REINICIAR", _reiniciar, TRAZO, 18)
	_boton(Rect2(252, 486, 328, 56), "DAÑO: INVULNERABLE" if invul else "DAÑO: REALISTA", _alternar_dano, TRAZO, 18)
	_boton(Rect2(604, 486, 552, 56), "DESPLEGAR EN SECTOR", salir.bind(principal), LLENO, 22)
