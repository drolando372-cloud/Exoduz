# La Horda sobre el terreno (Ficha Técnica v2.3): despliegue por ARCA, doctrina de célula, armas de
# plasma y la pasada del LEVIATHAN. Las máquinas de tierra y el WRAITH viven en `maquina.gd`.
extends Node2D

const Maquina := preload("res://scripts/operacion/horda/maquina.gd")
const PLASMA := preload("res://arte/horda/vfx_horda_plasma_4x4.jpg")
const M := 25.6
# ARCA: posición de cada escotilla sobre el casco y hacia qué lado abre.
const PUERTAS := [[Vector2(168, -149), -1.0], [Vector2(168, 166), 1.0], [Vector2(-253, -149), -1.0], [Vector2(-253, 166), 1.0]]
const ARCA_BAJA := 5.0
const ARCA_ABRE := 1.6
# LEVIATHAN: aviso del núcleo y barrido de la franja de 15 × 90 m.
const AVISO := 2.0
const IMPACTOS := 7
const FRANJA := Vector2(90.0 * M, 15.0 * M)
const ALTO_AIRE := 3
const CLAVES := ["goliath", "stalker", "obelisk", "titan", "wraith", "arca", "leviathan"]

var op: Node
# Zumbido de los flotadores cercanos: cada uno lo sube, aquí suena una sola vez.
var zumba := 0.0
var bajas := {}
var _plasmas: Array[Dictionary] = []
var _rieles: Array[Dictionary] = []
var _morteros: Array[Dictionary] = []
# Dardos de plasma del WRAITH, en px/s.
const DARDO_V := 2600.0
var _dardos: Array[Dictionary] = []
# Onda de energía de lo que revienta: lugar, radio y reloj.
var _anillos: Array[Dictionary] = []
var _arcas: Array[Dictionary] = []
var _gigantes: Array[Dictionary] = []
var _brillos: Node2D
var _cielo: Node2D

func preparar(lienzo: Node) -> void:
	z_index = 8
	var suma := CanvasItemMaterial.new()
	suma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_brillos = Node2D.new()
	_brillos.material = suma
	# Por encima hasta del LEVIATHAN: el fogonazo nunca queda tapado.
	_brillos.z_index = 71
	_brillos.draw.connect(_dibujar_brillos)
	lienzo.add_child(_brillos)
	_cielo = Node2D.new()
	_cielo.z_index = 70
	_cielo.draw.connect(_dibujar_cielo)
	lienzo.add_child(_cielo)
	draw.connect(_dibujar_suelo)

# --- Despliegue ---

func crear(cual: String, donde: Vector2, giro: float, jefe: Node2D = null, puesto: int = 0) -> Node2D:
	var u := Maquina.new()
	u.op = op
	u.preparar_horda(cual, donde if cual == "wraith" else op.mundo.ajustar(donde, float(Maquina.TIPOS[cual].radio)), giro)
	u.guia_celula = jefe
	u.puesto_celula = puesto
	op.tanque.add_sibling(u)
	op.unidades.lista.append(u)
	return u

# Célula de la doctrina: un GOLIATH que fija y tres o cuatro STALKER-6 que buscan los costados.
func celula(donde: Vector2, giro: float, cazadores: int = 3, hacia: Vector2 = Vector2.INF) -> Node2D:
	var jefe := crear("goliath", donde, giro)
	jefe.vigila = hacia
	for i in cazadores:
		var s := crear("stalker", donde + Vector2(-190.0, (i - (cazadores - 1) * 0.5) * 130.0).rotated(giro), giro, jefe, i)
		s.vigila = hacia
	return jefe

# Baja un ARCA y suelta `tropas` por sus cuatro escotillas: nombres de CLAVES, en orden.
func arca(donde: Vector2, tropas: Array, giro: float = PI, hacia: Vector2 = Vector2.INF) -> void:
	_arcas.append({"p": donde, "g": giro, "t": 0.0, "fase": "baja", "abre": 0.0, "tropas": tropas.duplicate(), "sale": 0, "reloj": 0.0, "jefe": null, "hacia": hacia, "k": 0})
	op.principal.sonido.sonar_apoyo_pos("arca_motores", donde, op.tanque.position, 2.0)

