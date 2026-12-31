# Dirige la marea: de dónde sale cada manada, cuándo ataca y cuándo hay calma.
extends Node

const Caza := preload("res://scripts/operacion/caza.gd")
enum Ritmo { CALMA, AVISO, OLEADA }
const VIDA := 44.0

var op: Node
var ritmo := Ritmo.CALMA
var reloj := 16.0
var numero := 0
var tamano := 0
var _cola: Array[Dictionary] = []
var _rodeos := {}
var _goteo := 0.0
var _coloso := 8.0
var _turno := 0
# Cuánto falta para que cada manada tranquila te descubra.
var _alarma := {}
var _casa := {}
# Manadas que ya te persiguieron de cerca y cuánto llevan sin oírte.
var _rastro := {}
# Cuánto llevan sin oír nada de un tanque apagado.
var _mudo := {}
# De qué grieta depende cada boca y cada nido.
var _duenas: Array[Dictionary] = []
# Neblina que sale de las grietas a la vista: lugar, alcance y fuerza.
var neblina := PackedVector4Array([Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])
var _fuentes: Array[Dictionary] = []
var _vaho := 0.0
# En las escenas nadie te descubre antes de tiempo.
var sordas := false
var caza: RefCounted

func _ready() -> void:
	caza = Caza.new(op)
	for b: Vector2 in op.mundo.bocas:
		_duenas.append(_madre(b, false))
	for n: Dictionary in op.mundo.nidos:
		n["madre"] = _madre(n.p, false)

# El Cerco empuja desde abajo mucho antes de abrirse: sus brotes ya están vivos.
static func late(o: Dictionary) -> bool:
	return not o.is_empty() and (o.vivo or o.has("dormida"))

# Las cuatro fuentes más cercanas a la cámara. Al sellar una grieta su banco se deshace.
func bancos(delta: float) -> PackedVector4Array:
	if _fuentes.is_empty():
		for o: Dictionary in op.especiales:
			if o.tipo == "grieta":
				_fuentes.append({"p": o.p, "r": maxf(560.0, float(o.t.x) * 1.05), "f": 1.0 if o.vivo else 0.0, "o": o, "k": 1.0})
		for i in op.mundo.bocas.size():
			_fuentes.append({"p": op.mundo.bocas[i], "r": 330.0, "f": 0.88 if boca_viva(i) else 0.0, "o": _duenas[i], "k": 0.4, "i": i})
	var ojo: Vector2 = op.ojo
	var cerca: Array[Dictionary] = []
	for f in _fuentes:
		var viva: bool = boca_viva(f.i) if f.k < 1.0 else f.o.vivo
		f.f = move_toward(f.f, (1.0 if f.k == 1.0 else 0.88) if viva else 0.0, delta * (0.35 if viva or f.k < 1.0 else 2.0))
		if f.f > 0.0 and absf(f.p.x - ojo.x) < 2000.0 + f.r:
			cerca.append(f)
	cerca.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return ojo.distance_squared_to(a.p) < ojo.distance_squared_to(b.p))
	_vaho -= delta
	var sopla := _vaho <= 0.0
	if sopla:
		_vaho = 0.16
	for i in 4:
		if i >= cerca.size():
			neblina[i] = Vector4.ZERO
			continue
		var f := cerca[i]
		neblina[i] = Vector4(f.p.x, f.p.y, f.r, f.f)
		# Bocanadas que se despegan del borde y pasan por encima de la horda.
		if sopla and f.f > 0.5 and op.vista.grow(200.0).has_point(f.p) and op.tantas(0.9) > 0:
			var d := Vector2.from_angle(randf() * TAU)
			var r: float = f.r
			op.humo.soltar(f.p + d * r * (0.16 if f.k == 1.0 else 0.10), d * r * randf_range(0.10, 0.22), r * 0.16, r * 0.075, randf_range(2.6, 4.2), Color(0.40, 0.46, 0.43, 0.30))
	return neblina

