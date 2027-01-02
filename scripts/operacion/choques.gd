# Peso contra peso: un auto se empuja, resbala y al final cede bajo las orugas; un árbol se
# parte y cae hacia donde ibas. El tanque lo nota en la marcha y en el cabeceo.
extends Node2D

var op: Node
# Autos que van resbalando: {o, v, w}
var _rueda: Array[Dictionary] = []
# Árboles que caen: {arte, p, g, d, t, largo}
var _caen: Array[Dictionary] = []

func _ready() -> void:
	draw.connect(_dibujar)

static func es_auto(o: Dictionary) -> bool:
	return str(o.tipo).begins_with("coche_") or o.tipo in ["auto", "auto_quemado", "fi_furgoneta", "fi_auto_quemado", "fi_camioneta_quemada", "fi_patrulla", "fi_patrulla_abierta", "tractor", "kit_sedan", "kit_camion", "kit_sedan_quemado", "kit_camion_quemado"]

static func es_arbol(o: Dictionary) -> bool:
	return str(o.tipo).begins_with("fi_josue_") and o.tipo != "fi_josue_caido" or str(o.tipo).begins_with("copa_")

# El casco `t` toca `o`. Devuelve verdadero si ya se encargó de él.
func tocar(t: Node2D, o: Dictionary, delta: float) -> bool:
	var va: Vector2 = t.impulso
	var rapidez := va.length()
	if es_arbol(o):
		if rapidez > 22.0:
			_partir(t, o)
			t.marcha *= 0.80
			t.sacudir(0.55)
			return true
		return false
	if not es_auto(o):
		return false
	var hacia: Vector2 = (o.p - t.position).normalized()
	var pega := maxf(0.0, va.dot(hacia))
	if not o.has("prensa"):
		o["prensa"] = 0.0
		if pega > 40.0:
			op.sonido("aplasta", lerpf(-12.0, -3.0, clampf(pega / 200.0, 0.0, 1.0)), 1.15)
			op.impactos.vidrio(o.p - hacia * 40.0, 34.0)
			op.sacudida = maxf(op.sacudida, pega * 0.035)
			t.marcha *= 0.82
			t.sacudir(0.4)
	o.prensa += delta * maxf(pega, 30.0)
	# Arrancó de golpe o ya no tiene adónde resbalar: las orugas se le suben.
	if o.prensa > 34.0 or pega > 165.0:
		_aplastar(t, o)
		return true
	# De lado gira, de lleno se desliza.
	var brazo: Vector2 = t.position + t.frente() * signf(t.marcha) * 80.0 - o.p
	_empujar(o, va * 0.95, clampf(brazo.cross(va) * -0.00016, -2.4, 2.4))
	return true

func _empujar(o: Dictionary, v: Vector2, w: float) -> void:
	for r in _rueda:
		if is_same(r.o, o):
			r.v = v
			r.w = lerpf(r.w, w, 0.3)
			return
	_rueda.append({"o": o, "v": v, "w": w})

func _aplastar(t: Node2D, o: Dictionary) -> void:
	o.vivo = false
	o.solido = false
	o["aplaste"] = t.rumbo - o.g
	op.mapa.roto(o)
	op.sonido("aplasta", 3.0, randf_range(0.92, 1.04))
	op.sonido("topetazo", -5.0, 0.7)
	op.sacudida = maxf(op.sacudida, 9.0)
	t.marcha *= 0.55
	t.impulso *= 0.55
	t.sacudir(1.0)
	op.impactos.vidrio(o.p, 74.0)
	op.impactos.desplomar(o.p, 74.0)
	for i in op.tantas(9.0):
		op.restos.soltar(o.p, Vector2.from_angle(randf() * TAU) * randf_range(90.0, 330.0), randf_range(2.0, 6.0), 0.0, randf_range(20.0, 50.0), Color(0.24, 0.23, 0.22), op.restos.TERRON)
	Calidad.vibrar(120)

func _partir(t: Node2D, o: Dictionary) -> void:
	var d: Vector2 = t.impulso.normalized() if t.impulso.length() > 5.0 else t.frente()
	o.vivo = false
	o.solido = false
	o["oculto"] = true
	var largo: float = maxf(150.0, float(o.t.x) * 1.12)
	_caen.append({"arte": o.arte, "p": o.p, "g": o.g, "d": d, "t": 0.0, "largo": largo, "ancho": o.t})
	op.sonido("arbol", 1.0)
	op.sacudida = maxf(op.sacudida, 4.0)
	op.mundo.marcar("impactos_suelo", o.p, 70.0, false, 0.0, Rect2(768, 0, 256, 256), Color(0.8, 0.7, 0.6))

