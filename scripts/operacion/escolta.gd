# Conduce y dispara un vehículo de la escuadra mientras tú llevas otro. Te sigue, reparte
# blancos contigo y te cubre sin que nadie se lo pida.
extends RefCounted

const Guia := preload("res://scripts/operacion/guia.gd")
# Una tripulación novata tarda más en disparar y apunta algo peor que tú.
const CALMA := 1.6
const PULSO := 0.05
# A quemarropa se aparta de lo que tenga encima. La artillería, bastante antes.
const AIRE := 190.0
const AIRE_ZAGA := 330.0
# Lo que se acerque a la artillería más que esto es asunto de todos.
const CORDON := 400.0
# La reversa es para maniobras cortas: pasado este tiempo da la vuelta y sigue de frente.
const REVERSA := 1.2
# A qué distancia de su camino apunta el morro.
const PASO := 150.0
# Oye a una partida escondida a esta parte de lo que ve: el explorador, antes que nadie.
const OIDO := 0.85
# Lo que se te echa encima por donde no miras, dentro de este radio, es asunto suyo.
const ESPALDA := 500.0
# Con menos vida que esto se resguarda detrás de ti, hasta que el taller lo recupere.
const HERIDO := 0.35
const SANO := 0.5

var op: Node
var t: Node2D
var mando := Vector2.ZERO
var dispara := false
# La artillería va en la zaga: detrás de ti, y dispara por encima a lo que ven los otros.
var zaga := false
# Lo que se le viene encima a la artillería: los demás se cruzan en medio y tiran ahí primero.
var cubre := Vector2.INF
# Lo que te llega por la espalda y le toca a él frenar.
var espalda := Vector2.INF
var resguarda := false
# Hacia dónde llevas mirando un rato: por un giro suelto de tu torreta no cambia de lado.
var _mirada := Vector2.ZERO
var _guia := Guia.new()
var _blanco := Vector2.INF
var _busca := 0.0
var _error := 0.0
var _espera := 0.0
var _alerta := 0.0
var _parado := true
var _lado := 1.0
var _cola := false
var _ancla := Vector2.ZERO
var _atasco := 0.0
var _zafa := 0.0
# Hacia dónde vas de verdad. Tu casco gira en un instante; la formación, no.
var _sentido := Vector2.ZERO
var _atras := 0.0
# Cuánto se desvía para no estrellarse, y cuándo vuelve a mirar por dónde va.
var _desvio := 0.0
var _mira := 0.0
var _frena := 1.0
# Lo sólido que tiene cerca, y por dónde vino: para salir de un rincón deshace su camino.
var _muros: Array[Dictionary] = []
var _pisadas := PackedVector2Array()
var _fallos := 0
# Por dónde pasaste: si se queda muy atrás, reaparece en tu rastro, fuera de la vista.
var _rastro := PackedVector2Array()

func _init(operacion: Node, vehiculo: Node2D) -> void:
	op = operacion
	t = vehiculo
	zaga = t.v.has("curvo")
	_guia.acompanar(op.guia)
	_sentido = op.tanque.frente()
	_mirada = op.tanque.mira()
	_lado = 1.0 if t.position.y >= op.tanque.position.y else -1.0

# A qué costado tuyo va; con dos delante, cada uno por su lado.
func al_costado(lado: float) -> void:
	_lado = lado
	_cola = false

# El tercero de la escolta: detrás de ti, mirando la espalda de todos.
func a_la_cola() -> void:
	_cola = true

func soltar() -> void:
	_guia.soltar()

func herido() -> void:
	_alerta = 4.0

func a_punto() -> bool:
	return _espera <= 0.0 and _blanco != Vector2.INF and t.position.distance_to(_blanco) < float(t.v.alcance) + 40.0 and t.alineada(t.punteria, 0.10)

func avanzar(delta: float) -> void:
	mando = Vector2.ZERO
	_alerta -= delta
	_mirada = _mirada.lerp(op.tanque.mira(), 1.0 - exp(-1.2 * delta))
	_anotar_rastro()
	if t.caido or op.escena:
		dispara = false
		return
	_seguir()
	_apuntar(delta)
	_resguardarse()
	if not op.motor_parado:
		_conducir(delta)

func _seguir() -> void:
	if t.position.distance_to(op.tanque.position) > 1700.0 and not op.vista.grow(150.0).has_point(t.position):
		_alcanzar()

