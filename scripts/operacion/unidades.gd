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
var bajas_enemigas: int = 0
# Lo que muere mientras está encendido es mérito de un apoyo.
var por_apoyo := false
# Las que la horda persigue, para los demás sistemas.
var blancos: Array[Node2D] = []
# Cortinas de humo táctico que bloquean línea de visión de IA y ATGM: {p, r, t}.
var humos: Array[Dictionary] = []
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

func crear_vehiculo(veh_id: String, donde: Vector2, giro: float = 0.0, bando_nuevo: String = "enemigo") -> Node2D:
	var u := Unidad.new()
	u.op = op
	u.preparar_vehiculo(veh_id, donde, giro, bando_nuevo)
	op.tanque.add_sibling(u)
	lista.append(u)
	if float(u.ficha.luz) > 0.0:
		u.foco = op.atmosfera.acompanar(donde, u.ficha.luz)
	return u

# Arma fija aliada. La torreta se monta sobre el búnker que tenga debajo.
func crear_defensa(cual: String, donde: Vector2, giro: float) -> Node2D:
	var sobre := {}
	for o: Dictionary in op.mundo.cercanos(donde, 40.0):
		if str(o.tipo) == "def_bunker" and o.vivo:
			sobre = o
	var u := op.Defensa.new() as Node2D
	u.op = op
	u.preparar_defensa(cual, donde if sobre.is_empty() else sobre.p, giro, sobre)
	op.tanque.add_sibling(u)
	lista.append(u)
	return u

func crear_ugv(donde: Vector2) -> Node2D:
	var u := op.Ugv.new() as Node2D
	u.op = op
	u.preparar_ugv(donde, op.tanque.rumbo)
	op.tanque.add_sibling(u)
	lista.append(u)
	return u

# El mismo golpe para todo lo enemigo del radio, sin caída por distancia ni descuento por blindaje.
func danar_plano(donde: Vector2, radio_exp: float, dano_exp: float) -> void:
	var antes := por_apoyo
	por_apoyo = true
	for u: Node2D in lista.duplicate():
		if is_instance_valid(u) and u.bando == "enemigo" and not u.caido and u.agoniza < 0.0 and u.position.distance_to(donde) <= radio_exp + u.radio:
			u.herida(dano_exp)
	por_apoyo = antes

func soltar_humo(donde: Vector2, radio_h: float = 210.0, dura: float = 14.0) -> void:
	humos.append({"p": donde, "r": radio_h, "t": dura})
	for i in 12:
		var ang := randf() * TAU
		op.humo.soltar(donde + Vector2.from_angle(ang) * randf_range(0.0, radio_h * 0.55), Vector2(randf_range(-25, 25), randf_range(-35, 10)), 52.0, 128.0, randf_range(3.5, 6.0), Color(0.76, 0.78, 0.74, 0.58))

func en_humo(donde: Vector2) -> bool:
	for h: Dictionary in humos:
		if (h.p as Vector2).distance_to(donde) < float(h.r):
			return true
	return false

func quitar(u: Node2D) -> void:
	lista.erase(u)
	blancos.erase(u)
	if not u.foco.is_empty():
		op.atmosfera.focos.erase(u.foco)
	u.queue_free()

func limpiar() -> void:
	humos.clear()
	for u in lista.duplicate():
		quitar(u)

func contar_bando(bando_buscado: String) -> int:
	var total := 0
	for u: Node2D in lista:
		if is_instance_valid(u) and not u.caido and u.agoniza < 0.0 and u.bando == bando_buscado:
			total += 1
	return total

