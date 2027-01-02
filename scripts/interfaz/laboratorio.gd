# Configuración del Campo de Maniobras: su vehículo, aliados, enemigos (1 a 100), apoyos y clima.
class_name Laboratorio
extends Papel

# Cómo se nombra cada rama en el laboratorio.
const CLASE := {"Pesado": "MBT · Pesado", "Medio": "IFV · Medio", "Cazacarros": "Recon/ATGM · Cazacarros", "Artillería": "MLRS · Artillería", "Ligero": "Ligero"}
const TITULO_ENEMIGO := {"enem_tanques": "MBT", "enem_ifv": "IFV", "enem_caza": "RECON / ATGM", "enem_apoyo": "ARTILLERÍA / MLRS"}
const IZQUIERDA := ["sector", "nacion", "escuadra", "tanques", "blindados", "remolque", "convoy"]
# Alto de cada renglón de la izquierda: siete caben entre la tarjeta y los botones.
const PASO := 36
const TARJETA := Rect2(28, 84, 552, 140)
# Zona de la miniatura dentro de la tarjeta grande.
const MINI := Rect2(84, 92, 214, 124)

var principal: Node
# Con el catálogo abierto se elige entre todos los vehículos a la vez.
var catalogo := false

static func abrir(de: Node) -> Laboratorio:
	var l := Laboratorio.new()
	l.principal = de
	return l

static func salir(principal_: Node) -> void:
	principal_.desplegar("prueba_noche" if int(Misiones.ajuste("hora")) == 1 else "prueba_tarde", false)

func _empieza() -> void:
	_armar()

static func _fila(clave: String) -> Array:
	for fila: Array in Misiones.LAB:
		if fila[0] == clave:
			return fila
	return []

static func _lee(fila: Array) -> String:
	var arr: Array = fila[2]
	return str(arr[clampi(int(Misiones.lab.get(fila[0], fila[3])), 0, arr.size() - 1)])

static func _clase(v: Dictionary) -> String:
	return str(CLASE.get(str(v.get("rama", "")), v.get("rama", "")))

func _cambiar(clave: String, paso: int) -> void:
	var fila: Array = _fila(clave)
	var nuevo: int = posmod(int(Misiones.lab.get(clave, fila[3])) + paso, (fila[2] as Array).size())
	Misiones.lab[clave] = nuevo
	if clave == "nacion":
		# Al cambiar de nación aliada, selecciona automáticamente su MBT insignia.
		var flota: Array = Datos.de_nacion(str(Datos.NACIONES[nuevo]))
		Misiones.lab["tanque"] = maxi(0, Datos.VEHICULOS.find(str(flota[0])))
	elif clave == "tanque":
		_igualar_nacion()
	_armar()

# Mantiene la nación aliada igual a la del vehículo elegido.
func _igualar_nacion() -> void:
	var lugar: int = Datos.NACIONES.find(str(Datos.vehiculo(str(Misiones.ajuste("tanque"))).get("nacion", "")))
	if lugar >= 0:
		Misiones.lab["nacion"] = lugar

func _elegir(id: String) -> void:
	Misiones.lab["tanque"] = Datos.VEHICULOS.find(id)
	_igualar_nacion()
	_ver_catalogo(false)

func _ver_catalogo(si: bool) -> void:
	catalogo = si
	_armar()

func _sumar(clave: String, cuanto: int) -> void:
	Misiones.sumar_enemigos(clave, cuanto)
	queue_redraw()

func _poner(clave: String, valor: int) -> void:
	Misiones.lab[clave] = valor
	queue_redraw()

func _reiniciar() -> void:
	Misiones.lab.clear()
	_armar()

# Las miniaturas son los vehículos de verdad; se rehacen solo cuando cambia alguno.
func _armar() -> void:
	for hijo: Node in _encima.get_children():
		_encima.remove_child(hijo)
		hijo.queue_free()
	if catalogo:
		for i in Datos.NACIONES.size():
			var flota: Array = Datos.de_nacion(str(Datos.NACIONES[i]))
			for j in flota.size():
				_miniatura(str(flota[j]), _mini_catalogo(i, j))
	else:
		_miniatura(str(Misiones.ajuste("tanque")), MINI)
		for i in Misiones.ENEMIGOS.size() if int(Misiones.ajuste("fuerza")) != 0 else 0:
			_miniatura(str(Misiones.modelos_enemigos(str(Misiones.ENEMIGOS[i]))[0]), _mini_enemigo(i))
	queue_redraw()

func _miniatura(id: String, r: Rect2) -> void:
	_tanque(Datos.vehiculo(id), [0, 0, 0, 0], Rect2(HOJA + r.position, r.size), _encima)

func _celda(i: int, j: int) -> Rect2:
	return Rect2(146 + j * 256, 76 + i * 68, 250, 64)

func _mini_catalogo(i: int, j: int) -> Rect2:
	var r := _celda(i, j)
	return Rect2(r.position + Vector2(6, 6), Vector2(88, 52))

