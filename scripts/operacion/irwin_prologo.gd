# Prólogo: el último sol. Del campo de tiro al museo, en el mejor tanque del mundo y después
# en el único que arranca. Cada lección espera a que la hagas.
extends "res://scripts/operacion/mision.gd"

const NORTE := -PI / 2.0
# Los de la línea, de oeste a este. El hueco de 2080 es el tuyo.
const TANQUES := [[7, 1880], [6, 1930], [5, 1980], [4, 2030], [2, 2130], [3, 2180]]
const BLINDADOS := [1905, 1955, 2005, 2055, 2105, 2155]
const PELOTONES := [1896, 1946, 1996, 2052, 2108]
const PUESTO := Vector2(2080, 402)
const AUTOBUS := [[2059, 762], [2059, 1190], [2050, 1196], [2001, 1197], [1950, 1224], [1942, 1240], [1942, 1315], [1954, 1325], [2020, 1322], [2042, 1312]]

var _grieta := {}
var _brilla := 6.0
var _tanques := {}
var _blindados: Array[Node2D] = []
var _pelotones: Array[Node2D] = []
var _halcones: Array[Node2D] = []
var _bus: Node2D
var _soldados: Array[Node2D] = []
# La batalla: cuántas a la vez y hasta cuándo.
var _tope := 0
var _vierte := 0.0
var _apagados := 0.0

func empezar(_desde_puesto: bool) -> void:
	guardia = [90, 60]
	dureza = 0.45
	piso = 0.35
	goteo = 0
	op.manadas.sordas = true
	op.permite.canon = false
	op.permite.artilleria = false
	op.permite.motor = false
	op.avisos_dados["apagado"] = true
	_grieta = op.especiales.filter(func(o: Dictionary) -> bool: return o.tipo == "grieta")[0]
	_guion(int(guardado("etapa", 1)))

func trecho() -> float:
	return 0.05

func parte() -> String:
	return ""

func _guion(etapa: int) -> void:
	if etapa <= 1:
		await _campo_de_tiro()
		await _las_17_12()
		await _hombre()
		await _linea()
	else:
		op.tablero.marcados = true
		_restos()
	if etapa <= 2:
		await _silencio(etapa == 2)
		await _lo_que_queda()
	if etapa <= 3:
		await _unica_luz(etapa == 3)
		await _museo()
	await _puerta(etapa == 4)

# --- 1. Campo de tiro ---

func _formar_linea() -> void:
	for dato: Array in TANQUES:
		_tanques[dato[0]] = aliado("tanque", dato[1], 402, NORTE)
	for x: int in BLINDADOS:
		_blindados.append(aliado("blindado", x, 426, NORTE))
	for x: int in PELOTONES:
		_pelotones.append(aliado("peloton", x, 396, NORTE, [], 6))
	for x: int in [2255, 2300]:
		var h := aliado("helicoptero", x, 375, NORTE)
		_halcones.append(h)
	for u: Node2D in op.unidades.lista:
		u.intocable = true
		u.callada = true
		u.vigila = u.position + Vector2(0, -900)

func _blanco(x: float, y: float) -> Dictionary:
	var o: Dictionary = op.mundo._poner("fi_blancos", m(x, y))
	op.mundo._archivar(o)
	return o

