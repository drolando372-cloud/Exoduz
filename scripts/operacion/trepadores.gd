# Los que se suben a un vehículo. Cada uno pesa: con el casco lleno se arrastra. Salen con la
# ametralladora, con un cañonazo, girando a fondo o porque los tuyos te limpian a tiros.
extends Node2D

const Unidades := preload("res://scripts/operacion/unidades.gd")

# Cuántos hacen falta para cargarlo del todo, según lo que pesa. Nunca lo clavan: lo frenan.
const LLENOS := {"ligero": 9, "medio": 18, "artilleria": 16, "pesado": 26, "abrams": 32}
const FRENO := 0.72
const VIDA := 40.0
var op: Node
# {t: vehículo, q: lugar sobre el casco, g: giro, v: vida, n: desde cuándo, s: talla, f: fase}
var lista: Array[Dictionary] = []
var _rasca := 0.0
var _limpia := 0.0
# Cuándo cabe el siguiente en cada vehículo: suben en chorro, no todos de golpe.
var _turno := {}
var _hoja: Texture2D

func _ready() -> void:
	_hoja = Datos.arte("rastrero_hoja")
	draw.connect(_dibujar)

static func lleno(t: Node2D) -> int:
	if t is Unidades.Unidad:
		return 24 if t.ficha.get("clase", "") == "pesado" else 12
	return LLENOS.get(t.v.id, LLENOS.get(t.v.get("clase", "medio"), 18))

func cuantos(t: Node2D) -> int:
	var n := 0
	for c in lista:
		if c.t == t:
			n += 1
	return n

# Salta desde donde estaba, pegada al casco, hasta un hueco de la cubierta.
func subir(t: Node2D, desde: Vector2, talla: float, tope: int = 99) -> bool:
	if cuantos(t) >= mini(tope, lleno(t)):
		return false
	if op.tiempo < float(_turno.get(t, 0.0)):
		return false
	_turno[t] = op.tiempo + randf_range(0.10, 0.20) * (1.0 if t == op.tanque else 1.6)
	var e: Vector2 = desde - t.position
	var medio: Vector2 = casco(t)
	var q := e.rotated(-t.rumbo).clamp(-medio, medio) * randf_range(0.35, 0.92)
	lista.append({"t": t, "q": q, "de": e.rotated(-t.rumbo), "g": randf() * TAU if randf() < 0.4 else (-q).angle(), "v": VIDA, "n": 0.0, "s": talla, "f": randi() & 63})
	if t == op.tanque:
		op.sonido("garras", -5.0, randf_range(0.85, 1.15))
	return true

static func casco(t: Node2D) -> Vector2:
	return t.casco()

# Mata a uno de los que lleva encima; devuelve dónde estaba.
func quitar(cual: Dictionary, empuje: Vector2, muere: bool = true) -> void:
	var p := lugar(cual)
	lista.erase(cual)
	if muere:
		op.marea.caidos.append(Vector4(p.x, p.y, empuje.angle(), cual.s))
		op.impactos.sangre(p, empuje.normalized(), 18.0)
	elif op.marea.vivos[op.mision.manada_suelta()] >= 0:
		op.marea.nacer(p + empuje, op.manadas.VIDA, op.mision.manada_suelta())

func lugar(c: Dictionary) -> Vector2:
	var k: float = smoothstep(0.0, 0.32, c.n)
	return c.t.position + (Vector2(c.de).lerp(c.q, k)).rotated(c.t.rumbo)

func de(t: Node2D) -> Array[Dictionary]:
	var suyos: Array[Dictionary] = []
	for c in lista:
		if c.t == t:
			suyos.append(c)
	return suyos

# Un golpe de aire los barre: `mira` es hacia dónde dispara; INF los tira a todos.
func barrer(t: Node2D, mira: Vector2, parte: float) -> void:
	for c in de(t):
		if randf() < parte and (mira == Vector2.INF or (lugar(c) - t.position).dot(mira) > -12.0):
			quitar(c, ((lugar(c) - t.position).normalized() + (mira if mira != Vector2.INF else Vector2.ZERO)) * randf_range(50.0, 120.0))

