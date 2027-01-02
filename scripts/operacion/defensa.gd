# Armas fijas aliadas (Edificios y Defensas v2.2): obús de 155 mm en foso y torreta ATGM / C-UAS
# montada sobre un búnker. Son unidades como las demás: el enemigo las ve, las fija y las destruye.
extends "res://scripts/operacion/unidad.gd"

const M := 25.6
const DATOS := {
	"obus": {"nombre": "OBÚS 155 MM", "arte": "fijos/foso_sacos", "largo": 170.4, "vida": 750.0, "vel": 0.0, "radio": 74.0, "clase": "artilleria", "luz": 0.0, "gira": 0.4363, "recarga": 6.5, "dano": 450.0, "salpica": 18.0 * M, "min": 20.0 * M, "max": 420.0 * M},
	"torreta": {"nombre": "TORRETA ATGM / C-UAS", "arte": "fijos/torreta_atgm", "largo": 125.8, "vida": 600.0, "vel": 0.0, "radio": 60.0, "clase": "cazacarros", "luz": 0.0, "gira": 1.1345, "recarga": 7.0, "dano": 420.0, "max": 160.0 * M, "aire": 90.0 * M}}

var modelo := ""
# El búnker que la sostiene: si cae, cae ella.
var base := {}
var _culata := 0.0
var _segundo := -1.0
var _barrido := randf() * TAU
var _corta := 0.0

func preparar_defensa(cual: String, donde: Vector2, giro: float, sobre: Dictionary = {}) -> void:
	modelo = cual
	tipo = "def_" + cual
	bando = "aliado"
	ficha = DATOS[cual].duplicate()
	nombre = str(ficha.nombre)
	position = donde
	puesto = donde
	rumbo = giro
	torre = giro
	radio = float(ficha.radio)
	vida = float(ficha.vida)
	maxima = vida
	blindaje = 0.10
	rama_ia = str(ficha.clase)
	base = sobre
	recarga = randf_range(1.0, 3.0)
	v = {"nombre": nombre, "vision": 900.0, "clase": rama_ia}
	libre.resize(180)
	libre.fill(600.0)
	z_index = 2 if not sobre.is_empty() else 0

func herida(dano: float) -> void:
	if not base.is_empty():
		# El impacto lo recibe el hormigón.
		op.danar_estructura(base, dano, position, false)
		return
	super(dano)

func avanzar(delta: float) -> void:
	if caido:
		return
	recarga = maxf(0.0, recarga - delta)
	_culata = lerpf(_culata, 0.0, 1.0 - exp(-4.0 * delta))
	if agoniza >= 0.0 or (not base.is_empty() and not bool(base.vivo)):
		agoniza -= delta
		if agoniza < 0.0:
			caido = true
			op.unidades.reventar(self)
		return
	_busca -= delta
	if _busca <= 0.0:
		_busca = randf_range(0.5, 0.8)
		_objetivo = _elegir()
	if _objetivo != null and (not is_instance_valid(_objetivo) or _objetivo.caido or _objetivo.agoniza >= 0.0):
		_objetivo = null
	var hacia: float = position.angle_to_point(_objetivo.position) if _objetivo != null else torre
	if modelo == "torreta" and _objetivo == null:
		# Sin blanco, el radar barre a 65°/s.
		hacia = torre + 1.0
	torre = rotate_toward(torre, hacia, float(ficha.gira) * delta)
	apunta = _objetivo.position if _objetivo != null else Vector2.INF
	if modelo == "obus":
		_obus(hacia)
	else:
		_torreta(hacia, delta)
	visible = op.vista.grow(260.0).has_point(position)
	if visible:
		queue_redraw()