func avanzar(delta: float) -> void:
	blancos.clear()
	for i in range(humos.size() - 1, -1, -1):
		var h: Dictionary = humos[i]
		h.t = float(h.t) - delta
		if randf() < delta * 8.0:
			var hp: Vector2 = h.p as Vector2
			var hr: float = float(h.r)
			op.humo.soltar(hp + Vector2(randf_range(-hr * 0.45, hr * 0.45), randf_range(-hr * 0.45, hr * 0.45)), Vector2(12.0, -18.0), 46.0, 110.0, 2.4, Color(0.76, 0.78, 0.74, 0.46))
		if float(h.t) <= 0.0:
			humos.remove_at(i)
	for u in lista.duplicate():
		if not is_instance_valid(u):
			continue
		u.avanzar(delta)
		if not u.foco.is_empty():
			u.foco.p = u.position + (u.frente() * 150.0 if not u.ficha.has("gente") else Vector2.ZERO)
			if str(u.foco.get("clave", "")) != "fuego":
				var noche_f := smoothstep(0.30, 0.72, float(op.atmosfera.hora))
				u.foco.base = 0.0 if (u.oculta or u.caido) else (0.68 * noche_f)
		if u.caido:
			if u.ficha.has("gente"):
				quitar(u)
			continue
		if not u.oculta and not u.ficha.has("vuela") and u.bando == "aliado":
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
		# El UGV se aparta solo: no frena a nadie.
		if u.caido or u.ficha.has("gente") or u.ficha.has("vuela") or u.tipo == "ugv":
			continue
		var medio: Vector2 = u.frente() * maxf(0.0, float(u.ficha.largo) * 0.5 - u.radio * 0.7)
		var cerca := Geometry2D.get_closest_point_to_segment(p, u.position - medio, u.position + medio)
		var minimo: float = radio * 0.62 + u.radio * 0.7
		var d := p.distance_to(cerca)
		if d < minimo and d > 0.1:
			p = cerca + (p - cerca) / d * minimo
	return p

func rafaga(u: Node2D, desde: Vector2, hasta: Vector2, dano: float) -> void:
	hasta += Vector2.from_angle(randf() * TAU) * randf_range(0.0, 26.0)
	var bando_u: String = u.bando if u != null and u.get("bando") != null else "aliado"
	if bando_u == "aliado":
		op.bajas_aliadas += op.marea.golpear(desde, hasta, 18.0 if op.abierto else 13.0, dano * (1.4 if op.abierto else 1.0), 3).y
		op.colosos.golpear(desde, hasta, 4.0, dano * 0.6, 1, desde)
	golpear_mg(desde, hasta, dano, bando_u, "FMJ")
	if op.vista.grow(300.0).has_point(desde):
		var col_t := Color(1.0, 0.45, 0.35, 0.90) if bando_u == "enemigo" else Color(1.0, 0.80, 0.45, 0.90)
		op.fuego.trazo(desde.lerp(hasta, 0.12), hasta, 9.0, 0.07, col_t)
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

func golpear_mg(desde: Vector2, hasta: Vector2, dano: float, bando_atacante: String, tipo_mg: String = "FMJ") -> void:
	if dano <= 0.0:
		return
	var perf: Dictionary = Balistica.perfil_mg(tipo_mg)
	for u: Node2D in lista:
		if not is_instance_valid(u) or u.caido or u.agoniza >= 0.0 or u.bando == bando_atacante:
			continue
		var cerca: Vector2 = Geometry2D.get_closest_point_to_segment(u.position, desde, hasta)
		if cerca.distance_to(u.position) <= u.radio + 14.0:
			var mult: float = float(perf.vs_inf) if u.ficha.has("gente") else float(perf.vs_blind) * (1.0 - clampf(u.blindaje * 1.4, 0.0, 0.78))
			u.herida(dano * mult)
			if not u.ficha.has("gente"):
				op.impactos.chispa(cerca, 10.0)
				op.principal.sonido.sonar_impacto("mg", "metal", cerca, op.tanque.position, -5.0)
			return
	if bando_atacante == "enemigo":
		for p_t: Node2D in op.en_pie:
			if is_instance_valid(p_t) and not p_t.caido:
				var cerca_p: Vector2 = Geometry2D.get_closest_point_to_segment(p_t.position, desde, hasta)
				if cerca_p.distance_to(p_t.position) <= p_t.radio + 10.0:
					op.herir(dano * 0.28, desde, false, p_t)
					return

