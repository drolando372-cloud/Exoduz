# Convoy de escolta: saca los tres vehículos, los lleva por la ruta del sector y guarda lo que dejan
# al caer (munición que cuece, combustible que arde).
extends RefCounted

const Convoy := preload("res://scripts/operacion/convoy.gd")
const ORDEN := ["bus", "municion", "logistica"]
const SALIDA := 8.0

var op: Node
var vehiculos: Array[Node2D] = []
var _partes: Array[Dictionary] = []
var _charcos: Array[Dictionary] = []
var _espera := SALIDA
var _paradas: Array[Vector2] = []
var _hecho := false

func preparar(operacion: Node, ruta: Array, cabeza: Vector2, giro: float) -> void:
	op = operacion
	for p: Array in ruta:
		_paradas.append(Vector2(float(p[0]), float(p[1])))
	for i in ORDEN.size():
		var u: Node2D = Convoy.new()
		u.op = op
		u.caravana = self
		var ninguna: Array[Vector2] = []
		u.preparar_convoy(ORDEN[i], op.mundo.ajustar(cabeza - Vector2.from_angle(giro) * 330.0 * i, 60.0), giro, ninguna)
		op.tanque.add_sibling(u)
		op.unidades.lista.append(u)
		u.foco = op.atmosfera.acompanar(u.position, u.ficha.luz)
		vehiculos.append(u)
		_partes.append({"num": i + 1, "clase": ORDEN[i], "vida": u.vida, "maxima": u.maxima, "caido": false, "frenado": false})

func avanzar(delta: float) -> void:
	if _espera > 0.0:
		_espera -= delta
		if _espera <= 0.0:
			for u: Variant in vehiculos:
				if is_instance_valid(u) and not u.caido:
					u.puntos = _paradas.duplicate()
	var faltan := 0
	for i in vehiculos.size():
		var u: Variant = vehiculos[i]
		var vive: bool = is_instance_valid(u) and not u.caido
		_partes[i].caido = not vive
		_partes[i].vida = u.vida if vive else 0.0
		_partes[i].frenado = vive and _espera <= 0.0 and not u.puntos.is_empty() and u.quieto()
		if vive and not u.puntos.is_empty():
			faltan += 1
	if _espera <= 0.0 and not _hecho and faltan == 0:
		_hecho = true
		var vivos := _partes.filter(func(p: Dictionary) -> bool: return not p.caido).size()
		if op.tablero != null:
			op.tablero.anunciar("CONVOY EN DESTINO · %d DE %d" % [vivos, _partes.size()] if vivos > 0 else "CONVOY PERDIDO")
	for i in range(_charcos.size() - 1, -1, -1):
		var c := _charcos[i]
		c.t -= delta
		for u: Node2D in op.unidades.lista.duplicate():
			if is_instance_valid(u) and not u.caido and not u.ficha.has("vuela") and u.position.distance_to(c.p) <= Convoy.CHARCO_RADIO:
				u.herida(Convoy.CHARCO_DANO * delta)
		c.tanda -= delta
		if c.tanda <= 0.0:
			c.tanda += 0.5
			for t: Node2D in op.en_pie.duplicate():
				if t.position.distance_to(c.p) <= Convoy.CHARCO_RADIO:
					op.herir(Convoy.CHARCO_DANO * 0.5, Vector2.INF, false, t)
		if c.t <= 0.0:
			_charcos.remove_at(i)

func estado() -> Array:
	return _partes

# La carga cuece: 16 m y 650 HP para todos, como la gasolinera.
func cocer(p: Vector2) -> void:
	op.hogueras.prender(p, 38.0, 12.0)
	await op.get_tree().create_timer(0.3).timeout
	if not is_instance_valid(op) or op.terminado:
		return
	op.horda.danar(p, Convoy.COCCION_RADIO, Convoy.COCCION_DANO)
	op.solo_entorno = true
	op.explotar(p, Convoy.COCCION_RADIO, Convoy.COCCION_DANO, true, {}, Vector2.INF, 3, false, 300.0)
	op.solo_entorno = false
	op.unidades.danar_area(p, Convoy.COCCION_RADIO, Convoy.COCCION_DANO, "aliado")
	# La tanda de chasquidos que sigue: cartuchos sueltos que saltan.
	for i in 6:
		await op.get_tree().create_timer(randf_range(0.12, 0.3)).timeout
		if not is_instance_valid(op) or op.terminado:
			return
		var q := p + Vector2.from_angle(randf() * TAU) * randf_range(10.0, 90.0)
		op.fuego.trazo(q, q + Vector2.from_angle(randf() * TAU) * randf_range(140.0, 420.0), 4.0, 0.14, Color(1.0, 0.80, 0.45, 0.9))
		op.principal.sonido.sonar_impacto("autocanon", "metal", q, op.tanque.position, -2.0)

func derramar(p: Vector2) -> void:
	_charcos.append({"p": p, "t": Convoy.CHARCO_DURA, "tanda": 0.5})
	for i in 5:
		op.hogueras.prender(p + Vector2.from_angle(i * TAU / 5.0) * 120.0, 52.0, Convoy.CHARCO_DURA)