func _campo_de_tiro() -> void:
	op.atmosfera.dia = 1.0
	op.escena = true
	_formar_linea()
	var blancos := [_blanco(2080, 379.5), _blanco(2064, 382), _blanco(2096, 382)]
	op.camara = m(2090, 430)
	op.acerca = 0.62
	op.ojo = m(2060, 440)
	op.tablero.anunciar("FORT IRWIN, CALIFORNIA · 16:51")
	_volar_en_ronda()
	_tirar_al_blanco()
	await espera(3.2)
	await habla("Veinte dólares a que el nuevo no le da ni al desierto.", "acosta")
	await volver()
	dice("Con calma. Suelte el freno y deje que ruede.", "wilk")
	orden = "VE A TU PUESTO EN LA LÍNEA"
	destino = m(PUESTO.x, PUESTO.y)
	await leccion("mover", "ARRASTRA PARA CONDUCIR\nEl tanque va hacia donde empujas la palanca")
	await hasta(func() -> bool: return op.tanque.position.distance_to(op.mundo.inicio) > 420.0)
	await leccion("orden", "LO QUE TOCA HACER\nAquí lo lees, y la flecha te lleva. Amarilla, ir a mirar.\nVerde, rescatar. Roja, terminar con algo.")
	await leccion("mapa", "ESTE ES TU MAPA\nTú eres la flecha negra. Tócalo cuando quieras verlo entero.")
	await hasta_cerca(destino, 110.0)
	orden = "APUNTA AL BLANCO"
	destino = blancos[0].p
	op.permite.canon = true
	if blancos[0].vivo:
		await leccion("apuntar", "ARRASTRA PARA APUNTAR\nLa torreta gira despacio: espera a que llegue al círculo.", func() -> Vector2: return blancos[0].p)
	orden = "DISPARA A LOS BLANCOS"
	op.apuntar_a(blancos[0].p)
	await leccion("fuego", "TOCA FUEGO\nEl proyectil cae donde está la mira")
	# Nadie corre: la prueba dura lo que tú tardes.
	await hasta(func() -> bool: return blancos.any(func(o: Dictionary) -> bool: return not o.vivo))
	await espera(0.7)
	dice("Acosta me debe veinte.", "mori")
	await hasta(func() -> bool:
		var quedan := blancos.filter(func(o: Dictionary) -> bool: return o.vivo)
		if not quedan.is_empty():
			destino = quedan[0].p
		return quedan.is_empty())
	await espera(1.0)
	await habla("Fue el viento.", "acosta")

func _volar_en_ronda() -> void:
	_halcones[0].ir(camino([[2240, 330], [2000, 300], [1850, 360], [2050, 440], [2255, 400], [2260, 330], [1980, 310], [1900, 380]]), 0.8)
	_halcones[1].ir(camino([[2280, 440], [2100, 450], [1900, 430], [1880, 330], [2120, 300], [2260, 380]]), 0.7)

# Los de al lado también practican.
func _tirar_al_blanco() -> void:
	while op.atmosfera.dia > 0.5 and op.atmosfera.muro < 0.0 and not op.terminado:
		await espera(randf_range(1.3, 2.8) if not op.escena else 1.5)
		if op.atmosfera.muro < 0.0 and op.atmosfera.dia > 0.5:
			var u: Node2D = _tanques.values().pick_random()
			op.unidades.canonazo(u, u.position + Vector2(randf_range(-90, 90), -1650))

# --- 2. Las 17:12 ---

func _las_17_12() -> void:
	orden = ""
	op.escena = true
	op.mandos.soltar()
	op.atmosfera.muro = -5e5
	op.tablero.anunciar("17:12")
	op.principal.sonido.musica(0.0)
	var va := 0.0
	var toca := 0.0
	while va < 11.0:
		var delta: float = await op.cuadro
		va += delta
		toca -= delta
		op.sacudida = maxf(op.sacudida, lerpf(3.0, 13.0, sin(va / 11.0 * PI)))
		if toca <= 0.0:
			toca = 0.42
			op.sonido("desgarro", 3.0, 0.32)
			op.sonido("rugido", 2.0, 0.22)
			op.sonido("explosion", -6.0, 0.25)
			Input.vibrate_handheld(400)
	op.sacudida = 0.0
	await espera(2.6)
	await habla("Salió de todas las radios a la vez. Hasta de las apagadas.", "mori")
	op.camara = m(1965, 395)
	op.acerca = 0.58
	for h in _halcones:
		h.ir(camino([[2120, 385], [2150, 380]]), 0.5)
	# Un muro de seiscientos metros cruza el desierto en menos de un minuto.
	var desde := 1690.0 * 25.6
	op.atmosfera.muro = desde
	dice("Al oeste. Eso no es polvo.", "wilk")
	var tope := 34.0
	va = 0.0
	while va < tope:
		va += await op.cuadro
		op.atmosfera.muro = lerpf(desde, 2420.0 * 25.6, va / tope)
		if op.atmosfera.muro > 1950.0 * 25.6 and op.camara.x < 2050.0 * 25.6:
			op.camara = m(2085, 398)
			dice("Se está tragando el sol.", "acosta")
	op.atmosfera.dia = 0.0
	op.apagar_motor(true)
	op.sonido("apagado", 0.0, 0.8)
	await espera(1.0)
	await habla("Se ahogó el motor. Sin motor no hay faros. Enciéndalo usted, el botón es ese.", "wilk")
	await volver()
	op.permite.motor = true
	orden = "ENCIENDE EL MOTOR"
	destino = Vector2.ZERO
	await leccion("encender", "TOCA MOTOR PARA ENCENDERLO\nCon el motor vuelven los faros. Sin luz no se ve nada.")
	await hasta(func() -> bool: return not op.motor_parado and op._arranca <= 0.0)
	await espera(1.4)

