# Cómo muere una grieta: traga el espacio que tiene alrededor y lo suelta en una onda que
# deforma todo lo que cruza. No hay llamas ni tierra: la dibuja atmosfera.gdshader.
extends Node

# Lo que tarda en reventar desde el último disparo: es el tiempo para apartarse.
const CARGA := 1.1
const CARGA_JEFE := 1.9
# Daño a quien se quede cerca: en el centro y en el borde.
const CENTRO := 230.0
const BORDE := 45.0
# Más allá del círculo la onda todavía zarandea.
const ROCE := 12.0
var op: Node
var cargas: Array[Dictionary] = []
# Estallidos que llegan después: brotes de la misma raíz y segundos golpes del jefe.
var _luego: Array[Dictionary] = []
# Las ondas que corren, y a quién le falta por llegarle el golpe.
var _vivas: Array[Dictionary] = []
# Lo que lee el sombreador. Ondas: lugar, radio del frente y fuerza.
var pulsos := PackedVector4Array([Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])
# Grietas que tragan: lugar, alcance y cuánto llevan, de 0 a 1.
var tragos := PackedVector4Array([Vector4.ZERO, Vector4.ZERO])

# Hasta dónde hace daño.
static func alcance(o: Dictionary) -> float:
	return float(o.t.x) * 0.60 + 190.0

func iniciar(o: Dictionary) -> void:
	if o.has("carga"):
		return
	o["carga"] = 0.0
	var dura := CARGA_JEFE if o.grupo == 2 else CARGA
	cargas.append({"o": o, "t": 0.0, "dura": dura, "toque": 0.0})
	op.sonido("desgarro", 0.0, 0.8)
	# Los que viven de ella lo notan: se quedan clavados. Nadie pierde con la grieta ya vencida.
	for g in op.marea.MANADAS:
		if op.marea.vivos[g] > 0 and (o.grupo == 2 or op.marea.raiz[g] == o.clave):
			op.marea.alertar(g, dura, dura + 0.3)
	for c: Dictionary in op.colosos.lista:
		if o.grupo == 2 or c.manada >= 0 and op.marea.raiz[c.manada] == o.clave:
			c.descansa = maxf(c.descansa, dura + 0.5)

func avanzar(delta: float) -> void:
	for i in range(cargas.size() - 1, -1, -1):
		var c := cargas[i]
		c.t += delta
		var k: float = minf(1.0, c.t / c.dura)
		c.o.carga = k
		_tragar(c, k, delta)
		if k >= 1.0:
			cargas.remove_at(i)
			_reventar(c.o)
	for i in range(_luego.size() - 1, -1, -1):
		var l := _luego[i]
		l.t -= delta
		if l.t <= 0.0:
			_luego.remove_at(i)
			_brote(l.p, l.r)
	for i in range(_vivas.size() - 1, -1, -1):
		var w := _vivas[i]
		w.t += delta
		_barrer(w)
		if w.t > w.tope / op.ONDA:
			_vivas.remove_at(i)
	_contar()

func _contar() -> void:
	# Si hay más de cuatro, mandan las grandes.
	_vivas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.tope > b.tope)
	for i in 4:
		pulsos[i] = Vector4.ZERO
		if i < _vivas.size():
			var w := _vivas[i]
			var va: float = w.t * op.ONDA / w.tope
			pulsos[i] = Vector4(w.p.x, w.p.y, w.t * op.ONDA, pow(1.0 - minf(1.0, va), 0.8) * minf(1.0, w.tope / 2200.0))
	for i in 2:
		tragos[i] = Vector4.ZERO
		if i < cargas.size():
			var o: Dictionary = cargas[i].o
			tragos[i] = Vector4(o.p.x, o.p.y, alcance(o), float(o.carga))

func ocupado() -> bool:
	return not cargas.is_empty() or not _vivas.is_empty()

# Una onda nueva. Con `dano`, golpea a quien pille dentro de ese radio.
func soltar_onda(p: Vector2, tope: float, dano: float) -> void:
	_vivas.append({"p": p, "t": 0.0, "tope": tope, "dano": dano, "falta": op.en_pie.duplicate() if dano > 0.0 else []})