# Medio largo y medio ancho del casco dibujado.
static func _medio(u: Node2D) -> Vector2:
	if u is Unidad and u.ficha.has("largo"):
		var largo: float = float(u.ficha.largo)
		return Vector2(largo * 0.47, minf(largo * 0.25, float(u.radio)))
	return Vector2(u.radio * 1.25, u.radio * 0.7)

# Rebote: el proyectil sale de refilón por el lado que no es casco, con un haz de chispas y un golpe
# metálico seco. Ni fuego ni humo.
func _rebota(donde: Vector2, d: Vector2, centro: Vector2) -> void:
	var lado := signf(d.cross(donde - centro))
	if lado == 0.0:
		lado = 1.0 if randf() < 0.5 else -1.0
	var sale := d.rotated(lado * randf_range(0.28, 0.62))
	op.fuego.trazo(donde, donde + sale * 420.0, 5.0, 0.16, Color(1.0, 0.92, 0.68, 0.95))
	op.impactos.chispa(donde, 30.0)
	for i in op.tantas(14):
		op.fuego.soltar(donde, sale.rotated(randf_range(-0.38, 0.38)) * randf_range(320.0, 980.0), randf_range(2.0, 4.2), 0.0, randf_range(0.12, 0.34), Color(1.0, randf_range(0.78, 0.94), 0.52), op.fuego.CHISPA)
	op.principal.sonido.sonar_impacto("canon", "metal", donde, op.tanque.position, 2.0)
	op.principal.sonido.sonar_impacto("autocanon", "metal", donde, op.tanque.position, 1.0)

func impactar_proyectil(pr: Dictionary, donde: Vector2) -> bool:
	var bando_p: String = str(pr.get("bando", "aliado"))
	var tipo_mun: String = str(pr.get("mun", "APFSDS"))
	var dir_p: Vector2 = pr.d as Vector2
	var v_p: Dictionary = pr.v as Dictionary
	var dano_p: float = float(v_p.get("dano", 150.0))
	var pen_p: float = float(v_p.get("penetracion", 3.0))
	var es_jugador: bool = bool(pr.get("propio", false))
	if tipo_mun == "HUMO":
		return false
	for u: Node2D in lista:
		if not is_instance_valid(u) or u.caido or u.agoniza >= 0.0 or u.bando == bando_p:
			continue
		# A lo que vuela solo le llegan el cañón automático y los misiles.
		if u.ficha.has("vuela") and not str(pr.get("arma", "canon")) in ["autocanon", "atgm"]:
			continue
		if donde.distance_to(u.position) <= u.radio + 14.0:
			if u.ficha.has("gente"):
				var mult_inf: float = 1.6 if tipo_mun == "HE" else 0.75
				u.herida(dano_p * mult_inf)
				return true
			var res: Dictionary = Balistica.resolver_impacto(dir_p, u.rumbo, u.blindaje, pen_p, dano_p, tipo_mun, float(u.ficha.get("lat", 0.58)), float(u.ficha.get("tra", 0.30)), donde - u.position, _medio(u))
			if es_jugador:
				op.telemetria.impacto(dir_p, u.rumbo, res)
			if bool(res.rebote):
				_rebota(donde, dir_p, u.position)
				u.herida(float(res.dano))
				if es_jugador and op.tablero != null:
					op.tablero.anunciar(str(res.etiqueta))
				return true
			u.herida(float(res.dano) * op.tras_parapeto(u.position, pr.sale as Vector2))
			var mod: String = str(res.modulo)
			if mod == "ORUGA":
				u.inmovil = 4.2
			elif mod == "INCENDIO":
				u.incendio = 5.5
			elif mod == "AMMO_RACK":
				u.vida = 0.0
				u.agoniza = 0.05
			op.impactos.chispa(donde, 20.0)
			if es_jugador and op.tablero != null and mod != "":
				op.tablero.anunciar(str(res.etiqueta))
			return true
	if bando_p == "enemigo":
		for p_t: Node2D in op.en_pie:
			if is_instance_valid(p_t) and not p_t.caido and donde.distance_to(p_t.position) <= p_t.radio + 12.0:
				var blind_j: float = float(p_t.v.get("blindaje", 0.30))
				var res_j: Dictionary = Balistica.resolver_impacto(dir_p, p_t.rumbo, blind_j, pen_p, dano_p * 0.55, tipo_mun, 0.58, 0.30, donde - p_t.position, p_t.casco())
				if bool(res_j.rebote):
					_rebota(donde, dir_p, p_t.position)
					op.herir(float(res_j.dano), pr.sale as Vector2, false, p_t)
					if p_t == op.tanque and op.tablero != null:
						op.tablero.anunciar("BLINDAJE RESISTIÓ · REBOTE")
					return true
				op.herir(float(res_j.dano), pr.sale as Vector2, true, p_t)
				return true
	return false