# --- 3. El hombre entre los blancos ---

func _hombre() -> void:
	orden = ""
	var donde := m(2080, 367)
	var figura := aliado("gente", 2080, 367, PI / 2.0, ["hombre"])
	figura.intocable = true
	figura.oculta = true
	figura.vigila = donde + Vector2(400, -200)
	var siluetas := []
	for i in 10:
		siluetas.append(_blanco(2050 + i * 6.7, 357.0 - 3.0 * (i % 2)))
	await mirar(donde, Color(0.66, 0.70, 0.64, 0.34), 560.0, 1.7)
	await habla("¡Alto el fuego! ¡Hay una persona en el campo de tiro!", "sargento")
	await habla("¿De dónde salió? Ahí no había nadie.", "acosta")
	var soldado := aliado("peloton", 2072, 393, NORTE, ["soldado_linterna"])
	soldado.intocable = true
	soldado.oculta = true
	soldado.callada = true
	soldado.ir(camino([[2075, 386], [2077, 373], [2079.4, 370]]), 0.75)
	op.camara = m(2079, 370)
	await hasta(func() -> bool: return soldado.llego(), 14.0)
	await habla("Oiga, amigo. ¿Está herido?", "soldado")
	# No se mueve. Cuando él habla, gira la cabeza.
	figura.vigila = soldado.position
	op.sonido("chasquidos", -4.0, 0.6)
	await espera(1.6)
	dice("Las siluetas de atrás. Se están cayendo solas.", "mori")
	op.camara = m(2080, 362)
	op.acerca = 1.1
	for i in siluetas.size():
		await espera(0.55 if i < 3 else 0.16)
		if siluetas[i].vivo:
			op.romper(siluetas[i])
	await espera(0.5)
	op.unidades.quitar(soldado)
	op.unidades.quitar(figura)
	op.alumbrado = {}
	op.sonido("chillido", 3.0, 0.7)
	op.sonido("aullido", 3.0, 0.8)
	op.sacudida = 9.0
	await espera(1.2)
	await volver()

# --- 4. La línea de tiro ---

func avanzar(delta: float) -> void:
	_apagar_barrio(delta)
	if _tope <= 0:
		return
	_vierte -= delta
	if _vierte > 0.0 or op.marea.cantidad > _tope:
		return
	_vierte = 0.42 if _tope > 700 else 0.8
	_brilla -= _vierte
	if _brilla <= 0.0:
		# Cada bengala enseña cuántos son.
		_brilla = 5.0
		op.bengala(m(clampf(op.tanque.position.x / 25.6 + randf_range(-16, 16), 1900, 2200), 372), 12.0, 1250.0)
	# Por el norte y por el oeste, siempre desde donde no llega ninguna luz.
	var p := m(randf_range(1850, 2215), randf_range(338, 350)) if randf() < 0.68 else m(1822, randf_range(360, 450))
	if randf() < 0.4:
		p = m(clampf(op.tanque.position.x / 25.6 + randf_range(-30, 30), 1850, 2215), 346)
	var g := soltar(p, 58 if _tope > 700 else 34, op.marea.ATACA, 190.0)
	if g >= 0:
		op.marea.brio[g] = 1.3

