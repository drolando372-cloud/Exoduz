# Todas las unidades que no llevas tú y cómo estalla cualquier vehículo, propio o ajeno.
extends Node

const Unidad := preload("res://scripts/operacion/unidad.gd")
# Radio en metros, parte de la vida de un tanque medio que quita, sacudida, vibración y segundo estallido.
const CLASES := {
	"camion": [4.0, 0.06, 13.0, 90, false], "ligero": [6.0, 0.10, 16.0, 130, false], "medio": [9.0, 0.18, 24.0, 240, false],
	"pesado": [12.0, 0.25, 34.0, 420, false], "artilleria": [16.0, 0.35, 38.0, 520, true]}
const METRO := 25.6

var op: Node
var lista: Array[Node2D] = []
# Las que la horda persigue, para los demás sistemas.
var blancos: Array[Node2D] = []
# Torretas que salieron volando.
var _vuelan: Array[Dictionary] = []
var _lienzo: Node2D

func preparar(lienzo: Node) -> void:
	_lienzo = Node2D.new()
	_lienzo.draw.connect(_dibujar_vuelo)
	lienzo.add_child(_lienzo)

func crear(tipo: String, donde: Vector2, giro: float = 0.0, artes: Array = [], cuantos: int = 0) -> Node2D:
	var u := Unidad.new()
	u.op = op
	u.preparar(tipo, donde, giro, artes, cuantos)
	op.tanque.add_sibling(u)
	lista.append(u)
	if float(u.ficha.luz) > 0.0:
		u.foco = op.atmosfera.acompanar(donde, u.ficha.luz)
	return u

func quitar(u: Node2D) -> void:
	lista.erase(u)
	blancos.erase(u)
	if not u.foco.is_empty():
		op.atmosfera.focos.erase(u.foco)
	u.queue_free()

func limpiar() -> void:
	for u in lista.duplicate():
		quitar(u)

func avanzar(delta: float) -> void:
	blancos.clear()
	for u in lista.duplicate():
		if not is_instance_valid(u):
			continue
		u.avanzar(delta)
		if not u.foco.is_empty():
			u.foco.p = u.position + (u.frente() * 150.0 if not u.ficha.has("gente") else Vector2.ZERO)
		if u.caido:
			if u.ficha.has("gente"):
				quitar(u)
			continue
		if not u.oculta and not u.ficha.has("vuela"):
			blancos.append(u)
	for i in range(_vuelan.size() - 1, -1, -1):
		var c := _vuelan[i]
		c.t += delta
		c.p += c.v * delta
		c.g += c.w * delta
		if c.t >= c.dura:
			op.mundo.caer(c.arte, c.p, c.largo, c.g)
			op.sacudida = maxf(op.sacudida, 8.0)
			op.sonido("golpe", -2.0, 0.6)
			_vuelan.remove_at(i)
	_lienzo.queue_redraw()

func _dibujar_vuelo() -> void:
	for c in _vuelan:
		var k: float = c.t / c.dura
		var alto := sin(k * PI)
		var dibujo := Datos.arte(c.arte)
		var t := Vector2(c.largo, c.largo * dibujo.get_height() / dibujo.get_width())
		_lienzo.draw_set_transform(c.p + Vector2(60, 90) * alto, c.g, Vector2.ONE)
		_lienzo.draw_texture_rect(dibujo, Rect2(-t * 0.5, t), false, Color(0, 0, 0, 0.45))
		_lienzo.draw_set_transform(c.p, c.g, Vector2.ONE * (1.0 + 0.7 * alto))
		_lienzo.draw_texture_rect(dibujo, Rect2(-t * 0.5, t), false, Color(0.40, 0.35, 0.31))
	_lienzo.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Nadie atraviesa a nadie: te detienes contra el costado de los tuyos.
func separar(p: Vector2, radio: float) -> Vector2:
	for u in lista:
		if u.caido or u.ficha.has("gente") or u.ficha.has("vuela"):
			continue
		var medio: Vector2 = u.frente() * maxf(0.0, float(u.ficha.largo) * 0.5 - u.radio * 0.7)
		var cerca := Geometry2D.get_closest_point_to_segment(p, u.position - medio, u.position + medio)
		var minimo: float = radio * 0.62 + u.radio * 0.7
		var d := p.distance_to(cerca)
		if d < minimo and d > 0.1:
			p = cerca + (p - cerca) / d * minimo
	return p