# La grieta más cercana: todo Hueco vive del pulso de una.
func _madre(p: Vector2, viva: bool) -> Dictionary:
	var mejor := {}
	var minimo := INF
	for o: Dictionary in op.especiales:
		if o.tipo != "grieta":
			continue
		# Pasado el campamento todo depende ya de la raíz del Cerco.
		var suya: float = p.distance_squared_to(o.p) * (0.12 if o.grupo == 2 else 1.0)
		if (late(o) or not viva) and suya < minimo:
			minimo = suya
			mejor = o
	return mejor

# Sellar una grieta también calla sus brotes.
func es_suya(i: int, grieta: Dictionary) -> bool:
	return is_same(_duenas[i], grieta)

func boca_viva(i: int) -> bool:
	return not op.mundo.selladas[i] and (_duenas[i].is_empty() or late(_duenas[i]))

func _bocas(minimo: float, maximo: float) -> Array[Vector2]:
	var lista: Array[Vector2] = []
	for g: Dictionary in op.grietas(0):
		if op.distancia(g.p) < maximo:
			lista.append(g.p)
	var paredes: Array[Vector2] = []
	for i in op.mundo.bocas.size():
		var b: Vector2 = op.mundo.bocas[i]
		var d: float = op.distancia(b)
		if boca_viva(i) and d > minimo and d < maximo:
			paredes.append(b)
	paredes.shuffle()
	lista.append_array(paredes)
	return lista

func _encolar(boca: Vector2, cuantas: int, retraso: float, flanco: float, coloso: bool = false, papel: int = 0, plan: Dictionary = {}) -> void:
	var madre := _madre(boca, true)
	# De una grieta grande salen por el borde, ya dentro del muro de neblina.
	var grande: bool = not madre.is_empty() and boca == madre.p
	var ancho: float = float(madre.t.x) if grande else 0.0
	_cola.append({"p": boca, "n": cuantas, "t": retraso, "f": flanco, "g": -1, "c": coloso, "papel": papel, "plan": plan, "r": int(madre.get("clave", -1)), "a": ancho * 0.30, "b": ancho * 0.46 if grande else 110.0})

func avanzar(delta: float) -> void:
	if op.escena:
		return
	_despertar()
	_gotear()
	if not sordas:
		_sentir(delta)
	_emitir(delta)
	_guiar(delta)
	if not sordas:
		caza.avanzar(delta)
	if op.mision.cerco:
		_continuo(delta, 1.2, 90, 1700)
	elif op.mision.oleadas:
		_llevar_ritmo(delta)

# El Cerco: las bocas no paran.
func _continuo(delta: float, cada: float, cuantas: int, tope: int) -> void:
	_goteo -= delta
	if _goteo > 0.0 or op.marea.cantidad > tope:
		return
	_goteo = cada
	var bocas := _bocas(900.0, 2100.0)
	if not bocas.is_empty():
		_coloso -= cada
		_encolar(bocas.pick_random(), cuantas, 0.0, [0.0, 0.0, 1.0, -1.0].pick_random(), _coloso <= 0.0)
		if _coloso <= 0.0:
			_coloso = 24.0

# El ruido acorta la calma: a tope, la siguiente oleada llega más del triple de rápido.
func prisa() -> float:
	return 1.0 + maxf(0.0, op.bulla() - 25.0) / 30.0

# Cuantos más vehículos, más horda: 60 % por cada uno que se suma. Y crece la mitad de lo que
# mejoras el tuyo, hasta un cuarto más.
func fuerza() -> float:
	var sobra: float = Guardado.piezas(op.principal.datos, op.tanque.v.id).reduce(func(s: float, n: int) -> float: return s + n * 0.05, 0.0)
	return (1.0 + 0.6 * (op.escuadra.size() - 1)) * (1.0 + minf(0.25, sobra * 0.5))

# --- Nunca más de veinte segundos sin ver una ---

# Tras cuántos segundos sin nadie a la vista sale un grupo, ya de camino hacia ti.
const SIN_VER := 9.0
var _gota := 0.0