func _linea() -> void:
	for u: Node2D in op.unidades.lista:
		u.callada = false
	_halcones[0].ir(camino([[1960, 385]]))
	_halcones[1].ir(camino([[2150, 383]]))
	op.manadas.sordas = false
	op.permite.canon = true
	op.amplia = 0.8
	cerco = true
	orden = "AGUANTA LA LÍNEA"
	destino = Vector2.ZERO
	_tope = 420
	soltar(m(2075, 352), 60, op.marea.ATACA, 200.0)
	soltar(m(1990, 350), 60, op.marea.ATACA, 200.0)
	op.bengala(m(2076, 366), 16.0)
	await espera(2.0)
	await leccion("apuntar", "APUNTA HACIA ELLOS\nLa ametralladora dispara sola a lo que tenga delante.\nFUEGO es para los montones.", _mas_cercana)
	await espera(9.0)
	dice("¡Los estamos parando! ¡Los estamos parando!", "acosta")
	await espera(12.0)
	dice("Siete, aquí. Seis, aquí. Cinco, aquí.", "radio")
	dice("Si se le pegan, empuje hacia atrás sin dejar de tirar. Y cuide los costados.", "wilk")
	await espera(22.0)
	# Los huecos se llenan antes de que se vaya el humo.
	_tope = 900
	op.sonido("aullido", 3.0, 0.62)
	await _se_llena()
	await espera(9.0)
	_tope = 1300 if Calidad.nivel > 0 else 1000
	for p in _pelotones:
		p.intocable = false
	await _cae(_tanques[6])
	dice("Siete, aquí. Seis. Seis, conteste.", "radio")
	await espera(4.0)
	await _cae(_blindados[1])
	await espera(3.0)
	await _cae(_tanques[7])
	_tope = 1700 if Calidad.nivel > 0 else 1200
	await espera(2.6)
	await _cae(_halcones[0])
	await espera(2.4)
	dice("Cinco, aquí. ¡Los tengo encima! Los ten…", "radio")
	await _cae(_blindados[0])
	await espera(2.0)
	await _cae(_tanques[5])
	op.tablero.cortar(1.6)
	await espera(2.8)
	await _cae(_blindados[5])
	await espera(1.6)
	await _cae(_tanques[3])
	await espera(1.4)
	await _cae(_blindados[2])
	await _cae(_halcones[1])
	await espera(2.4)
	dice("Dos, aquí.", "radio")
	await _cae(_blindados[4])
	await espera(2.6)
	# El de al lado. El último golpe es el tuyo.
	await _cae(_blindados[3])
	await _cae(_tanques[4])
	await espera(3.0)
	op.sacudida = 46.0
	Input.vibrate_handheld(600)
	op.sonido("explosion", 5.0, 0.5)
	op._golpe_visto = 1.0

# Las bengalas enseñan todo el norte a la vez: no hay suelo, hay Horda.
func _se_llena() -> void:
	op.escena = true
	op.mandos.soltar()
	var medio := clampf(op.tanque.position.x / 25.6, 2010.0, 2150.0)
	var mil := Calidad.nivel > 0
	for fila in 2:
		for i in 6:
			var g := soltar(m(medio - 50 + i * 20, 352 - fila * 9), 95 if mil else 60, op.marea.VAGA, 260.0)
			if g >= 0:
				op.marea.meta[g] = m(medio - 50 + i * 20, 410)
				op.marea.brio[g] = 0.95
	op.camara = m(medio, 372)
	op.acerca = 0.5
	op.alumbrado = {"p": m(medio, 364), "c": Color(1.0, 0.88, 0.70, 0.62), "r": 1900.0, "aparta": true}
	for x: int in [-34, 0, 34]:
		op.bengala(m(medio + x, 362), 13.0, 1500.0)
	await espera(1.6)
	await habla("Detrás de esos hay más. Detrás hay muchos más.", "mori")
	await espera(1.8)
	for g in op.marea.MANADAS:
		if op.marea.vivos[g] > 0 and op.marea.modo[g] == op.marea.VAGA:
			op.marea.modo[g] = op.marea.ATACA
			op.marea.brio[g] = 1.2
	await volver()

func _mas_cercana() -> Vector2:
	return op.marea.cercana(op.tanque.position, 1500.0)

func _cae(u: Node2D) -> void:
	if not is_instance_valid(u) or u.caido:
		return
	u.intocable = false
	u.herida(99999.0)
	await espera(0.6)

# Lo mismo que dejó la batalla, para quien retoma después de ella.
func _restos() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 17
	for dato: Array in TANQUES:
		_arde("fi_tanque_casco", dato[1], 402, 202.0, azar)
		op.mundo.caer("fi_tanque_torreta", m(dato[1] + azar.randf_range(-7, 7), 402 + azar.randf_range(-8, 8)), 230.0, azar.randf() * TAU)
	for x: int in BLINDADOS:
		_arde("fi_oruga_infanteria", x, 426, 177.0, azar)

func _arde(arte: String, x: float, y: float, largo: float, azar: RandomNumberGenerator) -> void:
	var p := m(x, y)
	op.mundo.caer(arte, p, largo, NORTE + azar.randf_range(-0.2, 0.2))
	op.mundo.fuegos.append(Vector3(p.x, p.y, 34.0))
	op.atmosfera._foco(p, 430.0, Color(1.0, 0.70, 0.40), 0.40, 0.7, "fuego")

# --- 5. El silencio ---

