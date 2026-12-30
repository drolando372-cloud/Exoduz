# El laboratorio: la línea del campo de tiro con lo que se haya puesto en Misiones.LAB. No cuenta
# una historia; sirve para juzgar aliados, daño, fuego, la horda en tropel y cuántos aguanta.
extends "res://scripts/operacion/mision.gd"

const NORTE := -PI / 2.0
const PUESTOS := [1930, 1980, 2030, 2130, 2180]
const BLINDADOS := [1955, 2005, 2055, 2105, 2155]
const PELOTONES := [1942, 1992, 2018, 2068, 2092, 2142]
const FLANCOS := [[2080, 402, "MANTENGA EL CENTRO"], [1968, 404, "REFUERCE EL FLANCO OESTE"], [2080, 402, "VUELVA AL CENTRO"], [2168, 404, "REFUERCE EL FLANCO ESTE"]]
# Autos cruzados en el camino a la línea y árboles sueltos alrededor.
const AUTOS := [["coche_0", 2081, 437, 0.3], ["coche_3", 2074, 419, 1.4], ["coche_5", 2088, 425, -0.5], ["coche_2", 2006, 453.4, 0.2], ["coche_7", 2098, 446, 0.9], ["coche_4", 2020, 456.6, 3.0], ["coche_1", 2104, 428, 1.8], ["coche_6", 2016, 438, -0.8], ["coche_0", 2146, 436, 2.8], ["coche_2", 1975, 436, 0.6], ["coche_4", 2172, 437, 1.2]]
# Árboles por debajo de los que se pasa: tipo, lugar, giro, ancho de la copa y altura.
const ARBOLES := [["fi_josue_alto", 2062, 431, 1.0, 270, 175], ["fi_josue_alto", 2074, 427, 0.4, 285, 190], ["fi_josue_joven", 2061, 420, 2.0, 190, 135], ["fi_josue_alto", 2079, 414, 2.4, 260, 170], ["fi_josue_seco", 2020, 430, 0.8, 210, 150], ["fi_josue_alto", 2008, 440, 1.7, 270, 180], ["fi_josue_alto", 1970, 444, 1.6, 275, 180], ["fi_josue_joven", 1957, 449, 0.2, 200, 140], ["fi_josue_alto", 2093, 418, 2.9, 260, 170], ["fi_josue_joven", 2150, 446, 2.7, 190, 135], ["fi_josue_alto", 2140, 421, 0.9, 270, 180]]
const COPAS := {"fi_josue_alto": "alto_copa_mezquite", "fi_josue_joven": "alto_copa_josue", "fi_josue_seco": "alto_copa_seca"}
# Por dónde suben los refuerzos sin meterse en un edificio.
const CARRILES := [1935, 1968, 2016, 2069, 2100, 2147, 2190]

var hora := 0.0
var _tanques: Array = []
var _blindados: Array = []
var _pelotones: Array = []
var _tope := 0
var _vierte := 0.0
var _flanco := 0
var _toca_flanco := 55.0
var _salva := 14.0
var _aire := 20.0
var _bombas := 46.0
var _luz := 0.0
var _refuerzo := 14.0
# De cuando en cuando, un Coloso busca subirse a tu tanque.
var _coloso := 34.0
var _obuses: Array[Dictionary] = []
# La medida: cuadros por segundo de los dos últimos segundos y lo más que sostuvo.
var _cuadros := 0
var _suma := 0.0
var _fps := 60.0
var _bien := 0.0
var _aguanto := 0
var _rotulo: Label
var _reloj_real := 0

func empezar(_desde_puesto: bool) -> void:
	guardia = [0, 0]
	goteo = 0
	dureza = 0.42
	op.manadas.sordas = true
	op.mundo.nidos.clear()
	op.permite.motor = false
	op.permite.a10 = true
	op.avisos_dados["apagado"] = true
	op.artilleria = op.RECARGA_ARTILLERIA
	op.a10 = op.RECARGA_A10
	hora = op.atmosfera.noche
	var i := 0
	for a: Array in AUTOS + ARBOLES:
		var o: Dictionary = op.mundo._poner(a[0], m(a[1], a[2]), a[3], float(a[4]) if a.size() > 4 else 0.0)
		op.mundo._archivar(o)
		if a.size() > 4:
			op.alturas.copa(o, COPAS[a[0]] if i % 3 > 0 or a[0] != "fi_josue_alto" else "alto_copa_josue", a[4], a[5])
			i += 1
	_levantar()
	op.alturas.levantar_mapa()
	colocar(m(1948, 455), 0.0)
	for x: int in _centrales(PUESTOS, "tanques"):
		_tanques.append(_en_linea("tanque", x, 402))
	for x: int in _centrales(BLINDADOS, "blindados"):
		_blindados.append(_en_linea("blindado", x, 416))
	for x: int in _centrales(PELOTONES, "pelotones"):
		_pelotones.append(_en_linea("peloton", x, 407, 6))
	op.invulnerable = op.invulnerable or int(Misiones.ajuste("dano")) == 1
	_rotulo = Estilo.texto("", 19, Estilo.HUESO)
	_rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	op._capa.add_child(_rotulo)
	op._capa.move_child(_rotulo, 1)
	_guion()