func leviathan(centro: Vector2, rumbo_l: float) -> void:
	_gigantes.append({"p": centro + _aparte(rumbo_l) - Vector2.from_angle(rumbo_l) * 3400.0, "c": centro, "g": rumbo_l, "t": 0.0, "fase": "llega", "i": 0})
	op.principal.sonido.sonar_apoyo_pos("leviathan_zumbido", centro, op.tanque.position, 4.0)

# Pasa de lado a la franja que barre: así se ven el núcleo cargando y los impactos.
func _aparte(rumbo_l: float) -> Vector2:
	return Vector2.from_angle(rumbo_l).orthogonal() * 760.0

func vivos() -> int:
	var n := 0
	for u: Node2D in op.unidades.lista:
		if u is Maquina and not u.caido and u.agoniza < 0.0:
			n += 1
	return n

func en_camino() -> int:
	var n := 0
	for a in _arcas:
		n += a.tropas.size() - int(a.sale)
	return n

# --- Armas ---

func plasma(donde: Vector2, escala: float) -> void:
	_plasmas.append({"p": donde, "k": escala, "g": randf() * TAU, "t": 0.0})
	if op.vista.grow(300.0).has_point(donde):
		op.atmosfera.destello(donde, 420.0 * escala, Color(1.0, 0.88, 0.66, 0.75), 0.12, 0.0)

# Un disparo corto de energía: viaja, se ve venir y quema al llegar.
func dardo(desde: Vector2, hasta: Vector2, dano: float) -> void:
	var largo := maxf(1.0, desde.distance_to(hasta))
	_dardos.append({"a": desde, "b": hasta, "t": 0.0, "dura": largo / DARDO_V, "dano": dano})
	if op.vista.grow(300.0).has_point(desde):
		op.atmosfera.destello(desde, 170.0, Color(1.0, 0.90, 0.70, 0.55), 0.05, 0.0)
	op.principal.sonido.sonar_apoyo_pos("goliath_disparo", desde, op.tanque.position, -11.0, randf_range(1.85, 2.1))

func _llega_dardo(q: Dictionary) -> void:
	var b: Vector2 = q.b
	var d: Vector2 = ((q.a as Vector2).direction_to(b))
	op.unidades.golpear_mg(b - d * 90.0, b + d * 50.0, float(q.dano), "enemigo", "FMJ")
	plasma(b, 0.30)
	if op.vista.grow(60.0).has_point(b):
		for i in op.tantas(4):
			op.fuego.soltar(b, -d.rotated(randf_range(-1.1, 1.1)) * randf_range(140.0, 360.0), randf_range(2.0, 3.6), 0.0, randf_range(0.10, 0.22), Color(1.0, 0.88, 0.62), op.fuego.CHISPA)
	if randf() < 0.5:
		op.principal.sonido.sonar_apoyo_pos("plasma_impacto", b, op.tanque.position, -9.0, randf_range(1.5, 1.8))

# Pulso electromagnético: deja sin sensores ni escudo térmico a las máquinas cercanas.
func pulso_em(p: Vector2, radio: float, dura: float) -> int:
	var n := 0
	for u: Node2D in op.unidades.lista:
		if u is Maquina and not u.caido and u.agoniza < 0.0 and u.position.distance_to(p) < radio + u.radio:
			u.ciega = maxf(u.ciega, dura)
			n += 1
	_anillos.append({"p": p, "r": radio, "t": 0.0, "c": Color(0.86, 0.93, 1.0)})
	return n