func _silencio(retoma: bool) -> void:
	_tope = 0
	cerco = false
	op.guardar_punto({"etapa": 2})
	op.escena = true
	op.tablero.marcados = false
	orden = ""
	destino = Vector2.ZERO
	op.permite.canon = false
	op.permite.motor = false
	op.manadas.sordas = true
	op.apagar_motor(true)
	op.amplia = 1.0
	dureza = 0.0
	if retoma:
		colocar(m(PUESTO.x, PUESTO.y), NORTE)
		_tanques[2] = aliado("tanque", 2130, 402, NORTE)
		for i in 9:
			var a := m(PUESTO.x, PUESTO.y) + Vector2.from_angle(-PI + i * PI / 8.0) * randf_range(420.0, 760.0)
			soltar(a, 55, op.marea.VAGA, 220.0)
	for u: Node2D in _pelotones:
		if is_instance_valid(u):
			u.intocable = false
			u.herida(9999.0)
	var dos: Node2D = _tanques[2]
	dos.intocable = true
	dos.callada = true
	op.tanque.integridad = op.tanque.maxima * 0.36
	marchar(Vector2.ZERO, 0.6, true)
	op.ilustrar("cine_6")
	await espera(1.4)
	op.tablero.cambiar_tema()
	await habla("¿Está muerto el…?", "acosta")
	await habla("Silencio.", "comandante")
	await espera(2.2)
	op.quitar_ilustracion()
	orden = "NO TOQUES NADA"
	# El resplandor de lo que arde: se les ve pasar por encima.
	op.alumbrado = {"p": op.tanque.position, "c": Color(0.95, 0.62, 0.40, 0.34), "r": 760.0}
	marchar(Vector2.ZERO, 1.7, true)
	var va := 0.0
	var toco := 0.0
	var dicho := 0
	var roza := 0.0
	var voltean := false
	while va < 34.0:
		var delta: float = await op.cuadro
		va += delta
		roza -= delta
		if roza <= 0.0:
			roza = randf_range(0.5, 1.4)
			marchar(Vector2.ZERO, 1.7, true) if va < 17.0 else marchar(dos.position if va < 25.0 else m(2110, 700), 2.4)
			op.sonido("golpe", -9.0, randf_range(1.3, 1.8))
			op.sonido("chasquidos", -5.0, randf_range(0.7, 1.1))
			op.sacudida = maxf(op.sacudida, 2.6)
			Input.vibrate_handheld(35)
		if dicho < 3 and va > [5.0, 10.5, 16.0][dicho]:
			dice(["Uno, ¿me oye?", "Uno, conteste.", "Uno, por favor."][dicho], "blindado")
			dicho += 1
		if va > 24.0 and is_instance_valid(dos) and dos.agoniza < 0.0:
			dos.intocable = false
			dos.herida(99999.0)
		if op.mandos.apuntando or op.mandos.mover.length() > 0.3:
			toco += delta
			if not voltean:
				voltean = true
				_voltear()
		elif voltean and toco < 1.0:
			voltean = false
		if toco > 2.4:
			await _delatado()
			return
	orden = ""
	await espera(3.0)
	marchar(m(2110, 900), 3.0)
	await espera(5.0)
	op.alumbrado = {}
	vaciar()

# Los más cercanos se detienen y giran la cabeza.
func _voltear() -> void:
	op.sonido("chillido", -6.0, 0.6)
	op.tablero.anunciar("NO TE MUEVAS")
	for g in op.marea.MANADAS:
		if op.marea.vivos[g] > 0 and op.marea.centro[g].distance_to(op.tanque.position) < 900.0:
			op.marea.alertar(g, 0.9, 1.9)

func _delatado() -> void:
	op.alumbrado = {}
	orden = ""
	op.escena = true
	for g in op.marea.MANADAS:
		if op.marea.vivos[g] > 0:
			op.marea.modo[g] = op.marea.ATACA
	op.sonido("aullido", 4.0, 1.1)
	for i in 5:
		op.sacudida = 24.0
		op._golpe_visto = 1.0
		op.sonido("golpe", 4.0, 0.7)
		await espera(0.4)
	op.principal.desplegar.call_deferred("prologo", true)
	# Este guion ya no sigue: la escena vuelve a empezar desde el golpe.
	await hasta(func() -> bool: return false)

# --- 6. Lo que queda ---

