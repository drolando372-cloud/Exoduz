# Cómo muere una grieta: traga aire, revienta en verde y manda una onda por el suelo.
extends Node2D

# Lo que tarda en reventar desde el último disparo: es el tiempo para apartarse.
const CARGA := 1.1
const CARGA_JEFE := 1.9
# Daño a quien se quede cerca: en el centro y en el borde.
const CENTRO := 230.0
const BORDE := 45.0
# Más allá del círculo la onda todavía zarandea.
const ROCE := 12.0
const VERDE := Color(0.42, 1.0, 0.10)
var op: Node
var cargas: Array[Dictionary] = []
# Estallidos que llegan después: brotes de la misma raíz y segundos golpes del jefe.
var _luego: Array[Dictionary] = []
var _brasas: Array[Dictionary] = []
# Las ondas que corren o se enfrían, y a quién le falta por llegarle el golpe.
var _vivas: Array[Dictionary] = []
var piso: Node2D
var lumbre: Node2D

func _init() -> void:
	for capa in 3:
		var nodo: Node2D = self if capa == 2 else Node2D.new()
		var tinta := ShaderMaterial.new()
		tinta.shader = load("res://scripts/operacion/onda.gdshader")
		tinta.set_shader_parameter("ruido", Datos.arte("ruido"))
		tinta.set_shader_parameter("capa", capa)
		nodo.material = tinta
		nodo.draw.connect(_pintar.bind(nodo, capa))
		if capa == 0:
			piso = nodo
		elif capa == 1:
			lumbre = nodo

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
	for i in range(_brasas.size() - 1, -1, -1):
		var b := _brasas[i]
		b.t -= delta
		if b.t <= 0.0:
			_brasas.remove_at(i)
		elif op.vista.grow(b.r).has_point(b.p):
			# Quedan ascuas verdes subiendo de lo que fue la boca.
			for n in op.tantas(delta * 34.0 * minf(1.0, b.t)):
				var a := Vector2.from_angle(randf() * TAU)
				op.fuego.soltar(b.p + a * sqrt(randf()) * b.r, Vector2(randf_range(-30, 30), -randf_range(20, 110)), randf_range(3.0, 7.0), -1.5, randf_range(0.8, 2.0), Color(VERDE, 0.9), op.fuego.BRILLO)
	for i in range(_vivas.size() - 1, -1, -1):
		var w := _vivas[i]
		w.t += delta
		_barrer(w, delta)
		if w.t > w.tope / op.ONDA + 5.0:
			_vivas.remove_at(i)
	for nodo: Node2D in [self, piso, lumbre]:
		nodo.queue_redraw()

func ocupado() -> bool:
	return not cargas.is_empty() or not _vivas.is_empty()

# Una onda nueva. Con `dano`, golpea a quien pille dentro de ese radio.
func soltar_onda(p: Vector2, tope: float, dano: float) -> void:
	_vivas.append({"p": p, "t": 0.0, "tope": tope, "dano": dano, "falta": op.en_pie.duplicate() if dano > 0.0 else []})

# El golpe llega cuando llega el frente, y levanta el polvo por donde pasa.
func _barrer(w: Dictionary, delta: float) -> void:
	var r: float = w.t * op.ONDA
	if r > w.tope:
		return
	for i in range(w.falta.size() - 1, -1, -1):
		var t: Node2D = w.falta[i]
		if t.position.distance_to(w.p) <= r + t.radio:
			w.falta.remove_at(i)
			if not t.caido:
				_herir(w.p, w.dano, t)
	var flojo: float = 1.0 - r / w.tope
	for n in op.tantas(delta * 260.0 * flojo):
		var a := Vector2.from_angle(randf() * TAU)
		var q: Vector2 = w.p + a * r
		if op.vista.grow(80.0).has_point(q):
			op.humo.soltar(q, a * randf_range(180.0, 420.0) * flojo, 16.0, 60.0, randf_range(0.5, 1.1), Color(0.30, 0.33, 0.24, 0.30 * flojo))