# Así muere una máquina (BUG-29): el núcleo se descarga en plasma blanco-ámbar. Ni bola de gasolina ni
# humo negro. `r` es el radio de la onda en px.
func estallido(p: Vector2, r: float) -> void:
	plasma(p, clampf(r / 118.0, 0.8, 2.5))
	for i in 3:
		var a := Vector2.from_angle(randf() * TAU) * r * randf_range(0.22, 0.48)
		_plasmas.append({"p": p + a, "k": clampf(r / 250.0, 0.35, 1.2), "g": randf() * TAU, "t": -0.11 * (i + 1)})
	_anillos.append({"p": p, "r": r, "t": 0.0})
	op.atmosfera.destello(p, minf(r * 5.0, 1200.0), Color(1.0, 0.90, 0.70), 0.30)
	op.atmosfera.apartar(p, r * 1.7)
	op.mundo.marcar("quemado_suelo", p, r * 1.5, false, randf() * TAU, Rect2(), Color(0.50, 0.49, 0.48, 0.8))
	if not op.vista.grow(r * 2.0).has_point(p):
		return
	for i in op.tantas(22):
		var a := Vector2.from_angle(randf() * TAU)
		op.fuego.soltar(p, a * randf_range(260.0, 900.0), randf_range(2.6, 5.2), 0.0, randf_range(0.25, 0.6), Color(1.0, randf_range(0.80, 0.95), randf_range(0.52, 0.78)), op.fuego.CHISPA)
	for i in op.tantas(5):
		var a := Vector2.from_angle(randf() * TAU)
		op.humo.soltar(p + a * r * 0.25, a * randf_range(30.0, 110.0), r * 0.26, r * 0.30, randf_range(0.7, 1.4), Color(0.66, 0.62, 0.56, 0.20))
	# 4E-1: onda de polvo y columna densa que tarda en irse; lo que pesa no desaparece de golpe.
	var tierra: Color = op.impactos.POLVOS[op.impactos.suelo(p)]
	op.impactos.lamina(op.impactos.ROSCA, p, r * 0.30, r * 1.15, 1.9, Color(tierra.lightened(0.15), 0.80), 0.06)
	for i in op.tantas(5):
		op.impactos.lamina(randi() & 3, p + Vector2(randf_range(-0.25, 0.25), -0.1) * r, r * 0.26, r * 0.42, randf_range(2.8, 5.0), Color(tierra.lerp(Color(0.22, 0.21, 0.20), 0.65), 0.60), 0.35 + i * 0.18, INF, Vector2(randf_range(-0.15, 0.35), -0.45) * r)
	op.impactos.desplomar(p, r * 0.5)

# Daña a todo lo humano en el radio: tanques de la escuadra, aliados y defensas.
func danar(donde: Vector2, radio: float, dano: float) -> void:
	op.unidades.danar_area(donde, radio, dano, "enemigo")
	for t: Node2D in op.en_pie.duplicate():
		if is_instance_valid(t) and not t.caido:
			var d: float = t.position.distance_to(donde)
			if d < radio + t.radio:
				op.herir(dano * clampf(1.0 - d / (radio + t.radio), 0.25, 1.0), donde, true, t)

func danar_edificios(donde: Vector2, radio: float, dano: float, arrasa: bool = false) -> void:
	for o: Dictionary in op.mundo.cercanos(donde, radio):
		if o.vivo and o.solido and float(o.vida) != INF:
			op.danar_estructura(o, dano, donde, arrasa)

# Disparo de riel: estela térmica fina y plasma donde pega.
func riel(u: Node2D, boca: Vector2, d: Vector2, pesado: bool) -> void:
	var fin: Vector2 = boca + d * float(u.ficha.tiro[3])
	var tapa: Array = op.mundo.choque(boca, fin, 6.0)
	var objeto := {}
	if not tapa.is_empty():
		fin = boca.lerp(fin, float(tapa[0]))
		objeto = tapa[1]
	var dano: float = float(u.ficha.tiro[0])
	var pega: Node2D = null
	var cerca := INF
	var roza := Vector2.ZERO
	for c: Node2D in u._rivales():
		var q := Geometry2D.get_closest_point_to_segment(c.position, boca, fin)
		if q.distance_to(c.position) < c.radio + 12.0 and boca.distance_to(q) < cerca:
			cerca = boca.distance_to(q)
			pega = c
			roza = q
	if pega != null:
		fin = roza - d * pega.radio * 0.7
		objeto = {}
		op.unidades.impactar_proyectil({"bando": "enemigo", "mun": "APFSDS", "d": d, "v": {"dano": dano, "penetracion": 9.0 if pesado else 6.5}, "sale": boca, "propio": false}, fin)
	_rieles.append({"a": boca, "b": fin, "t": 0.0, "k": 1.35 if pesado else 1.0})
	plasma(boca, 0.34 * float(u.ficha.plasma))
	plasma(fin, float(u.ficha.plasma))
	if pega != null:
		op.impactos.chispa(fin, 34.0)
		for i in op.tantas(12):
			op.fuego.soltar(fin, -d.rotated(randf_range(-1.2, 1.2)) * randf_range(200.0, 560.0), randf_range(2.6, 4.8), 0.0, randf_range(0.16, 0.32), Color(1.0, 0.88, 0.60), op.fuego.CHISPA)
	else:
		_tierra(fin, 1.0)
	if not objeto.is_empty() and float(objeto.get("vida", INF)) != INF:
		# El riel del TITAN tumba un edificio de tres plantas en pocos disparos.
		op.danar_estructura(objeto, dano * (1.9 if pesado else 0.8), fin, false)
	if pesado:
		danar(fin, float(u.ficha.tiro[1]), dano * 0.28)
	_patada(fin, 11.0 if pesado else 7.0)
	op.principal.sonido.sonar_apoyo_pos("plasma_impacto", fin, op.tanque.position, 0.0, randf_range(0.95, 1.06))