# Los primeros puestos desde el centro de la línea hacia fuera.
func _centrales(puestos: Array, clave: String) -> Array:
	var orden_x := puestos.duplicate()
	orden_x.sort_custom(func(a: int, b: int) -> bool: return absi(a - 2070) < absi(b - 2070))
	return orden_x.slice(0, int(Misiones.ajuste(clave)))

# Dos hileras de camiones que cruzan detrás de la línea, ida y vuelta, para ver cómo rodean.
func _convoy() -> void:
	var lista: Array[Node2D] = []
	for i in int(Misiones.ajuste("camiones")):
		lista.append(aliado("camion", 1930 - i * 13.0, 424, 0.0))
	var ida := true
	while not lista.is_empty():
		for i in lista.size():
			var fin := (2180.0 if ida else 1920.0) - i * 13.0 * (1.0 if ida else -1.0)
			lista[i].ir(camino([[2050, 424], [fin, 424]]), 1.0)
		await hasta(func() -> bool: return lista.all(func(u: Variant) -> bool: return not is_instance_valid(u) or u.caido or u.llego()), 70.0)
		lista = lista.filter(func(u: Variant) -> bool: return is_instance_valid(u) and not u.caido)
		ida = not ida
		await espera(1.0)

# Una grieta en medio del campo, que se abre y va soltando los suyos.
func _abrir_una() -> void:
	for o: Dictionary in op.especiales:
		if o.tipo == "grieta":
			op.mundo.trasladar(o, m(2064, 374), 0.0)
			o.vida = o.total
			await op.abrir_grieta(o, 3.0)
			while o.vivo:
				if op.marea.cantidad < int(Misiones.ajuste("horda")) + 40:
					brotar(o, 24)
				await espera(7.0)
			return

# Lo que se cruza por encima del camino a la línea.
func _levantar() -> void:
	var alto: Node2D = op.alturas
	# La torre de vigía del mapa cae justo donde va el taller.
	for o: Dictionary in op.mundo.cercanos(m(2045, 436), 120.0):
		if o.tipo == "fi_torre":
			op.mundo.rutas.pintar(op.mundo, o, -1)
			o.solido = false
			o["dentro"] = true
	for x: int in [1956, 1975, 2010, 2029, 2048, 2084, 2106]:
		alto.farola(m(x, 459.8), NORTE)
	alto.farola(m(2075.5, 437), PI)
	alto.farola(m(2058.5, 424), 0.0)
	var linea := []
	for p: Array in [[1938, 447, 1.57], [1972, 447, 1.57], [2012, 446, 1.2], [2036, 464, 1.2], [2072, 464, 1.57], [2110, 464, 1.57]]:
		linea.append(alto.poste(m(p[0], p[1]), p[2]))
	for i in linea.size() - 1:
		alto.cable(linea[i], linea[i + 1])
	alto.viaducto(1992.5 * 25.6, 420.0 * 25.6, 490.0 * 25.6, 235.0, 25.0 * 25.6, 165.0)
	alto.red(m(2068, 445), 330.0, 0.0)
	alto.red(m(2087, 434), 310.0, 1.57)
	op.mundo._archivar(op.mundo._poner("fi_patrulla", m(2089, 432), NORTE))
	alto.caja("edi_taller", m(2046, 440), 33.3 * 25.6, Rect2(20, 0, 764, 262), 125.0, "edi_taller_techo", Rect2(24, 262, 756, 36), true)
	alto._solido(m(2042.5, 445.6), 0.0, Vector2(105, 185))
	alto._solido(m(2035.0, 445.2), 0.0, Vector2(80, 95))
	alto.caja("edi_almacen", m(2122, 441), 30.0 * 25.6, Rect2(0, 20, 434, 252), 110.0, "", Rect2(), false)
	alto.porton(m(1966, 455), 390.0, PI / 2.0)
	alto.torre_agua(m(2162, 442), 235.0)

