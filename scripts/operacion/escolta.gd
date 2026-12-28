# Conduce y dispara un vehículo de la escuadra mientras tú llevas otro. Cumple una de tres
# órdenes, esquiva lo que se le echa encima y no despierta a nadie antes que tú.
extends RefCounted

enum Orden { SIGUE, DEFIENDE, ATACA }
const Guia := preload("res://scripts/operacion/guia.gd")
# Más allá se pierde en la niebla: suelta lo que hacía y vuelve contigo.
const CORREA := 1250.0
# Una tripulación novata tarda más en disparar y apunta algo peor que tú.
const CALMA := 1.6
const PULSO := 0.05
# A quemarropa se aparta de lo que tenga encima. La artillería, bastante antes.
const AIRE := 190.0
const AIRE_ZAGA := 330.0
# Lo que se acerque a la artillería más que esto es asunto de todos.
const CORDON := 400.0

var op: Node
var t: Node2D
var orden := Orden.SIGUE
var sitio := Vector2.INF
# Lo que persigue: un Coloso o una grieta. Sin él, `sitio` es solo un lugar que limpiar.
var presa := {}
var mando := Vector2.ZERO
var dispara := false
# La artillería va en la zaga: detrás de ti, y dispara por encima a lo que ven los otros.
var zaga := false
# Lo que se le viene encima a la artillería: los demás se cruzan en medio y tiran ahí primero.
var cubre := Vector2.INF
var _hueco := Vector2.ZERO
var _guia := Guia.new()
var _blanco := Vector2.INF
var _busca := 0.0
var _error := 0.0
var _espera := 0.0
var _alerta := 0.0
var _limpia := 0.0
var _parado := true
var _lado := 1.0
var _ancla := Vector2.ZERO
var _atasco := 0.0
var _zafa := 0.0
# Por dónde pasaste: si se queda muy atrás, reaparece en tu rastro, fuera de la vista.
var _rastro := PackedVector2Array()

func _init(operacion: Node, vehiculo: Node2D) -> void:
	op = operacion
	t = vehiculo
	zaga = t.v.has("curvo")
	_guia.acompanar(op.guia)
	_lado = 1.0 if t.position.y >= op.tanque.position.y else -1.0

# A qué costado tuyo va; con dos delante, cada uno por su lado.
func al_costado(lado: float) -> void:
	_lado = lado

func soltar() -> void:
	_guia.soltar()

func mandar(cual: int, donde: Vector2 = Vector2.INF) -> void:
	orden = cual as Orden
	sitio = donde
	presa = {}
	_parado = false
	_limpia = 0.0
	# Defender entre tres: la artillería a tu espalda y el otro a un costado.
	_hueco = Vector2.ZERO
	if op.escuadra.size() > 2:
		_hueco = -op.tanque.mira() * 190.0 if zaga else op.tanque.mira().orthogonal() * 150.0 * _lado
	if orden == Orden.ATACA:
		_marcar(donde)

# Toma como presa el Coloso o la grieta más cercana a la mira.
func _marcar(donde: Vector2) -> void:
	var minimo := 330.0
	for c: Dictionary in op.colosos.lista:
		if c.p.distance_to(donde) < minimo:
			minimo = c.p.distance_to(donde)
			presa = c
	if not presa.is_empty():
		return
	for g: Dictionary in op.grietas(0):
		if g.p.distance_to(donde) < minimo + 150.0:
			minimo = g.p.distance_to(donde) - 150.0
			presa = g

func herido() -> void:
	_alerta = 4.0

# El sitio que se dibuja en el suelo, si la orden tiene uno.
func senal() -> Vector2:
	return Vector2.INF if orden == Orden.SIGUE else sitio

func a_punto() -> bool:
	return _espera <= 0.0 and _blanco != Vector2.INF and t.position.distance_to(_blanco) < float(t.v.alcance) + 40.0 and t.alineada(t.punteria, 0.10)

func avanzar(delta: float) -> void:
	mando = Vector2.ZERO
	_alerta -= delta
	_anotar_rastro()
	if t.caido or op.escena:
		dispara = false
		return
	_cumplir(delta)
	_apuntar(delta)
	if not op.motor_parado:
		_conducir(delta)

# --- La orden ---

func _cumplir(delta: float) -> void:
	var lejos: float = t.position.distance_to(op.tanque.position)
	if orden == Orden.SIGUE:
		if lejos > 1700.0 and not op.vista.grow(150.0).has_point(t.position):
			_alcanzar()
		return
	if lejos > CORREA:
		_volver("Se aleja demasiado. El %s vuelve con usted." % t.v.nombre)
		return
	if orden != Orden.ATACA:
		return
	if presa.is_empty():
		# Un lugar sin nada que perseguir: lo limpia y vuelve.
		_limpia = _limpia + delta if _blanco == Vector2.INF and t.position.distance_to(sitio) < 420.0 else 0.0
		if _limpia > 2.5:
			_volver("")
		return
	sitio = presa.p
	if presa.has("fase") and not op.colosos.lista.has(presa) or presa.has("vivo") and not presa.vivo:
		_volver("Blanco abatido. El %s vuelve con usted." % t.v.nombre)