func _mini_enemigo(i: int) -> Rect2:
	return Rect2(610, 169 + i * 54, 92, 46)

func _draw() -> void:
	if catalogo:
		_dibujar_catalogo()
		return
	_libro("MANIOBRAS", [["MANIOBRAS", queue_redraw], ["VOLVER", cerrado.emit]])
	_titulo("Campo de Maniobras")
	_tarjeta_propia()
	for i in IZQUIERDA.size():
		var fila: Array = _fila(str(IZQUIERDA[i]))
		_renglon(Vector2(28, 232 + i * PASO), str(fila[1]), i)
		_paso(Vector2(258, 232 + i * PASO), str(IZQUIERDA[i]), _lee(fila))
	_boton(Rect2(604, 16, 300, 40), _reporte, func() -> void:
		_reporte = Telemetria.exportar_ultimo()
		queue_redraw(), TRAZO, 15)
	_fuerza()
	_segmentos(386, "Recarga de apoyos", "apoyo", ["NORMAL", "RÁPIDA 5 s"])
	_segmentos(434, "Hora", "hora", ["DÍA", "NOCHE"])
	var invul := int(Misiones.ajuste("dano")) == 1
	_boton(Rect2(28, 490, 210, 54), "REINICIAR", _reiniciar, TRAZO, 18)
	_boton(Rect2(252, 490, 328, 54), "DAÑO: INVULNERABLE" if invul else "DAÑO: REALISTA", _poner.bind("dano", 0 if invul else 1), TRAZO, 18)
	_boton(Rect2(604, 490, 552, 54), "DESPLEGAR", salir.bind(principal), LLENO, 22)

func _renglon(p: Vector2, que: String, i: int) -> void:
	if i % 2 == 1:
		draw_rect(Rect2(p, Vector2(552, PASO)), Color(TINTA, 0.05))
	_texto(p + Vector2(10, 4), 218.0, que, 21, TINTA, _gruesa)

func _paso(p: Vector2, clave: String, valor: String) -> void:
	_boton(Rect2(p + Vector2(0, 1), Vector2(50, 34)), "−", _cambiar.bind(clave, -1), TRAZO, 22)
	_centro(Rect2(p + Vector2(54, 1), Vector2(214, 34)), valor, 18, ROJA, _letra)
	_boton(Rect2(p + Vector2(272, 1), Vector2(50, 34)), "+", _cambiar.bind(clave, 1), TRAZO, 22)

func _tarjeta_propia() -> void:
	var v: Dictionary = Datos.vehiculo(str(Misiones.ajuste("tanque")))
	_marco(TARJETA, Color(FICHA, 0.75), TINTA, 3)
	draw_rect(MINI, Color(TINTA, 0.10))
	_boton(Rect2(36, 124, 42, 60), "‹", _cambiar.bind("tanque", -1), TRAZO, 30)
	_boton(Rect2(304, 124, 42, 60), "›", _cambiar.bind("tanque", 1), TRAZO, 30)
	_texto(Vector2(360, 99), 200, "SU VEHÍCULO", 13, Color(TINTA, 0.7), _letra)
	_centro_izq(Vector2(360, 114), 200, str(v.nombre), 24, ROJA, _gruesa)
	_centro_izq(Vector2(360, 142), 200, _clase(v), 16, TINTA, _letra)
	_centro_izq(Vector2(360, 160), 200, "%s · %s" % [str(v.nacion), str(v.calibre)], 13, Color(TINTA, 0.8), _letra)
	_boton(Rect2(358, 177, 204, 34), "VER LOS %d" % Datos.VEHICULOS.size(), _ver_catalogo.bind(true), TRAZO, 16)

# Un renglón a la izquierda que se achica hasta caber.
func _centro_izq(p: Vector2, ancho: float, que: String, tam: int, color: Color, f: Font) -> void:
	while tam > 10 and _ancho(que, tam, f) > ancho:
		tam -= 1
	_texto(p, ancho + 40.0, que, tam, color, f)

# A quién se enfrenta: La Horda por oleadas, la columna de una nación, o las dos cosas.
func _fuerza() -> void:
	var cual := int(Misiones.ajuste("fuerza"))
	_texto(Vector2(614, 82), 200.0, "Fuerza enemiga", 21, TINTA, _gruesa)
	for i in 3:
		_segmento(Rect2(812 + i * 116, 76, 112, 40), ["LA HORDA", "NACIÓN", "AMBAS"][i], cual == i, _poner_fuerza.bind(i))
	if cual != 0:
		_enemigos()
		return
	var s: Array = Misiones.SECTORES[int(Misiones.ajuste("sector"))]
	_texto(Vector2(614, 130), 540.0, "%s · %s" % [s[1], s[2]], 17, ROJA, _letra)
	for i in HORDA.size():
		var h: Array = HORDA[i]
		var r := Rect2(604 + (i % 2) * 278, 158 + (i / 2) * 56, 272, 52)
		_marco(r, FICHA, LINEA)
		Miniatura.maquina(self, Miniatura.horda(str(h[0])), Rect2(r.position + Vector2(10, 5), Vector2(70, 42)), Color.WHITE, _suelto)
		_texto(r.position + Vector2(88, 6), 184, h[1], 18, TINTA, _letra)
		_texto(r.position + Vector2(88, 28), 184, h[2], 14, Color(TINTA, 0.7), _gruesa)