func _en_linea(tipo: String, x: float, y: float, cuantos: int = 0) -> Node2D:
	var u := aliado(tipo, x, y, NORTE, [], cuantos)
	u.vigila = u.position + Vector2(0, -900)
	u.vida *= 2.2 if cuantos > 0 else 1.6
	u.maxima = u.vida
	return u

func _guion() -> void:
	op.tablero.anunciar("FORT IRWIN, CAMPO DE TIRO")
	orden = "VAYA A SU PUESTO EN LA LÍNEA"
	destino = m(2080, 402)
	await espera(1.2)
	dice("Siga la vía, pase bajo el viaducto y suba a la línea por el taller.", "wilk")
	await espera(9.0)
	var toda := int(Misiones.ajuste("horda"))
	_tope = mini(160, toda)
	if int(Misiones.ajuste("grieta")) == 1:
		_abrir_una()
	_convoy()
	op.bengala(m(2070, 368), 16.0, 1300.0)
	await hasta(func() -> bool: return op.tanque.position.distance_to(destino) < 260.0, 34.0)
	dice("Ahí vienen. La ametralladora tira sola. FUEGO es para los montones.", "wilk")
	orden = FLANCOS[0][2]
	cerco = true
	op.amplia = 0.92
	_tope = mini(520, toda)
	await espera(16.0)
	dice("Los que se suben muerden y lo frenan un poco. La del techo los limpia sola.", "wilk")
	_tope = toda

func avanzar(delta: float) -> void:
	_medir()
	op.marea.ascuas.visible = false
	op.alturas.avanzar(delta)
	_verter(delta)
	_apoyar(delta)
	_reforzar(delta)
	if not cerco:
		return
	_coloso -= delta
	if _coloso <= 0.0:
		_coloso = 46.0 / maxf(1.0, int(Misiones.ajuste("caudillos")) * 0.5)
		if op.colosos.lista.size() < int(Misiones.ajuste("caudillos")):
			op.colosos.nacer(afuera(m(clampf(op.tanque.position.x / 25.6 + randf_range(-16, 16), 1890, 2210), 346), 200.0), 900.0)
	_toca_flanco -= delta
	if _toca_flanco <= 0.0:
		# El peso del ataque cambia de sitio y con él la flecha.
		_toca_flanco = 48.0
		_flanco = (_flanco + 1) % FLANCOS.size()
		orden = FLANCOS[_flanco][2]
		destino = m(FLANCOS[_flanco][0], FLANCOS[_flanco][1])
		op.sonido("radio", -6.0)

# --- La horda ---

func _verter(delta: float) -> void:
	_vierte -= delta
	if _tope <= 0 or _vierte > 0.0 or op.marea.cantidad >= mini(_tope, op.marea.MAXIMO - 130):
		return
	_vierte = 0.14 if _tope >= 900 else 0.30
	# Frente ancho, con el golpe principal sobre el tramo que toca defender.
	var eje: float = FLANCOS[_flanco][0]
	var x := clampf(eje + randfn(0.0, 19.0), 1868.0, 2232.0) if randf() < 0.86 else eje + randf_range(-95.0, 95.0)
	var g := soltar(m(x, randf_range(334.0, 344.0)), 110 if _tope >= 900 else 64, op.marea.ATACA, 230.0)
	if g >= 0:
		op.marea.brio[g] = randf_range(1.15, 1.5)

# --- Lo que cae del cielo y lo que viene de atrás ---

func _donde_mas() -> Vector2:
	var mejor: Vector2 = m(FLANCOS[_flanco][0], 366)
	var nota := 0.0
	for g in op.marea.MANADAS:
		var c: Vector2 = op.marea.centro[g]
		if op.marea.vivos[g] > 20 and c.y < 388.0 * 25.6:
			var suya: float = op.marea.vivos[g] / (400.0 + c.distance_to(op.tanque.position))
			if suya > nota:
				nota = suya
				mejor = c
	return Vector2(mejor.x, clampf(mejor.y, 345.0 * 25.6, 386.0 * 25.6))

