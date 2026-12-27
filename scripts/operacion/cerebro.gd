# Cabeza compartida de las criaturas grandes: oyen, recuerdan, puntúan lo que podrían
# hacer y eligen lo mejor. Piensan 6 veces por segundo; entre medias solo se mueven.
extends RefCounted

const PAUSA := 0.17
const FIDELIDAD := 0.15
# Cuánta certeza se pierde por segundo cuando dejan de oírte.
const OLVIDO := 0.08

# Lo que toda criatura con cabeza necesita recordar.
func nuevo(hace: String, oido: float, cree: Vector2) -> Dictionary:
	return {"hace": hace, "piensa": randf() * PAUSA, "lleva": 0.0, "minimo": 0.6, "oido": oido, "seguro": 0.0, "cree": cree, "oyo": -1}

# conductas: {"rodear": func(b) -> float, ...}. Cada una devuelve de 0 a 1.
func pensar(b: Dictionary, conductas: Dictionary, delta: float) -> void:
	b.piensa -= delta
	b.lleva += delta
	if b.piensa > 0.0 or b.lleva < b.minimo:
		return
	b.piensa = PAUSA
	var mejor: String = b.hace
	# Lo que ya está haciendo vale un poco más: así no duda en cada cuadro.
	var nota: float = conductas[mejor].call(b) + FIDELIDAD
	for nombre: String in conductas:
		var valor: float = conductas[nombre].call(b)
		if valor > nota:
			nota = valor
			mejor = nombre
	if mejor != b.hace:
		b.hace = mejor
		b.lleva = 0.0

# Cuanto más lejos suena algo, peor sabe de dónde vino. Cada ruido se oye una sola vez.
func oir(b: Dictionary, ruidos: Array[Dictionary], delta: float) -> void:
	b.seguro = maxf(0.0, b.seguro - delta * OLVIDO)
	for r in ruidos:
		if r.n <= b.oyo:
			continue
		b.oyo = r.n
		var lejos: float = b.p.distance_to(r.p)
		var claro: float = minf(1.0, r.fuerza * b.oido / maxf(lejos, 60.0))
		if claro >= b.seguro:
			saber(b, r.p + Vector2.from_angle(randf() * TAU) * lejos * 0.25 * (1.0 - claro), claro)

func saber(b: Dictionary, donde: Vector2, certeza: float) -> void:
	b.cree = donde
	b.seguro = maxf(b.seguro, certeza)
