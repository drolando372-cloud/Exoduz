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
var _nidos := {}
var _goteo := 0.0
var _coloso := 8.0

func _bocas(minimo: float, maximo: float) -> Array[Vector2]:
	var lista: Array[Vector2] = []
	for g: Dictionary in op.grietas(0):
		if op.tanque.position.distance_to(g.p) < maximo:
			lista.append(g.p)
	var paredes: Array[Vector2] = []
	for b: Vector2 in op.mundo.bocas:
		var d: float = op.tanque.position.distance_to(b)
		if d > minimo and d < maximo:
			paredes.append(b)
	paredes.shuffle()
	lista.append_array(paredes)
	return lista

func _encolar(boca: Vector2, cuantas: int, retraso: float, flanco: float, coloso: bool = false) -> void:
	_cola.append({"p": boca, "n": cuantas, "t": retraso, "f": flanco, "g": -1, "c": coloso})

func avanzar(delta: float) -> void:
	_despertar()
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

func _llevar_ritmo(delta: float) -> void:
	reloj -= delta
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
			tamano = int(lerpf(620.0, 1900.0, avance) * (0.8 + op.ruido / 250.0) * (1.0 + 0.05 * numero))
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
	reloj = randf_range(22.0, 34.0)
	_cola.clear()
	for g in op.marea.MANADAS:
		if op.marea.vivos[g] > 0 and op.marea.modo[g] != op.marea.DUERME:
			op.marea.modo[g] = op.marea.HUYE
	for grieta: Dictionary in op.grietas(0):
		if op.tanque.position.distance_to(grieta.p) < 1600.0:
			# Junto a una grieta viva no hay descanso de verdad.
			reloj = 10.0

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

func _saliendo(g: int) -> bool:
	for c in _cola:
		if c.g == g:
			return true
	return false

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
	if op.fase == op.Fase.ASEDIO or op.fase == op.Fase.ABIERTA:
		return
	for g in marea.MANADAS:
		if marea.modo[g] == marea.ATACA and marea.inicial[g] >= 30 and marea.vivos[g] > 0 and marea.vivos[g] < marea.inicial[g] * 0.18 and not _saliendo(g):
			marea.modo[g] = marea.HUYE

# Manadas dormidas en el camino: el ruido las despierta.
func _despertar() -> void:
	var tanque: Vector2 = op.tanque.position
	# Cada grieta tiene su guardia: sale en cuanto te acercas.
	for grieta: Dictionary in op.grietas(0):
		if not grieta.has("guardia") and tanque.distance_to(grieta.p) < 1000.0:
			grieta["guardia"] = true
			_encolar(grieta.p, 260 if grieta.grupo == 1 else 420, 0.0, 0.0, grieta.p.x > 5000.0)
			_encolar(grieta.p, 160, 9.0, 1.0)
			op.sonido("aullido", -2.0, 1.15)
			op.tablero.alertar(grieta.p)
	for i in op.mundo.nidos.size():
		var nido: Dictionary = op.mundo.nidos[i]
		var lejos := tanque.distance_to(nido.p)
		if not nido.hecho and lejos < 1900.0:
			nido.hecho = true
			var g: int = op.marea.nueva_manada(op.marea.DUERME, nido.p, 1.0)
			_nidos[g] = nido.p
			for k in int(nido.n):
				op.marea.nacer(nido.p + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * 190.0, VIDA, g)
	for g: int in _nidos.keys():
		if op.marea.modo[g] != op.marea.DUERME:
			_nidos.erase(g)
		elif tanque.distance_to(_nidos[g]) < 210.0 + op.ruido * 7.0:
			op.marea.modo[g] = op.marea.ATACA
			op.sonido("chasquidos", -4.0, 0.8)
			_nidos.erase(g)

func descabezar(g: int) -> void:
	if g >= 0 and op.fase != op.Fase.ASEDIO and op.marea.vivos[g] > 0:
		op.marea.modo[g] = op.marea.HUYE
