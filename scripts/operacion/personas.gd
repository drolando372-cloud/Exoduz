# La gente viva del mapa. Se esconde, sale cuando te acercas despacio, sube a un vehículo y
# le tiene pavor al cañón. De lejos solo se le ve la linterna.
extends Node2D

enum { ESCONDIDA, VIENE, HUYE, A_BORDO, PERDIDA, GUIADA }
# Lo que mide el dibujo, con los brazos abiertos.
const TALLA := 38.0
const PASO := 120.0
const CARRERA := 190.0
# Segundos que alguien aguanta rodeado.
const AGUANTE := 2.5
const AMBAR := Color(1.0, 0.74, 0.40)

var op: Node
var lista: Array[Dictionary] = []
# La misma linterna, una vez como luz y otra como parte de lo que se alcanza a ver.
var _brilla: Node2D
var _asoma: Node2D

func preparar(sitios: Array) -> void:
	for i in sitios.size():
		sumar(op.mundo._v(sitios[i]), [0, 1, 3][i % 3])
	_brilla = op.atmosfera._nodo(op.atmosfera.luz, func() -> void: _linternas(_brilla, true))
	_asoma = op.atmosfera._nodo(op.atmosfera.vision, func() -> void: _linternas(_asoma, false))

func sumar(donde: Vector2, quien: int) -> Dictionary:
	var u := {"p": donde, "casa": donde, "quien": quien, "g": randf() * TAU, "estado": ESCONDIDA, "va": donde, "anda": 0.0, "aguanta": AGUANTE, "t": 0.0}
	lista.append(u)
	return u

func cuantas(estado: int) -> int:
	return lista.filter(func(u: Dictionary) -> bool: return u.estado == estado and u.quien != 2).size()

static func caben(t: Node2D) -> int:
	return 4 if t.v.get("rama", "") == "Ligero" else 6

func avanzar(delta: float) -> void:
	for u in lista:
		if u.estado == A_BORDO or u.estado == PERDIDA:
			continue
		var t: Node2D = op.presa(u.p)
		var lejos: float = t.position.distance_to(u.p)
		var rapido := PASO
		match int(u.estado):
			ESCONDIDA:
				if lejos < 260.0 or lejos < 460.0 and absf(t.marcha) < 90.0:
					u.estado = VIENE
					op._avisar("gente", "Hay gente ahí. Acérquese despacio y espere a que suban.")
				continue
			VIENE:
				# Si te vas, vuelve a su escondite.
				u.va = t.position if lejos < 700.0 else u.casa
				if lejos >= 700.0 and u.p.distance_to(u.casa) < 12.0:
					u.estado = ESCONDIDA
					continue
				# Un cañonazo encima y se vuelven a esconder.
				if op.tiempo - op.ultimo_tiro < 0.3 and lejos < 420.0 and lejos > 130.0:
					u.estado = HUYE
					u.t = 2.2
					op.sonar(u.p, 25.0)
				elif lejos < t.radio + 62.0 and absf(t.marcha) < 150.0:
					_subir(u, t)
					continue
			HUYE:
				u.va = u.casa
				rapido = CARRERA
				u.t -= delta
				if u.t <= 0.0:
					u.estado = VIENE
		if op.marea.cercana(u.p, 240.0) != Vector2.INF:
			rapido = CARRERA
		_andar(u, rapido, delta)
		if u.estado == GUIADA:
			continue
		u.aguanta += -delta if op.marea.cercana(u.p, 40.0) != Vector2.INF else delta * 0.3
		u.aguanta = minf(u.aguanta, AGUANTE)
		if u.aguanta <= 0.0:
			# Su luz se apaga y nada más: lo que pasó no se enseña.
			u.estado = PERDIDA
			op.tablero.radio("Se apagó una linterna. No llegamos.")
	queue_redraw()
	_brilla.queue_redraw()
	_asoma.queue_redraw()

func _andar(u: Dictionary, rapido: float, delta: float) -> void:
	var falta: Vector2 = u.va - u.p
	if falta.length() < 6.0:
		return
	u.g = lerp_angle(u.g, falta.angle(), minf(1.0, 9.0 * delta))
	var antes: Vector2 = u.p
	var quiere: Vector2 = antes + falta.limit_length(rapido * delta)
	u.p = op.mundo.ajustar(quiere, 12.0)
	if u.p.distance_to(antes) < rapido * delta * 0.3:
		# Topó con algo de frente: lo rodea por un lado.
		u.p = op.mundo.ajustar(antes + falta.normalized().rotated(1.3) * rapido * delta, 12.0)
	u.anda += u.p.distance_to(antes)
	for t: Node2D in op.escuadra + op.parados:
		var d: Vector2 = u.p - t.position
		if d.length() < t.radio + 12.0:
			u.p = t.position + d.normalized() * (t.radio + 12.0)

func _subir(u: Dictionary, t: Node2D) -> void:
	var lleva := lista.filter(func(o: Dictionary) -> bool: return is_same(o.get("en"), t)).size()
	if lleva >= caben(t):
		return
	u.estado = A_BORDO
	u["en"] = t
	op.sonido("golpe", -12.0, 1.6)
	op.tablero.anunciar("A BORDO %d DE %d" % [cuantas(A_BORDO), lista.filter(func(o: Dictionary) -> bool: return o.quien != 2).size()])

func _a_la_vista(u: Dictionary) -> bool:
	return u.estado != A_BORDO and u.estado != PERDIDA and op.vista.grow(300.0).has_point(u.p)

func _draw() -> void:
	for u in lista:
		if not _a_la_vista(u):
			continue
		# Dos pasos: el pie que va delante cambia cada medio metro.
		var dibujo := Datos.arte("persona_%d_%d" % [u.quien, int(u.anda / 13.0) % 2])
		var medio := Vector2.ONE * TALLA * 0.5
		draw_set_transform(u.p + Vector2(4.0, 5.0), u.g, Vector2.ONE)
		draw_texture_rect(dibujo, Rect2(-medio, medio * 2.0), false, Color(0, 0, 0, 0.45))
		draw_set_transform(u.p, u.g, Vector2.ONE)
		draw_texture_rect(dibujo, Rect2(-medio, medio * 2.0), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# La linterna tiembla: quien la lleva también.
func _linternas(lienzo: Node2D, alumbra: bool) -> void:
	var mancha := Datos.arte("luz")
	for u in lista:
		if not _a_la_vista(u):
			continue
		var tiembla: float = 0.85 + 0.15 * sin(op.tiempo * 9.0 + u.casa.x)
		var delante: Vector2 = u.p + Vector2.from_angle(u.g + 0.05 * sin(op.tiempo * 3.0 + u.casa.y)) * 62.0
		for m: Array in [[u.p, 75.0, 0.30], [delante, 105.0, 0.55]]:
			var r: float = m[1]
			lienzo.draw_texture_rect(mancha, Rect2(m[0] - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(AMBAR, m[2] * tiembla) if alumbra else Color(1, 1, 1, m[2] * 1.4))