func _anotar_rastro() -> void:
	var tu: Vector2 = op.tanque.position
	if _pisadas.is_empty() or _pisadas[-1].distance_to(t.position) > 40.0:
		_pisadas.append(t.position)
		if _pisadas.size() > 14:
			_pisadas.remove_at(0)
	if _rastro.is_empty() or _rastro[-1].distance_to(tu) > 90.0:
		_rastro.append(tu)
		if _rastro.size() > 40:
			_rastro.remove_at(0)

func _alcanzar() -> void:
	var ahora: float = t.position.distance_to(op.tanque.position)
	for i in range(_rastro.size() - 1, -1, -1):
		if not op.vista.grow(150.0).has_point(_rastro[i]) and op.tanque.position.distance_to(_rastro[i]) < ahora - 200.0:
			t.position = op.mundo.ajustar(_rastro[i], t.radio)
			t.marcha = 0.0
			t.impulso = Vector2.ZERO
			return

# --- Conducir ---

func _conducir(delta: float) -> void:
	var tu: Node2D = op.tanque
	var rapido := absf(tu.marcha)
	if rapido > 60.0:
		_sentido = _sentido.slerp(tu.frente() * signf(tu.marcha), 1.0 - exp(-1.8 * delta)).normalized()
	var destino := _puesto()
	var lejos := t.position.distance_to(destino)
	# Una vez en su sitio no se mueve por cada paso que das. La artillería, además, se
	# detiene a disparar: su cañón apenas gira y es el casco parado el que apunta.
	var tira: bool = zaga and dispara and t.position.distance_to(tu.position) < 760.0
	if tira or lejos < 70.0 and rapido < 60.0:
		_parado = true
	elif lejos > (130.0 if rapido > 60.0 else 230.0) or rapido > 90.0:
		# Sale contigo, sin esperar a que le saques ventaja.
		_parado = false
	# Un vehículo más lento que el tuyo tiene que poder alcanzarte.
	var falta := maxf(1.0, float(tu.v.velocidad) * 1.12 / float(t.v.velocidad))
	var atras := smoothstep(110.0, 340.0, lejos) * (falta - 1.0) + smoothstep(700.0, 1300.0, lejos) * 0.35
	t.prisa = 1.0 + atras
	var va := Vector2.ZERO
	if not _parado:
		# Cerca de su sitio copia tu paso: ni te embiste ni arranca y frena.
		var paso := clampf(lejos / 320.0, 0.30, 1.0)
		if lejos < 320.0 and (destino - t.position).dot(_sentido) > -60.0:
			paso = maxf(paso, minf(1.0, rapido / float(t.v.velocidad)))
		va = _camino(destino, delta) * paso
	var libre := va
	va = _ceder(_esquivar(va))
	_engranar(delta, va, va != libre)
	if va.length() < 0.25:
		_atasco = 0.0
		if _parado and not dispara and rapido < 60.0 and absf(angle_difference(t.rumbo, _sentido.angle())) > 0.45:
			# Parado, se encara hacia donde vas: así arranca de frente.
			t.de_frente = true
			mando = _sentido * 0.12
		return
	mando = _sortear(va.limit_length(1.0), delta)
	# Girar en el sitio no es estar atascado: dar media vuelta cuesta casi dos segundos.
	var cruzado := absf(angle_difference(t.rumbo + (PI if t.reversa else 0.0), mando.angle())) > 0.7
	_atasco += delta * (0.35 if cruzado else 1.0)
	if _atasco > 1.2:
		_atasco = 0.0
		if t.position.distance_to(_ancla) < 34.0:
			_fallos += 1
			_zafa = 1.0
			_lado = -_lado
			_desvio = 0.0
			_atras = 0.0
			t.de_frente = false
			if _fallos > 2 and not op.vista.grow(150.0).has_point(t.position):
				_alcanzar()
				_fallos = 0
		else:
			_fallos = 0
		_ancla = t.position
	_zafa -= delta
	if _zafa > 0.0:
		mando = _deshacer()

# Vuelve por donde vino, marcha atrás. Si ya lo intentó, prueba el hueco más abierto.
func _deshacer() -> Vector2:
	if _fallos % 2 == 1:
		for i in range(_pisadas.size() - 1, -1, -1):
			var hacia := _pisadas[i] - t.position
			if hacia.length() > 110.0:
				if _limpio(hacia.normalized(), 90.0):
					return hacia.normalized()
				break
	var mejor: Vector2 = -t.frente()
	var largo := 0.0
	for i in 12:
		var d := Vector2.from_angle(t.rumbo + PI + TAU * i / 12.0 * _lado)
		for hasta: float in [80.0, 160.0, 260.0]:
			if hasta > largo and _limpio(d, hasta):
				largo = hasta
				mejor = d
	return mejor

