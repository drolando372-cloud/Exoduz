# Un vehículo del convoy de escolta (Edificios y Defensas v2.5, sec. 4): bus de refugiados, camión de
# munición o camión logístico. No dispara: sigue la ruta, frena antes de topar con otro y ayuda a los
# que tenga cerca. Al caer deja su casco calcinado como cobertura baja.
extends "res://scripts/operacion/unidad.gd"

const M := 25.6
const DATOS := {
	"bus": {"nombre": "BUS DE REFUGIADOS", "arte": "convoy/bus_refugiados", "largo": 307.0, "vida": 650.0, "vel": 7.5 * M, "prisa": 10.0 / 7.5, "radio": 74.0, "clase": "ligero", "luz": 420.0},
	"municion": {"nombre": "CAMIÓN DE MUNICIÓN", "arte": "convoy/camion_municion", "largo": 217.6, "vida": 420.0, "vel": 7.0 * M, "prisa": 1.0, "radio": 60.0, "clase": "ligero", "luz": 420.0},
	"logistica": {"nombre": "CAMIÓN LOGÍSTICO", "arte": "convoy/camion_logistica", "largo": 217.6, "vida": 450.0, "vel": 7.0 * M, "prisa": 1.0, "radio": 60.0, "clase": "ligero", "luz": 420.0}}
const AURA := 14.0 * M
const MUNICION_CADA := 2.5
const REPARA := 25.0
const COCCION_RADIO := 16.0 * M
const COCCION_DANO := 650.0
const CHARCO_RADIO := 8.0 * M
const CHARCO_DURA := 7.0
const CHARCO_DANO := 35.0

var modelo := ""
var caravana: RefCounted
# Lugares por los que pasa, en orden.
var puntos: Array[Vector2] = []
var _acosado := 0.0
var _tanda := 0.0
var _rehace := 0.0
var _ruge := 0.0
var _pegado := 0.0

func preparar_convoy(cual: String, donde: Vector2, giro: float, paradas: Array[Vector2]) -> void:
	modelo = cual
	tipo = "convoy_" + cual
	bando = "aliado"
	ficha = (DATOS[cual] as Dictionary).duplicate()
	ficha["arte"] = str(ficha.arte) + "_sano"
	nombre = str(ficha.nombre)
	position = donde
	puesto = donde
	rumbo = giro
	torre = giro
	radio = float(ficha.radio)
	vida = float(ficha.vida)
	maxima = vida
	blindaje = 0.04
	rama_ia = "ligero"
	callada = true
	puntos = paradas.duplicate()
	v = {"nombre": nombre, "vision": 500.0, "clase": "ligero"}
	libre.resize(180)
	libre.fill(600.0)

func herida(dano: float) -> void:
	if intocable or caido:
		return
	vida -= dano
	_acosado = 4.0
	if vida <= 0.0:
		_cae()

func quieto() -> bool:
	return absf(marcha) < 12.0

func avanzar(delta: float) -> void:
	if caido:
		return
	_acosado = maxf(0.0, _acosado - delta)
	_rumbear(delta)
	_andar(delta)
	_ayudar(delta)
	var parte := vida / maxima
	ficha.arte = str(DATOS[modelo].arte) + ("_danado" if parte < 0.6 else "_sano")
	if parte < 0.3:
		if randf() < delta * 9.0:
			op.humo.soltar(position + frente() * ficha.largo * 0.3, Vector2(14.0, -52.0), 14.0, 36.0, 1.3, Color(0.09, 0.08, 0.075, 0.5))
		if randf() < delta * 7.0:
			op.fuego.soltar(position + frente() * ficha.largo * 0.3, Vector2(randf_range(-12, 12), -30.0), 14.0, -5.0, 0.4, Color(1.0, 0.52, 0.16, 0.45), op.fuego.LLAMA)
	visible = op.vista.grow(260.0).has_point(position)
	if visible:
		queue_redraw()

