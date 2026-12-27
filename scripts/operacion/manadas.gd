# Dirige la marea: de dónde sale cada manada, cuándo ataca y cuándo hay calma.
extends Node

enum Ritmo { CALMA, AVISO, OLEADA }
const VIDA := 20.0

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
# De qué grieta depende cada boca y cada nido.
var _duenas: Array[Dictionary] = []

func _ready() -> void:
	for b: Vector2 in op.mundo.bocas:
		_duenas.append(_madre(b, false))
	for n: Dictionary in op.mundo.nidos:
		n["madre"] = _madre(n.p, false)

# La grieta más cercana: todo Hueco vive del pulso de una.
func _madre(p: Vector2, viva: bool) -> Dictionary:
	var mejor := {}
	var minimo := INF
	for o: Dictionary in op.especiales:
		if o.tipo == "grieta" and (o.vivo or not viva) and p.distance_squared_to(o.p) < minimo:
			minimo = p.distance_squared_to(o.p)
			mejor = o
	return mejor

# En el primer tramo, sellar una grieta también calla sus brotes. Más allá hay otras raíces.
func boca_viva(i: int) -> bool:
	return op.fase > op.Fase.SELLADA or _duenas[i].is_empty() or _duenas[i].vivo

func _bocas(minimo: float, maximo: float) -> Array[Vector2]:
	var lista: Array[Vector2] = []
	for g: Dictionary in op.grietas(0):
		if op.tanque.position.distance_to(g.p) < maximo:
			lista.append(g.p)
	var paredes: Array[Vector2] = []
	for i in op.mundo.bocas.size():
		var b: Vector2 = op.mundo.bocas[i]
		var d: float = op.tanque.position.distance_to(b)
		if boca_viva(i) and d > minimo and d < maximo:
			paredes.append(b)
	paredes.shuffle()
	lista.append_array(paredes)
	return lista

func _encolar(boca: Vector2, cuantas: int, retraso: float, flanco: float, coloso: bool = false) -> void:
	var madre := _madre(boca, true)
	_cola.append({"p": boca, "n": cuantas, "t": retraso, "f": flanco, "g": -1, "c": coloso, "r": int(madre.get("clave", -1))})

func avanzar(delta: float) -> void:
	_despertar()
	_sentir(delta)
	_emitir(delta)
	_guiar(delta)
	match op.fase:
		op.Fase.CALMA:
			_cola.clear()
		op.Fase.ASEDIO:
			_continuo(delta, 0.8, 150, 3800)
		op.Fase.ABIERTA:
			_continuo(delta, 1.7, 130, 2300)
		_:
			_llevar_ritmo(delta)

# Asedio y huida: las bocas no paran.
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
			_coloso = 13.0

# El ruido acorta la calma: a tope, la siguiente oleada llega más del triple de rápido.
func prisa() -> float:
	return 1.0 + maxf(0.0, op.ruido - 25.0) / 30.0

func _llevar_ritmo(delta: float) -> void:
	reloj -= delta * (prisa() if ritmo == Ritmo.CALMA else 1.0)
	if ritmo == Ritmo.CALMA and op.ruido > 80.0 and reloj > 0.0:
		op._avisar("ruido", "Baje el ruido, Blindado Uno. Los está llamando a todos.")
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
			var avance := clampf(op.tanque.position.x / op.mundo.largo, 0.0, 1.0)
			tamano = int(lerpf(420.0, 1800.0, avance) * (0.7 + op.ruido / 150.0) * (1.0 + 0.05 * numero))
			_cola.clear()
			var ultimo := bocas.size() - 1
			_encolar(bocas[0], int(tamano * 0.34), 4.0, 0.0, numero >= 2 or avance > 0.3)
			_encolar(bocas[mini(1, ultimo)], int(tamano * 0.2), 7.0, 1.0)
			_encolar(bocas[mini(2, ultimo)], int(tamano * 0.2), 9.0, -1.0)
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
		if op.marea.vivos[g] > 0 and activa and op.tanque.position.distance_to(op.marea.centro[g]) > 1300.0 and not op.atmosfera.ve(op.marea.centro[g]):
			op.marea.olvidar(g)
	for grieta: Dictionary in op.grietas(0):
		if op.tanque.position.distance_to(grieta.p) < 1600.0:
			# Junto a una grieta viva no hay descanso de verdad.
			reloj = 10.0