# De frente siempre, salvo para retirarse de lo que tiene delante, zafarse o recolocarse un poco.
func _engranar(delta: float, va: Vector2, huye: bool) -> void:
	_atras = _atras + delta if t.reversa and absf(t.marcha) > 20.0 else maxf(0.0, _atras - delta * 0.5)
	var corta := huye or _zafa > 0.0
	t.de_frente = not corta or _atras > REVERSA or va == Vector2.ZERO

# Mira por dónde va a pasar y elige el desvío más pequeño que no acaba en choque.
func _sortear(va: Vector2, delta: float) -> Vector2:
	_mira -= delta
	if _mira <= 0.0:
		_mira = 0.12
		_ver_muros()
		var hasta: float = t.radio + 60.0 + absf(t.marcha) * 0.55
		var antes := _desvio
		_desvio = 0.0
		_frena = 0.5
		# Mejor por el lado que ya llevaba: si cambia de idea a cada paso, gira en el sitio.
		var lado := signf(antes) if antes != 0.0 else _lado
		for ronda in 2:
			for giro: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.1, -1.1, 1.5, -1.5]:
				var prueba: float = giro * lado
				# Si no hay salida limpia, un coche o un árbol se aplastan.
				if _pasa(va.normalized().rotated(prueba), hasta if ronda == 0 else hasta * 0.6, ronda == 1):
					_desvio = prueba
					_frena = 1.0
					break
			if _frena == 1.0:
				break
		# Entre dos salidas parecidas se queda con la que ya había empezado.
		if antes != 0.0 and antes != _desvio and absf(antes) - absf(_desvio) < 0.45 and _pasa(va.normalized().rotated(antes), hasta, false):
			_desvio = antes
			_frena = 1.0
	# Sin salida limpia va a media marcha.
	return va.rotated(_desvio) * _frena

func _ver_muros() -> void:
	_muros.clear()
	for o: Dictionary in op.mundo.cercanos(t.position, 420.0):
		if o.vivo and o.solido and not op.mundo.es(o, "a"):
			_muros.append(o)

# Si el casco cabe de verdad por ahí. La cuadrícula de rutas es gruesa y deja rozar las esquinas.
func _limpio(d: Vector2, hasta: float) -> bool:
	for i in range(1, ceili(hasta / 28.0) + 1):
		var p: Vector2 = t.position + d * minf(hasta, i * 28.0)
		for o in _muros:
			if op.mundo.toca(o, p, t.radio - 5.0):
				return false
		if op.mundo.en_hoyo(p, t.radio):
			return false
	return true

func _pasa(d: Vector2, hasta: float, aplasta: bool) -> bool:
	if not _limpio(d, hasta):
		return false
	for o: Node2D in op.escuadra:
		if o == t:
			continue
		# Dónde estará el otro dentro de un momento, no dónde está.
		var suyo: Vector2 = o.position + o.impulso * 0.35 - t.position
		var frente := suyo.dot(d)
		if frente > 0.0 and frente < hasta + o.radio and absf(suyo.dot(d.orthogonal())) < t.radio + o.radio + 14.0:
			return false
	if aplasta:
		return true
	for o: Dictionary in op.mundo.cercanos(t.position + d * hasta * 0.6, 260.0):
		if o.vivo and o.solido and op.mundo.es(o, "a") and op.mundo.toca(o, t.position + d * hasta * 0.6, t.radio):
			return false
	return true

