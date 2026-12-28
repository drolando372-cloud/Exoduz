# La horda que piensa en grupo. Emboscadas: una partida espera quieta y a oscuras junto a tu ruta
# y salta cuando ya la pasaste. Cerco: unas te llaman la atención por delante y las demás dan la
# vuelta sin luz para entrar juntas por donde no miras.
extends RefCounted

# Cuánto más allá del borde de la pantalla se tiende la trampa.
const DELANTE := 340.0
# Por dónde dan la vuelta las que cierran: más allá de la luz.
const RONDA := 660.0

var op: Node
var _trampa := {}
var _pausa := 12.0
var _cacerias: Array[Dictionary] = []

func _init(operacion: Node) -> void:
	op = operacion

func avanzar(delta: float) -> void:
	_emboscar(delta)
	for i in range(_cacerias.size() - 1, -1, -1):
		if _cercar(_cacerias[i], delta):
			_cacerias.remove_at(i)

# Dónde acecha la partida que aún no ha saltado, o INF.
func acecho() -> Vector2:
	return _trampa.p if not _trampa.is_empty() else Vector2.INF

# --- Emboscadas ---

func _emboscar(delta: float) -> void:
	if not _trampa.is_empty():
		_vigilar(delta)
		return
	if op.mision.emboscada <= 0.0 or op.mision.cerco or op.escena:
		return
	_pausa -= delta
	if _pausa <= 0.0:
		_pausa = randf_range(35.0, 55.0) if _tender() else 0.8

# Busca, por la ruta que vas a seguir, cosas detrás de las que esconderse a los dos lados.
func _tender() -> bool:
	var senda: PackedVector2Array = op.guia.senda
	var falta: float = op.vista.size.x * 0.5 + DELANTE + randf_range(-40.0, 60.0)
	var sitio := Vector2.INF
	var va := Vector2.RIGHT
	for i in range(1, senda.size()):
		var tramo := senda[i - 1].distance_to(senda[i])
		if falta < tramo:
			va = (senda[i] - senda[i - 1]) / tramo
			sitio = senda[i - 1] + va * falta
			break
		falta -= tramo
	if sitio == Vector2.INF or op.vista.grow(200.0).has_point(sitio):
		return false
	if sitio.distance_to(op.mundo.puesto) < 1300.0:
		return false
	for grieta: Dictionary in op.grietas(0):
		if sitio.distance_to(grieta.p) < 1000.0:
			return false
	var lado := va.orthogonal()
	var puestos: Array[Vector2] = []
	var lados := [0, 0]
	# Más por delante que por detrás: quien acelera se encuentra a las de más allá.
	var cosas: Array = op.mundo.cercanos(sitio + va * 70.0, 540.0)
	cosas.shuffle()
	for o: Dictionary in cosas:
		if puestos.size() >= 6:
			break
		var medio: Vector2 = o.m
		if not o.vivo or not o.solido or minf(medio.x, medio.y) < 17.0 or maxf(medio.x, medio.y) < 34.0:
			continue
		var cruza: float = (o.p - sitio).dot(lado)
		var largo: float = (o.p - sitio).dot(va)
		if absf(cruza) < 90.0 or absf(cruza) > 400.0 or largo < -280.0 or largo > 420.0:
			continue
		# Repartidas: tres sitios como mucho en cada orilla.
		var orilla := 0 if cruza < 0.0 else 1
		if lados[orilla] >= 3:
			continue
		# Al otro lado de la cosa, visto desde el camino.
		var fuera := lado * signf(cruza)
		var eje := Vector2.from_angle(o.g)
		var grueso := absf(fuera.dot(eje)) * medio.x + absf(fuera.dot(eje.orthogonal())) * medio.y
		var hueco: Vector2 = o.p + fuera * (grueso + 40.0)
		if op.mundo.rutas.libre(hueco) and not op.vista.grow(80.0).has_point(hueco) and puestos.all(func(q: Vector2) -> bool: return q.distance_to(hueco) > 90.0):
			puestos.append(hueco)
			lados[orilla] += 1
	# Donde no hay nada que las tape, se tumban más lejos, en lo oscuro.
	for i in 14:
		var orilla := i % 2
		if lados[orilla] >= 2:
			continue
		var hueco: Vector2 = sitio + va * randf_range(-200.0, 420.0) + lado * (-1.0 if orilla == 0 else 1.0) * randf_range(330.0, 420.0)
		if op.mundo.rutas.libre(hueco) and op.mundo.dentro(hueco) and not op.vista.grow(80.0).has_point(hueco) and puestos.all(func(q: Vector2) -> bool: return q.distance_to(hueco) > 90.0):
			puestos.append(hueco)
			lados[orilla] += 1
	if puestos.size() < 3 or lados.min() == 0:
		return false
	var g: int = op.marea.nueva_manada(op.marea.EMBOSCA, sitio, randf_range(1.0, 1.15))
	if g < 0:
		return false
	op.marea.raiz[g] = int(op.manadas._madre(sitio, true).get("clave", -1))
	var avance := clampf(op.tanque.position.x / op.mundo.largo, 0.0, 1.0)
	var cuantas := int(lerpf(90.0, 170.0, avance) * op.mision.emboscada * op.manadas.fuerza())
	for i in cuantas:
		# Apretadas detrás de lo que las tapa.
		var donde: Vector2 = puestos[i % puestos.size()] + va * randf_range(-46.0, 46.0) + lado * randf_range(-16.0, 16.0)
		if op.mundo.rutas.libre(donde):
			op.marea.nacer(donde, op.manadas.VIDA, g)
	_trampa = {"g": g, "p": sitio, "va": va, "t": 0.0, "oido": false}
	return true