func _tierra(p: Vector2, k: float) -> void:
	op.impactos.hoyo(p, 70.0 * k)
	var tinte: Color = op.impactos.POLVOS[op.impactos.suelo(p)]
	for i in op.tantas(7):
		op.humo.soltar(p + Vector2(randf_range(-20, 20), randf_range(-20, 20)) * k, Vector2(randf_range(-50, 50), randf_range(-130, -40)), 24.0 * k, 62.0 * k, randf_range(0.8, 1.5), Color(tinte.darkened(0.3), 0.42))

func _patada(p: Vector2, fuerza: float) -> void:
	op.sacudida = maxf(op.sacudida, fuerza * clampf(1.0 - p.distance_to(op.tanque.position) / 1500.0, 0.0, 1.0))

# Fuego indirecto. Si un edificio alto corta el arco (BUG-14), cae sobre él.
func mortero(desde: Vector2, hasta: Vector2, dano: float, radio: float, contra: String, dura: float = 0.0) -> void:
	var corte: Array = op.mundo.choque_curvo(desde, hasta, desde, desde.distance_to(hasta), 8.0)
	if not corte.is_empty():
		hasta = desde.lerp(hasta, clampf(float(corte[0]), 0.0, 1.0))
	_morteros.append({"a": desde, "b": hasta, "t": 0.0, "dura": dura if dura > 0.0 else clampf(desde.distance_to(hasta) / 1500.0, 1.3, 3.2), "dano": dano, "r": radio, "contra": contra})

func _cae(q: Dictionary) -> void:
	var p: Vector2 = q.b
	if str(q.contra) == "aliado":
		plasma(p, 1.4)
		danar(p, float(q.r), float(q.dano))
		danar_edificios(p, float(q.r) * 0.45, float(q.dano) * 0.9)
		op.principal.sonido.sonar_apoyo_pos("plasma_impacto", p, op.tanque.position, 2.0, 0.86)
		_tierra(p, 1.6)
	else:
		op.explotar(p, float(q.r) * 0.42, 0.0, true, {}, Vector2.INF, 3, false, float(q.r) * 0.5)
		op.unidades.danar_area(p, float(q.r), float(q.dano), "aliado")
		op.principal.sonido.sonar_apoyo_pos("artilleria_155_impacto", p, op.tanque.position, 1.0, 0.95)
	_patada(p, 12.0)

# --- Reloj ---

func avanzar(delta: float) -> void:
	op.principal.sonido.lazo("b_horda_zumbido", clampf(zumba, 0.0, 1.0) * 0.55, delta)
	zumba = 0.0
	for i in range(_plasmas.size() - 1, -1, -1):
		_plasmas[i].t += delta
		if _plasmas[i].t >= 16.0 / 27.0:
			_plasmas.remove_at(i)
	for i in range(_dardos.size() - 1, -1, -1):
		var q := _dardos[i]
		q.t += delta
		if q.t >= q.dura:
			_dardos.remove_at(i)
			_llega_dardo(q)
	for i in range(_anillos.size() - 1, -1, -1):
		_anillos[i].t += delta
		if _anillos[i].t > 0.62:
			_anillos.remove_at(i)
	for i in range(_rieles.size() - 1, -1, -1):
		_rieles[i].t += delta
		if _rieles[i].t > 0.34:
			_rieles.remove_at(i)
	for i in range(_morteros.size() - 1, -1, -1):
		var q := _morteros[i]
		q.t += delta
		if q.t >= q.dura:
			_morteros.remove_at(i)
			_cae(q)
	for i in range(_arcas.size() - 1, -1, -1):
		if _mover_arca(_arcas[i], delta):
			_arcas.remove_at(i)
	for i in range(_gigantes.size() - 1, -1, -1):
		if _mover_gigante(_gigantes[i], delta):
			_gigantes.remove_at(i)
	queue_redraw()
	_brillos.queue_redraw()
	_cielo.queue_redraw()