func _lo_que_queda() -> void:
	op.escena = true
	op.tablero.marcados = true
	op.atmosfera.ahogo = 0.30
	await espera(1.0)
	op.sonido("arranque", -4.0, 0.8)
	op.sacudida = 3.0
	await espera(1.8)
	op.sonido("arranque", -3.0, 0.9)
	op.sacudida = 3.0
	await espera(1.6)
	await habla("Una más. Despacio.", "wilk")
	op.escena = false
	op.permite.motor = true
	orden = "ENCIENDE EL MOTOR"
	await leccion("encender", "TOCA MOTOR\nEllos cazan por el ruido: apagado, no te oyen.\nPero apagado tampoco ves ni avanzas.")
	await hasta(func() -> bool: return not op.motor_parado and op._arranca <= 0.0)
	dureza = 0.4
	op.permite.motor = true
	for dato: Array in [[2064, 412], [2048, 432], [2030, 446], [2016, 470], [2024, 505], [2018, 560], [2023, 620]]:
		op.hallazgos.poner("chatarra", m(dato[0], dato[1]), 9)
	op.hallazgos.poner("pagina", m(2021, 535), 0, "linea")
	orden = "AVANZA ENTRE LO QUE QUEDA"
	destino = m(2020, 460)
	var antes: int = int(op.botin.chatarra) + op.asegurado.chatarra
	await hasta(func() -> bool: return int(op.botin.chatarra) + op.asegurado.chatarra > antes or op.tanque.position.distance_to(destino) < 200.0)
	await leccion("botin", "LO QUE RECOGES\nPasa por encima de la chatarra: con ella mejoras el tanque.")
	dice("Le debía veinte dólares al de Blindado Cuatro.", "acosta")
	dice("Ya no.", "mori")
	await hasta_cerca(destino, 260.0)
	destino = m(2020, 700)
	await hasta_cerca(m(2020, 540), 260.0)
	# Una radio tirada en la arena.
	dice("A todas las unidades: enciendan luces y sirenas. Reagrúpense.", "control")
	await hasta_cerca(m(2020, 640), 260.0)
	op.sonido("aullido", -12.0, 0.45)
	dice("Una bocina. En la base.", "wilk")
	await hasta_cerca(destino, 300.0)

# --- 7. La única luz ---

func _unica_luz(retoma: bool) -> void:
	op.guardar_punto({"etapa": 3})
	op.atmosfera.ahogo = 0.0
	op.permite.canon = false
	op.permite.motor = true
	op.avisos_dados.erase("apagado")
	piso = 0.18
	dureza = 0.4
	if retoma:
		colocar(m(2020, 690), PI / 2.0)
		op.tanque.integridad = op.tanque.maxima * 0.4
	_bus = aliado("autobus", 2040, 738, 0.8)
	_bus.maxima = 7500.0
	_bus.vida = 7500.0
	_bus.callada = true
	_bus.oculta = true
	orden = "AYUDA AL AUTOBÚS"
	destino = _bus.position
	await hasta_cerca(_bus.position, 420.0)
	await habla("Llevo veintidós niños. Si freno, me lo dice usted, porque yo no pienso frenar.", "marisol")
	dice("El cañón está doblado. Solo queda la ametralladora.", "acosta")
	op.manadas.sordas = false
	_bus.oculta = false
	_bus.ir(camino(AUTOBUS), 0.72)
	orden = "ESCOLTA EL AUTOBÚS AL MUSEO"
	for dato: Array in [[2004, 900, 26], [2116, 1040, 34]]:
		var g := soltar(m(dato[0], dato[1]), dato[2], op.marea.VAGA, 120.0)
		op.marea.meta[g] = m(2060, dato[1])
	var va := 0.0
	var sale := 5.0
	var cuantos := 12
	var dicho := 0
	var avisado := false
	while not _bus.llego():
		var delta: float = await op.cuadro
		va += delta
		sale -= delta
		if not is_instance_valid(_bus) or _bus.caido or _bus.agoniza >= 0.0:
			op.perder("EL AUTOBÚS NO LLEGÓ", "Los veintidós iban atrás.")
			await hasta(func() -> bool: return false)
		# La flecha es el autobús: si te quedas atrás, afloja, y si te adelantas, te alcanza.
		var separado: float = op.distancia(_bus.position)
		_bus.velocidad = 0.85 if separado < 900.0 else 0.4
		destino = _bus.position
		if not avisado and _bus.vida < _bus.maxima * 0.5:
			avisado = true
			dice("¡Se me suben por las ventanas! ¡Quítemelos!", "marisol")
		if sale <= 0.0 and op.marea.cantidad < 260 and separado < 1300.0:
			# Detrás salen cada vez más.
			sale = 8.0
			cuantos = mini(70, cuantos + 7)
			var lado: float = [-1.0, 1.0, 0.0].pick_random()
			var p: Vector2 = _bus.position - _bus.frente() * (900.0 if lado == 0.0 else 520.0) + _bus.frente().orthogonal() * lado * 760.0
			var g := soltar(p if op.mundo.rutas.libre(p) else _bus.position + Vector2(0, -950), cuantos, op.marea.ATACA, 130.0)
			if g >= 0:
				op.marea.brio[g] = 1.35
		if dicho == 0 and _bus.position.y > 880.0 * 25.6:
			dicho = 1
			dice("Los que encendieron las sirenas ya no contestan.", "mori")
		elif dicho == 1 and _bus.position.y > 1090.0 * 25.6:
			dicho = 2
			dice("Ahí adelante. Una luz.", "wilk")
	_bus.intocable = true
	_bus.oculta = true
	op.tablero.cambiar_tema()