func estorba(u: Node2D) -> bool:
	var morro: Vector2 = u.position + u.frente() * (u.radio * 2.4)
	for o in lista:
		if o != u and not o.caido and not o.ficha.has("gente") and not o.ficha.has("vuela") and morro.distance_to(o.position) < o.radio * 1.5:
			return true
	# A ti te espera un momento; después sigue, que detrás vienen ellos.
	if morro.distance_to(op.tanque.position) > op.tanque.radio * 1.3 or u.radio <= 0.0:
		return false
	u.pita += get_process_delta_time()
	return fposmod(u.pita, 8.0) < 2.0

func rafaga(u: Node2D, desde: Vector2, hasta: Vector2, dano: float) -> void:
	hasta += Vector2.from_angle(randf() * TAU) * randf_range(0.0, 26.0)
	op.marea.golpear(desde, hasta, 18.0 if op.abierto else 13.0, dano * (1.4 if op.abierto else 1.0), 3)
	op.colosos.golpear(desde, hasta, 4.0, dano * 0.6, 1, desde)
	if op.vista.grow(300.0).has_point(desde):
		op.fuego.trazo(desde.lerp(hasta, 0.12), hasta, 9.0, 0.07, Color(1.0, 0.80, 0.45, 0.9))
		op.fuego.soltar(desde, Vector2.ZERO, 14.0, 0.0, 0.05, Color(1.0, 0.7, 0.35, 0.8))
		if op.abierto:
			var d := (hasta - desde).normalized()
			if randf() < 0.6:
				op.impactos.bala(hasta + d * randf_range(10.0, 120.0), d, 1.0 if u.ficha.has("gente") else 1.3)
			if randf() < 0.35:
				op.atmosfera.destello(desde, 300.0, Color(1.0, 0.88, 0.68, 0.40), 0.07, 0.6)
				op.sonido("rafaga", -9.0 - clampf(desde.distance_to(op.tanque.position) / 130.0, 0.0, 14.0), 1.35 if u.ficha.has("gente") else 0.92)
			return
		if randf() < 0.35:
			op.atmosfera.destello(desde, 300.0, Color(1.0, 0.88, 0.68, 0.40), 0.07, 0.6)
			op.sonido("ametralladora", -15.0 - clampf(desde.distance_to(op.tanque.position) / 150.0, 0.0, 12.0), 1.1 if u.ficha.has("gente") else 0.85)

func canonazo(u: Node2D, hasta: Vector2) -> void:
	var boca: Vector2 = u.position + u.mira() * 165.0
	var tiro: Array = u.ficha.tiro
	op.proyectiles.append({"p": boca, "sale": u.position, "v": {"dano": tiro[0], "radio": tiro[1], "penetracion": 3, "id": "aliado"}, "d": (hasta - boca).normalized(), "r": maxf(60.0, boca.distance_to(hasta)), "ajeno": true})
	if not op.vista.grow(600.0).has_point(boca):
		return
	var cerca: float = clampf(1.0 - boca.distance_to(op.tanque.position) / 1500.0, 0.0, 1.0)
	if op.abierto:
		op.sonido("tiro_120", lerpf(-10.0, -2.0, cerca), 0.94)
	else:
		op.sonido("canon_m4", lerpf(-20.0, -4.0, cerca), 0.8)
	op.sacudida = maxf(op.sacudida, 5.0 * cerca)
	op.atmosfera.destello(boca, 900.0, Color(1.0, 0.90, 0.72, 0.62), 0.18, 0.9)
	op.impactos.fogonazo(boca, u.torre, 48.0)
	for i in 6:
		op.humo.soltar(boca + u.mira() * i * 10.0, u.mira() * randf_range(60, 260), 18.0, 74.0, 0.9, Color(0.55, 0.54, 0.5, 0.32))

# --- Estallido de un vehículo ---