func _apoyar(delta: float) -> void:
	for i in range(_obuses.size() - 1, -1, -1):
		var o := _obuses[i]
		o.t -= delta
		if o.t < 1.15 and not o.silba:
			o.silba = true
			op.sonido("silbido", -7.0 - clampf(o.p.distance_to(op.tanque.position) / 300.0, 0.0, 10.0), randf_range(0.88, 1.15))
		if o.t <= 0.0:
			_obuses.remove_at(i)
			op.explotar(o.p, 180.0, 280.0, true, {}, Vector2.INF, 3, false, 215.0)
	if op.atmosfera.noche > 0.4 and not op.tanque.caido:
		_luz -= delta
		if _luz <= 0.0:
			# De noche siempre hay un par de bengalas colgadas sobre el campo.
			_luz = 7.5
			op.bengala(m(clampf(op.tanque.position.x / 25.6 + randf_range(-34, 34), 1880, 2220), randf_range(362, 378)), 16.0, 1350.0)
	if not cerco:
		return
	_salva -= delta
	_aire -= delta
	_bombas -= delta
	if _salva <= 0.0 and int(Misiones.ajuste("obuses")) == 1:
		_salva = randf_range(15.0, 22.0)
		var c := _donde_mas()
		dice("Fuego de batería en camino. No avancen.", "control")
		for i in 9:
			_obuses.append({"p": c + Vector2(randfn(0.0, 330.0), randfn(0.0, 150.0) - 40.0), "t": 1.6 + i * 0.26 + randf() * 0.2, "silba": false})
	if _aire <= 0.0 and int(Misiones.ajuste("helices")) == 1:
		_aire = randf_range(27.0, 36.0)
		op.aviacion.pasada(_donde_mas(), randf() < 0.5)
	if _bombas <= 0.0 and int(Misiones.ajuste("aviones")) == 1:
		_bombas = randf_range(58.0, 74.0)
		dice("Avión entrando. Agachen la cabeza.", "control")
		op.aviacion.bombardeo(_donde_mas() + Vector2(0, -120), randf() < 0.5)

# Por cada tanque que cae llega otro desde atrás.
func _reforzar(delta: float) -> void:
	_refuerzo -= delta
	if _refuerzo > 0.0:
		return
	_refuerzo = 9.0
	for grupo: Array in [[_tanques, _centrales(PUESTOS, "tanques"), "tanque", 402.0, 0], [_blindados, _centrales(BLINDADOS, "blindados"), "blindado", 416.0, 0], [_pelotones, _centrales(PELOTONES, "pelotones"), "peloton", 407.0, 6]]:
		for i in grupo[0].size():
			var u: Variant = grupo[0][i]
			if is_instance_valid(u) and not u.caido:
				continue
			var x: float = grupo[1][i] + (8.5 if randf() < 0.5 else -8.5)
			var carril: float = CARRILES[0]
			for c: int in CARRILES:
				if absf(c - x) < absf(carril - x):
					carril = c
			var nuevo := _en_linea(grupo[2], carril, 474.0, grupo[4])
			nuevo.ir(camino([[carril, 440.0], [carril, 420.0], [x, grupo[3] + 5.0]]), 1.1)
			grupo[0][i] = nuevo
			return

func cambiar_hora() -> void:
	hora = 0.0 if hora >= 0.5 else 1.0
	op.atmosfera.pasar_a(hora, 14.0, hora < 0.5)

# --- La medida ---

# Con el reloj de verdad: el del juego recorta los cuadros lentos.
func _medir() -> void:
	var ahora := Time.get_ticks_usec()
	var paso := (ahora - _reloj_real) / 1e6
	_reloj_real = ahora
	if paso > 0.5:
		return
	_cuadros += 1
	_suma += paso
	if _suma < 2.0:
		return
	_fps = _cuadros / _suma
	_cuadros = 0
	_suma = 0.0
	var pide := float(Engine.max_fps) if Engine.max_fps > 0 else 60.0
	var hay: int = op.marea.cantidad
	if _fps > pide * 0.88:
		_bien += 1.0
		if _bien >= 2.0:
			_aguanto = maxi(_aguanto, hay)
		if cerco and int(Misiones.ajuste("horda")) >= 1300 and _tope >= 1300 and hay > _tope * 0.72:
			_tope = mini(op.marea.MAXIMO, _tope + 170)
	else:
		_bien = 0.0
		if _fps < pide * 0.75:
			_tope = mini(_tope, maxi(700, _tope - 220))
	_rotulo.text = "HORDA %d · %d FPS · AGUANTÓ %d · BAJAS %d · DE LA LÍNEA %d" % [hay, roundi(_fps), _aguanto, op.muertes.rastrero, op.bajas_aliadas]
	_rotulo.position = Vector2(op.get_viewport_rect().size.x - _rotulo.size.x - 120.0, 34.0)

func parte() -> String:
	return "Enemigos a la vez, ahora: %d. Lo más que su teléfono sostuvo sin bajar de velocidad: %d. Bajas: %d, y %d las hizo la línea." % [op.marea.cantidad, _aguanto, op.muertes.rastrero, op.bajas_aliadas]