# Dónde debería estar.
func _puesto() -> Vector2:
	var tu: Node2D = op.tanque
	if zaga:
		return _retaguardia()
	if resguarda:
		return _abrigo()
	if cubre != Vector2.INF:
		var suya: Node2D = _artilleria()
		if suya != null and suya.position.distance_to(tu.position) < 900.0:
			var cruce: Vector2 = suya.position + (cubre - suya.position).normalized() * 180.0
			if _guia.libre(cruce):
				return cruce
	if espalda != Vector2.INF and t.position.distance_to(tu.position) < 700.0:
		# Se cruza entre tú y lo que te viene por detrás.
		var paso: Vector2 = tu.position + (espalda - tu.position).normalized() * 190.0
		if _guia.libre(paso) and _guia.despejado(tu.position, paso):
			return paso
	if t.position.distance_to(tu.position) > 480.0:
		# Rezagado, no busca un costado: viene por donde tú pasaste.
		return _huella(200.0)
	# Si la artillería la llevas tú, van delante.
	var fondo := 210.0 if tu.v.has("curvo") else -150.0
	# En formación, detrás y a un lado; si ahí hay un muro, prueba el otro y luego tu espalda.
	if _cola:
		var atras: Vector2 = tu.position + Vector2(-330.0, 0.0).rotated(_sentido.angle())
		if _guia.libre(atras) and _guia.despejado(tu.position, atras):
			return atras
	for lado: float in [_lado, -_lado]:
		var puesto: Vector2 = tu.position + Vector2(fondo, 170.0 * lado).rotated(_sentido.angle())
		if _guia.libre(puesto) and _guia.despejado(tu.position, puesto):
			return puesto
	return _huella(200.0)

# Por donde ya pasaste: es lo más parecido a un sitio seguro.
func _retaguardia() -> Vector2:
	return _huella(300.0)

func _huella(minimo: float) -> Vector2:
	var tu: Node2D = op.tanque
	for i in range(_rastro.size() - 1, -1, -1):
		var lejos: float = _rastro[i].distance_to(tu.position)
		if lejos > minimo and lejos < 700.0:
			return _rastro[i]
	return tu.position - _sentido * minimo

# Malherido: tu casco queda entre él y lo que más aprieta. Desde ahí sigue disparando.
func _abrigo() -> Vector2:
	var tu: Node2D = op.tanque
	var viene: Vector2 = op.marea.sector(tu.position, 700.0, tu.mira(), true)
	var lejos: Vector2 = (tu.position - viene).normalized() if viene != Vector2.INF else -tu.mira()
	for giro: float in [0.0, 0.6 * _lado, -0.6 * _lado]:
		var puesto: Vector2 = tu.position + lejos.rotated(giro) * 210.0
		if _guia.libre(puesto) and _guia.despejado(tu.position, puesto):
			return puesto
	return _huella(200.0)

func _resguardarse() -> void:
	var queda: float = t.integridad / t.maxima
	if resguarda:
		resguarda = queda < SANO
	elif queda < HERIDO:
		resguarda = true
		op.voces.decir("herido", "El %s está malherido. Se cubre detrás de usted." % _apodo())

# Por radio, el nombre corto: «Easy Eight» no se dice con la horda encima.
func _apodo() -> String:
	return str(t.v.nombre).get_slice(" ", 0)

# Otro aliado que no sea la artillería, si lo hay.
func _pareja() -> Node2D:
	for o: Node2D in op.en_pie:
		if o != t and o != op.tanque and not o.v.has("curvo"):
			return o
	return null

# Lo que te viene por detrás del cañón. Entre dos aliados, cada uno responde por su costado.
func _vigilar_espalda() -> Vector2:
	var tu: Node2D = op.tanque
	if zaga or resguarda:
		return Vector2.INF
	var viene: Vector2 = op.marea.sector(tu.position, ESPALDA, -_mirada.normalized(), true)
	if viene == Vector2.INF:
		return viene
	var hacia: Vector2 = (viene - tu.position).normalized()
	if hacia.dot(_mirada) > -0.15:
		return Vector2.INF
	var otro := _pareja()
	if otro != null and not otro.escolta.resguarda and otro.position.distance_to(viene) < t.position.distance_to(viene):
		return Vector2.INF
	return viene

# A qué apuntan los demás cañones, y tú el primero.
func _ajenos() -> PackedVector2Array:
	var lista := PackedVector2Array()
	for o: Node2D in op.en_pie:
		if o == op.tanque:
			if op.sin_apuntar < 2.0:
				lista.append(o.position + op.punteria)
		elif o != t and o.escolta.dispara:
			lista.append(o.escolta._blanco)
	return lista

# Sin blanco, cada torreta vigila lo que las otras no miran. Si algo acecha cerca, mira ahí.
func _guardia() -> Vector2:
	if zaga:
		return op.tanque.punteria if op.sin_apuntar < 2.0 else t.frente() * 420.0
	var acecha: Vector2 = op.manadas.caza.acecho()
	if acecha != Vector2.INF and t.position.distance_to(acecha) < float(t.v.vision) * OIDO:
		op.voces.decir("acecho", "El %s oye algo %s. Vaya con cuidado." % [_apodo(), op.voces.hacia(acecha)], acecha)
		return acecha - t.position
	return op.tanque.mira().rotated((1.7 if _pareja() != null else 2.3) * _lado) * 420.0