func _mover_arca(a: Dictionary, delta: float) -> bool:
	a.t += delta
	match str(a.fase):
		"baja":
			var k: float = a.t / ARCA_BAJA
			if k > 0.55 and randf() < delta * 40.0:
				_levantar_polvo(a.p, 1.0)
			if k >= 1.0:
				a.fase = "abre"
				a.t = 0.0
				_patada(a.p, 16.0)
				op.principal.sonido.sonar_apoyo_pos("titan_paso", a.p, op.tanque.position, 4.0, 0.7)
				op.principal.sonido.sonar_apoyo_pos("arca_escotilla", a.p, op.tanque.position, 2.0)
				for i in op.tantas(26):
					_levantar_polvo(a.p, 1.5)
		"abre":
			a.abre = ease(clampf(a.t / ARCA_ABRE, 0.0, 1.0), 0.5)
			if a.t >= ARCA_ABRE:
				a.fase = "suelta"
				a.t = 0.0
		"suelta":
			a.reloj -= delta
			if a.reloj <= 0.0 and int(a.sale) < a.tropas.size():
				a.reloj = 0.55
				_soltar(a)
			elif int(a.sale) >= a.tropas.size() and a.t > 2.5 and a.reloj < -2.0:
				a.fase = "cierra"
				a.t = 0.0
				op.principal.sonido.sonar_apoyo_pos("arca_escotilla", a.p, op.tanque.position, 0.0, 1.1)
		"cierra":
			a.abre = 1.0 - clampf(a.t / ARCA_ABRE, 0.0, 1.0)
			if a.t >= ARCA_ABRE:
				a.fase = "sube"
				a.t = 0.0
				op.principal.sonido.sonar_apoyo_pos("arca_motores", a.p, op.tanque.position, 0.0, 1.1)
		"sube":
			if a.t < 1.5 and randf() < delta * 40.0:
				_levantar_polvo(a.p, 1.0)
			return a.t > ARCA_BAJA
	return false

func _soltar(a: Dictionary) -> void:
	var cual: String = str(a.tropas[a.sale])
	var q: Array = PUERTAS[int(a.sale) % PUERTAS.size()]
	a.sale = int(a.sale) + 1
	var local: Vector2 = (q[0] as Vector2) + Vector2(0.0, float(q[1]) * 170.0)
	var sale: Vector2 = (a.p as Vector2) + local.rotated(a.g)
	var giro: float = a.g + float(q[1]) * PI * 0.5
	var u: Node2D
	if cual == "stalker":
		u = crear(cual, sale, giro, a.jefe if a.jefe != null and is_instance_valid(a.jefe) else null, int(a.k))
		a.k = int(a.k) + 1
	else:
		u = crear(cual, sale, giro)
		if cual == "goliath":
			a.jefe = u
			a.k = 0
	u.vigila = a.hacia

func _levantar_polvo(p: Vector2, fuerza: float) -> void:
	var tinte: Color = op.impactos.POLVOS[op.impactos.suelo(p)]
	var d := Vector2.from_angle(randf() * TAU)
	op.humo.soltar(p + d * randf_range(180.0, 430.0), d * randf_range(120.0, 300.0) * fuerza, 60.0, 130.0, randf_range(1.0, 1.9), Color(tinte.darkened(0.25), 0.26))