func _volver(aviso: String) -> void:
	mandar(Orden.SIGUE)
	if aviso != "" and not op.tablero.hablando():
		op.tablero.radio(aviso)

func _anotar_rastro() -> void:
	var tu: Vector2 = op.tanque.position
	if _rastro.is_empty() or _rastro[-1].distance_to(tu) > 90.0:
		_rastro.append(tu)
		if _rastro.size() > 40:
			_rastro.remove_at(0)

func _alcanzar() -> void:
	var ahora: float = t.position.distance_to(op.tanque.position)
	for i in range(_rastro.size() - 1, -1, -1):
		if not op.vista.grow(150.0).has_point(_rastro[i]) and op.tanque.position.distance_to(_rastro[i]) < ahora - 200.0:
			t.position = op.mundo.ajustar(_rastro[i], t.radio)
			t.marcha = 0.0
			t.impulso = Vector2.ZERO
			return

# --- Conducir ---

func _conducir(delta: float) -> void:
	var destino := _puesto()
	var lejos := t.position.distance_to(destino)
	# Una vez en su sitio no se mueve por cada paso que das. La artillería, además, se
	# detiene a disparar: su cañón apenas gira y es el casco parado el que apunta.
	var tira: bool = zaga and dispara and t.position.distance_to(op.tanque.position) < 760.0 and (orden != Orden.ATACA or t.position.distance_to(sitio) < float(t.v.alcance))
	if lejos < 70.0 or tira:
		_parado = true
	elif lejos > (230.0 if orden == Orden.SIGUE and absf(op.tanque.marcha) < 120.0 else 130.0):
		_parado = false
	var atras := 0.0
	if orden == Orden.SIGUE:
		# Un vehículo más lento que el tuyo tiene que poder alcanzarte.
		var falta := maxf(1.0, float(op.tanque.v.velocidad) * 1.12 / float(t.v.velocidad))
		atras = smoothstep(260.0, 600.0, lejos) * (falta - 1.0) + smoothstep(700.0, 1300.0, lejos) * 0.35
	t.prisa = 1.0 + atras
	t.de_frente = lejos > 420.0
	var va := Vector2.ZERO
	if not _parado:
		va = _camino(destino, delta) * clampf(lejos / 320.0, 0.45, 1.0)
	va = _esquivar(va)
	if va.length() < 0.25:
		_atasco = 0.0
		return
	mando = va.limit_length(1.0)
	_atasco += delta
	if _atasco > 1.4:
		_atasco = 0.0
		if t.position.distance_to(_ancla) < 34.0:
			_zafa = 1.1
			_lado = -_lado
		_ancla = t.position
	_zafa -= delta
	if _zafa > 0.0:
		mando = mando.rotated(2.0 * _lado)

# Dónde debería estar según la orden.
func _puesto() -> Vector2:
	var tu: Node2D = op.tanque
	match orden:
		Orden.DEFIENDE:
			return sitio + _hueco if _guia.libre(sitio + _hueco) else sitio
		Orden.ATACA:
			if zaga:
				return t.position if t.position.distance_to(sitio) < float(t.v.alcance) * 0.9 else sitio + (t.position - sitio).normalized() * float(t.v.alcance) * 0.82
			# A media distancia de tiro y dando vueltas: quieto lo rodean.
			var hacia: Vector2 = (t.position - sitio).normalized()
			return sitio + hacia.rotated(0.5 * _lado) * float(t.v.alcance) * 0.72
	if zaga:
		return _retaguardia()
	if cubre != Vector2.INF:
		var suya: Node2D = _artilleria()
		if suya != null and suya.position.distance_to(tu.position) < 900.0:
			var cruce: Vector2 = suya.position + (cubre - suya.position).normalized() * 180.0
			if _guia.libre(cruce):
				return cruce
	# Si la artillería la llevas tú, van delante.
	var fondo := 210.0 if tu.v.has("curvo") else -150.0
	# En formación, detrás y a un lado; si ahí hay un muro, prueba el otro y luego tu espalda.
	for lado: float in [_lado, -_lado]:
		var puesto: Vector2 = tu.position + Vector2(fondo, 170.0 * lado).rotated(tu.rumbo)
		if _guia.libre(puesto) and _guia.despejado(tu.position, puesto):
			return puesto
	return tu.position - tu.frente() * 220.0