# Todo se va hacia dentro y el corazón se le desboca.
func _tragar(c: Dictionary, k: float, delta: float) -> void:
	var o: Dictionary = c.o
	var r := alcance(o)
	op.sacudida = maxf(op.sacudida, lerpf(2.0, 9.0, k * k))
	c.toque -= delta
	if c.toque <= 0.0:
		c.toque = lerpf(0.34, 0.09, k)
		op.sonido("latido", lerpf(-4.0, 4.0, k), lerpf(1.0, 1.7, k))
		op.atmosfera.destello(o.p, r * 1.3, Color(VERDE, 0.25 + 0.35 * k), 0.2, 0.9)
	for n in op.tantas(delta * lerpf(50.0, 170.0, k)):
		var a := Vector2.from_angle(randf() * TAU)
		var desde := r * randf_range(0.7, 1.1)
		op.fuego.soltar(o.p + a * desde, -a * desde * 2.4, randf_range(4.0, 8.0), -4.0, 0.42, Color(VERDE, 0.9), op.fuego.CHISPA)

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
	# Apenas un parpadeo: el peso lo pone la tierra, no la luz.
	op.atmosfera.destello(p, 2300.0 if jefe else 1700.0, Color(0.86, 1.0, 0.66, 0.22), 0.22)
	op.atmosfera.destello(p, 2000.0 if jefe else 1400.0, Color(VERDE, 0.26), 2.2 if jefe else 1.5, 0.9)
	op.atmosfera.apartar(p, r * 1.8)
	op.sacudida = maxf(op.sacudida, 34.0 if jefe else 24.0)
	op.zoom *= 0.90 if jefe else 0.94
	Input.vibrate_handheld(420 if jefe else 220)
	op.sonido("explosion", 5.0, 0.42 if jefe else 0.55)
	op.sonido("rugido", 3.0, 0.42 if jefe else 0.5)
	op.sonido("desgarro", 2.0, 0.55)
	_terrones(p, r)
	for i in op.tantas(34 if jefe else 22):
		var a := Vector2.from_angle(randf() * TAU)
		op.restos.soltar(p + a * r * 0.25, a * r * randf_range(1.0, 3.4), randf_range(6.0, 20.0), 0.0, randf_range(6.0, 26.0), [Color(0.17, 0.17, 0.16), Color(0.24, 0.20, 0.17), Color(0.12, 0.20, 0.05)].pick_random(), op.restos.TERRON)
	_brasas.append({"p": p, "r": r * 0.5, "t": 5.0})
	# La onda despierta los brotes de la misma raíz según pasa por ellos.
	for i in op.mundo.bocas.size():
		var b: Vector2 = op.mundo.bocas[i]
		if op.manadas.es_suya(i, o) and b.distance_to(p) < 2600.0:
			_luego.append({"p": b, "r": 120.0, "t": b.distance_to(p) / op.ONDA})
	if jefe:
		for i in 5:
			_luego.append({"p": p + Vector2.from_angle(TAU * i / 5.0 + randf()) * r * randf_range(0.35, 0.7), "r": 190.0, "t": 0.16 + i * 0.13})

# Sin llamas: la boca escupe tierra, piedras y humo negro.
func _terrones(p: Vector2, r: float) -> void:
	for i in op.tantas(46):
		var a := Vector2.from_angle(randf() * TAU)
		op.restos.soltar(p + a * r * randf_range(0.05, 0.30), a * r * randf_range(0.8, 4.2), randf_range(5.0, 17.0), 0.0, randf_range(9.0, 30.0), [Color(0.13, 0.12, 0.10), Color(0.20, 0.17, 0.13), Color(0.09, 0.11, 0.05)].pick_random(), op.restos.TERRON)
	for i in op.tantas(16):
		var a := Vector2.from_angle(randf() * TAU)
		op.humo.soltar(p + a * r * randf_range(0.0, 0.35), a * r * randf_range(0.15, 0.7), r * 0.26, r * 0.34, randf_range(1.6, 3.6), Color(0.075, 0.075, 0.06, 0.78))