func reventar(u: Node2D) -> void:
	var clase: String = u.ficha.clase
	op.mundo.caer(u.ficha.arte, u.position, u.ficha.largo, u.rumbo)
	if op.abierto:
		op.hogueras.prender(u.position, 62.0)
	else:
		op.mundo.fuegos.append(Vector3(u.position.x, u.position.y, 34.0))
		op.incendiar(u.position, 60.0, 14.0)
	if not u.foco.is_empty():
		u.foco.clave = "fuego"
		u.foco.c = Color(1.0, 0.70, 0.40)
		u.foco.r = 430.0
	estallar(u.position, clase, u)
	if u.ficha.has("torreta"):
		lanzar(u.ficha.torreta, u.position, u.ficha.largo_torreta, u.torre)
	u.visible = false
	lista.erase(u)
	blancos.erase(u)
	u.queue_free()

func lanzar(arte: String, donde: Vector2, largo: float, giro: float) -> void:
	_vuelan.append({"arte": arte, "p": donde, "g": giro, "largo": largo, "v": Vector2.from_angle(randf() * TAU) * randf_range(90.0, 210.0), "w": randf_range(-5.0, 5.0), "t": 0.0, "dura": randf_range(1.0, 1.4)})

# Bola de fuego, onda que dobla el aire y daño alrededor. `quien` es el que estalla.
func estallar(p: Vector2, clase: String, quien: Node2D = null, segundo: bool = false) -> void:
	var c: Array = CLASES.get(clase, CLASES.medio)
	var r := float(c[0]) * METRO
	var cerca: float = clampf(1.0 - p.distance_to(op.tanque.position) / 1900.0, 0.0, 1.0)
	op.explotar(p, r * 0.72, 0.0, true, {}, Vector2.INF, 3, false, r * 1.15 if op.abierto else 0.0)
	op.marea.golpear(p, p, r, 9000.0, 4000)
	op.explosion = Vector3(p.x, p.y, r * 1.15)
	op.marea.espantar(p, r, r * 2.2)
	op.colosos.golpear(p, p, r, 320.0 * float(c[1]) / 0.18, 3, p)
	op.estallido.soltar_onda(p, r * 3.4, 0.0)
	op.sacudida = maxf(op.sacudida, float(c[2]) * cerca)
	if cerca > 0.35:
		Calidad.vibrar(int(c[3] * cerca))
	op.sonido("explosion", lerpf(-12.0, 5.0, cerca), lerpf(0.95, 0.45, clampf(r / 400.0, 0.0, 1.0)))
	if op.abierto:
		op.retumba(p, 5.0, 0.72)
	op.sonar(p, 80.0)
	for i in op.tantas(r * 0.10):
		var a := Vector2.from_angle(randf() * TAU)
		op.restos.soltar(p, a * randf_range(200.0, 900.0), randf_range(4.0, 13.0), 0.0, randf_range(8.0, 30.0), Color(0.10, 0.09, 0.08), op.restos.TERRON)
		op.fuego.soltar(p + a * r * 0.15, a * randf_range(60.0, 340.0), r * 0.16, -r * 0.06, randf_range(0.5, 1.2), Color(1.0, randf_range(0.42, 0.66), 0.18, 0.5), op.fuego.LLAMA)
		op.humo.soltar(p + a * r * 0.2, a * randf_range(20.0, 160.0) + Vector2(20, -50), r * 0.22, r * 0.20, randf_range(1.6, 3.6), Color(0.07, 0.065, 0.06, 0.55))
	for t: Node2D in op.en_pie.duplicate() + blancos.duplicate():
		if t == quien or t.caido:
			continue
		var lejos: float = p.distance_to(t.position) - t.radio * 0.6
		if lejos < r:
			var dano := 480.0 * float(c[1]) * lerpf(1.0, 0.35, clampf(lejos / r, 0.0, 1.0))
			if t is Unidad:
				t.herida(dano * (0.4 if t.ficha.has("gente") else 1.0))
			else:
				op.herir(dano, p, true, t)
				op.empujar((t.position - p).normalized() * 26.0, t)
	if c[4] and not segundo:
		await get_tree().create_timer(0.45).timeout
		if not op.terminado:
			estallar(p + Vector2(40, -20), clase, quien, true)