# El golpe llega cuando llega el frente.
func _barrer(w: Dictionary) -> void:
	var r: float = w.t * op.ONDA
	if r > w.tope:
		return
	for i in range(w.falta.size() - 1, -1, -1):
		var t: Node2D = w.falta[i]
		if t.position.distance_to(w.p) <= r + t.radio:
			w.falta.remove_at(i)
			if not t.caido:
				_herir(w.p, w.dano, t)

# Todo se contrae hacia el centro y el latido se acelera antes del estallido sónico de cierre.
func _tragar(c: Dictionary, k: float, delta: float) -> void:
	var o: Dictionary = c.o
	o.abre = lerpf(1.0, 0.16, ease(k, 1.6))
	op.sacudida = maxf(op.sacudida, lerpf(2.0, 9.5, k * k))
	c.toque -= delta
	if c.toque <= 0.0:
		c.toque = lerpf(0.32, 0.08, k)
		op.sonido("latido", lerpf(-4.0, 4.0, k), lerpf(1.0, 1.75, k))

func _reventar(o: Dictionary) -> void:
	var jefe: bool = o.grupo == 2
	var r := alcance(o)
	var p: Vector2 = o.p
	op.sellar(o)
	o["sello"] = op.tiempo
	var tope := 3000.0 if jefe else 2600.0
	op.ondas.append({"p": p, "r": 60.0, "tope": tope, "clave": o.clave, "todos": jefe})
	soltar_onda(p, tope, r)
	op.marea.golpear(p, p, r, 400.0, 4000)
	op.explosion = Vector3(p.x, p.y, r * 1.1)
	op.atmosfera.apartar(p, r * 1.8)
	op.sacudida = maxf(op.sacudida, 34.0 if jefe else 24.0)
	op.zoom *= 0.90 if jefe else 0.94
	Calidad.vibrar(420 if jefe else 220)
	op.sonido("estalla_cerca", 5.5, 0.46 if jefe else 0.58)
	op.sonido("estalla_lejos", 4.5, 0.50 if jefe else 0.62)
	op.sonido("explosion", 4.5, 0.44 if jefe else 0.56)
	op.sonido("desgarro", 1.5, 0.68)
	# La onda despierta los brotes de la misma raíz según pasa por ellos.
	for i in op.mundo.bocas.size():
		var b: Vector2 = op.mundo.bocas[i]
		if op.manadas.es_suya(i, o) and b.distance_to(p) < 2600.0:
			_luego.append({"p": b, "r": 120.0, "t": b.distance_to(p) / op.ONDA})
	if jefe:
		for i in 5:
			_luego.append({"p": p + Vector2.from_angle(TAU * i / 5.0 + randf()) * r * randf_range(0.35, 0.7), "r": 190.0, "t": 0.16 + i * 0.13})

# Una boca pequeña cede de un tiro: onda corta, sin herir a nadie.
func cerrar_boca(p: Vector2) -> void:
	op.marea.golpear(p, p, 230.0, 200.0, 200)
	op.sacudida = maxf(op.sacudida, 11.0)
	Calidad.vibrar(140)
	op.sonido("estalla_cerca", 1.0, 0.78)
	op.sonido("desgarro", -2.0, 0.92)
	soltar_onda(p, 1100.0, 0.0)

func _brote(p: Vector2, r: float) -> void:
	op.marea.golpear(p, p, r, 200.0, 200)
	if not op.vista.grow(r * 2.0).has_point(p):
		return
	op.sacudida = maxf(op.sacudida, 9.0)
	op.sonido("explosion", -3.0, 0.75)
	soltar_onda(p, r * 5.0, 0.0)

# Duele según lo cerca que estés, y empuja. Nunca remata: cerrar una grieta no puede costar la partida.
func _herir(p: Vector2, r: float, t: Node2D) -> void:
	var va: Vector2 = t.position - p
	var lejos := maxf(0.0, va.length() - t.radio)
	if lejos > r * 1.6:
		return
	var cerca := 1.0 - clampf(lejos / r, 0.0, 1.0)
	var dano := lerpf(BORDE, CENTRO, cerca) if lejos < r else ROCE
	var resta: float = maxf(0.0, t.integridad - t.maxima * 0.08) / maxf(0.05, 1.0 - float(t.v.blindaje))
	op.herir(minf(resta, dano), p, true, t)
	op.empujar(va.normalized() * (lerpf(30.0, 110.0, cerca) if lejos < r else 14.0), t)