# Una explosión también los tumba y los hace rodar.
func reventar(o: Dictionary, desde: Vector2) -> bool:
	var d: Vector2 = (o.p - desde).normalized() if desde.distance_to(o.p) > 1.0 else Vector2.from_angle(randf() * TAU)
	if es_arbol(o):
		o.vivo = false
		o.solido = false
		o["oculto"] = true
		_caen.append({"arte": o.arte, "p": o.p, "g": o.g, "d": d, "t": 0.0, "largo": maxf(150.0, float(o.t.x) * 1.12), "ancho": o.t})
		op.sonido("arbol", -4.0)
		return true
	var clase: Dictionary = op.mundo.CLASES[o.tipo]
	if clase.has("pem"):
		_subestacion(o)
		return true
	if clase.has("cadena"):
		_gasolinera(o)
		return true
	if clase.has("quemado"):
		_arder_civil(o, str(clase.quemado))
		return true
	if es_auto(o):
		o.vivo = false
		o.solido = false
		o["quemado"] = true
		_empujar(o, d * 260.0, randf_range(-3.0, 3.0))
		op.impactos.vidrio(o.p, 90.0)
		op.explotar(o.p, 95.0, 90.0, true, {}, Vector2.INF, 3, false, 125.0)
		op.hogueras.prender(o.p, 44.0, 280.0)
		op.sonido("aplasta", 0.0, 0.9)
		return true
	return false

# Auto o camión civil del kit: explosión ligera de 6 m y 120 HP para todos, y el casco quemado se
# queda de cobertura baja.
const CIVIL_RADIO := 6.0 * 25.6
const CIVIL_DANO := 120.0
func _arder_civil(o: Dictionary, quemado: String) -> void:
	var p: Vector2 = o.p
	var clase: Dictionary = op.mundo.CLASES[quemado]
	o.tipo = quemado
	o.arte = str(clase.arte)
	o.vida = INF
	o["total"] = INF
	o["fase"] = 0
	op.mundo.queue_redraw()
	op.impactos.vidrio(p, 90.0)
	# Un instante después: si hay otros al lado, la cadena se ve y no revienta todo en el mismo cuadro.
	await op.get_tree().create_timer(randf_range(0.06, 0.16)).timeout
	if not is_instance_valid(op) or op.terminado:
		return
	for u: Node2D in op.unidades.lista.duplicate():
		if is_instance_valid(u) and u.position.distance_to(p) <= CIVIL_RADIO + float(u.radio):
			u.herida(CIVIL_DANO)
	for t: Node2D in op.en_pie.duplicate():
		if t.position.distance_to(p) <= CIVIL_RADIO + float(t.radio):
			op.herir(CIVIL_DANO, p, false, t)
	op.solo_entorno = true
	op.explotar(p, CIVIL_RADIO, CIVIL_DANO, true, {}, Vector2.INF, 2, false, 120.0)
	op.solo_entorno = false
	op.hogueras.prender(p, 26.0, 45.0)
	op.sonido("aplasta", -2.0, 0.9)

func avanzar(delta: float) -> void:
	for i in range(_rueda.size() - 1, -1, -1):
		var r := _rueda[i]
		r.v *= exp(-3.4 * delta)
		r.w *= exp(-3.0 * delta)
		op.mundo.trasladar(r.o, r.o.p + r.v * delta, r.o.g + r.w * delta)
		if r.v.length() > 40.0 and randf() < delta * 26.0:
			op.impactos._humo(r.o.p + Vector2(randf_range(-40, 40), randf_range(-20, 20)), 12.0, 34.0, 1.1, Color(op.impactos.POLVOS[op.impactos.suelo(r.o.p)], 0.5), 0.0, r.v * 0.3)
		if r.v.length() < 6.0:
			_rueda.remove_at(i)
	for i in range(_caen.size() - 1, -1, -1):
		var c := _caen[i]
		c.t += delta
		if c.t >= 0.62:
			_caen.remove_at(i)
			op.mundo.marcar("fi_josue_caido", c.p + c.d * c.largo * 0.42, c.largo, true, c.d.angle())
			op.mundo.marcar("josue_ramas", c.p + c.d.rotated(0.5) * c.largo * 0.7, 62.0, true, c.d.angle() + randf_range(-1.0, 1.0))
			op.mundo.marcar("josue_tocon", c.p, 34.0, true, randf() * TAU)
			op.mundo._zona_adornos = Rect2()
			op.impactos.desplomar(c.p + c.d * c.largo * 0.6, 70.0)
			op.sonido("golpe", -6.0, 0.7)
	queue_redraw()

