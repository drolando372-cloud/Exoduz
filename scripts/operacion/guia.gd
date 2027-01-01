# Camino hasta un lugar rodeando muros y edificios, con ancho para un vehículo.
extends RefCounted

const Rutas := preload("res://scripts/operacion/rutas.gd")

class Ciego:
	extends Node
	func sin_muros(_p: Vector2, _quien: Node2D) -> bool:
		return false

var senda := PackedVector2Array()
var largo := 0.0
var _campo := Rutas.new()
var _ciego := Ciego.new()
var _destino := Vector2.INF
var _calculando := false
var _adelantado := false
var _sobra := 0
var _reloj := 0.0
var _mundo: Node2D

func preparar(mundo: Node2D) -> void:
	_mundo = mundo
	_campo.margen = 46.0
	_campo.para_tanque = true
	_campo.alcance = 900
	_campo.por_cuadro = 340
	_campo.preparar(mundo)

# La de un aliado: usa el plano de la guía principal y solo mira cerca de su destino.
func acompanar(otra: RefCounted) -> void:
	_mundo = otra._mundo
	_campo.alcance = 46
	_campo.por_cuadro = 220
	_campo.compartir(otra._campo)

func despejado(a: Vector2, b: Vector2) -> bool:
	return _campo.despejado(a, b)

func libre(p: Vector2) -> bool:
	return _campo.libre(p)

# El hueco con ruta más cercano a un punto pegado a un muro.
func calle(p: Vector2) -> Vector2:
	return _campo.cercana_con_ruta(p)

func soltar() -> void:
	_ciego.free()

# Algo que cerraba el paso cayó: se quita del plano y se busca de nuevo.
func abrir(o: Dictionary) -> void:
	_campo.pintar(_mundo, o, -1)
	_destino = Vector2.INF

# Y al revés: por aquí ya no se busca paso.
func cerrar(o: Dictionary) -> void:
	_campo.pintar(_mundo, o, 1)
	_destino = Vector2.INF

func avanzar(delta: float, desde: Vector2, meta: Vector2) -> void:
	# Sin destino no hay flecha ni línea en el mapa.
	if meta == Vector2.ZERO:
		senda = PackedVector2Array()
		largo = 0.0
		_destino = Vector2.INF
		return
	# A la vista y cerca no hace falta plano: si el destino se mueve, el plano llega tarde.
	if desde.distance_to(meta) < 2400.0 and _campo.despejado(desde, meta):
		senda = PackedVector2Array([desde, meta])
		largo = desde.distance_to(meta)
		return
	if meta.distance_to(_destino) > 90.0 and (not _calculando or _adelantado):
		# Mientras se busca, derecho: la senda vieja llevaría a otra parte.
		if meta.distance_to(_destino) > 900.0:
			senda = PackedVector2Array([desde, meta])
			largo = desde.distance_to(meta)
			_reloj = 0.3
		_destino = meta
		_calculando = true
		_adelantado = false
		_campo.empezar(meta)
	if _calculando:
		# Se calcula desde el destino hasta pasar un poco del tanque y ahí se para: el resto del mapa
		# no hace falta. Si el tanque se sale de lo calculado, sigue desde donde quedó.
		if _adelantado and _sobra <= 0 and not _campo.conoce(desde):
			_adelantado = false
		if not _adelantado or _sobra > 0:
			_campo.por_cuadro = 340 if _adelantado else 1100
			_calculando = not _campo.repartir(_ciego)
			if _calculando and _adelantado:
				_sobra -= 1
				if _sobra == 0:
					_campo.publicar()
			elif _calculando and _campo.adelantar(desde):
				_adelantado = true
				_sobra = 90
	_reloj -= delta
	if _reloj <= 0.0:
		_reloj = 0.22
		_trazar(desde, meta)

func _trazar(desde: Vector2, meta: Vector2) -> void:
	var pasos := PackedVector2Array([desde])
	var p := _campo.cercana_con_ruta(desde)
	if p != Vector2.INF:
		for i in 700:
			if p.distance_to(meta) < 75.0:
				break
			var r := _campo.rumbo(p, Vector2.ZERO)
			if r == Vector2.ZERO:
				break
			# Del centro de una celda al centro de la siguiente.
			p += Vector2(signf(roundf(r.x)), signf(roundf(r.y))) * Rutas.CELDA
			pasos.append(p)
	pasos.append(meta)
	# Tensa la cuerda: solo quedan las esquinas de verdad.
	senda = PackedVector2Array([desde])
	largo = 0.0
	var i := 0
	while i < pasos.size() - 1:
		var j := mini(i + 26, pasos.size() - 1)
		while j > i + 1 and not _campo.despejado(pasos[i], pasos[j]):
			j -= 1 if j - i < 7 else 3
		j = maxi(j, i + 1)
		largo += pasos[i].distance_to(pasos[j])
		senda.append(pasos[j])
		i = j
	# Si el primer nodo queda detrás del tanque al salir de una celda bloqueada, se descarta.
	while senda.size() >= 3 and (senda[2] - senda[0]).dot(senda[1] - senda[0]) < 0.0:
		senda.remove_at(1)
	if senda.size() >= 2 and senda[0].distance_to(meta) > 120.0 and (meta - senda[0]).dot(senda[1] - senda[0]) < -0.5 * senda[0].distance_to(senda[1]) * senda[0].distance_to(meta) and _campo.despejado(senda[0], meta):
		senda = PackedVector2Array([senda[0], meta])
		largo = senda[0].distance_to(meta)

# Punto de la senda a cierta distancia del tanque, con su dirección.
func punto(lejos: float) -> Array:
	var resta := lejos
	for i in range(1, senda.size()):
		var tramo := senda[i - 1].distance_to(senda[i])
		if resta <= tramo and tramo > 0.1:
			return [senda[i - 1].lerp(senda[i], resta / tramo), (senda[i] - senda[i - 1]) / tramo]
		resta -= tramo
	return []