var _reporte := "EXPORTAR REPORTE QA"
const HORDA := [["goliath", "GOLIATH", "Fija y rompe la línea"], ["stalker", "STALKER-6", "Flanquea y corta"], ["obelisk", "OBELISK", "Artillería flotante"], ["titan", "TITAN", "Asedio pesado"], ["wraith", "WRAITH", "Caza columnas"], ["arca", "ARCA", "Desembarca por oleadas"], ["leviathan", "LEVIATHAN", "Barrido desde lo alto"]]

func _poner_fuerza(valor: int) -> void:
	Misiones.lab["fuerza"] = valor
	_armar()

func _enemigos() -> void:
	draw_rect(Rect2(604, 122, 552, 42), Color(TINTA, 0.08))
	_texto(Vector2(614, 128), 190.0, "Nación enemiga", 21, TINTA, _gruesa)
	_boton(Rect2(770, 125, 50, 36), "−", _cambiar.bind("bando_en", -1), TRAZO, 22)
	_centro(Rect2(824, 125, 160, 36), _lee(_fila("bando_en")), 18, ROJA, _letra)
	_boton(Rect2(988, 125, 50, 36), "+", _cambiar.bind("bando_en", 1), TRAZO, 22)
	_centro(Rect2(1044, 125, 108, 36), "%d / %d" % [Misiones.total_enemigos(), Misiones.ENEMIGOS_MAX], 18, TINTA, _letra)
	for i in Misiones.ENEMIGOS.size():
		var clave: String = str(Misiones.ENEMIGOS[i])
		var modelos: Array = Misiones.modelos_enemigos(clave)
		var v: Dictionary = Datos.vehiculo(str(modelos[0]))
		var y := 166.0 + i * 54.0
		if i % 2 == 1:
			draw_rect(Rect2(604, y, 552, 53), Color(TINTA, 0.05))
		draw_rect(_mini_enemigo(i), Color(TINTA, 0.10))
		_texto(Vector2(712, y + 5), 200, str(TITULO_ENEMIGO[clave]), 13, TINTA, _letra)
		_centro_izq(Vector2(712, y + 23), 172, str(v.nombre) + (" y otros" if modelos.size() > 1 else ""), 21, ROJA, _gruesa)
		for b: Array in [[888.0, "−10", -10], [942.0, "−", -1], [1050.0, "+", 1], [1104.0, "+10", 10]]:
			_boton(Rect2(float(b[0]), y + 7.0, 50, 40), str(b[1]), _sumar.bind(clave, int(b[2])), TRAZO, 22 if str(b[1]).length() == 1 else 15)
		_centro(Rect2(994, y + 7.0, 54, 40), str(int(Misiones.ajuste(clave))), 22, ROJA, _letra)

# Dos opciones a la vista; la oscura es la que está puesta.
func _segmentos(y: float, que: String, clave: String, nombres: Array) -> void:
	_texto(Vector2(614, y + 8), 200.0, que, 21, TINTA, _gruesa)
	for i in 2:
		_segmento(Rect2(812 + i * 174, y, 170, 40), str(nombres[i]), int(Misiones.ajuste(clave)) == i, _poner.bind(clave, i))

func _segmento(r: Rect2, que: String, puesta: bool, hace: Callable) -> void:
	_zona(r, hace)
	_marco(r, TINTA if puesta else Color(FICHA, 0.35), TINTA)
	_centro(r, que, 17, ROJA if puesta else TINTA, _letra)

func _dibujar_catalogo() -> void:
	_libro("VEHÍCULOS", [["VEHÍCULOS", queue_redraw], ["ATRÁS", _ver_catalogo.bind(false)]])
	_titulo("Elija su vehículo")
	var puesto: String = str(Misiones.ajuste("tanque"))
	for i in Datos.NACIONES.size():
		var nacion: String = str(Datos.NACIONES[i])
		_centro(Rect2(20, 76 + i * 68, 122, 64), nacion, 17, TINTA, _letra)
		var flota: Array = Datos.de_nacion(nacion)
		for j in flota.size():
			var id: String = str(flota[j])
			var v: Dictionary = Datos.vehiculo(id)
			var r := _celda(i, j)
			var suyo: bool = id == puesto
			var hundida := _zona(r, _elegir.bind(id))
			_marco(r, Color(ROJA, 0.20) if suyo else (LINEA if hundida else FICHA), ROJA if suyo else LINEA)
			_centro_izq(r.position + Vector2(100, 9), 142, str(v.nombre), 21, ROJA if suyo else TINTA, _gruesa)
			_centro_izq(r.position + Vector2(100, 37), 142, _clase(v), 13, Color(TINTA, 0.85), _letra)