func _vigilar(delta: float) -> void:
	var g: int = _trampa.g
	if op.marea.modo[g] != op.marea.EMBOSCA or op.marea.vivos[g] <= 0 and _trampa.t > 0.5:
		_trampa = {}
		return
	_trampa.t += delta
	var sitio: Vector2 = _trampa.p
	var cerca := INF
	var paso := false
	for t: Node2D in op.en_pie:
		var hacia: Vector2 = t.position - sitio
		cerca = minf(cerca, hacia.length())
		# Ya la dejaste atrás, o vas a dejarla: te tiene entre los dos lados.
		if hacia.length() < 560.0 and hacia.dot(_trampa.va) > 0.0:
			paso = true
	if cerca < 640.0:
		if not _trampa.oido:
			# Un chasquido, y nada más: quien escucha, frena.
			_trampa.oido = true
			op.sonido("chasquidos", -11.0, 0.7)
		_trampa["aqui"] = float(_trampa.get("aqui", 0.0)) + delta
	if op.motor_parado:
		return
	if paso or op.marea.cercana(op.tanque.position, 105.0) != Vector2.INF and cerca < 560.0 or float(_trampa.get("aqui", 0.0)) > 14.0:
		saltar(g)
	elif op.mision.cerco or _trampa.t > 25.0 and cerca > 1900.0 and not op.atmosfera.ve(op.marea.centro[g]):
		op.marea.olvidar(g)
		_trampa = {}

# Todas a la vez.
func saltar(g: int) -> void:
	_trampa = {}
	_pausa = randf_range(35.0, 55.0)
	op.marea.modo[g] = op.marea.ATACA
	op.marea.acometer(g, 5.0)
	op.sonido("aullido", -1.0, 1.25)
	op.descubierto(g)

# --- Papeles ---

# Una cacería nueva: su cebo y las que cierran se le van sumando según salen de las grietas.
func empezar(cuantas: int) -> Dictionary:
	var c := {"cebo": -1, "cierran": [], "faltan": cuantas, "t": 0.0, "lista": 0.0, "atras": INF}
	_cacerias.append(c)
	return c

func sumar(c: Dictionary, g: int, papel: int) -> void:
	op.marea.papel[g] = papel
	if papel == op.marea.CEBO:
		c.cebo = g
	else:
		c.cierran.append(g)
		c.faltan -= 1

func _cercar(c: Dictionary, delta: float) -> bool:
	var marea: Node = op.marea
	c.t += delta
	c.cierran = c.cierran.filter(func(g: int) -> bool: return marea.papel[g] == marea.CIERRA and marea.modo[g] == marea.RODEA)
	if c.cierran.is_empty():
		if c.faltan <= 0 or c.t > 30.0:
			_entrar(c)
			return true
		return false
	var presa: Node2D = op.presa(marea.centro[c.cierran[0]])
	var detras: float = (-presa.mira()).angle()
	# No adivinan cada giro de la torreta: se corrigen poco a poco.
	c.atras = detras if c.atras == INF else rotate_toward(c.atras, detras, delta * 0.7)
	var listas := true
	for i in c.cierran.size():
		var g: int = c.cierran[i]
		if marea.sabe[g] == 0 or marea.vivos[g] <= 0:
			continue
		var desde: Vector2 = marea.centro[g] - presa.position
		var suyo: float = c.atras + (0.5 if i % 2 == 0 else -0.5)
		var queda := angle_difference(desde.angle(), suyo)
		var radio := maxf(RONDA, minf(desde.length() - 160.0, 1000.0)) if absf(queda) > 0.5 else RONDA
		marea.meta[g] = presa.position + Vector2.from_angle(desde.angle() + clampf(queda, -0.6, 0.6)) * radio
		if absf(queda) > 0.55 or desde.length() > RONDA + 190.0:
			listas = false
	if listas and c.faltan <= 0:
		c.lista += delta
	# Entran cuando disparas; si no disparas, se cansan de esperar.
	if c.lista > 0.4 and op.tiempo - op.ultimo_tiro < 0.6 or c.lista > 4.5 or c.t > 34.0:
		_entrar(c)
		return true
	return false

func _entrar(c: Dictionary) -> void:
	var marea: Node = op.marea
	if c.cebo >= 0 and marea.papel[c.cebo] == marea.CEBO:
		marea.papel[c.cebo] = 0
	for g: int in c.cierran:
		marea.papel[g] = 0
		marea.modo[g] = marea.ATACA
		marea.acometer(g, 3.4)
	if not c.cierran.is_empty():
		op.sonido("aullido", -2.0, 1.15)