func danar_area(donde: Vector2, radio_exp: float, dano_exp: float, bando_atacante: String = "aliado") -> void:
	if dano_exp <= 0.0:
		return
	for u: Node2D in lista:
		if not is_instance_valid(u) or u.caido or u.agoniza >= 0.0 or u.bando == bando_atacante:
			continue
		var d: float = u.position.distance_to(donde)
		if d <= radio_exp + u.radio:
			var cae: float = clampf(1.0 - d / maxf(1.0, radio_exp + u.radio), 0.25, 1.0)
			u.herida(dano_exp * cae * (1.35 if u.ficha.has("gente") else 0.72))

func canonazo(u: Node2D, hasta: Vector2) -> void:
	var tiro: Array = u.ficha.tiro
	var arma: String = str(u.ficha.get("arma_tipo", "canon"))
	if arma == "ingeniero":
		return
	var salva_n: int = int(u.ficha.get("salva", 1))
	var salva_dt: float = float(u.ficha.get("salva_dt", 0.0))
	var v_ia := {
		"dano": float(tiro[0]),
		"radio": float(tiro[1]),
		"penetracion": float(u.ficha.get("penetracion", 3.5)),
		"id": u.bando,
		"arma_tipo": arma,
		"curvo": bool(u.ficha.get("curvo", false)),
		"termobarico": bool(u.ficha.get("termobarico", false))
	}
	op.lanzar_arma_ia(u, v_ia, hasta, u.bando, arma, salva_n, salva_dt)

# --- Estallido de un vehículo ---

const FUEGO_CLASE := {
	"camion": [22.0, 42.0],
	"ligero": [24.0, 52.0],
	"cazacarros": [28.0, 68.0],
	"medio": [36.0, 98.0],
	"pesado": [48.0, 150.0],
	"artilleria": [52.0, 170.0]
}

# Cada enemigo cuenta una sola vez, al recibir el golpe mortal.
func contar_baja(u: Node2D) -> void:
	if u.has_meta("contada"):
		return
	u.set_meta("contada", true)
	bajas_enemigas += 1
	if por_apoyo:
		op.bajas_apoyo += 1
	var clase := str(u.ficha.get("nombre", u.ficha.get("clase", "blindado")))
	op.telemetria.baja(clase)
	if op.tablero != null and u.ficha.has("arte"):
		op.tablero.baja(clase, u.ficha)