# --- Sentidos ---

# Hasta dónde te oyen, en unidades del mundo.
func oido() -> float:
	return 160.0 + op.ruido * 13.0

func _tranquila(g: int) -> bool:
	return op.marea.vivos[g] > 0 and (op.marea.modo[g] == op.marea.DUERME or op.marea.modo[g] == op.marea.VAGA)

func _sentir(delta: float) -> void:
	for g: int in op.marea.provocadas:
		if _tranquila(g):
			detectar(g)
	op.marea.provocadas.clear()
	_turno = (_turno + 1) % 6
	var tanque: Vector2 = op.tanque.position
	var paso := delta * 6.0
	for g in range(_turno, op.marea.MANADAS, 6):
		if not _tranquila(g):
			_alarma.erase(g)
			_perseguir(g, paso)
			continue
		var donde: Vector2 = op.marea.centro[g]
		var lejos := tanque.distance_to(donde)
		var dormida: bool = op.marea.modo[g] == op.marea.DUERME
		var luz: int = op.atmosfera.alumbra(donde)
		var sube := 0.0
		if luz == 2:
			# Apuntarles con el faro es avisarles.
			sube = 2.4
		elif luz == 1 and lejos < 560.0:
			sube = 1.3 if not dormida else 0.7
		if lejos < 230.0:
			sube = 4.0
		var alarma: float = clampf(float(_alarma.get(g, 0.0)) + (sube if sube > 0.0 else -0.4) * paso, 0.0, 1.0)
		_alarma[g] = alarma
		if alarma >= 1.0:
			detectar(g)
			continue
		if lejos < oido() * (0.6 if dormida else 1.0):
			# Oyen algo y se acercan a mirar.
			if dormida:
				op.marea.modo[g] = op.marea.VAGA
				op.marea.alertar(g, 0.0, 1.2)
				op.sonido("chasquidos", lerpf(-4.0, -16.0, lejos / 1500.0), 0.8)
			op.marea.meta[g] = tanque
			op.marea.brio[g] = 1.9
			if lejos < 1100.0:
				op._avisar("escucha", "¿Ve esas luces verdes? Lo están oyendo.")
			_casa[g] = {"p": tanque, "t": 6.0}
		elif not dormida:
			var casa: Dictionary = _casa.get(g, {"p": donde, "t": 0.0})
			casa.t -= paso
			if casa.t <= 0.0:
				casa.t = randf_range(5.0, 11.0)
				op.marea.meta[g] = casa.p + Vector2.from_angle(randf() * TAU) * randf_range(120.0, 330.0)
				op.marea.brio[g] = 1.0
			_casa[g] = casa

# Si te alejas en silencio y dejan de oírte, se quedan escuchando donde te perdieron.
func _perseguir(g: int, paso: float) -> void:
	if op.marea.vivos[g] <= 0 or op.marea.modo[g] != op.marea.ATACA:
		_rastro.erase(g)
		return
	var donde: Vector2 = op.marea.centro[g]
	var lejos: float = op.tanque.position.distance_to(donde)
	if lejos < 460.0:
		_rastro[g] = 0.0
	if not _rastro.has(g) or op.fase >= op.Fase.ASEDIO:
		return
	if lejos > maxf(600.0, oido() * 1.1) and not op.atmosfera.ve(donde):
		_rastro[g] += paso
		if _rastro[g] > 3.5:
			_rastro.erase(g)
			op.marea.modo[g] = op.marea.VAGA
			op.marea.brio[g] = 1.0
			_casa[g] = {"p": donde + (op.tanque.position - donde).limit_length(300.0), "t": 0.0}
			op.tablero.anunciar("TE PERDIERON")
	else:
		_rastro[g] = 0.0