# La artillería de la escuadra, si la lleva otro.
func _artilleria() -> Node2D:
	for o: Node2D in op.en_pie:
		if o != t and o.v.has("curvo"):
			return o
	return null

# Lo que más la aprieta: un Coloso que va a por ella o la horda que ya la alcanza.
func _acoso() -> Vector2:
	var suya := _artilleria()
	if suya == null:
		return Vector2.INF
	for c: Dictionary in op.colosos.lista:
		if c.presa == suya and c.fase != "acecha" and c.p.distance_to(suya.position) < CORDON * 2.0:
			return c.p
	return op.marea.sector(suya.position, CORDON, (t.position - suya.position).normalized(), true)

func _camino(destino: Vector2, delta: float) -> Vector2:
	var recto := destino - t.position
	if recto.length() < 900.0 and _guia.libre(t.position) and _guia.despejado(t.position, destino) and _limpio(recto.normalized(), minf(recto.length(), 330.0)):
		return recto.normalized()
	_guia.avanzar(delta, t.position, destino)
	# Apunta al punto más lejano de la ruta al que llega sin cortar la esquina.
	for lejos: float in [PASO * 1.5, PASO, PASO * 0.7, PASO * 0.45]:
		var paso: Array = _guia.punto(lejos)
		if not paso.is_empty():
			var hacia: Vector2 = paso[0] - t.position
			if _limpio(hacia.normalized(), hacia.length()):
				return hacia.normalized()
	# Pegado a un muro: primero se despega hacia la calle.
	var calle := _guia.calle(t.position)
	if calle != Vector2.INF and calle.distance_to(t.position) > 12.0:
		return (calle - t.position).normalized()
	var paso: Array = _guia.punto(PASO)
	return ((paso[0] if not paso.is_empty() else destino) - t.position).normalized()

# Si usted viene hacia él, le abre paso por el lado que ya tiene más cerca.
func _ceder(va: Vector2) -> Vector2:
	var tu: Node2D = op.tanque
	if tu == t or absf(tu.marcha) < 12.0:
		return va
	var rumbo: Vector2 = tu.frente() * signf(tu.marcha)
	var hueco: Vector2 = t.position - tu.position
	var delante := hueco.dot(rumbo)
	var fuera := hueco.dot(rumbo.orthogonal())
	if delante < 0.0 or delante > 330.0 or absf(fuera) > t.radio + tu.radio + 14.0:
		return va
	var lado := 1.0 if fuera >= 0.0 else -1.0
	if not _guia.libre(t.position + rumbo.orthogonal() * lado * 120.0):
		return rumbo
	return (rumbo.orthogonal() * lado + rumbo * 0.7).normalized()

func _esquivar(va: Vector2) -> Vector2:
	for c: Dictionary in op.colosos.lista:
		var hueco: Vector2 = t.position - c.p
		if c.presa == t and (c.fase == "anuncia" or c.fase == "embiste" or c.fase == "salta") and hueco.length() < 760.0:
			# Embiste en línea recta: se quita de la línea por el lado más corto.
			var linea := Vector2.from_angle(c.g)
			var fuera := linea.orthogonal() * (1.0 if hueco.dot(linea.orthogonal()) >= 0.0 else -1.0)
			return fuera
		if hueco.length() < 260.0:
			va += hueco.normalized() * 1.2
	# A cielo abierto un tanque pisa la horda y sigue: solo se aparta la artillería.
	var encima: Vector2 = Vector2.INF if op.abierto and not zaga else op.marea.cercana(t.position, AIRE_ZAGA if zaga else AIRE)
	if encima != Vector2.INF:
		var huye: Vector2 = (t.position - encima).normalized()
		# Se retira hacia ti, no hacia lo oscuro.
		va += (huye + (op.tanque.position - t.position).normalized() * 0.5) * 0.9
	return va

# --- Disparar ---