# Fogonazo a ras de suelo: núcleo claro, lenguas que se abren y chispas. El resto lo pinta la onda.
func _llamarada(p: Vector2, r: float, fuerza: float) -> void:
	op.fuego.soltar(p, Vector2.ZERO, r * 1.1, r * 2.2, 0.16, Color(0.50, 1.0, 0.34, 0.75 * fuerza), op.fuego.BRILLO)
	for i in op.tantas(9.0 * fuerza):
		var a := Vector2.from_angle(randf() * TAU)
		var calor := randf()
		op.fuego.soltar(p + a * r * randf_range(0.05, 0.55), a * r * randf_range(1.6, 3.6), r * randf_range(0.14, 0.24), r * 0.2, randf_range(0.18, 0.42), Color(lerpf(0.06, 0.40, calor), lerpf(0.55, 1.0, calor), lerpf(0.02, 0.30, calor), 0.55))
	for i in op.tantas(30.0 * fuerza):
		var a := Vector2.from_angle(randf() * TAU)
		op.fuego.soltar(p, a * r * randf_range(1.6, 5.5), randf_range(4.0, 8.0), 0.0, randf_range(0.35, 1.0), Color(0.62, 1.0, 0.28), op.fuego.CHISPA)
	for i in op.tantas(10.0 * fuerza):
		var a := Vector2.from_angle(randf() * TAU)
		op.humo.soltar(p + a * r * 0.5, a * r * randf_range(0.3, 0.9), r * 0.34, r * 0.40, randf_range(1.4, 3.2), Color(0.07, 0.11, 0.05, 0.55))

func _brote(p: Vector2, r: float) -> void:
	op.marea.golpear(p, p, r, 200.0, 200)
	op.atmosfera.destello(p, r * 4.0, Color(VERDE, 0.7), 0.5, 0.9)
	if not op.vista.grow(r * 2.0).has_point(p):
		return
	op.sacudida = maxf(op.sacudida, 9.0)
	op.sonido("explosion", -3.0, 0.75)
	_llamarada(p, r, 0.4)
	for i in op.tantas(6):
		var a := Vector2.from_angle(randf() * TAU)
		op.restos.soltar(p, a * r * randf_range(1.5, 4.0), randf_range(3.0, 9.0), 0.0, randf_range(4.0, 14.0), Color(0.20, 0.18, 0.15), op.restos.TERRON)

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

# La onda va por el suelo; su luz, en la imagen de luz; y encima de la niebla solo asoma un resplandor.
func _pintar(donde: Node2D, capa: int) -> void:
	if op.tiempo < 1.0:
		# Se dibujan una vez, invisibles, nada más empezar: así el teléfono no se atasca al reventar la primera.
		_mancha(donde, op.ojo, 8.0, Color(0.5, 0.001, 0.0, 1.0))
	for w in _vivas:
		var r: float = maxf(w.dano * 1.12, minf(w.tope, w.t * op.ONDA + 110.0))
		if capa == 2 and w.t * op.ONDA > w.tope:
			continue
		_mancha(donde, w.p, r, Color(w.tope / 3000.0, w.dano / 1000.0, fposmod(w.p.x * 0.013, 1.0), w.t / 8.0))
	for c in cargas:
		var r := alcance(c.o)
		_mancha(donde, c.o.p, r * 1.1, Color(0.0, r / 1000.0, fposmod(c.o.p.x * 0.013, 1.0), float(c.o.carga) / 8.0))

func _mancha(donde: Node2D, p: Vector2, r: float, datos: Color) -> void:
	if not op.vista.grow(r).has_point(p):
		return
	donde.draw_set_transform(p, 0.0, Vector2.ONE)
	# No se dibuja con "ruido": el sombreador lo repite y la misma textura no admite las dos cosas.
	donde.draw_texture_rect(Datos.arte("luz"), Rect2(-r, -r, r * 2.0, r * 2.0), false, datos)
	donde.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