func _mover_gigante(g: Dictionary, delta: float) -> bool:
	g.t += delta
	var va := Vector2.from_angle(g.g)
	match str(g.fase):
		"llega":
			g.p += va * 620.0 * delta
			if va.dot((g.c as Vector2) - g.p) < 500.0:
				g.fase = "aviso"
				g.t = 0.0
				op.principal.sonido.sonar_apoyo_pos("leviathan_carga", g.c, op.tanque.position, 4.0)
		"aviso":
			g.p += va * 210.0 * delta
			if g.t >= AVISO:
				g.fase = "barre"
				g.t = 0.0
		"barre":
			g.p += va * 210.0 * delta
			if g.t >= 0.24:
				g.t -= 0.24
				var k := float(g.i) / float(IMPACTOS - 1) - 0.5
				var p: Vector2 = (g.c as Vector2) + va * FRANJA.x * k + va.orthogonal() * randf_range(-0.28, 0.28) * FRANJA.y
				_martillo(p, g.p)
				g.i = int(g.i) + 1
				if int(g.i) >= IMPACTOS:
					g.fase = "va"
					g.t = 0.0
		"va":
			g.p += va * minf(900.0, 210.0 + g.t * 260.0) * delta
			return g.t > 8.0
	return false

func _martillo(p: Vector2, desde: Vector2) -> void:
	plasma(p, 2.2)
	_rieles.append({"a": desde, "b": p, "t": 0.0, "k": 2.2, "arco": true})
	danar(p, FRANJA.y * 0.62, randf_range(650.0, 800.0))
	# Cada impacto deja el edificio en ruina; al que ya lo estaba, arrasado.
	danar_edificios(p, FRANJA.y * 0.5, 9000.0)
	_tierra(p, 2.4)
	_patada(p, 20.0)
	op.hogueras.prender(p, 34.0, 14.0)
	op.principal.sonido.sonar_apoyo_pos("leviathan_impacto", p, op.tanque.position, 4.0, randf_range(0.92, 1.06))

# --- Dibujo ---

func _pieza(l: CanvasItem, arte: String, p: Vector2, giro: float, ancho: float, color: Color, piv: Vector2 = Vector2.ZERO) -> void:
	var d := Datos.arte(arte)
	var t := Vector2(ancho, ancho * d.get_height() / d.get_width())
	l.draw_set_transform(p, giro, Vector2.ONE)
	l.draw_texture_rect(d, Rect2(-t * 0.5 - piv, t), false, color)

static func _altura_arca(a: Dictionary) -> float:
	match str(a.fase):
		"baja": return 1.0 - ease(clampf(a.t / ARCA_BAJA, 0.0, 1.0), 0.45)
		"sube": return ease(clampf(a.t / ARCA_BAJA, 0.0, 1.0), 2.4)
	return 0.0