func _gotear() -> void:
	var cuantas: int = op.mision.goteo
	if cuantas <= 0 or op.escena or op.leccion.activa or op.mision.cerco:
		# Después de una escena se empieza a contar de nuevo.
		_gota = op.tiempo
		return
	if op.tiempo - maxf(op.atmosfera.visto, _gota) < SIN_VER or op.marea.cantidad > 1300:
		return
	var donde := _al_paso()
	if donde == Vector2.INF:
		return
	# Si el primero no llega a verse, el siguiente sale pronto.
	_gota = op.tiempo - SIN_VER + 5.0
	var tanque: Vector2 = op.tanque.position
	var n := maxi(3, int(cuantas * randf_range(0.7, 1.3) * fuerza()))
	var g: int = op.marea.nueva_manada(op.marea.VAGA if sordas else op.marea.ATACA, tanque, 1.35)
	if g < 0:
		return
	if sordas:
		# Todavía no te atacan: cruzan por delante y se pierden.
		var linea := (donde - tanque).normalized()
		op.marea.meta[g] = tanque + linea.rotated(1.1 if randf() < 0.5 else -1.1) * 620.0
	for k in n:
		op.marea.nacer(donde + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * 90.0, VIDA, g)

# Un sitio libre, fuera de la vista, por donde vas a pasar.
func _al_paso() -> Vector2:
	var tanque: Vector2 = op.tanque.position
	var guia: Array = op.guia.punto(900.0)
	var va: Vector2 = ((guia[0] as Vector2) - tanque).normalized() if not guia.is_empty() else op.tanque.frente()
	for i in 24:
		var p: Vector2 = tanque + va.rotated(randf_range(-0.9, 0.9) * (1.0 + i * 0.09)) * randf_range(900.0, 1300.0)
		if op.mundo.rutas.libre(p) and not op.mundo.rutas.encerrado(p) and not op.atmosfera.ve(p):
			return p
	return Vector2.INF

func _llevar_ritmo(delta: float) -> void:
	reloj -= delta * (prisa() if ritmo == Ritmo.CALMA else 1.0)
	if ritmo == Ritmo.CALMA and op.bulla() > 80.0 and reloj > 0.0:
		op._avisar("ruido", "Baje el ruido. Los está llamando a todos.")
	match ritmo:
		Ritmo.CALMA:
			if reloj > 0.0:
				return
			var bocas := _bocas(950.0, 2100.0)
			if bocas.is_empty():
				reloj = 3.0
				return
			numero += 1
			ritmo = Ritmo.AVISO
			reloj = 4.0
			var avance: float = op.mision.trecho()
			tamano = int(lerpf(320.0, 1250.0, avance) * (0.7 + op.bulla() / 150.0) * (1.0 + 0.05 * numero) * fuerza())
			_cola.clear()
			var ultimo := bocas.size() - 1
			var plan: Dictionary = caza.empezar(2)
			_encolar(bocas[0], int(tamano * 0.14), 4.0, 0.0, numero >= 2 or avance > 0.3)
			_encolar(bocas[0], int(tamano * 0.20), 4.0, 0.0, false, op.marea.CEBO, plan)
			_encolar(bocas[mini(1, ultimo)], int(tamano * 0.2), 5.0, 1.0, false, op.marea.CIERRA, plan)
			_encolar(bocas[mini(2, ultimo)], int(tamano * 0.2), 6.0, -1.0, false, op.marea.CIERRA, plan)
			_encolar(bocas[mini(1, ultimo)], int(tamano * 0.26), 22.0, 0.0, avance > 0.5)
			op.sonido("aullido", 0.0)
			op.tablero.alertar(bocas[0])
		Ritmo.AVISO:
			if reloj <= 0.0:
				ritmo = Ritmo.OLEADA
				reloj = 85.0
		Ritmo.OLEADA:
			if (_cola.is_empty() and op.marea.activas() < tamano * 0.1) or reloj <= 0.0:
				calmar()