func _apuntar(delta: float) -> void:
	_espera -= delta
	_busca -= delta
	if _busca <= 0.0:
		_busca = 0.22
		_blanco = _elegir()
		_error = randf_range(-PULSO, PULSO) * (0.4 if op.abierto else 1.0)
	dispara = _blanco != Vector2.INF
	if t.recarga > 0.0:
		_espera = float(t.v.recarga) * (0.03 if op.abierto else CALMA - 1.0)
	var quiere := _guardia()
	if op.motor_parado and not dispara:
		# Apagados, cada uno vigila su lado.
		quiere = _sentido.rotated(PI if zaga else PI / 2.0 * _lado) * 420.0
	if dispara:
		quiere = (_blanco - t.position).rotated(_error).limit_length(float(t.v.alcance))
	if quiere.length() > 1.0:
		t.punteria = quiere.normalized() * maxf(quiere.length(), 90.0)

# Calla hasta que tú abres fuego, lo atacan o la horda ya viene.
func _permiso() -> bool:
	return op.abierto or _alerta > 0.0 or op.tiempo - op.ultimo_tiro < 4.0

func _elegir() -> Vector2:
	var maximo := float(t.v.alcance)
	if op.motor_parado:
		maximo = 240.0
	var libre := _permiso()
	if op.motor_parado and not libre:
		# A oscuras nadie delata a la escuadra: solo responde si ya abriste fuego o lo muerden.
		return Vector2.INF
	cubre = Vector2.INF if zaga or resguarda else _acoso()
	espalda = _vigilar_espalda()
	if cubre != Vector2.INF and _a_tiro(cubre, maximo):
		return cubre
	var encima: Vector2 = op.marea.sector(t.position, minf(maximo, 210.0), t.mira(), true)
	if encima != Vector2.INF:
		return encima
	if espalda != Vector2.INF and _a_tiro(espalda, maximo):
		op.voces.decir("espalda", "¡A su espalda! El %s los frena." % _apodo(), espalda)
		return espalda
	var ajenos := _ajenos()
	var maquina: Node2D = _de_la_horda(maximo)
	if maquina != null:
		return maquina.position
	for c: Dictionary in op.colosos.lista:
		if (libre or c.presa == t or c.fase != "acecha") and _a_tiro(c.p, maximo) and op.atmosfera.ve(c.p) and _me_toca(c, ajenos):
			return c.p
	var monton: Vector2 = op.marea.sector(t.position, maximo, t.mira(), true, ajenos)
	if monton != Vector2.INF and _a_tiro(monton, maximo):
		return monton
	if libre:
		for g: Dictionary in op.grietas(0):
			if _a_tiro(g.p, maximo):
				return g.p
	return Vector2.INF

# A un Coloso que ya tiene un cañón encima, los livianos solo se suman si la horda no aprieta.
func _me_toca(c: Dictionary, ajenos: PackedVector2Array) -> bool:
	if c.presa == t or int(t.v.penetracion) >= 3 or op.marea.cercana(op.tanque.position, 420.0) == Vector2.INF:
		return true
	for ajeno in ajenos:
		if ajeno.distance_to(c.p) < 200.0:
			return false
	return true

func _a_tiro(p: Vector2, maximo: float) -> bool:
	if t.position.distance_to(p) >= maximo:
		return false
	# El obús pasa por encima de los muros: le basta con que otro lo vea.
	return op.atmosfera.a_la_vista(p) if zaga else op.atmosfera.alumbra(p, t) > 0

# La máquina de La Horda más peligrosa a la vista. Entre dos parecidas, la que nadie está batiendo.
func _de_la_horda(maximo: float) -> Node2D:
	if not op.abierto:
		return null
	var mejor: Node2D = null
	var nota := INF
	for u: Node2D in op.unidades.lista:
		if u.bando != "enemigo" or u.caido or u.agoniza >= 0.0 or u.oculta:
			continue
		if u.ficha.has("vuela") and not str(t.v.get("arma_tipo", "canon")) in ["autocanon", "atgm"]:
			continue
		var d: float = t.position.distance_to(u.position)
		if d >= maximo:
			continue
		# Lo que ya te tiene fijado a ti o a él va primero.
		if u._objetivo == op.tanque or u._objetivo == t:
			d *= 0.6
		for otro: Node2D in op.aliados():
			if otro != t and otro.escolta != null and otro.escolta._blanco.distance_squared_to(u.position) < 3600.0:
				d *= 1.35
		if d >= nota or op.unidades.en_humo(u.position):
			continue
		if not zaga and not op.mundo.choque(t.position, u.position, 8.0).is_empty():
			continue
		if zaga and not op.mundo.arco_libre(t.position, u.position):
			continue
		nota = d
		mejor = u
	return mejor