# Sombras de lo que vuela, sobre el suelo y bajo las máquinas.
func _dibujar_suelo() -> void:
	for a in _arcas:
		var h := _altura_arca(a)
		_pieza(self, "horda/arca_casco_sombra", (a.p as Vector2) + Vector2(36, 48) + Vector2(420, 560) * h, a.g, 1084.4 * (1.02 + 0.35 * h), Color(0, 0, 0, lerpf(0.55, 0.0, h)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _dibujar_brillos() -> void:
	for r in _rieles:
		var k: float = 1.0 - float(r.t) / 0.34
		var a: Vector2 = r.a
		var b: Vector2 = r.b
		var w: float = float(r.k)
		_brillos.draw_line(a, b, Color(1.0, 0.58, 0.22, 0.30 * k), 17.0 * w * k + 2.0)
		_brillos.draw_line(a, b, Color(1.0, 0.84, 0.56, 0.75 * k), 6.5 * w * k + 1.0)
		_brillos.draw_line(a, b, Color(1.0, 0.97, 0.90, 0.95 * k), 2.4 * w * k)
	for q in _morteros:
		var k: float = q.t / q.dura
		var alto := sin(k * PI)
		var p: Vector2 = (q.a as Vector2).lerp(q.b, k) + Vector2(0, -260.0 * alto)
		var antes := maxf(0.0, k - 0.05)
		var p0: Vector2 = (q.a as Vector2).lerp(q.b, antes) + Vector2(0, -260.0 * sin(antes * PI))
		if str(q.contra) == "aliado":
			_brillos.draw_line(p0, p, Color(1.0, 0.72, 0.38, 0.55), 9.0 + 5.0 * alto)
			Trazo.halo(_brillos, p, 34.0 + 22.0 * alto, Color(1.0, 0.84, 0.56, 0.95))
		else:
			_brillos.draw_line(p0, p, Color(0.9, 0.72, 0.5, 0.30), 4.0)
	for q in _dardos:
		var d: Vector2 = (q.a as Vector2).direction_to(q.b)
		var p: Vector2 = (q.a as Vector2).lerp(q.b, clampf(q.t / q.dura, 0.0, 1.0))
		_brillos.draw_line(p - d * 74.0, p, Color(1.0, 0.56, 0.20, 0.34), 15.0)
		_brillos.draw_line(p - d * 56.0, p, Color(1.0, 0.82, 0.50, 0.80), 6.5)
		_brillos.draw_line(p - d * 36.0, p + d * 6.0, Color(1.0, 0.98, 0.92), 3.0)
		Trazo.halo(_brillos, p, 24.0, Color(1.0, 0.86, 0.60, 0.9))
	for f in _anillos:
		var k: float = float(f.t) / 0.62
		_brillos.draw_arc(f.p, float(f.r) * lerpf(0.25, 1.25, ease(k, 0.45)), 0.0, TAU, 48, Color(f.get("c", Color(1.0, 0.86, 0.62)), 0.62 * (1.0 - k)), lerpf(16.0, 2.0, k), true)
	for f in _plasmas:
		if f.t < 0.0:
			continue
		var n := clampi(int(float(f.t) * 27.0), 0, 15)
		var lado: float = 256.0 * float(f.k)
		_brillos.draw_set_transform(f.p, f.g, Vector2.ONE)
		_brillos.draw_texture_rect_region(PLASMA, Rect2(-lado * 0.5, -lado * 0.5, lado, lado), Rect2((n % 4) * 256.0, (n / 4) * 256.0, 256.0, 256.0))
	_brillos.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _dibujar_cielo() -> void:
	for a in _arcas:
		var h := _altura_arca(a)
		var k := 1.0 + 0.55 * h
		var alfa := clampf((1.0 - h) * 5.0, 0.0, 1.0)
		var p: Vector2 = a.p
		if float(a.abre) > 0.01:
			for q: Array in PUERTAS:
				var i: int = PUERTAS.find(q)
				var d := Datos.arte("horda/arca_puerta_%d" % i)
				var t := Vector2(422.5, 226.7) * 0.62
				var s: float = float(q[1])
				_cielo.draw_set_transform(p + (q[0] as Vector2).rotated(a.g), a.g, Vector2(1.0, float(a.abre)))
				_cielo.draw_texture_rect(d, Rect2(-t.x * 0.5, 0.0 if s > 0.0 else -t.y, t.x, t.y), false)
		_pieza(_cielo, "horda/arca_casco", p, a.g, 1084.4 * k, Color(1, 1, 1, alfa))
		if h > 0.02:
			for x: float in [-300.0, 300.0]:
				for y: float in [-130.0, 130.0]:
					_cielo.draw_set_transform(p, a.g, Vector2.ONE * k)
					Trazo.halo(_cielo, Vector2(x, y), 62.0, Color(1.0, 0.80, 0.50, 0.55 * alfa))
	for g in _gigantes:
		# Pasa por encima de todo: la sombra cae muy lejos del casco.
		var p: Vector2 = g.p
		_pieza(_cielo, "horda/leviathan_sombra", p + Vector2(620, 820), g.g, 2323.6, Color(0, 0, 0, 0.42))
		_pieza(_cielo, "horda/leviathan", p, g.g, 2323.6, Color(1, 1, 1, 0.9))
		if str(g.fase) == "aviso":
			var c := clampf(float(g.t) / AVISO, 0.0, 1.0)
			_cielo.draw_set_transform(p, g.g, Vector2.ONE)
			Trazo.halo(_cielo, Vector2(-102.9, 0), 160.0 + 260.0 * c, Color(1.0, 0.84, 0.58, 0.85 * c * (0.8 + 0.2 * sin(float(g.t) * 40.0))))
	_cielo.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# El radar y el minimapa piden lo que vuela y no está en la lista de unidades.
func en_el_aire() -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	r.append_array(_arcas)
	r.append_array(_gigantes)
	return r