func calmar() -> void:
	ritmo = Ritmo.CALMA
	reloj = randf_range(24.0, 36.0)
	_cola.clear()
	# Las que ya te vieron no se rinden; las que nadie ve se pierden en la niebla.
	for g in op.marea.MANADAS:
		var activa: bool = op.marea.modo[g] == op.marea.ATACA or op.marea.modo[g] == op.marea.RODEA
		if op.marea.vivos[g] > 0 and activa and op.distancia(op.marea.centro[g]) > 1300.0 and not op.atmosfera.ve(op.marea.centro[g]):
			op.marea.olvidar(g)
	for grieta: Dictionary in op.grietas(0):
		if op.distancia(grieta.p) < 1600.0:
			# Junto a una grieta viva no hay descanso de verdad.
			reloj = 10.0

# --- Sentidos ---

# Hasta dónde se oye a un vehículo, en unidades del mundo.
func oido(t: Node2D) -> float:
	return 160.0 + t.ruido * 13.0

func _tranquila(g: int) -> bool:
	return op.marea.vivos[g] > 0 and (op.marea.modo[g] == op.marea.DUERME or op.marea.modo[g] == op.marea.VAGA)

func _sentir(delta: float) -> void:
	for g: int in op.marea.provocadas:
		if op.marea.modo[g] == op.marea.EMBOSCA:
			caza.saltar(g)
		elif _tranquila(g):
			detectar(g)
		else:
			_mudo.erase(g)
			op.marea.sabe[g] = 1
	op.marea.provocadas.clear()
	_turno = (_turno + 1) % 6
	var paso := delta * 6.0
	for g in range(_turno, op.marea.MANADAS, 6):
		if not _tranquila(g):
			_alarma.erase(g)
			_perseguir(g, paso)
			continue
		var donde: Vector2 = op.marea.centro[g]
		var presa: Node2D = op.presa(donde)
		var tanque := presa.position
		var lejos := tanque.distance_to(donde)
		var dormida: bool = op.marea.modo[g] == op.marea.DUERME
		var luz: int = op.atmosfera.alumbra(donde, presa)
		var sube := 0.0
		if op.motor_parado:
			# Apagado y a oscuras solo te descubren si casi te pisan.
			sube = 4.0 if lejos < 130.0 else 0.0
		elif luz == 2:
			# Apuntarles con el faro es avisarles.
			sube = 2.4
		elif luz == 1 and lejos < 560.0:
			sube = 1.3 if not dormida else 0.7
		if lejos < 230.0 and not op.motor_parado:
			sube = 4.0
		var alarma: float = clampf(float(_alarma.get(g, 0.0)) + (sube if sube > 0.0 else -0.4) * paso, 0.0, 1.0)
		_alarma[g] = alarma
		if alarma >= 1.0:
			detectar(g)
			continue
		if lejos < oido(presa) * (0.6 if dormida else 1.0):
			# Oyen algo y se acercan a mirar.
			if dormida:
				op.marea.modo[g] = op.marea.VAGA
				op.marea.alertar(g, 0.0, 1.2)
				op.sonido("chasquidos", lerpf(-4.0, -16.0, lejos / 1500.0), 0.8)
			op.marea.meta[g] = tanque
			op.marea.brio[g] = 1.9
			_casa[g] = {"p": tanque, "t": 6.0}
		elif not dormida:
			var casa: Dictionary = _casa.get(g, {"p": donde, "t": 0.0})
			casa.t -= paso
			if casa.t <= 0.0:
				casa.t = randf_range(5.0, 11.0)
				op.marea.meta[g] = _rincon(donde, casa.p)
				op.marea.brio[g] = 1.0
			_casa[g] = casa

# Si te alejas en silencio y dejan de oírte, se quedan escuchando donde te perdieron.
func _perseguir(g: int, paso: float) -> void:
	if op.marea.vivos[g] <= 0 or op.marea.modo[g] != op.marea.ATACA and op.marea.modo[g] != op.marea.RODEA:
		_rastro.erase(g)
		_mudo.erase(g)
		return
	var donde: Vector2 = op.marea.centro[g]
	var presa: Node2D = op.presa(donde)
	var lejos: float = presa.position.distance_to(donde)
	if _enmudecido(g, donde, presa, lejos, paso) or op.marea.modo[g] == op.marea.RODEA:
		return
	if lejos < 460.0:
		_rastro[g] = 0.0
	if not _rastro.has(g) or op.mision.cerco:
		return
	if lejos > maxf(600.0, oido(presa) * 1.1) and not op.atmosfera.ve(donde):
		_rastro[g] += paso
		if _rastro[g] > 3.5:
			_rastro.erase(g)
			op.marea.modo[g] = op.marea.VAGA
			op.marea.brio[g] = 1.0
			_casa[g] = {"p": donde + (presa.position - donde).limit_length(300.0), "t": 0.0}
			op.tablero.anunciar("TE PERDIERON")
	else:
		_rastro[g] = 0.0