# Por donde ya pasaste: es lo más parecido a un sitio seguro.
func _retaguardia() -> Vector2:
	var tu: Node2D = op.tanque
	for i in range(_rastro.size() - 1, -1, -1):
		var lejos: float = _rastro[i].distance_to(tu.position)
		if lejos > 300.0 and lejos < 700.0:
			return _rastro[i]
	return tu.position - tu.frente() * 300.0

# La artillería de la escuadra, si la lleva otro.
func _artilleria() -> Node2D:
	for o: Node2D in op.en_pie:
		if o != t and o.v.has("curvo"):
			return o
	return null

# Lo que más la aprieta: un Coloso que va a por ella o la horda que ya la alcanza.
func _acoso() -> Vector2:
	var suya := _artilleria()
	if suya == null:
		return Vector2.INF
	for c: Dictionary in op.colosos.lista:
		if c.presa == suya and c.fase != "acecha" and c.p.distance_to(suya.position) < CORDON * 2.0:
			return c.p
	return op.marea.sector(suya.position, CORDON, (t.position - suya.position).normalized(), true)

func _camino(destino: Vector2, delta: float) -> Vector2:
	if t.position.distance_to(destino) < 900.0 and _guia.libre(t.position) and _guia.despejado(t.position, destino):
		return (destino - t.position).normalized()
	_guia.avanzar(delta, t.position, destino)
	var paso: Array = _guia.punto(150.0)
	return ((paso[0] if not paso.is_empty() else destino) - t.position).normalized()

func _esquivar(va: Vector2) -> Vector2:
	for c: Dictionary in op.colosos.lista:
		var hueco: Vector2 = t.position - c.p
		if c.presa == t and (c.fase == "anuncia" or c.fase == "embiste") and hueco.length() < 760.0:
			# Embiste en línea recta: se quita de la línea por el lado más corto.
			var linea := Vector2.from_angle(c.g)
			var fuera := linea.orthogonal() * (1.0 if hueco.dot(linea.orthogonal()) >= 0.0 else -1.0)
			return fuera
		if hueco.length() < 260.0:
			va += hueco.normalized() * 1.2
	var encima: Vector2 = op.marea.cercana(t.position, AIRE_ZAGA if zaga else AIRE)
	if encima != Vector2.INF:
		var huye: Vector2 = (t.position - encima).normalized()
		# Se retira hacia ti, no hacia lo oscuro.
		va += (huye + (op.tanque.position - t.position).normalized() * 0.5) * 0.9
	return va

# --- Disparar ---

func _apuntar(delta: float) -> void:
	_espera -= delta
	_busca -= delta
	if _busca <= 0.0:
		_busca = 0.22
		_blanco = _elegir()
		_error = randf_range(-PULSO, PULSO)
	dispara = _blanco != Vector2.INF
	if t.recarga > 0.0:
		_espera = float(t.v.recarga) * (CALMA - 1.0)
	var quiere: Vector2 = op.tanque.punteria if op.sin_apuntar < 2.0 else t.frente() * 420.0
	if dispara:
		quiere = (_blanco - t.position).rotated(_error).limit_length(float(t.v.alcance))
	if quiere.length() > 1.0:
		t.punteria = quiere.normalized() * maxf(quiere.length(), 90.0)

# Calla hasta que tú abres fuego, lo atacan o la horda ya viene.
func _permiso() -> bool:
	return orden == Orden.ATACA or _alerta > 0.0 or op.tiempo - op.ultimo_tiro < 4.0

func _elegir() -> Vector2:
	var maximo := float(t.v.alcance)
	if op.motor_parado:
		maximo = 240.0
	var libre := _permiso()
	cubre = Vector2.INF if zaga or orden == Orden.ATACA else _acoso()
	if libre and not presa.is_empty() and _a_tiro(sitio, maximo + 40.0):
		return sitio
	if cubre != Vector2.INF and _a_tiro(cubre, maximo):
		return cubre
	var encima: Vector2 = op.marea.sector(t.position, minf(maximo, 210.0), t.mira(), true)
	if encima != Vector2.INF:
		return encima
	for c: Dictionary in op.colosos.lista:
		if (libre or c.presa == t or c.fase != "acecha") and _a_tiro(c.p, maximo) and op.atmosfera.ve(c.p):
			return c.p
	var monton: Vector2 = op.marea.sector(t.position, maximo, t.mira(), true)
	if monton != Vector2.INF and _a_tiro(monton, maximo):
		return monton
	if libre and orden != Orden.DEFIENDE:
		for g: Dictionary in op.grietas(0):
			if _a_tiro(g.p, maximo):
				return g.p
	return Vector2.INF

func _a_tiro(p: Vector2, maximo: float) -> bool:
	if t.position.distance_to(p) >= maximo:
		return false
	# El obús pasa por encima de los muros: le basta con que otro lo vea.
	return op.atmosfera.a_la_vista(p) if zaga else op.atmosfera.alumbra(p, t) > 0
