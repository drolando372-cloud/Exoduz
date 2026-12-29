# Misión 2, El peaje: tres caminos de ida, Vega en la garita, la M7 y la vuelta por donde no fuiste.
extends "res://scripts/operacion/mision.gd"

const Personas := preload("res://scripts/operacion/personas.gd")
# Lo que tarda Vega en poner en marcha la M7.
const ARRANQUE_M7 := 40.0
# Chatarra por cada persona que llega viva.
const POR_PERSONA := 30
const VEGA := 2
# El tapón del carril que da a la garita.
const TAPON := Vector2(18150.0, 8165.0)

var _gente: Node2D
var _m7: Node2D
var _vega := {}
# Los cuatro carriles tapados, y el que señala la flecha.
var _tapones: Array[Dictionary] = []
var _tapon := {}
# Segundos que pasaste en cada camino de ida.
var _pasos := {"via": 0.0, "pueblo": 0.0, "granja": 0.0}
var _ida := ""
# Desde aquí Vega te oye disparar.
var _escucha := false
var _llama := 0.0

func empezar(desde_puesto: bool) -> void:
	guardia = [170, 110]
	dureza = 0.8
	_gente = Personas.new()
	_gente.op = op
	op.tanque.add_sibling(_gente)
	_gente.preparar(op.mundo.datos.personas)
	if not op.escuadra.any(func(t: Node2D) -> bool: return t.v.id == "m7"):
		_m7 = op.aparcar("m7", _p("m7"), PI)
	for o: Dictionary in op.mundo.objetos:
		if o.tipo == "bloque_roto":
			_tapones.append(o)
			if o.p.distance_to(TAPON) < 10.0:
				_tapon = o
			else:
				op.cerrar(o)
	if OS.get_cmdline_user_args().has("--recorrido"):
		_recorrer()
	elif desde_puesto:
		_retomar()
		_vuelta()
	else:
		_guion()

func parte() -> String:
	return "\n\nPersonas a salvo: %d de %d." % [_gente.cuantas(Personas.A_BORDO), op.mundo.datos.personas.size()]

func _guion() -> void:
	op.escena = true
	await espera(1.2)
	await habla("Buenos días, si a esto se le puede llamar día. La salida ya no está donde estaba.")
	await habla("Anoche la niebla avanzó y el borde se fue con ella. Habrá que buscar otro camino.")
	await habla("La columna que siguieron dejó una radio encendida en el peaje. Tráiganme esa radio.", "control")
	await habla("¿Queda alguien vivo allí, coronel?")
	await habla("La radio, doctora. Es lo que necesito.", "control")
	op.escena = false
	await ensenar_escuadra()
	orden = "LLEGA AL PEAJE"
	destino = _p("barrera")
	await hasta_x(2300.0)
	oleadas = true
	dice("Más adelante hay un cruce. Por la autopista es recto, pero está llena de coches y de la Horda.")
	dice("Al norte hay un pueblo, y alguien encendió linternas. Al sur, una granja. Usted elige.")
	await hasta_x(7600.0)
	dice("…bajen la voz… Aquí la sargento Vega. Sigo en la garita del peaje.", "vega")
	dice("Entonces sí había alguien. El coronel lo sabía.")
	await hasta_x(11200.0)
	dice("No éramos el ejército. Nos pagaba Umbral.", "vega")
	dice("No veníamos por la gente. Veníamos por unas cajas.", "vega")
	dice("Umbral… Yo trabajé para ellos. Después hablamos de eso. Aguante, sargento.")
	await hasta_x(14500.0)
	_yunta()
	con_colosos = true
	_escucha = true
	await hasta_x(15600.0)
	dice("Hay algo dormido en el techo del peaje. Canta con voces de gente. Mientras canta, no oye.", "vega")
	await hasta_x(17000.0)
	oleadas = false
	op.manadas.calmar()
	await _romper()
	_escucha = false
	await _rescate()
	op.asegurar()

# Vale cualquier carril: por los que sigan tapados, la flecha ya no pasa.
func _romper() -> void:
	orden = "ROMPE LA BARRERA"
	destino = _tapon.p
	op.marca = _tapon.p
	await hasta(func() -> bool: return _tapones.any(func(o: Dictionary) -> bool: return not o.vivo))
	op.marca = Vector2.INF
	op.cerrar(_tapon)

# Vega corre a la M7 y tú le cubres la espalda.
func _rescate() -> void:
	_vega = _gente.sumar(_p("garita") + Vector2(150.0, -90.0), VEGA)
	_vega.estado = Personas.GUIADA
	_vega.va = _p("desde_puesto")
	if _m7 == null:
		# Ya la tienes en la escuadra: aquí solo se asegura el puesto.
		_vega.estado = Personas.A_BORDO
		orden = "ASEGURA EL PUESTO"
		destino = op.mundo.puesto
		await hasta_cerca(destino, 340.0)
		return
	orden = "ACOMPAÑA A VEGA"
	destino = _p("desde_puesto")
	dice("¡Voy! Detrás hay una pieza de artillería. Si llego, arranca.", "vega")
	await hasta(func() -> bool: return _vega.p.distance_to(_vega.va) < 60.0, 16.0)
	_vega.va = _m7.position
	await hasta(func() -> bool: return _vega.p.distance_to(_m7.position) < _m7.radio + 40.0, 14.0)
	_vega.estado = Personas.A_BORDO
	await hasta_cerca(_m7.position, 900.0)
	dice("Lleva nueve días fría. Denme cuarenta segundos.", "vega")
	destino = _m7.position
	op.sonar(_m7.position, 60.0)
	var queda := ARRANQUE_M7
	var tanda := 1.0
	while queda > 0.0:
		var paso: float = await op.cuadro
		queda -= paso
		tanda -= paso
		orden = "AGUANTA · %d s" % ceili(queda)
		if tanda <= 0.0 and queda > 6.0:
			tanda = 8.0
			_acudir(int(75 * op.manadas.fuerza()))
			op.sonido("arranque", -8.0, 0.8)
	op.sumar(_m7)
	op.sonido("arranque", 0.0, 0.9)
	op.tablero.anunciar("LA M7 SE UNE")
	dice("¡Arrancó! Yo me quedo detrás. Ustedes no dejen que se me acerquen.", "vega")
	orden = "ASEGURA EL PUESTO"
	destino = op.mundo.puesto
	await hasta_cerca(destino, 700.0)