# Cuántas te están oyendo ahora mismo: enciende la señal del tablero.
func te_oyen() -> bool:
	for g in op.marea.MANADAS:
		if op.marea.vivos[g] <= 0:
			continue
		var lejos: float = op.tanque.position.distance_to(op.marea.centro[g])
		if (op.marea.modo[g] == op.marea.ATACA or op.marea.modo[g] == op.marea.RODEA) and lejos < 1500.0:
			return true
		if op.marea.modo[g] == op.marea.VAGA and lejos < oido():
			return true
	return false

func detectar(g: int) -> void:
	_alarma.erase(g)
	_casa.erase(g)
	op.marea.modo[g] = op.marea.ATACA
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
			c.g = op.marea.nueva_manada(op.marea.ATACA if c.f == 0.0 else op.marea.RODEA, op.tanque.position, randf_range(0.95, 1.15) if c.f == 0.0 else 1.3)
			if c.g < 0:
				continue
			op.marea.raiz[c.g] = c.r
			if c.f != 0.0:
				_rodeos[c.g] = {"f": c.f, "t": 9.0}
			# Antes del primer puesto, un Coloso a la vez: con el blindado de serie es justo.
			if c.c and op.colosos.lista.size() < (1 if op.fase <= op.Fase.SELLADA else 4):
				op.colosos.nacer(c.p, 620.0, c.g)
		c.t = 0.1
		var tanda := mini(c.n, 26)
		c.n -= tanda
		for k in tanda:
			op.marea.nacer(c.p + Vector2.from_angle(randf() * TAU) * randf() * 110.0, VIDA, c.g)
		if c.n <= 0:
			_cola.remove_at(i)

func _guiar(delta: float) -> void:
	var marea: Node = op.marea
	var tanque: Vector2 = op.tanque.position
	for g: int in _rodeos.keys():
		var r: Dictionary = _rodeos[g]
		if marea.vivos[g] <= 0 or marea.modo[g] != marea.RODEA:
			_rodeos.erase(g)
			continue
		r.t -= delta
		var hacia: Vector2 = tanque - marea.centro[g]
		# Busca el costado y entra cuando ya está cerca.
		marea.meta[g] = tanque + hacia.normalized().orthogonal() * float(r.f) * 480.0
		if r.t <= 0.0 or hacia.length() < 430.0 or marea.centro[g].distance_to(marea.meta[g]) < 220.0:
			marea.modo[g] = marea.ATACA
			_rodeos.erase(g)

# Manadas del camino: unas duermen y otras merodean.
func _despertar() -> void:
	var tanque: Vector2 = op.tanque.position
	# Cada grieta tiene su guardia: sale en cuanto te acercas.
	for grieta: Dictionary in op.grietas(0):
		if not grieta.has("guardia") and tanque.distance_to(grieta.p) < 1000.0:
			grieta["guardia"] = true
			_encolar(grieta.p, 200 if grieta.grupo == 1 else 420, 0.0, 0.0, grieta.p.x > 5000.0)
			_encolar(grieta.p, 120 if grieta.grupo == 1 else 200, 9.0, 1.0)
			op.sonido("aullido", -2.0, 1.15)
			op.tablero.alertar(grieta.p)
	for i in op.mundo.nidos.size():
		var nido: Dictionary = op.mundo.nidos[i]
		var lejos := tanque.distance_to(nido.p)
		if not nido.hecho and lejos < 1900.0:
			nido.hecho = true
			var madre: Dictionary = nido.madre
			if op.fase <= op.Fase.SELLADA and not madre.is_empty() and not madre.vivo:
				continue
			var g: int = op.marea.nueva_manada(op.marea.DUERME if i % 5 < 2 else op.marea.VAGA, nido.p, 1.0)
			if g < 0:
				continue
			op.marea.raiz[g] = int(madre.get("clave", -1))
			_casa[g] = {"p": nido.p, "t": randf_range(1.0, 6.0)}
			for k in int(nido.n):
				op.marea.nacer(nido.p + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * 190.0, VIDA, g)

# Al caer su Coloso, la manada se queda aturdida un momento.
func descabezar(g: int) -> void:
	if g >= 0 and op.marea.vivos[g] > 0:
		op.marea.alertar(g, 0.7, 2.2)