# La ruta se pide por tramos y se repasa cada poco: si cae un puente, rodea.
func _rumbear(delta: float) -> void:
	velocidad = float(ficha.prisa) if _acosado > 0.0 else 1.0
	_rehace -= delta
	while not puntos.is_empty() and position.distance_to(puntos[0]) < 190.0:
		puntos.remove_at(0)
		_rehace = 0.0
	if puntos.is_empty():
		if not llego():
			parar()
		return
	if _rehace > 0.0:
		return
	if position.distance_to(puntos[0]) < 1500.0 and op.guia.despejado(position, puntos[0]):
		ir(PackedVector2Array([puntos[0]]), velocidad)
		_rehace = 3.0
		return
	var camino: PackedVector2Array = op.navega.camino(position, puntos[0])
	if not camino.is_empty():
		ir(camino, velocidad)
		_rehace = 4.0

func _ayudar(delta: float) -> void:
	_ruge -= delta
	if modelo == "municion":
		_tanda -= delta
		if _tanda > 0.0:
			return
		_tanda = MUNICION_CADA
		for t: Node2D in op.en_pie:
			if t.municion >= 0 and t.municion < t.municion_max and t.position.distance_to(position) <= AURA:
				t.municion = mini(t.municion_max, t.municion + op._tanda_municion(t))
				op.principal.sonido.sonar_apoyo_pos("municion_obus", position, op.tanque.position, -6.0, randf_range(0.97, 1.03))
	elif modelo == "logistica" and quieto():
		var trabaja := false
		for t: Node2D in op.en_pie:
			if t.integridad < t.maxima and t.position.distance_to(position) <= AURA:
				t.integridad = minf(t.maxima, t.integridad + REPARA * delta)
				op._parchar(t, REPARA * delta / maxf(1.0, float(t.maxima)))
				op._chispas_taller(t.position, delta)
				trabaja = true
		for u: Node2D in op.unidades.lista:
			if u != self and is_instance_valid(u) and u.bando == "aliado" and not u.caido and u.agoniza < 0.0 and u.vida < u.maxima and u.position.distance_to(position) <= AURA:
				u.vida = minf(u.maxima, u.vida + REPARA * delta)
				op._chispas_taller(u.position, delta)
				trabaja = true
		if trabaja and _ruge <= 0.0:
			_ruge = 2.9
			op.principal.sonido.sonar_apoyo_pos("taller_campana", position, op.tanque.position, -11.0)

func _cae() -> void:
	vida = 0.0
	caido = true
	visible = false
	var p := position
	# El casco calcinado se queda de cobertura baja y las rutas lo rodean.
	var resto: Dictionary = op.mundo._poner(tipo, p, rumbo)
	op.mundo._archivar(resto)
	op.guia.cerrar(resto)
	op.navega.repasar(resto)
	op.unidades.quitar.call_deferred(self)
	match modelo:
		"municion":
			caravana.cocer(p)
		"logistica":
			op.explotar(p, 90.0, 0.0, true, {}, Vector2.INF, 2, false, 150.0)
			caravana.derramar(p)
		_:
			op.explotar(p, 80.0, 0.0, true, {}, Vector2.INF, 2, false, 130.0)
			op.hogueras.prender(p, 30.0, 60.0)
	op.principal.sonido.sonar_apoyo_pos("fab500_impacto", p, op.tanque.position, 1.0 if modelo == "municion" else -6.0, 1.15)

func _draw() -> void:
	if caido:
		return
	var medio := Vector2(0.5, 0.5)
	_poner(ficha.arte, Vector2(5, 8), rumbo, ficha.largo, medio, Color(0, 0, 0, 0.5))
	_poner(ficha.arte, Vector2.ZERO, rumbo, ficha.largo, medio, Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if modelo == "municion" or modelo == "logistica" and quieto():
		Trazo.arco(self, Vector2.ZERO, AURA, 0.0, TAU, Color(0.85, 0.60, 0.22, 0.22), 2.0)
	if vida < maxima:
		draw_rect(Rect2(-30, -radio - 16.0, 60, 6), Color(0.06, 0.07, 0.08, 0.76))
		draw_rect(Rect2(-29, -radio - 15.0, 58.0 * clampf(vida / maxima, 0.0, 1.0), 4), Color(0.85, 0.60, 0.22, 0.92))