# Con el motor apagado solo te delatan un disparo o un roce. A los dos segundos y medio dudan
# y van a donde les pareció oírte; si allí no hay nadie, se dispersan.
func _enmudecido(g: int, donde: Vector2, presa: Node2D, lejos: float, paso: float) -> bool:
	var marea: Node = op.marea
	if op.mision.cerco or not op.motor_parado or marea.toca[g] > 0.0 or op.tiempo - op.ultimo_tiro < 1.0:
		_mudo.erase(g)
		marea.sabe[g] = 1
		return false
	_mudo[g] = float(_mudo.get(g, 0.0)) + paso
	if _mudo[g] < 2.5:
		return true
	if marea.sabe[g] == 1:
		marea.sabe[g] = 0
		# Lo recuerda mal, y se le va a un lado: pasa cerca de ti sin verte.
		var linea := (presa.position - donde).normalized()
		marea.cree[g] = presa.position + linea.orthogonal() * (1.0 if randf() < 0.5 else -1.0) * clampf(lejos, 470.0, 640.0) + linea * randf_range(-120.0, 160.0)
	elif _mudo[g] > 14.0 or donde.distance_to(marea.cree[g]) < 170.0:
		_mudo.erase(g)
		_rastro.erase(g)
		marea.sabe[g] = 1
		marea.modo[g] = marea.VAGA
		marea.brio[g] = 1.0
		_casa[g] = {"p": donde + (donde - presa.position).limit_length(260.0), "t": 0.0}
		op.tablero.anunciar("TE PERDIERON")
	return true

# Si alguna manada o algún Coloso cercano sabe dónde estás.
func te_tienen() -> bool:
	for g in op.marea.MANADAS:
		if op.marea.vivos[g] > 0 and op.marea.sabe[g] == 1 and not _tranquila(g) and op.distancia(op.marea.centro[g]) < 700.0:
			return true
	return op.colosos.lista.any(func(c: Dictionary) -> bool: return c.seguro > 0.6 and op.distancia(c.p) < 700.0)

# Un sitio cercano al que se pueda llegar andando recto.
func _rincon(desde: Vector2, casa: Vector2) -> Vector2:
	var sitio := casa
	for i in 5:
		sitio = casa + Vector2.from_angle(randf() * TAU) * randf_range(120.0, 330.0)
		if op.mundo.rutas.libre(sitio) and op.mundo.rutas.despejado(desde, sitio):
			return sitio
	return casa

# De 0 a 1: cuánta horda te está oyendo y a qué distancia. Es el murmullo que sube.
func acecho() -> float:
	var suma := 0.0
	for g in op.marea.MANADAS:
		if op.marea.vivos[g] <= 0 or op.marea.modo[g] == op.marea.DUERME:
			continue
		var presa: Node2D = op.presa(op.marea.centro[g])
		var lejos: float = presa.position.distance_to(op.marea.centro[g])
		if op.marea.modo[g] == op.marea.VAGA and lejos > oido(presa):
			continue
		suma += clampf(1.0 - lejos / 1700.0, 0.0, 1.0) * minf(1.0, 0.25 + op.marea.vivos[g] / 160.0)
	return minf(1.0, suma)

func detectar(g: int) -> void:
	_alarma.erase(g)
	_casa.erase(g)
	op.marea.modo[g] = op.marea.ATACA
	op.marea.sabe[g] = 1
	op.marea.brio[g] = randf_range(0.95, 1.15)
	op.marea.alertar(g, 0.15, 0.95)
	op.descubierto(g)

