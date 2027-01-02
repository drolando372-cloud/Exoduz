# Despliegue de La Horda por sector: tropas puestas desde el inicio (patrullas y emboscadas) y
# oleadas que bajan en ARCA por el este. Una oleada se adelanta si los aliados avanzan o si pierden
# posiciones; si no, llega cuando el campo se queda sin enemigos.
extends RefCounted

const Defensa := preload("res://scripts/operacion/defensa.gd")

# Cada oleada: [lo que trae cada ARCA…]. Además `aire` (WRAITH) y `gigante` (LEVIATHAN).
const OLEADAS := [
	{"arcas": [["goliath", "stalker", "stalker", "stalker"]], "aire": 0},
	{"arcas": [["goliath", "stalker", "stalker", "stalker", "stalker"], ["obelisk", "stalker", "stalker"]], "aire": 1},
	{"arcas": [["goliath", "stalker", "stalker", "stalker"], ["titan", "stalker", "stalker"]], "aire": 1},
	{"arcas": [["goliath", "stalker", "stalker", "stalker", "stalker"], ["goliath", "obelisk", "stalker", "stalker"], ["titan"]], "aire": 2, "gigante": true},
	{"arcas": [["titan", "goliath", "stalker", "stalker", "stalker"], ["goliath", "stalker", "stalker", "stalker", "stalker"], ["obelisk", "obelisk"]], "aire": 2, "gigante": true}]
# Con esta cantidad viva no baja nadie más: es el tope de rendimiento en Android.
const TOPE := 26
const PAUSA_MIN := 28.0

var op: Node
var oleada := 0
var despejado := false
var _puntos: Array = []
var _reloj := 0.0
var _pasa := 0.0
var _hito := 0.0
var _posiciones := 0
var _base := Vector2.ZERO
var _este := Vector2.ZERO

func empezar(operacion: Node, d: Dictionary) -> void:
	op = operacion
	_puntos = d.arcas
	_base = Vector2(float(d.inicio[0]), float(d.inicio[1]))
	_este = Vector2(float(d.despliegue[0]), float(d.despliegue[1]))
	_hito = lerpf(_base.x, _este.x, 0.34)
	var jefe: Node2D = null
	var puesto := 0
	for q: Array in d.tropas:
		var cual: String = str(q[1])
		var donde := Vector2(float(q[2]), float(q[3]))
		if cual == "goliath":
			jefe = null
			puesto = 0
		var u: Node2D = op.horda.crear(cual, donde, float(q[4]), jefe if str(q[0]) == "ronda" and jefe != null and jefe.position.distance_to(donde) < 900.0 else null, puesto)
		if cual == "goliath":
			jefe = u
		else:
			puesto += 1
		match str(q[0]):
			"ronda":
				for p: Array in q[5]:
					u.ronda.append(Vector2(float(p[0]), float(p[1])))
			"acecho":
				# Agazapado en el patio: no se mueve hasta tener a alguien a unos 33 m.
				u.vista_max = 850.0
	_posiciones = _fijas()

func _fijas() -> int:
	var n := 0
	for u: Node2D in op.unidades.lista:
		if u is Defensa:
			n += 1
	return n

func forzar() -> void:
	if oleada >= OLEADAS.size():
		oleada = OLEADAS.size() - 1
	_lanzar()

func avanzar(delta: float) -> void:
	if op.terminado or despejado:
		return
	_reloj += delta
	_pasa += delta
	if _reloj < 1.0:
		return
	_reloj = 0.0
	var vivos: int = op.horda.vivos() + op.horda.en_camino()
	if oleada >= OLEADAS.size():
		if vivos == 0:
			despejado = true
			op.tablero.anunciar("SECTOR DESPEJADO")
		return
	if vivos > TOPE - 6 or _pasa < PAUSA_MIN:
		return
	var frente: float = op.tanque.position.x
	for u: Node2D in op.unidades.lista:
		if u.bando == "aliado" and not u.caido:
			frente = maxf(frente, u.position.x if not u is Defensa else 0.0)
	var perdidas := _fijas() < _posiciones
	if frente > _hito or perdidas or vivos <= 4:
		_posiciones = _fijas()
		_lanzar()

func _lanzar() -> void:
	var que: Dictionary = OLEADAS[oleada]
	oleada += 1
	_pasa = 0.0
	_hito = maxf(_hito, op.tanque.position.x) + (_este.x - _base.x) * 0.13
	var i := 0
	for tropa: Array in que.arcas:
		var q: Array = _puntos[(oleada - 1 + i) % _puntos.size()]
		op.horda.arca(Vector2(float(q[0]), float(q[1])), tropa, PI, _meta(i))
		i += 1
	for k in int(que.get("aire", 0)):
		op.horda.crear("wraith", _este + Vector2(900.0, -1400.0 + 2800.0 * k), PI)
	if que.has("gigante"):
		var c := _concentracion()
		op.horda.leviathan(c, (c - _este).angle() + randf_range(-0.35, 0.35))
	op.tablero.anunciar("ARCA EN DESCENSO · OLEADA %d" % oleada)

# Cada desembarco empuja por su lado: centro, norte y sur.
func _meta(i: int) -> Vector2:
	var lado: float = [0.0, -1.0, 1.0][i % 3]
	return Vector2(_base.x + 900.0, _base.y + lado * float(op.mundo.alto) * 0.16)

func _concentracion() -> Vector2:
	var mejor: Vector2 = op.tanque.position
	var nota := 0
	for a: Node2D in op.unidades.blancos:
		var n := 0
		for b: Node2D in op.unidades.blancos:
			if a.position.distance_to(b.position) < 1100.0:
				n += 1
		if n > nota:
			nota = n
			mejor = a.position
	return mejor