func reventar(u: Node2D) -> void:
	if u.bando == "enemigo":
		contar_baja(u)
	var clase: String = str(u.ficha.get("clase", "medio"))
	var perfil_f: Array = FUEGO_CLASE.get(clase, FUEGO_CLASE.medio)
	var rad_f: float = float(perfil_f[0])
	var dura_f: float = float(perfil_f[1])
	op.mundo.caer(u.ficha.arte, u.position, u.ficha.largo, u.rumbo)
	var de_horda: bool = u.ficha.has("plasma")
	if de_horda:
		pass
	elif op.abierto:
		op.hogueras.prender(u.position, rad_f, dura_f)
	else:
		op.mundo.fuegos.append(Vector3(u.position.x, u.position.y, rad_f * 0.6))
		op.incendiar(u.position, rad_f, minf(dura_f * 0.25, 18.0))
	if not u.foco.is_empty() and not de_horda:
		u.foco.clave = "fuego"
		u.foco.c = Color(1.0, 0.66, 0.34)
		u.foco.r = 220.0 + rad_f * 4.0
	estallar(u.position, clase, u)
	if u.ficha.has("torreta"):
		lanzar(u.ficha.torreta, u.position, u.ficha.largo_torreta, u.torre)
	if de_horda and u.modelo in ["titan", "stalker"]:
		# Las patas salen despedidas desde su articulación.
		var patas: Array = u.PATAS_TITAN if u.modelo == "titan" else u.PATAS_STALKER
		for q: Array in patas:
			if randf() < 0.7:
				lanzar("horda/%s_pata_%s" % [u.modelo, q[0]], u.position + (q[1] as Vector2).rotated(u.rumbo), (q[2] as Vector2).x, u.rumbo)
	u.visible = false
	lista.erase(u)
	blancos.erase(u)
	u.queue_free()

func lanzar(arte: String, donde: Vector2, largo: float, giro: float) -> void:
	_vuelan.append({"arte": arte, "p": donde, "g": giro, "largo": largo, "v": Vector2.from_angle(randf() * TAU) * randf_range(90.0, 210.0), "w": randf_range(-5.0, 5.0), "t": 0.0, "dura": randf_range(1.0, 1.4)})

# Bola de fuego, onda que dobla el aire y daño alrededor. `quien` es el que estalla.
func estallar(p: Vector2, clase: String, quien: Node2D = null, segundo: bool = false, plasma: bool = false) -> void:
	var c: Array = CLASES.get(clase, CLASES.medio)
	var r := float(c[0]) * METRO
	var cerca: float = clampf(1.0 - p.distance_to(op.tanque.position) / 1900.0, 0.0, 1.0)
	var energia: bool = quien != null and quien.ficha.has("plasma") if quien is Unidad else plasma
	if energia:
		op.horda.estallido(p, r * 1.05)
	else:
		op.explotar(p, r * 0.72, 0.0, true, {}, Vector2.INF, 3, false, r * 1.15 if op.abierto else 0.0)
	op.marea.golpear(p, p, r, 9000.0, 4000)
	op.explosion = Vector3(p.x, p.y, r * 1.15)
	op.marea.espantar(p, r, r * 2.2)
	op.colosos.golpear(p, p, r, 320.0 * float(c[1]) / 0.18, 3, p)
	op.estallido.soltar_onda(p, r * 3.4, 0.0)
	# La sacudida va con la masa: un STALKER-6 apenas se nota, un TITAN hace temblar todo.
	var masa := clampf(float(quien.radio) / 80.0, 0.7, 1.45) if quien != null else 1.0
	op.sacudida = maxf(op.sacudida, float(c[2]) * masa * cerca)
	if cerca > 0.35:
		Calidad.vibrar(int(c[3] * cerca))
	if energia:
		op.principal.sonido.sonar_apoyo_pos("leviathan_impacto", p, op.tanque.position, -2.0, clampf(1.5 - r / 700.0, 0.85, 1.4))
		op.principal.sonido.sonar_apoyo_pos("plasma_impacto", p, op.tanque.position, 2.0, 0.72)
	else:
		op.sonido("explosion", lerpf(-12.0, 5.0, cerca), lerpf(0.95, 0.45, clampf(r / 400.0, 0.0, 1.0)))
	if op.abierto:
		op.retumba(p, 5.0, 0.72)
	op.sonar(p, 80.0)
	for i in op.tantas(r * 0.10):
		var a := Vector2.from_angle(randf() * TAU)
		op.restos.soltar(p, a * randf_range(200.0, 900.0), randf_range(4.0, 13.0), 0.0, randf_range(8.0, 30.0), Color(0.10, 0.09, 0.08), op.restos.TERRON)
		if energia:
			continue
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
			# Para entonces el casco ya no existe: no se le pasa.
			estallar(p + Vector2(40, -20), clase, null, true, energia)
