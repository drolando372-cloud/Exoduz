# Escena de prueba: la línea del campo de tiro, sin niebla, de tarde o de noche. No cuenta una
# historia; sirve para juzgar disparos, fuego, choques, la horda en tropel y cuántos aguanta.
extends "res://scripts/operacion/mision.gd"

const NORTE := -PI / 2.0
const PUESTOS := [1930, 1980, 2030, 2130, 2180]
const BLINDADOS := [1955, 2005, 2055, 2105, 2155]
const PELOTONES := [1942, 1992, 2018, 2068, 2092, 2142]
const FLANCOS := [[2080, 402, "MANTENGA EL CENTRO"], [1968, 404, "REFUERCE EL FLANCO OESTE"], [2080, 402, "VUELVA AL CENTRO"], [2168, 404, "REFUERCE EL FLANCO ESTE"]]
# Autos cruzados en el camino a la línea y árboles sueltos alrededor.
const AUTOS := [["coche_0", 2081, 437, 0.3], ["coche_3", 2074, 431, 1.4], ["coche_5", 2088, 425, -0.5], ["coche_2", 2066, 443, 2.2], ["coche_7", 2095, 441, 0.9], ["coche_4", 2050, 432, 0.1], ["coche_1", 2112, 434, 1.8], ["coche_6", 2036, 438, -0.8], ["coche_0", 2125, 444, 2.8], ["coche_2", 1985, 436, 0.6], ["coche_4", 2172, 437, 1.2]]
const ARBOLES := [["fi_josue_alto", 2070, 452, 1.0], ["fi_josue_joven", 2090, 448, 2.0], ["fi_josue_alto", 2101, 430, 0.4], ["fi_josue_seco", 2058, 424, 1.9], ["fi_josue_joven", 2044, 446, 3.0], ["fi_josue_alto", 2118, 424, 2.4], ["fi_josue_seco", 2020, 430, 0.8], ["fi_josue_alto", 1970, 446, 1.6], ["fi_josue_joven", 2150, 446, 2.7]]

var hora := 0.0
var _suelta := -1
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
	op.avisos_dados["apagado"] = true
	op.artilleria = op.RECARGA_ARTILLERIA
	hora = op.atmosfera.noche
	for a: Array in AUTOS + ARBOLES:
		var o: Dictionary = op.mundo._poner(a[0], m(a[1], a[2]), a[3])
		op.mundo._archivar(o)
	colocar(m(2080, 466), NORTE)
	for x: int in PUESTOS:
		_tanques.append(_en_linea("tanque", x, 402))
	for x: int in BLINDADOS:
		_blindados.append(_en_linea("blindado", x, 416))
	for x: int in PELOTONES:
		_pelotones.append(_en_linea("peloton", x, 407, 6))
	_rotulo = Estilo.texto("", 19, Estilo.HUESO)
	_rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	op._capa.add_child(_rotulo)
	op._capa.move_child(_rotulo, 1)
	_guion()

func _en_linea(tipo: String, x: float, y: float, cuantos: int = 0) -> Node2D:
	var u := aliado(tipo, x, y, NORTE, [], cuantos)
	u.vigila = u.position + Vector2(0, -900)
	u.vida *= 2.2 if cuantos > 0 else 1.6
	u.maxima = u.vida
	return u

# La manada de los que caen vivos de un casco: siempre hay una.
func manada_suelta() -> int:
	if _suelta < 0 or op.marea.vivos[_suelta] <= 0:
		_suelta = op.marea.nueva_manada(op.marea.ATACA, op.tanque.position, 1.2)
	return maxi(0, _suelta)

func _guion() -> void:
	op.tablero.anunciar("FORT IRWIN, CAMPO DE TIRO")
	orden = "VAYA A SU PUESTO EN LA LÍNEA"
	destino = m(2080, 402)
	await espera(1.2)
	dice("Hay autos y árboles en medio. Pase por encima.", "wilk")
	await espera(6.0)
	_tope = 160
	soltar(m(2060, 338), 60, op.marea.ATACA, 220.0)
	op.bengala(m(2070, 368), 16.0, 1300.0)
	await hasta(func() -> bool: return op.tanque.position.distance_to(destino) < 260.0, 22.0)
	dice("Ahí vienen. La ametralladora tira sola. FUEGO es para los montones.", "wilk")
	orden = FLANCOS[0][2]
	cerco = true
	op.amplia = 0.92
	_tope = 520
	await espera(16.0)
	dice("Si se le suben, dispare o gire a fondo. Con el casco lleno no se mueve.", "wilk")
	_tope = 1300

func avanzar(delta: float) -> void:
	_medir()
	op.atmosfera.noche = move_toward(op.atmosfera.noche, hora, delta / 5.0)
	op.marea.ascuas.visible = false
	_verter(delta)
	_apoyar(delta)
	_reforzar(delta)
	if not cerco:
		return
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
			op.explotar(o.p, 185.0, 280.0, true)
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
	if _salva <= 0.0:
		_salva = randf_range(15.0, 22.0)
		var c := _donde_mas()
		dice("Fuego de batería en camino. No avancen.", "control")
		for i in 9:
			_obuses.append({"p": c + Vector2(randfn(0.0, 330.0), randfn(0.0, 150.0) - 40.0), "t": 1.6 + i * 0.26 + randf() * 0.2, "silba": false})
	if _aire <= 0.0:
		_aire = randf_range(27.0, 36.0)
		op.aviacion.pasada(_donde_mas(), randf() < 0.5)
	if _bombas <= 0.0:
		_bombas = randf_range(58.0, 74.0)
		dice("Avión entrando. Agachen la cabeza.", "control")
		op.aviacion.bombardeo(_donde_mas() + Vector2(0, -120), randf() < 0.5)

# Por cada tanque que cae llega otro desde atrás.
func _reforzar(delta: float) -> void:
	_refuerzo -= delta
	if _refuerzo > 0.0:
		return
	_refuerzo = 9.0
	for grupo: Array in [[_tanques, PUESTOS, "tanque", 402.0, 0], [_blindados, BLINDADOS, "blindado", 416.0, 0], [_pelotones, PELOTONES, "peloton", 407.0, 6]]:
		for i in grupo[0].size():
			var u: Variant = grupo[0][i]
			if is_instance_valid(u) and not u.caido:
				continue
			var x: float = grupo[1][i] + (8.5 if randf() < 0.5 else -8.5)
			var nuevo := _en_linea(grupo[2], x, 474.0, grupo[4])
			nuevo.ir(camino([[x, 440.0], [x, grupo[3] + 5.0]]), 1.1)
			grupo[0][i] = nuevo
			return

func cambiar_hora() -> void:
	hora = 0.0 if hora >= 0.5 else 1.0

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
		if cerco and _tope >= 1300 and hay > _tope * 0.72:
			_tope = mini(op.marea.MAXIMO, _tope + 170)
	else:
		_bien = 0.0
		if _fps < pide * 0.75:
			_tope = maxi(700, _tope - 220)
	_rotulo.text = "HORDA %d · %d FPS · AGUANTÓ %d" % [hay, roundi(_fps), _aguanto]
	_rotulo.position = Vector2(op.get_viewport_rect().size.x - _rotulo.size.x - 120.0, 34.0)

func parte() -> String:
	return "Enemigos a la vez, ahora: %d. Lo más que su teléfono sostuvo sin bajar de velocidad: %d. Bajas: %d." % [op.marea.cantidad, _aguanto, op.muertes.rastrero]