# Llegan de las grietas que sigan abiertas; si las cerraste todas, por la carretera del este.
func _acudir(cuantos: int) -> void:
	var bocas: Array[Vector2] = op.manadas._bocas(900.0, 2300.0)
	if bocas.is_empty():
		bocas = [Vector2(op.tanque.position.x + 1500.0, op.mundo.centro)]
	op.manadas._encolar(bocas.pick_random(), cuantos, 0.0, [0.0, 1.0, -1.0].pick_random())

# Lo que hiciste a la ida se guarda con el puesto: por si caes, o cierras el juego.
func tras_puesto() -> void:
	_ida = "via"
	for camino: String in _pasos:
		if _pasos[camino] > _pasos[_ida]:
			_ida = camino
	var suben := []
	for i in op.mundo.datos.personas.size():
		if _gente.lista[i].estado == Personas.A_BORDO:
			suben.append(i)
	op.principal.datos.puestos[op.principal.mision] = {"ida": _ida, "suben": suben}
	Guardado.guardar(op.principal.datos)
	dice("Tengo la radio, coronel. Y tengo a la sargento Vega.")
	dice("Me alegra oírlo. Vuelvan.", "control")
	dice("No le alegra. Nos dio por muertos el primer día.", "vega")
	_vuelta()

func _retomar() -> void:
	var guardado: Variant = op.principal.datos.puestos.get(op.principal.mision)
	_ida = "via"
	if guardado is Dictionary:
		_ida = guardado.ida
		for i: float in guardado.suben:
			_gente.lista[int(i)].estado = Personas.A_BORDO
			_gente.lista[int(i)]["en"] = op.tanque
	op._derribar(_tapon)
	if _m7 != null:
		_m7.position = _p("desde_puesto") + Vector2(300.0, 0.0)
		op.sumar(_m7)

# De vuelta por el camino que no conoces.
func _vuelta() -> void:
	dureza = 0.85
	con_colosos = true
	oleadas = true
	op.manadas.reloj = 18.0
	orden = "CRUZA EL PEAJE"
	destino = _p("barrera")
	await hasta(func() -> bool: return op.tanque.position.x < 17750.0)
	await _coro()
	if _ida == "via":
		orden = "VUELVE POR EL PUEBLO"
		destino = _p("plaza")
		dice("La autopista se llenó detrás de nosotros. Vuelva por el pueblo.")
		await hasta(func() -> bool: return op.tanque.position.distance_to(destino) < 420.0 or op.tanque.position.x < 6000.0)
	else:
		orden = "VUELVE POR LA AUTOPISTA"
		destino = Vector2(8900.0, op.mundo.centro)
		dice("Por donde vinimos ya nos esperan. Vuelva por la autopista.")
		await hasta(func() -> bool: return op.tanque.position.distance_to(destino) < 420.0 or op.tanque.position.x < 6000.0)
	orden = "LLEGA AL TALLER"
	destino = _p("casa")
	dice("Doctora, usted no preguntó qué había en las cajas.", "vega")
	dice("No. Porque creo que lo sé.")
	await hasta_cerca(destino, 520.0)
	oleadas = false
	con_colosos = false
	op.manadas.calmar()
	op._recoger(_gente.cuantas(Personas.A_BORDO) * POR_PERSONA)
	op.ganar()

# --- Lugar de las criaturas de esta misión ---

# La Yunta caza en la recta, entre el último cruce y el peaje.
func _yunta() -> void:
	pass

# El Coro despierta sobre el techo del peaje. Pelea aquí sus dos primeras fases; en la tercera
# se arranca y te sigue hacia el oeste, así que esto termina cuando empieza a caminar.
func _coro() -> void:
	pass

func avanzar(delta: float) -> void:
	_gente.avanzar(delta)
	var aqui: Vector2 = op.tanque.position
	if op.encendido < 0.0 and aqui.x > 4200.0 and aqui.x < 13600.0:
		_pasos["pueblo" if aqui.y < 6600.0 else "granja" if aqui.y > 9400.0 else "via"] += delta
	# Cada cañonazo cerca de la garita trae a unos cuantos más.
	_llama -= delta
	if _escucha and _llama <= 0.0 and op.tiempo - op.ultimo_tiro < 0.2 and aqui.distance_to(_p("garita")) < 2600.0:
		_llama = 12.0
		_acudir(int(45 * op.manadas.fuerza()))
		if not _hecho.has("susurro"):
			_hecho["susurro"] = true
			dice("Más bajo… Con cada disparo vienen más.", "vega")

# Solo para las pruebas: pueblo, granja y peaje de punta a punta.
func _recorrer() -> void:
	for clave: String in ["plaza", "granja", "barrera", "m7"]:
		orden = "LLEGA: " + clave.to_upper()
		destino = _p(clave)
		if clave == "m7":
			await _romper()
			destino = _p(clave)
		await hasta_cerca(destino, 260.0)
	print("RESULTADO recorrido a los %d s" % int(op.tiempo))
	get_tree().quit()