func _elegir() -> Node2D:
	var mejor: Node2D = null
	var nota := INF
	for u: Node2D in op.unidades.lista:
		if u.bando != "enemigo" or u.caido or u.agoniza >= 0.0 or u.oculta:
			continue
		var d: float = position.distance_to(u.position)
		if u.ficha.has("vuela"):
			if modelo == "torreta" and d < float(ficha.aire):
				return u
			continue
		if d > float(ficha.max) or d < float(ficha.get("min", 0.0)) or d >= nota or op.unidades.en_humo(u.position):
			continue
		# BUG-14: el obús no tira si un edificio alto corta la parábola.
		if modelo == "obus" and not op.mundo.arco_libre(position, u.position):
			continue
		if modelo == "torreta" and not op.mundo.choque(_borde(u.position), u.position, 6.0).is_empty():
			continue
		nota = d
		mejor = u
	return mejor

# La línea de tiro empieza fuera del búnker que la sostiene.
func _borde(hacia: Vector2) -> Vector2:
	return position + position.direction_to(hacia) * (172.0 if not base.is_empty() else 60.0)

func _obus(hacia: float) -> void:
	if _objetivo == null or recarga > 0.0 or absf(angle_difference(torre, hacia)) > 0.03:
		return
	recarga = float(ficha.recarga)
	_culata = 1.0
	var boca: Vector2 = position + mira() * 130.0
	op.impactos.fogonazo(boca, torre, 120.0)
	op.horda.mortero(boca, _objetivo.position + _objetivo.impulso * 1.1 + Vector2.from_angle(randf() * TAU) * randf_range(0.0, 60.0), float(ficha.dano), float(ficha.salpica), "enemigo")
	op.principal.sonido.sonar_apoyo_pos("artilleria_155_disparo", position, op.tanque.position, 0.0, randf_range(0.97, 1.03))

func _torreta(hacia: float, delta: float) -> void:
	if _segundo >= 0.0:
		_segundo -= delta
		if _segundo < 0.0 and _objetivo != null:
			_misil(1)
	if _objetivo == null or absf(angle_difference(torre, hacia)) > 0.09:
		return
	if _objetivo.ficha.has("vuela"):
		# Interceptor: ráfagas cortas contra el WRAITH.
		_corta -= delta
		if _corta <= 0.0:
			_corta = 0.11
			op.unidades.rafaga(self, _borde(_objetivo.position), _objetivo.position, 46.0)
		return
	if recarga <= 0.0:
		recarga = float(ficha.recarga)
		_misil(0)
		_segundo = 0.45

func _misil(cual: int) -> void:
	var boca := _borde(_objetivo.position)
	var d := boca.direction_to(_objetivo.position)
	op._emitir_proyectil(self, {"dano": float(ficha.dano), "radio": 90.0, "penetracion": 8.0, "id": "aliado", "arma_tipo": "atgm", "curvo": false, "termobarico": false}, boca, d, boca.distance_to(_objetivo.position) + 40.0, false, "aliado", "HEAT", "atgm", cual)
	_culata = 1.0

func _draw() -> void:
	if caido:
		return
	var medio := Vector2(0.5, 0.5)
	if modelo == "obus":
		_poner(ficha.arte, Vector2.ZERO, rumbo, ficha.largo, medio, Color.WHITE)
		var c := Vector2(0.5 - 25.0 / 211.3, 0.5)
		var atras := mira() * -8.0 * _culata
		_poner("fijos/obus_155", atras + Vector2(7, 9), torre, 211.3, c, Color(0, 0, 0, 0.4))
		_poner("fijos/obus_155", atras, torre, 211.3, c, Color.WHITE)
	else:
		var c := Vector2(0.5 - 8.7 / 125.8, 0.5)
		_poner(ficha.arte, Vector2(9, 12), torre, ficha.largo, c, Color(0, 0, 0, 0.42))
		_poner(ficha.arte, mira() * -4.0 * _culata, torre, ficha.largo, c, Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if vida < maxima and base.is_empty():
		draw_rect(Rect2(-40, -radio - 22.0, 80, 6), Color(0.06, 0.07, 0.08, 0.76))
		draw_rect(Rect2(-39, -radio - 21.0, 78.0 * clampf(vida / maxima, 0.0, 1.0), 4), Color(0.85, 0.60, 0.22, 0.92))