func _dibujar() -> void:
	var caido := Datos.arte("fi_josue_caido")
	for c in _caen:
		# Cae como un péndulo: despacio al partirse y de golpe al final.
		var k := pow(clampf(c.t / 0.62, 0.0, 1.0), 2.2)
		var copa := Datos.arte(c.arte)
		var alto: float = Vector2(caido.get_height(), 0).x / caido.get_width() * c.largo
		var largo: float = c.largo * maxf(0.12, k)
		draw_set_transform(c.p, c.d.angle(), Vector2.ONE)
		draw_texture_rect(caido, Rect2(-c.largo * 0.08 + 8.0, -alto * 0.5 + 10.0, largo, alto), false, Color(0, 0, 0, 0.4 * k))
		draw_texture_rect(caido, Rect2(-c.largo * 0.08, -alto * 0.5, largo, alto), false, Color(1, 1, 1, minf(1.0, k * 2.5)))
		draw_set_transform(c.p + c.d * k * c.largo * 0.62, c.g, Vector2.ONE * (1.0 + 0.12 * k))
		draw_texture_rect(copa, Rect2(-c.ancho * 0.5, c.ancho), false, Color(1, 1, 1, 1.0 - k))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Gasolinera: a 0 HP arde y a los 0.25 s detonan los tanques. Radio letal de 16 m, 750 HP para todos,
# y 10 s de fuego entre las ruinas. Los autos de al lado siguen la cadena.
const GASOLINA_RADIO := 16.0 * 25.6
const GASOLINA_DANO := 750.0
func _gasolinera(o: Dictionary) -> void:
	if o.has("detona"):
		return
	o["detona"] = true
	var p: Vector2 = o.p
	op.hogueras.prender(p, 40.0, 10.0)
	await op.get_tree().create_timer(0.25).timeout
	if not is_instance_valid(op) or op.terminado:
		return
	op.romper(o)
	op.horda.danar(p, GASOLINA_RADIO, GASOLINA_DANO)
	op.solo_entorno = true
	op.explotar(p, GASOLINA_RADIO, GASOLINA_DANO, true, {}, Vector2.INF, 3, false, 300.0)
	op.solo_entorno = false
	op.unidades.danar_area(p, GASOLINA_RADIO, GASOLINA_DANO, "aliado")
	op.sacudida = maxf(op.sacudida, 22.0 * clampf(1.0 - p.distance_to(op.tanque.position) / 2200.0, 0.0, 1.0))
	op.principal.sonido.sonar_apoyo_pos("fab500_impacto", p, op.tanque.position, 2.0, 1.12)
	for i in 5:
		op.hogueras.prender(p + Vector2.from_angle(i * TAU / 5.0) * randf_range(70.0, 150.0), randf_range(26.0, 40.0), 10.0)

# Subestación (Edificios v2.3): los transformadores detonan, 18 m y 420 HP, y el arco deja 4 s sin
# sensores a La Horda que tenga cerca. El alcance del pulso no viene en la ficha.
const SUBESTACION_RADIO := 18.0 * 25.6
const SUBESTACION_DANO := 420.0
const PEM_RADIO := 42.0 * 25.6
const PEM_DURA := 4.0
func _subestacion(o: Dictionary) -> void:
	if o.has("detona"):
		return
	o["detona"] = true
	var p: Vector2 = o.p
	for i in 4:
		# Arcos entre transformadores justo antes de reventar.
		var a := p + Vector2.from_angle(randf() * TAU) * randf_range(60.0, 210.0)
		op.fuego.trazo(a, p + Vector2.from_angle(randf() * TAU) * randf_range(40.0, 180.0), 5.0, 0.10, Color(0.92, 0.96, 1.0, 0.95))
		op.atmosfera.destello(a, 520.0, Color(0.88, 0.94, 1.0), 0.10, 0.0)
		await op.get_tree().create_timer(0.07).timeout
		if not is_instance_valid(op) or op.terminado:
			return
	op.romper(o)
	op.horda.danar(p, SUBESTACION_RADIO, SUBESTACION_DANO)
	op.solo_entorno = true
	op.explotar(p, SUBESTACION_RADIO, SUBESTACION_DANO, true, {}, Vector2.INF, 3, false, 280.0)
	op.solo_entorno = false
	op.unidades.danar_area(p, SUBESTACION_RADIO, SUBESTACION_DANO, "aliado")
	var mudas: int = op.horda.pulso_em(p, PEM_RADIO, PEM_DURA)
	op.atmosfera.destello(p, 1200.0, Color(0.90, 0.95, 1.0), 0.35)
	op.estallido.soltar_onda(p, PEM_RADIO, 0.0)
	op.sacudida = maxf(op.sacudida, 16.0 * clampf(1.0 - p.distance_to(op.tanque.position) / 2200.0, 0.0, 1.0))
	op.principal.sonido.sonar_apoyo_pos("fab500_impacto", p, op.tanque.position, 0.0, 1.25)
	op.principal.sonido.sonar_apoyo_pos("jammer_pulso", p, op.tanque.position, 2.0, 1.3)
	if mudas > 0 and op.tablero != null:
		op.tablero.anunciar("PULSO ELECTROMAGNÉTICO · %d SIN SENSORES" % mudas)
	op.hogueras.prender(p, 34.0, 16.0)