func _emitir(delta: float) -> void:
	for i in range(_cola.size() - 1, -1, -1):
		var c := _cola[i]
		c.t -= delta
		if c.t > 0.0:
			continue
		if c.g < 0:
			c.g = op.marea.nueva_manada(op.marea.ATACA if c.f == 0.0 else op.marea.RODEA, op.presa(c.p).position, randf_range(0.95, 1.15) if c.f == 0.0 else 1.3)
			if c.g < 0:
				continue
			op.marea.raiz[c.g] = c.r
			if c.papel != 0:
				caza.sumar(c.plan, c.g, c.papel)
			elif c.f != 0.0:
				_rodeos[c.g] = {"f": c.f, "t": 9.0}
			# Antes del puesto, un Coloso a la vez, y uno más por cada aliado.
			if c.c and op.mision.con_colosos and op.colosos.lista.size() < (2 if op.mision.cerco else 1) + op.escuadra.size() - 1:
				op.colosos.nacer(c.p, 620.0, c.g)
		c.t = 0.1
		var tanda := mini(c.n, 26)
		c.n -= tanda
		for k in tanda:
			op.marea.nacer(c.p + Vector2.from_angle(randf() * TAU) * lerpf(c.a, c.b, randf()), VIDA, c.g)
		if c.n <= 0:
			_cola.remove_at(i)

func _guiar(delta: float) -> void:
	var marea: Node = op.marea
	for g: int in _rodeos.keys():
		var r: Dictionary = _rodeos[g]
		if marea.vivos[g] <= 0 or marea.modo[g] != marea.RODEA:
			_rodeos.erase(g)
			continue
		r.t -= delta
		var tanque: Vector2 = op.presa(marea.centro[g]).position
		var hacia: Vector2 = tanque - marea.centro[g]
		# Busca el costado y entra cuando ya está cerca.
		marea.meta[g] = tanque + hacia.normalized().orthogonal() * float(r.f) * 480.0
		if r.t <= 0.0 or hacia.length() < 430.0 or marea.centro[g].distance_to(marea.meta[g]) < 220.0:
			marea.modo[g] = marea.ATACA
			_rodeos.erase(g)

# Manadas del camino: unas duermen y otras merodean.
func _despertar() -> void:
	# Cada grieta tiene su guardia: sale en cuanto te acercas.
	for grieta: Dictionary in op.grietas(0):
		if not grieta.has("guardia") and op.distancia(grieta.p) < 1000.0:
			grieta["guardia"] = true
			var tropa: Array = op.mision.guardia if grieta.grupo == 1 else [380, 200]
			_encolar(grieta.p, int(tropa[0] * fuerza()), 0.0, 0.0)
			_encolar(grieta.p, int(tropa[1] * fuerza()), 9.0, 1.0)
			op.sonido("aullido", -2.0, 1.15)
			op.tablero.alertar(grieta.p)
	for i in op.mundo.nidos.size():
		var nido: Dictionary = op.mundo.nidos[i]
		var lejos: float = op.distancia(nido.p)
		if not nido.hecho and lejos < 1900.0:
			nido.hecho = true
			var madre: Dictionary = nido.madre
			# Cerrar una grieta limpia su contorno, no medio mapa.
			var sellada: bool = not madre.is_empty() and not late(madre)
			if sellada and nido.p.distance_to(madre.p) < 2400.0:
				continue
			var g: int = op.marea.nueva_manada(op.marea.DUERME if nido.duerme else op.marea.VAGA, nido.p, 1.0)
			if g < 0:
				continue
			op.marea.raiz[g] = -1 if sellada else int(madre.get("clave", -1))
			_casa[g] = {"p": nido.p, "t": randf_range(1.0, 6.0)}
			for k in int(nido.n * fuerza()):
				op.marea.nacer(nido.p + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * 190.0, VIDA, g)

# Al caer su Coloso, la manada se queda aturdida un momento.
func descabezar(g: int) -> void:
	if g >= 0 and op.marea.vivos[g] > 0:
		op.marea.alertar(g, 0.7, 2.2)