# La horda apaga la base barrio por barrio, detrás del autobús.
func _apagar_barrio(delta: float) -> void:
	if not is_instance_valid(_bus):
		return
	_apagados -= delta
	if _apagados > 0.0:
		return
	_apagados = 0.5
	for f in op.atmosfera.focos:
		if f.clave == "farola" and f.base > 0.0 and f.p.y < _bus.position.y - 140.0:
			f.base = 0.0
			f.e = 0.0
			f.ve = 0.0
			op.sonido("apagado", -9.0, 1.3)

# --- 8. El museo ---

func _gente_del_museo() -> void:
	var artes := ["madre", "nino", "joven", "hombre", "anciano", "nino"]
	for dato: Array in [[2070, 1287, 6], [2079, 1297, 7], [2084, 1286, 6], [2092, 1294, 5], [2099, 1286, 7], [2104, 1299, 6], [2110, 1290, 7], [2095, 1300, 4], [2068, 1298, 4]]:
		var quienes := []
		for i in int(dato[2]):
			quienes.append(artes[(i + int(dato[0])) % artes.size()])
		var u := aliado("gente", dato[0], dato[1], PI / 2.0, quienes)
		u.intocable = true
		u.oculta = true

func _museo() -> void:
	orden = "LLEGA A LA PUERTA DEL MUSEO"
	destino = m(2090, 1332)
	_gente_del_museo()
	await hasta_cerca(destino, 170.0)
	orden = ""
	op.escena = true
	op.mandos.soltar()
	op.manadas.sordas = true
	_alejar()
	op.sacudida = 8.0
	op.apagar_motor(true)
	for i in 14:
		op.humo.soltar(op.tanque.position, Vector2(randf_range(-30, 60), -90), 36.0, 70.0, randf_range(2.0, 4.0), Color(0.08, 0.075, 0.07, 0.6))
	await espera(1.2)
	await habla("Ya no va a prender. Llegó hasta donde pudo.", "wilk")
	await mirar(m(2090, 1291), Color(1.0, 0.82, 0.55, 0.42), 900.0, 1.35)
	await habla("Pasen, pasen. El generador es viejo, pero es mío.", "nora")
	await habla("Ya me sé los nombres. Los veintidós.", "marisol")
	op.ilustrar("cine_5")
	await espera(1.5)
	await habla("No son los mejores. Son los que quedan.", "nora")
	await habla("Señora, eso es más viejo que mi abuelo.", "acosta")
	await habla("Y arranca. ¿Su abuelo arranca?", "nora")
	var cual: String = await op.elegir_tanque()
	var datos: Dictionary = op.principal.datos
	if not Misiones.superada(datos, "prologo"):
		# La primera vez es tuyo. Si repites el prólogo, solo te lo prestan.
		datos.garaje.clear()
		Guardado.agregar(datos, cual)
		datos.vehiculo = cual
	op.guardar_punto({"etapa": 4, "tanque": cual})
	op.mundo.caer("fi_tanque", op.tanque.position, 230.0, op.tanque.rumbo)
	_sacar(cual)
	op.quitar_ilustracion()

func _alejar() -> void:
	for g in op.marea.MANADAS:
		if op.marea.vivos[g] > 0:
			op.marea.olvidar(g)

func _sacar(cual: String) -> void:
	op.relevar(cual, m(2106, 1334), PI)
	op.ojo = op.tanque.position
	op.camara = Vector2.INF
	op.alumbrado = {}
	op.apagar_motor(false)

