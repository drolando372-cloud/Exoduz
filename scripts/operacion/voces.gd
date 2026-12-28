# Lo que los aliados avisan por radio: corto, y solo si sirve en ese momento. Un aviso que llega
# tarde confunde más que ayuda, así que si la radio está ocupada se calla y no hace cola.
extends RefCounted

# Entre dos avisos cualesquiera, y antes de repetir uno del mismo tipo.
const RESPIRO := 9.0
const REPITE := 38.0
const RUMBOS := ["al este", "al sureste", "al sur", "al suroeste", "al oeste", "al noroeste", "al norte", "al noreste"]

var op: Node
var _dicho := {}
var _calla := 0.0

func _init(operacion: Node) -> void:
	op = operacion

func avanzar(delta: float) -> void:
	_calla -= delta

func puede(tipo: String) -> bool:
	return _calla <= 0.0 and not op.escena and not op.terminado and not op.tablero.hablando() and op.tiempo - float(_dicho.get(tipo, -INF)) > REPITE

# Con `donde`, además señala el peligro en la pantalla.
func decir(tipo: String, mensaje: String, donde: Vector2 = Vector2.INF) -> bool:
	if not puede(tipo):
		return false
	_dicho[tipo] = op.tiempo
	_calla = RESPIRO
	op.tablero.radio(mensaje)
	if donde != Vector2.INF:
		op.tablero.alertar(donde)
	return true

# Un Coloso toma carrera contra ti por donde no miras.
func coloso(c: Dictionary) -> void:
	var viene: Vector2 = c.p - op.tanque.position
	if op.en_pie.size() > 1 and c.fase == "anuncia" and c.presa == op.tanque and viene.normalized().dot(op.tanque.mira()) < 0.3:
		decir("coloso", "¡El grande carga contra usted, %s! ¡Muévase!" % hacia(c.p), c.p)

func hacia(donde: Vector2) -> String:
	return RUMBOS[posmod(roundi((donde - op.tanque.position).angle() / TAU * 8.0), 8)]