func avanzar(delta: float) -> void:
	var carga := {}
	for i in range(lista.size() - 1, -1, -1):
		var c := lista[i]
		if not is_instance_valid(c.t) or c.t.caido:
			lista.remove_at(i)
			continue
		c.n += delta
		carga[c.t] = int(carga.get(c.t, 0)) + 1
	for t: Node2D in op.perseguidos:
		if is_instance_valid(t):
			var n: int = carga.get(t, 0)
			# Los primeros casi no se notan; de la mitad en adelante pesan de verdad.
			t.lastre = FRENO * pow(clampf(float(n) / lleno(t), 0.0, 1.0), 1.25)
			if n > 0:
				op.herir(delta * n * 2.4, Vector2.INF, false, t) if t != op.tanque else op.roer(delta * n * 0.9)
	var mio: Node2D = op.tanque
	var encima: int = carga.get(mio, 0)
	_rasca -= delta
	if encima > 0 and _rasca <= 0.0:
		_rasca = randf_range(0.18, 0.5) * lerpf(1.6, 0.6, encima / float(lleno(mio)))
		var c: Dictionary = de(mio).pick_random()
		op.sonido("garras", lerpf(-13.0, -4.0, encima / float(lleno(mio))), randf_range(0.8, 1.25))
		op.impactos.chispa(lugar(c), 10.0)
	# Girar a fondo o arrancar de golpe los despide.
	if encima > 0 and (absf(mio.giro_oruga) > 0.75 or absf(mio.marcha) > 150.0) and randf() < delta * 2.6:
		var c: Dictionary = de(mio).pick_random()
		quitar(c, (lugar(c) - mio.position).normalized() * randf_range(60.0, 110.0))
	# Los de la línea te limpian el casco cuando te ven cubierto.
	_limpia -= delta
	if encima >= 9 and _limpia <= 0.0:
		_limpia = randf_range(0.5, 1.1)
		for u: Node2D in op.unidades.lista:
			if not u.caido and u.ficha.has("rafaga") and not u.ficha.has("vuela") and u.position.distance_to(mio.position) < 620.0:
				var c: Dictionary = de(mio).pick_random()
				op.unidades.rafaga(u, u.boca_chica(), lugar(c), 0.0)
				op.impactos.chispa(lugar(c), 16.0)
				quitar(c, (lugar(c) - u.position).normalized() * randf_range(40.0, 90.0))
				break
	queue_redraw()

func _dibujar() -> void:
	var celda := Vector2(_hoja.get_width() / 4.0, _hoja.get_height() / 6.0)
	for c in lista:
		var p := lugar(c)
		var trepa: bool = c.n < 0.32
		var paso := int(op.tiempo * (13.0 if trepa else 8.0)) + int(c.f)
		# Trepando corre; arriba, desgarra.
		var cuadro: int = posmod(paso, 16) if trepa else 16 + posmod(paso, 4)
		var giro: float = c.g + c.t.rumbo + 0.10 * sin(op.tiempo * 9.0 + c.f)
		var alto := 1.0 + 0.10 * smoothstep(0.0, 0.32, c.n)
		var k: float = c.s * alto
		var zona := Rect2(Vector2(cuadro % 4, cuadro / 4) * celda, celda)
		draw_set_transform(p + Vector2(4, 7), giro, Vector2(k, -k))
		draw_texture_rect_region(_hoja, Rect2(-38, -28.5, 76, 57), zona, Color(0, 0, 0, 0.5))
		draw_set_transform(p, giro, Vector2(k, -k))
		draw_texture_rect_region(_hoja, Rect2(-38, -28.5, 76, 57), zona, Color(0.88, 0.87, 0.84))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
