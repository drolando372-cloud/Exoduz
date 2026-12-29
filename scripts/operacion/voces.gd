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

# Lo que grita la tripulación cuando salta el Caudillo: quién y qué. {r} es por dónde viene.
const GRITOS := {
	"aviso": [["acosta", "¡Caudillo {r}! ¡Va a saltar!"], ["wilk", "Se está agachando. Muévase, capitán."]],
	"falla": [["wilk", "Impacto {r}. Por poco."]],
	"aplasta": [["mori", "Aplastó a los suyos para llegar a nosotros."], ["wilk", "Impacto {r}. Por poco."]],
	"sube": [["acosta", "¡Lo tenemos encima! ¡Caudillo sobre el casco!"], ["mori", "¡Control, Blindado Uno! ¡Contacto pesado encima del tanque! ¡Repito, encima!"], ["wilk", "No es uno de los pequeños, capitán. Es el grande."], ["acosta", "¡Se nos subió un bicharraco!"], ["acosta", "¡Tengo a ese animal tapándome la mira! ¡No veo nada!"], ["wilk", "Tenemos un bicharraco encima. Pesa más que el motor."], ["wilk", "Se nos trepó el grande. La suspensión está al límite."], ["mori", "¡Se nos subió! ¡Está encima, está encima!"], ["mori", "Control, tenemos un Caudillo montado en el tanque. No, no es un error. Montado."]],
	"golpea": [["acosta", "¡Ametralladora, a quemarropa! ¡Sáquenlo de ahí!"], ["wilk", "Está hundiendo la plancha. No aguanta muchos golpes así."]],
	"ayuda": [["mori", "Segundo tanque, dispárele al que tenemos encima. Nosotros aguantamos."]],
	"ultimo": [["wilk", "Capitán, nos queda un golpe. Quizá dos."]],
	"suelta": [["acosta", "¡Se soltó! ¡Fuego, ahora que está en el suelo!"], ["wilk", "Seguimos rodando."]]}
var _ultimo_grito := {}
var _grito := {}

func gritar(momento: String, repite: float, donde: Vector2 = Vector2.INF) -> void:
	if op.escena or op.terminado or op.tablero.hablando() or op.tiempo - float(_grito.get(momento, -INF)) < repite:
		return
	_grito[momento] = op.tiempo
	_calla = 4.0
	var salen: Array = GRITOS[momento].filter(func(g: Array) -> bool: return g[1] != _ultimo_grito.get(momento, "") or GRITOS[momento].size() == 1)
	var g: Array = salen.pick_random()
	_ultimo_grito[momento] = g[1]
	op.tablero.radio(String(g[1]).replace("{r}", _horas(donde) if momento == "aviso" else _lado(donde)), g[0])

func _horas(donde: Vector2) -> String:
	if donde == Vector2.INF:
		return "enfrente"
	var h := posmod(roundi(angle_difference(op.tanque.rumbo, (donde - op.tanque.position).angle()) / TAU * 12.0), 12)
	return "a la una" if h == 1 else "a las " + ["doce", "", "dos", "tres", "cuatro", "cinco", "seis", "siete", "ocho", "nueve", "diez", "once"][h]

func _lado(donde: Vector2) -> String:
	if donde == Vector2.INF:
		return "al lado"
	return ["al frente", "a la derecha", "atrás", "a la izquierda"][posmod(roundi(angle_difference(op.tanque.rumbo, (donde - op.tanque.position).angle()) / TAU * 4.0), 4)]

# Un Caudillo se encoge para saltar sobre usted.
func coloso(c: Dictionary) -> void:
	if c.fase == "anuncia" and c.presa == op.tanque:
		gritar("aviso", 11.0, c.p)
		op.tablero.alertar(c.p)

func cayo_cerca(p: Vector2, suyos: int) -> void:
	if p.distance_to(op.tanque.position) < 420.0:
		gritar("aplasta" if suyos > 5 else "falla", 14.0, p)

func jinete(momento: String, c: Dictionary = {}) -> void:
	if momento == "golpea":
		if op.tanque.integridad < op.tanque.maxima * 0.16:
			gritar("ultimo", 20.0)
		elif c.sube > 3.0:
			gritar("ayuda" if op.en_pie.size() > 1 and randf() < 0.4 else "golpea", 9.0)
		return
	gritar(momento, 1.0 if momento == "sube" else 6.0)

func hacia(donde: Vector2) -> String:
	return RUMBOS[posmod(roundi((donde - op.tanque.position).angle() / TAU * 8.0), 8)]