# --- 9. La puerta ---

func _puerta(retoma: bool) -> void:
	if retoma:
		_gente_del_museo()
		_bus = aliado("autobus", 2042, 1312, PI / 2.0)
		_sacar(str(guardado("tanque", op.principal.datos.vehiculo)))
	_bus.intocable = true
	_bus.oculta = true
	op.escena = false
	op.permite.canon = true
	op.permite.motor = true
	op.tablero.marcados = true
	piso = 0.15
	dureza = 0.55
	for dato: Array in [[1976, 1314], [1973, 1325], [1976, 1336]]:
		var u := aliado("peloton", dato[0], dato[1], PI, [], 3)
		u.vigila = m(1900, dato[1])
		_soldados.append(u)
	op.sonido("arranque", 0.0, 0.8)
	await habla("¡Arrancó! No me lo creo.", "wilk")
	dice("Yo sí. Llevo veinte años diciéndolo.", "nora")
	await espera(2.0)
	op.manadas.sordas = false
	orden = "DEFIENDE LA BRECHA DEL MURO"
	destino = m(1992, 1326)
	dice("Es una sola lámpara. Primero la rodean. Cuando sean cientos, la van a cruzar.", "mori")
	soltar(m(1904, 1326), 60, op.marea.ATACA, 170.0)
	await espera(7.0)
	soltar(m(1900, 1345), 80, op.marea.ATACA, 190.0)
	await espera(10.0)
	soltar(m(1902, 1300), 90, op.marea.RODEA, 190.0)
	soltar(m(1896, 1326), 70, op.marea.ATACA, 190.0)
	await hasta(func() -> bool: return op.marea.cantidad < 45, 40.0)

	# El taller de Nora.
	op.tanque.integridad = minf(op.tanque.integridad, op.tanque.maxima * 0.62)
	var taller: Dictionary = op.especiales.filter(func(o: Dictionary) -> bool: return o.tipo == "estacion")[0]
	orden = "REPARA EN EL TALLER DE NORA"
	destino = taller.p
	dice("Tráigalo a mi taller, al lado del museo. Entre con todo y tanque.", "nora")
	await leccion("vida", "ESTE ES TU TANQUE\nAquí ves cuánto le queda. El costado rojo es por donde te golpean.\nDentro de un taller se repara solo.")
	await hasta(func() -> bool: return op.tanque.position.distance_to(taller.p) < 210.0)
	await hasta(func() -> bool: return op.tanque.integridad > op.tanque.maxima * 0.93 or taller.reserva <= 0.0, 16.0)

	# La primera grieta.
	op.sacudida = 7.0
	op.sonido("desgarro", 0.0, 0.7)
	await mirar(_grieta.p, Color(0.55, 0.60, 0.50, 0.30), 640.0, 1.0)
	dice("El suelo está latiendo.", "acosta")
	await op.abrir_grieta(_grieta, 3.4)
	await habla("Tengo los obuses de las ceremonias. Dígame dónde.", "nora")
	await volver()
	op.permite.artilleria = true
	op.artilleria = op.RECARGA_ARTILLERIA
	orden = "CIERRA LA GRIETA"
	destino = _grieta.p
	await hasta(func() -> bool: return op.tanque.position.distance_to(_grieta.p) < 1150.0 or not _grieta.vivo)
	if _grieta.vivo:
		await leccion("artilleria", "MANTÉN SALVA Y ARRASTRA\nSuelta cuando el círculo esté encima de la grieta", func() -> Vector2: return _grieta.p if _grieta.vivo else Vector2.INF)
	_grieta.erase("guardia")
	await hasta(sellada(1))
	orden = ""
	op.tablero.cambiar_tema()
	await espera(3.4)
	await habla("Cayeron todos. Cerró eso y cayeron todos.", "acosta")
	op.escena = true
	op.mandos.soltar()
	op.camara = m(2045, 1150)
	op.acerca = 0.5
	op.alumbrado = {"p": m(2045, 1150), "c": Color(1.0, 0.62, 0.34, 0.5), "r": 2600.0}
	op.atmosfera.despejar(m(2045, 1150), 2600.0)
	await habla("Se aclaró. Capitán, mire la base.", "mori")
	dice("…hay alguien en el hospital… por favor, si alguien oye… somos seis… somos diecinueve…", "radio")
	await espera(6.5)
	op.ganar()
