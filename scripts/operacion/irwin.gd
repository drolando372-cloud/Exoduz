# Misión 1, «La noche más larga»: de las dos de la mañana a las siete y media, de un solo
# recorrido. Se maneja del museo a Goldstone sin traslados; cada parte se guarda al empezar y,
# al retomarla, se arma sola en su sitio.
extends "res://scripts/operacion/mision.gd"

const Guia := preload("res://scripts/operacion/guia.gd")
const NORTE := -PI / 2.0
# El Cerco se conoce con tanques sin mejorar.
const CERCO_PRIMERA_VEZ := 0.85
const ALMACEN := Rect2(1530, 1270, 80, 48)
const VIGAS := [1541.0, 1552.5, 1564.0, 1575.5, 1587.0, 1598.5]
const CLARABOYAS := [Vector2(1558, 1293), Vector2(1581, 1302), Vector2(1581, 1284)]
const CAJAS := 12
# Dentro de la base del este: entre el hospital de campaña y el patio de blindados.
const CRUCE := Vector2(1926, 860)
const FORMAN := [[1913, 850, -2.5], [1938, 849, -0.7], [1945, 867, 0.4], [1927, 878, 1.57], [1908, 870, 2.7]]
# Casas con familias, en la calle del sur: puerta y cuántos.
const CASAS := [[576, 860, 5], [612, 877, 6], [640, 860, 5], [656, 877, 5], [676, 860, 6], [738, 860, 5], [752, 877, 5], [770, 860, 6]]
const CASA_TINA := Vector2(699, 855)
const PLAZA := Vector2(690, 705)
const LAGO := Vector2(880, 1400)
const ANTENA := Vector2(300, 200)
# Las grietas del camino, por su grupo en data/irwin.json.
const ENTRADA := 11
const ESTE := 12
const CARRETERA := 13
const SECTOR := [14, 15, 16]
const LAGUNA := 17
const CAZAN := [18, 19, 20]

var _boca := {}
var _camiones: Array[Node2D] = []
var _tanques: Array[Node2D] = []
var _tropa: Array[Node2D] = []
# Lo que hay que cuidar: {nombre, p, r, vida, total, cae: qué se lee si se pierde}
var _cuida := {}
var _muerde := 0.0
# Rastreadores agarrados a las vigas del almacén, y los que pasan por encima de las claraboyas.
var _techo: Array[Dictionary] = []
var _pasan: Array[Dictionary] = []
var _claraboyas := 0.0
var _lona: Node2D
var _obuses: Array[Dictionary] = []
var _persianas: Array[Dictionary] = []
# Quién lleva una caja en las manos y cuántas van.
var _llevan: Array[Node2D] = []
var _cajas := 0
# El Cerco: en qué tercio va y cuánto le queda de respiro.
var _fase := 3
var _aguanta := 0.0
var ruiz := 3
var _primera := true
# Cuenta de escenas: lo que quedó corriendo de una anterior se calla.
var _acto := 0
# Camiones que cayeron con familias a bordo.
var perdidos := 0
# Grietas cuyo aviso de radio ya se emitió (evita repetir tarjetas de Wilk).
var _anunciadas := {}
# Grieta dinámica abierta dentro del almacén durante la emboscada.
var _grieta_almacen := {}
# Ruta fija para escolta de convoy (lenta, frena ante grietas abiertas).
var _fijo_ruta := PackedVector2Array()
var _fijo_frenado := false
# Solo para las pruebas: combates breves, para repasar las escenas.
var _corto := OS.get_cmdline_user_args().has("--corto")

func empezar(_desde_puesto: bool) -> void:
	dureza = 0.55
	op.tablero.marcados = true
	_boca = _grieta(2)
	if not _boca.is_empty() and not Misiones.superada(op.principal.datos, op.principal.mision):
		_boca.total = float(_boca.total) * CERCO_PRIMERA_VEZ
		_boca.vida = _boca.total
	for o: Dictionary in op.mundo.objetos:
		if o.tipo == "fi_persiana" and ALMACEN.grow(4.0).has_point(o.p / 25.6):
			_persianas.append(o)
	fuerte(true)
	limpiar(2028, 1238, 2186, 1360, ["fi_josue", "fi_roca", "fi_cactus", "fi_pena", "fi_tanque_abierto"])
	cielo_abierto()
	_lona = Node2D.new()
	_lona.z_index = 40
	_lona.draw.connect(_dibujar_techo)
	op.tanque.get_parent().add_child(_lona)
	_preparar_mapa()
	if OS.get_cmdline_user_args().has("--recorrido"):
		_recorrer()
		return
	var etapa := clampi(int(guardado("etapa", 1)), 1, 9)
	if etapa > 1 and int(guardado("v", 0)) == 0:
		# Partidas de la versión anterior, que tenía ocho partes.
		etapa = [1, 1, 2, 3, 5, 5, 7, 8, 9][clampi(etapa, 0, 8)]
	_historia(etapa)

func _historia(etapa: int) -> void:
	for i in range(etapa, 10):
		if op.terminado:
			return
		var sigue := i > etapa
		if sigue:
			op.guardar_punto({"etapa": i, "v": 12, "perdidos": perdidos})
		else:
			perdidos = int(guardado("perdidos", 0))
		match i:
			1: await _almacen()
			2: await _los_cinco(sigue)
			3: await _el_sector(sigue)
			4: await _familias(sigue)
			5: await _helicopteros(sigue)
			6: await _escape(sigue)
			7: await _el_cerco(sigue)
			8: await _goldstone(sigue)
			9: await _de_vuelta()
	# Cada camión con familias que se perdió se nota en el premio.
	premio = 1.0 - 0.12 * perdidos
	op.ganar()

func trecho() -> float:
	return clampf(1.0 - op.tanque.position.x / op.mundo.largo, 0.05, 0.9)

func parte() -> String:
	return "" if perdidos == 0 else (" Se perdió un camión con familias." if perdidos == 1 else " Se perdieron %d camiones con familias." % perdidos)

func cuentas() -> Array:
	return [["retrato_nora", "Civiles a salvo", "%d de 43" % (43 - 14 * perdidos)]]

func jefe() -> Dictionary:
	if cerco and _boca.vivo:
		var dedos := _dedos.filter(func(f: Dictionary) -> bool: return not f.roto).size()
		return {"nombre": "EL CERCO" if dedos == 0 else "EL CERCO · ROMPA LOS DEDOS: %d" % dedos, "parte": float(_boca.vida) / float(_boca.total), "cortes": [1.0 / 3.0, 2.0 / 3.0]}
	if not _cuida.is_empty():
		return {"nombre": _cuida.nombre, "parte": float(_cuida.vida) / float(_cuida.total), "cortes": []}
	return super()

# Lo que hay por el camino para quien se desvíe: talleres, garajes abiertos y lo que guardan.
func _preparar_mapa() -> void:
	for o: Dictionary in op.mundo.objetos:
		# Todo lo que tiene techo y se puede pisar está abierto hacia la calle.
		if o.tipo == "fi_porton_cerrado" and o.p.x < 2000.0 * 25.6 and o.p.y > 500.0 * 25.6:
			op.alturas.quitar(o)
			op.mundo.marcar("marca_entrada", o.p + Vector2(0, 90), 190.0, true, 0.0)
	for q: Array in [[1731, 916], [833, 551]]:
		var t: Dictionary = op.mundo._poner("estacion", m(q[0], q[1]), 0.0)
		t["reserva"] = 0.6
		t.solido = false
		t["dentro"] = true
		op.especiales.append(t)
		op.mundo.cruz(t.p)
		op.mundo.marcar("marca_entrada", t.p + Vector2(0, 120), 190.0, true, 0.0)
	# El hospital del museo y su taller también enseñan por dónde se entra.
	for q: Vector2 in [m(2090, 1307), m(2160, 1299)]:
		op.mundo.marcar("marca_entrada", q + Vector2(0, 90), 190.0, true, 0.0)
	# Marca también las entradas transitables del almacén.
	for o in _persianas:
		op.mundo.marcar("marca_entrada", o.p + Vector2(85.0 if o.p.x > 1570.0 * 25.6 else -85.0, 0.0), 190.0, true, 0.0)
	# La casa de Tina aguanta todo: sin ella no hay escena.
	for o: Dictionary in op.mundo.cercanos(m(CASA_TINA.x, CASA_TINA.y), 420.0):
		if str(o.tipo).begins_with("fi_casa") and o.p.distance_to(m(CASA_TINA.x, CASA_TINA.y)) < 330.0:
			o.vida = INF
	# Un galpón de verdad al borde de la ciudad: la grieta 15 está adentro.
	limpiar(855, 598, 902, 626, ["fi_"])
	op.alturas.caja("edi_taller", m(878, 610), 33.3 * 25.6, Rect2(20, 0, 764, 262), 125.0, "", Rect2(24, 262, 756, 36), true)
	op.alturas.cajas[-1]["asoma"] = 460.0
	for g: int in [ENTRADA, ESTE, CARRETERA, 14, 16, LAGUNA, 18, 19, 20]:
		var p: Vector2 = _grieta(g).p / 25.6
		limpiar(p.x - 9, p.y - 9, p.x + 9, p.y + 9, ["coche", "fi_"])
	for dato: Array in [["chatarra", 1552, 1304, 40], ["chatarra", 1586, 1282, 40], ["chatarra", 1836, 1330, 45], ["chatarra", 1702, 914, 60], ["aleacion", 1757, 914, 2], ["chatarra", 1735, 905, 50], ["chatarra", 1966, 780, 60], ["aleacion", 1974, 777, 2], ["chatarra", 838, 547, 45], ["aleacion", 560, 640, 2], ["chatarra", 520, 700, 45], ["chatarra", 800, 700, 45], ["chatarra", 878, 604, 60], ["chatarra", 1500, 720, 45], ["aleacion", 300, 420, 2]]:
		op.hallazgos.poner(dato[0], op.mundo.ajustar(m(dato[1], dato[2]), 70.0), dato[3], "")
	for id: String in Libreta.PIEZAS:
		op.hallazgos.poner("pagina", op.mundo.ajustar(m(Libreta.PIEZAS[id][0], Libreta.PIEZAS[id][1]), 70.0), 0, id)

# --- Herramientas de esta noche ---

func _grieta(grupo: int) -> Dictionary:
	for o: Dictionary in op.especiales:
		if o.tipo == "grieta" and o.grupo == grupo:
			return o
	return {}

# Solo para retomar o cambiar de escena: fundido a negro, todo limpio y la escuadra en su sitio.
func _abre(titulo: String, donde: Vector2, rumbo: float, noche: float, amanece: bool = false) -> void:
	_nueva_escena()
	op.cine(true)
	if _primera:
		# En el primer arranque la pantalla de carga ya hizo la transición; no tapamos a negro aquí.
		op.pantalla._tapa = 0.0
		op.pantalla._tapa_va = 0.0
		op.pantalla._tapa_dura = 0.01
	else:
		op.pantalla.fundir(true, 0.7)
		await espera(0.9)
	if op.terminado:
		return
	var era_primera := _primera
	_primera = false
	op.tablero.salta_todo = false
	op.pantalla.cerrar()
	op.pantalla.telefono = {}
	op.unidades.limpiar()
	vaciar()
	op.colosos.lista.clear()
	if op.trepadores != null:
		op.trepadores.lista.clear()
	_techo.clear()
	_camiones.clear()
	_tanques.clear()
	_tropa.clear()
	_columna.clear()
	_rastro.clear()
	_obuses.clear()
	for t: Node2D in op.escuadra:
		t.caido = false
		t.deshecho = false
		t.faros = true
		t.marcha = 0.0
		t.integridad = maxf(t.integridad, t.maxima * 0.6)
	_completar(clampi(int(guardado("etapa", 1)), 1, 9))
	colocar(donde, rumbo)
	op.camara = donde
	op.acerca = 1.0
	op.ojo = donde
	op.atmosfera.noche = noche
	op.atmosfera.hora = noche
	op.atmosfera.alba = 1.0 if amanece else 0.0
	if era_primera:
		op.pantalla._tapa = 0.0
		op.pantalla._tapa_va = 0.0
		op.pantalla._tapa_dura = 0.01
	else:
		op.pantalla.fundir(false, 1.1)
	op.tablero.anunciar(titulo)

# Lo normal: se llega manejando y la noche sigue. Solo cambia el rótulo.
func _sigue(titulo: String) -> void:
	_nueva_escena()
	op.aliviar(0.35)
	for t: Node2D in op.escuadra:
		if t.caido:
			# Lo pusieron en marcha atrás y alcanza a los demás por la ruta.
			t.caido = false
			t.faros = true
			t.integridad = t.maxima * 0.5
			if not a_la_vista(t.position, 100.0):
				t.position = op.mundo.ajustar(afuera(op.tanque.position - op.tanque.frente() * 1500.0, 120.0), 60.0)
	# Nadie va a volver por lo que quedó lejos: se guarda.
	for u: Node2D in op.unidades.lista.duplicate():
		if not (u in _camiones or u in _tanques) and op.distancia(u.position) > 2600.0:
			op.unidades.quitar(u)
	op.tablero.anunciar(titulo)

func _nueva_escena() -> void:
	_acto += 1
	orden = ""
	destino = Vector2.ZERO
	op.tablero.cambiar_tema()
	_cuida = {}
	_presion = 0
	cerco = false
	_fijo_ruta.clear()
	_fijo_frenado = false
	if op.marea != null:
		op.marea.objetivo_prioritario = Vector2.INF
		op.marea.peso_prioritario = 0.0
	op.permite.canon = true
	op.permite.artilleria = true
	op.amplia = 1.0
	op.suave = 1.0

# Al retomar una escena, los refuerzos que ya habían llegado salen con usted.
func _completar(etapa: int) -> void:
	var faltan: int = (3 if etapa >= 5 else 2 if etapa >= 3 else 1) - op.escuadra.size()
	for i in maxi(0, faltan):
		op.sumar(op.aparcar(_refuerzo(), op.tanque.position + Vector2(-200, 0), 0.0))

# Qué tanque llega: uno que usted no lleve, primero el mediano que le falta y después el ligero.
func _refuerzo() -> String:
	for id: String in ["m4a3e8", "brdm1", "t34_85m", "m26"]:
		if not op.escuadra.any(func(t: Node2D) -> bool: return t.v.id == id):
			return id
	return "m4a3e8"

# Camino por donde cabe un blindado, sin atravesar edificios. Tarda unos cuadros en calcularse.
func _ruta(de: Vector2, a: Vector2) -> PackedVector2Array:
	var g := Guia.new()
	g.acompanar(op.guia)
	g._campo.alcance = 700
	var va := 0.0
	while va < 14.0:
		var delta: float = await op.cuadro
		va += delta
		g.avanzar(delta, de, a)
		if g.senda.size() > 1 and (not g._calculando or g._adelantado) and va > 0.4:
			g._trazar(de, a)
			break
	var via := g.senda
	g.soltar()
	return via if via.size() > 1 else PackedVector2Array([de, a])

func _enviar(u: Variant, a: Vector2, prisa: float) -> void:
	if not is_instance_valid(u) or u.caido:
		return
	var via: PackedVector2Array = await _ruta(u.position, a)
	if is_instance_valid(u) and not u.caido:
		u.ir(via, prisa)

func _camion(x: float, y: float, giro: float, aguanta: float = 5200.0) -> Node2D:
	var t := aliado("camion", x, y, giro)
	t.maxima = aguanta
	t.vida = aguanta
	t.callada = true
	_camiones.append(t)
	return t

func _en_pie(lista: Array[Node2D]) -> Array[Node2D]:
	return lista.filter(func(u: Variant) -> bool: return is_instance_valid(u) and not u.caido and u.agoniza < 0.0)

# --- La columna: van por donde usted ya pasó, uno detrás del otro ---

var _columna: Array[Node2D] = []
var _rastro := PackedVector2Array()
var _aviso_camion := 0.0
var _hueco := 270.0
var _ordena := 0.0
var _delante := 310.0

func _enganchar(lista: Array[Node2D], hueco: float = 270.0, delante: float = 310.0) -> void:
	_delante = delante
	_columna = lista
	_hueco = hueco
	_rastro.clear()
	if lista.is_empty():
		return
	var primero := _en_pie(lista)
	if primero.is_empty():
		return
	var via: PackedVector2Array = await _ruta(primero[0].position, op.tanque.position)
	_rastro.clear()
	for i in via.size() - 1:
		var n := maxi(1, int(via[i].distance_to(via[i + 1]) / 70.0))
		for j in n:
			_rastro.append(via[i].lerp(via[i + 1], float(j) / n))

func _ruta_fija(puntos: Array) -> void:
	_fijo_ruta.clear()
	for q: Array in puntos:
		_fijo_ruta.append(m(q[0], q[1]))
	_fijo_frenado = false

func _hay_grieta_adelante(p: Vector2, rumbo_v: Vector2, dist: float = 820.0) -> bool:
	for o: Dictionary in op.especiales:
		if o.tipo == "grieta" and o.vivo:
			var h: Vector2 = o.p - p
			if h.length() < dist and (rumbo_v.length_squared() < 0.01 or h.normalized().dot(rumbo_v.normalized()) > 0.25):
				return true
	return false

# Estado de los camiones de convoy para mostrar siluetas numeradas 1-2-3 con vida % en el HUD.
func convoy_estado() -> Array:
	var salida := []
	for i in _camiones.size():
		var t: Node2D = _camiones[i]
		if is_instance_valid(t):
			salida.append({
				"num": i + 1,
				"vida": maxf(0.0, t.vida),
				"maxima": maxf(1.0, t.maxima),
				"caido": t.caido,
				"frenado": _fijo_frenado
			})
	return salida

func _seguir_columna(delta: float) -> void:
	var vivos_cam := _en_pie(_camiones)
	for t in vivos_cam:
		# Los que van atrás tiran desde la lona: si nadie los muerde, el camión se repone.
		t.vida = minf(t.maxima, t.vida + 20.0 * delta)
		if t.vida < t.maxima * 0.45 and op.tiempo > _aviso_camion and not op.escena:
			_aviso_camion = op.tiempo + 22.0
			dice("¡Se nos suben al camión! ¡Quítennoslos de encima!", "conductor")
	# Modo ruta fija lenta con freno automático ante grietas abiertas delante.
	if not _fijo_ruta.is_empty() and not vivos_cam.is_empty() and not op.escena:
		var lider: Node2D = vivos_cam[0]
		var objetivo_pt: Vector2 = _fijo_ruta[0]
		var dir_cam := (objetivo_pt - lider.position)
		if dir_cam.length() < 180.0 and _fijo_ruta.size() > 1:
			_fijo_ruta.remove_at(0)
			objetivo_pt = _fijo_ruta[0]
			dir_cam = (objetivo_pt - lider.position)
		var frenar := _hay_grieta_adelante(lider.position, dir_cam, 860.0)
		if frenar != _fijo_frenado:
			_fijo_frenado = frenar
			dice("Grieta abierta delante. Frenando el convoy hasta que la cierre." if frenar else "Camino libre. Reanudamos la marcha.", "conductor")
		_ordena -= delta
		if _ordena <= 0.0:
			_ordena = 0.45
			for idx in vivos_cam.size():
				var u: Node2D = vivos_cam[idx]
				if _fijo_frenado:
					u.senda = PackedVector2Array()
				else:
					var desfase := Vector2(idx * 240.0, 0.0) if idx > 0 else Vector2.ZERO
					var via_c := PackedVector2Array()
					for k in _fijo_ruta.size():
						via_c.append(_fijo_ruta[k] + desfase if k == _fijo_ruta.size() - 1 else _fijo_ruta[k])
					u.ir(via_c, 0.58)
		return
	var p: Vector2 = op.tanque.position
	if _columna.is_empty() or _rastro.is_empty():
		return
	if p.distance_to(_rastro[-1]) > 70.0:
		_rastro.append(p)
		if _rastro.size() > 700:
			_rastro = _rastro.slice(200)
	_ordena -= delta
	if _ordena > 0.0 or op.escena:
		return
	_ordena = 0.5
	var fin := _rastro.size() - 1
	var va := p.distance_to(_rastro[fin])
	var lejos := _delante
	for u in _en_pie(_columna):
		while fin > 0 and va < lejos:
			va += _rastro[fin].distance_to(_rastro[fin - 1])
			fin -= 1
		lejos += _hueco
		var cerca := 0
		var minimo := INF
		for k in _rastro.size():
			var d := _rastro[k].distance_squared_to(u.position)
			if d < minimo:
				minimo = d
				cerca = k
		if cerca >= fin:
			continue
		u.ir(_rastro.slice(cerca + 1, fin + 1), clampf(0.95 + (fin - cerca) * 0.05, 1.0, 2.0))

# --- Lo que lo acosa mientras maneja ---

# Cuántos quiere tener encima en todo momento, y cada cuánto llegan más.
var _presion := 0
var _ritmo := 4.5
var _toca := 0.0
var _toca_coloso := 24.0

func _acosar(delta: float) -> void:
	_toca -= delta
	_toca_coloso -= delta
	var bal := presion_balance()
	dureza = clampf(0.55 + (bal - 1.0) * 0.42, 0.55, 1.85)
	var meta := int(float(_presion) * clampf(bal * 0.92, 1.0, 2.5)) * (0.25 if _corto else 1.0)
	if _presion <= 0 or op.escena or _toca > 0.0 or op.marea.activas() >= meta:
		return
	_toca = _ritmo / clampf(bal * 0.78, 1.0, 2.1) * randf_range(0.8, 1.2)
	var eje: float = op.tanque.rumbo if destino == Vector2.ZERO else (destino - op.tanque.position).angle()
	_carga(op.tanque.position, eje + (randf_range(-1.3, 1.3) if randf() < 0.75 else PI), 1500.0, 28 + _presion / 3, randf_range(1.18, 1.50))
	# Más Colosales según el poder real de la escuadra.
	if _toca_coloso <= 0.0 and op.colosos.lista.size() < maxi(1, roundi(bal * 1.3)):
		_toca_coloso = lerpf(32.0, 12.0, clampf((bal - 1.0) / 2.6, 0.0, 1.0))
		op.colosos.nacer(afuera(op.tanque.position + Vector2.from_angle(eje + randf_range(-1.1, 1.1)) * 1450.0, 220.0), 660.0 * clampf(bal * 0.78, 1.0, 1.9))

# Una carga que viene de un lado, siempre desde donde no se ve.
func _carga(centro: Vector2, a: float, lejos: float, cuantos: int, brio: float = 1.2) -> void:
	if op.marea.cantidad > (1500 if Calidad.nivel > 0 else 950):
		return
	var escalados := extra_oleada(cuantos)
	var p := centro + Vector2.from_angle(a) * lejos
	for i in 14:
		if op.mundo.rutas.libre(p):
			break
		p = centro + Vector2.from_angle(a + randf_range(-0.6, 0.6)) * (lejos + randf_range(-160.0, 260.0))
	var g := soltar(p, int(escalados * (1.0 if Calidad.nivel > 0 else 0.65)), op.marea.ATACA, 60.0 + escalados * 1.1)
	if g >= 0:
		op.marea.brio[g] = brio

# Se abre delante de usted y suelta gente hasta que la cierre o quede muy atrás.
func _rasgar(grupo: int, cuantos: int, cada: float, dura: float = 2.6) -> void:
	var o := _grieta(grupo)
	if not o.has("dormida"):
		return
	if Libreta.completa(op.principal.datos, Libreta.AVISOS):
		dice("Va a abrirse otra. Dos segundos.", "kern")
		op.sonido("golpe", -2.0, 0.4)
		op.sacudida = 4.0
		await espera(2.0)
	op.sonido("desgarro", 3.0, 0.7)
	await op.abrir_grieta(o, dura)
	while o.vivo:
		if op.marea.cantidad < 950 and op.distancia(o.p) < 3400.0:
			var tanda := extra_oleada(cuantos)
			brotar(o, int(tanda * (1.0 if Calidad.nivel > 0 else 0.65)), randf_range(1.1, 1.4))
		await espera(cada / clampf(presion_balance() * 0.72, 1.0, 1.45))

func _cerrada(grupo: int) -> bool:
	var o := _grieta(grupo)
	return not o.vivo and not o.has("dormida")

# Manejar hasta un sitio con lo suyo detrás.
func _llegar(x: float, y: float, radio: float = 420.0) -> void:
	destino = m(x, y)
	await _acortar(radio)
	await hasta(func() -> bool:
		_pierden_camiones()
		return op.tanque.position.distance_to(destino) < radio)

# Solo en las pruebas cortas: maneja unos segundos y salta casi hasta el destino, con todos detrás.
func _acortar(radio: float) -> void:
	if not _corto:
		return
	await espera(4.0)
	var de: Vector2 = op.tanque.position
	if de.distance_to(destino) < radio + 500.0:
		return
	var a: Vector2 = op.mundo.ajustar(destino + destino.direction_to(de) * (radio + 200.0), 60.0)
	var i := 0
	for u: Node2D in op.escuadra + _en_pie(_columna):
		u.position = op.mundo.ajustar(a + destino.direction_to(de) * 190.0 * i, 60.0)
		i += 1
	op.ojo = a
	if not _columna.is_empty():
		_enganchar(_columna, _hueco, _delante)

func _pierden_camiones() -> void:
	if not _camiones.is_empty() and _en_pie(_camiones).is_empty() and not op.terminado:
		op.perder("SE PERDIÓ LA MUNICIÓN", "Los dos camiones ardieron. Los de Ruiz se quedan sin proyectiles.")

# Quietos y mirándolo a usted, hasta que alguien los suelte.
func _congelar(segundos: float, tardan: float = 0.0) -> void:
	var mar: Node2D = op.marea
	for k in mar.vida.size():
		if mar.vida[k] > 0.0:
			mar.espera[k] = 3.0 * (segundos + randf() * tardan)

func _perdio(titulo: String, texto: String) -> void:
	op.perder(titulo, texto)
	await hasta(func() -> bool: return false)

# --- 1. El almacén ---

func _almacen() -> void:
	await _abre("FORT IRWIN · 02:00", m(1984, 1325), PI, 1.0)
	_centro_de_mando()
	for p: Array in [["pena", 2089.5, 1304, NORTE, "escribe"], ["soldado", 2096, 1304.2, NORTE, "escribe"], ["nora", 2083.5, 1315.4, NORTE, "senala"], ["policia", 2090, 1314, PI, ""], ["hombre", 2072, 1307, 0.4, "carga"], ["joven", 2066, 1312, 0.1, "carga"]]:
		persona(p[0], p[1], p[2], p[3], p[4])
	for i in 2:
		_camion(1997.0 + i * 11.0, 1325.0, PI)
	op.camara = m(2088, 1308)
	op.ojo = op.camara
	op.acerca = 2.2
	op.suave = 0.5
	await espera(1.6)
	await habla("Blindado Uno, su tripulación es la única que ha cerrado una grieta. Por eso esta misión es suya.", "control")
	op.camara = m(1992, 1325)
	op.acerca = 0.95
	op.suave = 0.8
	await habla("El depósito de munición ardió, pero queda un almacén en pie. Adentro hay proyectiles para todo un batallón. Escolte dos camiones, cargue y regrese.", "control")
	await habla("Quemaron once almacenes y dejaron uno. Eso no es suerte, capitán.", "wilk")
	await habla("Lo sé. Pero sin esa munición no llegamos al amanecer.", "control")
	for x: Array in [[1890, 1318], [1846, 1338], [1800, 1300], [1752, 1330], [1705, 1290], [1668, 1335]]:
		op.hogueras.prender(m(x[0], x[1]), randf_range(46.0, 84.0), 260.0)
	await volver()
	for o in _persianas:
		_abrir_persiana(o)
	_ruta_fija([[1920, 1325], [1850, 1325], [1720, 1312], [1626, 1308]])
	orden = "ESCOLTE LOS CAMIONES AL ALMACÉN"
	_presion = 70
	_toca = 3.0
	for x: float in [1546.0, 1570.0, 1594.0]:
		op.atmosfera._foco(m(x, 1296), 620.0, Color(1.0, 0.94, 0.80), 0.85, 0.9, "almacen")
	await _llegar(1850, 1325)
	op.bengala(m(1790, 1300), 16.0, 1300.0)
	_presion = 110
	await _llegar(1720, 1312)
	dice("Camiones detrás de usted, capitán. No se nos adelante mucho.", "conductor")
	await _llegar(1626, 1308, 520.0)
	op.tablero.cambiar_tema()
	_columna = []
	orden = "CUBRA A LOS CAMIONES MIENTRAS CARGAN"
	destino = m(1568, 1303)
	_camiones[0].ir(camino([[1630, 1308], [1612, 1308], [1592, 1308]]), 0.9)
	_camiones[1].ir(camino([[1644, 1308], [1622, 1308], [1604, 1308]]), 0.7)
	await hasta(func() -> bool:
		_pierden_camiones()
		return _en_pie(_camiones).all(func(t: Node2D) -> bool: return t.llego()) and op.tanque.position.x < 1612.0 * 25.6, 45.0)
	for i in 2:
		if is_instance_valid(_camiones[i]) and not ALMACEN.grow(6.0).has_point(_camiones[i].position / 25.6):
			_camiones[i].ir(camino([[1616, 1308], [1592 + i * 12, 1308]]), 1.2)
	await _cargar()

# Bajan de los camiones y pasan caja por caja. Lo de arriba se oye primero, después se ve.
func _cargar() -> void:
	_fijo_ruta.clear()
	_fijo_frenado = false
	var van := _acto
	_cajas = 0
	_claraboyas = 0.0
	_pasan.clear()
	_techo.clear()
	for q: Array in [["soldado", 1597, 1311.6, 1575, 1311.6, 1587, 1311.6], ["joven", 1598, 1304.4, 1578, 1304.0, 1588, 1304.6], ["hombre", 1608, 1311.6, 1580, 1313.2, 1600, 1311.8], ["soldado", 1608, 1304.4, 1582, 1302.8, 1600, 1304.6]]:
		var u := persona(q[0], q[1], q[2], PI)
		_tropa.append(u)
		_cargador(u, m(q[3], q[4]), m(q[5], q[6]), van)
	_presion = 45
	_ritmo = 8.0
	var hito := 0
	while _cajas < (4 if _corto else CAJAS):
		var delta: float = await op.cuadro
		_pierden_camiones()
		orden = "CUBRA LA CARGA · CAJA %d DE %d" % [mini(_cajas, CAJAS), CAJAS]
		if _cajas >= 3 and randf() < delta * 1.4:
			op.humo.soltar(m(randf_range(1545.0, 1595.0), randf_range(1278.0, 1310.0)), Vector2(randf_range(-10, 10), 8), 6.0, 22.0, 1.3, Color(0.50, 0.45, 0.37, 0.32))
		if hito == 0 and _cajas >= 3:
			hito = 1
			# La horda se retira: silencio tenso antes de la trampa.
			_presion = 0
			op.marea.olvidar(manada_suelta())
			dice("Se callaron. Afuera dejaron de embestir.", "wilk")
		elif hito == 1 and _cajas >= 7:
			hito = 2
			dice("No es retirada. El suelo está vibrando debajo del hormigón.", "mori")
		elif hito == 2 and _cajas >= 10:
			hito = 3
			op.sonido("golpe", -1.0, 0.42)
			dice("¡Últimas cajas! ¡Todos a los vehículos!", "conductor")
	await _emboscada()

func _cargador(u: Node2D, de: Vector2, a: Vector2, van: int) -> void:
	while van == _acto and _cajas < CAJAS:
		for ida: bool in [true, false]:
			if not is_instance_valid(u) or u.caido:
				return
			u.ir(PackedVector2Array([de if ida else a]), 1.0 if ida else 0.72)
			await hasta(func() -> bool: return not is_instance_valid(u) or u.llego(), 12.0)
			if not is_instance_valid(u):
				return
			await espera(0.7)
			if not is_instance_valid(u):
				return
			if ida:
				_llevan.append(u)
			else:
				_llevan.erase(u)
				_cajas += 1
				op.sonido("golpe", -14.0, 1.6)

# El patio del museo es ahora el centro de mando.
var _mesa := Vector2.ZERO
func _centro_de_mando() -> void:
	_mesa = m(2086, 1312)
	limpiar(2060, 1285, 2112, 1330, ["fi_"])
	for p: Array in [["fi_mesas", 2076, 1304, 0.0], ["fi_consola", 2090, 1301, 0.0], ["fi_consola", 2096, 1301, 0.0], ["fi_mesa_mapa", 2086, 1312, 0.0]]:
		op.mundo._archivar(op.mundo._poner(p[0], m(p[1], p[2]), p[3]))

func _abrir_persiana(o: Dictionary) -> void:
	if o.solido:
		op.alturas.quitar(o)

func _cerrar_persiana(o: Dictionary) -> void:
	o.solido = true
	o.vivo = true
	o["dentro"] = false
	o.vida = 60.0
	o["total"] = 60.0
	op.mundo.rutas.pintar(op.mundo, o, 1)
	op.mundo.rutas_anchas.pintar(op.mundo, o, 1)
	op.humo.soltar(o.p, Vector2.ZERO, 40.0, 90.0, 1.4, Color(0.45, 0.40, 0.33, 0.5))

func _emboscada() -> void:
	_presion = 0
	orden = ""
	destino = Vector2.ZERO
	_claraboyas = 0.0
	_pasan.clear()
	_techo.clear()
	op.cine(true)
	op.camara = m(1580, 1296)
	op.acerca = 0.85
	op.sonido("golpe", 1.0, 0.42)
	op.atmosfera.focos = op.atmosfera.focos.filter(func(f: Dictionary) -> bool: return f.clave != "almacen")
	await espera(0.8)
	# Luces de emergencia sobrias dentro del almacén.
	for x: float in [1547.0, 1570.0, 1593.0]:
		op.atmosfera._foco(m(x, 1294), 680.0, Color(1.0, 0.62, 0.32), 0.70, 0.85, "emergencia")
		op.sonido("toque", -2.0, 0.6)
		await espera(0.22)
	_llevan.clear()
	for u in _tropa:
		if is_instance_valid(u):
			op.unidades.quitar(u)
	_tropa.clear()
	# Se abre una grieta dentro del almacén.
	var punto_g := m(1556, 1294)
	if _grieta_almacen.is_empty():
		_grieta_almacen = op.mundo._poner("grieta", punto_g, 0.0, 320.0)
		_grieta_almacen["grupo"] = 99
		_grieta_almacen["clave"] = op.especiales.size()
		_grieta_almacen.vida = 850.0 * clampf(presion_balance() * 0.72, 1.0, 1.6)
		_grieta_almacen["total"] = _grieta_almacen.vida
		_grieta_almacen["abre"] = 0.0
		_grieta_almacen["dormida"] = true
		op.especiales.append(_grieta_almacen)
		# Sin archivarla, los disparos no la encontraban y la escena no terminaba nunca.
		op.mundo._archivar(_grieta_almacen)
		op.mundo._hoyos.append(_grieta_almacen)
	op.camara = punto_g
	op.acerca = 1.0
	op.sacudida = 15.0
	op.sonido("desgarro", 5.0, 0.68)
	await op.abrir_grieta(_grieta_almacen, 2.0)
	brotar(_grieta_almacen, extra_oleada(28), 1.25)
	# Un Caudillo bloquea la salida principal del almacén.
	var salida: Dictionary = _persianas[0] if _persianas[0].p.x > _persianas[1].p.x else _persianas[1]
	_abrir_persiana(salida)
	var p_col: Vector2 = salida.p + Vector2(180.0, 0.0)
	op.camara = p_col
	op.acerca = 0.92
	op.colosos.nacer(p_col, 720.0 * clampf(presion_balance() * 0.78, 1.0, 1.7))
	op.sonido("rugido", 5.0, 0.55)
	await espera(1.0)
	await habla("Se abrió una grieta adentro y un Caudillo nos cerró la salida. Están rodeando el edificio.", "mori")
	await habla("Cierren la grieta interior o abran paso a cañonazos. ¡Los camiones no pueden quedarse aquí!", "wilk")
	await volver()
	# La horda rodea el exterior mientras se combate adentro.
	_presion = 140
	_ritmo = 3.8
	for ang: float in [-0.7, 0.0, 0.7, PI]:
		_carga(m(1570, 1296), ang, 1300.0, 48, 1.25)
	orden = "CIERRE LA GRIETA A CAÑONAZOS"
	destino = _grieta_almacen.p
	var tanda_t := 4.5
	while _grieta_almacen.vivo:
		var dt_a: float = await op.cuadro
		_pierden_camiones()
		tanda_t -= dt_a
		if tanda_t <= 0.0 and op.marea.cantidad < 900:
			tanda_t = 5.0
			brotar(_grieta_almacen, extra_oleada(22), 1.22)
	op.tablero.cambiar_tema()
	orden = "SAQUE LOS CAMIONES"
	var lado: float = 1.0 if salida.p.x > 1570.0 * 25.6 else -1.0
	_presion = 150
	_ritmo = 3.5
	_ruta_fija([[1616, 1308], [1680, 1308], [1740, 1280]])
	destino = salida.p + Vector2(lado * 1000.0, 0)
	await hasta(func() -> bool:
		_pierden_camiones()
		return op.distancia(destino) < 420.0 and _en_pie(_camiones).any(func(t: Node2D) -> bool: return not ALMACEN.has_point(t.position / 25.6)), 70.0)
	dice("Los tenemos afuera. Control, la carga va completa.", "mori")

# Una pared del almacén se viene abajo y por ahí entran los que lo rodean.
func _romper_muro(p: Vector2, desde: float) -> void:
	for o: Dictionary in op.mundo.cercanos(p, 60.0):
		if str(o.tipo).begins_with("fi_pared") and o.vivo and o.p.distance_to(p) < 60.0:
			op._derribar(o)
			op.mundo.marcar("fi_pared_rota", o.p, 200.0, true, o.g)
	op.sacudida = 24.0
	op.sonido("explosion", -2.0, 0.6)
	op.sonido("topetazo", 4.0, 0.6)
	Calidad.vibrar(200)
	for i in op.tantas(30):
		op.humo.soltar(p + Vector2(randf_range(-140, 140), 0), Vector2.from_angle(desde + PI) * randf_range(30, 260) + Vector2(randf_range(-60, 60), 0), 34.0, 80.0, randf_range(1.2, 2.8), Color(0.50, 0.45, 0.38, 0.5))
		op.restos.soltar(p + Vector2(randf_range(-140, 140), 0), Vector2.from_angle(desde + PI + randf_range(-0.8, 0.8)) * randf_range(80, 520), randf_range(4, 12), 0.0, randf_range(4, 20), Color(0.42, 0.38, 0.33), op.restos.TERRON)
	_carga(p, desde, 900.0, 70, 1.5)
	dice("¡Atravesaron la pared! ¡Nos rodean!", "acosta")

# Los del techo: un bulto oscuro en la viga y después, cayendo, cada vez más chico y más nítido.
func _dibujar_techo() -> void:
	_dibujar_dedos()
	_dibujar_carga()
	var hoja := Datos.arte("rastrero_hoja")
	var celda := Vector2(hoja.get_width() / 4.0, hoja.get_height() / 6.0)
	for c in _techo:
		if c.ve <= 0.01:
			continue
		var baja: float = clampf(c.cae, 0.0, 1.0)
		var alto := 1.0 - baja * baja
		var k: float = c.s * (1.0 + 0.55 * alto)
		var cuadro: int = posmod(int(op.tiempo * (3.0 if c.cae < 0.0 else 14.0)) + int(c.f), 16)
		var zona := Rect2(Vector2(cuadro % 4, cuadro / 4) * celda, celda)
		_lona.draw_set_transform(c.p + Vector2(46, 60) * alto, c.g, Vector2(k, -k))
		_lona.draw_texture_rect_region(hoja, Rect2(-38, -28.5, 76, 57), zona, Color(0, 0, 0, 0.34 * c.ve))
		_lona.draw_set_transform(c.p, c.g, Vector2(k, -k))
		var claro := lerpf(0.78, 0.92, baja)
		_lona.draw_texture_rect_region(hoja, Rect2(-38, -28.5, 76, 57), zona, Color(claro, claro * 0.98, claro * 0.96, c.ve))
	_lona.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _caer_techo(delta: float) -> void:
	for i in range(_techo.size() - 1, -1, -1):
		var c := _techo[i]
		if c.cae < 0.0:
			continue
		if c.tarda > 0.0:
			c.tarda -= delta
			continue
		c.cae += delta * 2.3
		if c.cae >= 1.0:
			_techo.remove_at(i)
			var g := manada_suelta()
			op.marea.modo[g] = op.marea.ATACA
			op.marea.nacer(c.p, op.manadas.VIDA, g)
			op.humo.soltar(c.p, Vector2.ZERO, 18.0, 50.0, 0.8, Color(0.44, 0.39, 0.32, 0.4))
			if randf() < 0.3:
				op.sonido("topetazo", -8.0, 1.3)

# La luna por las claraboyas, lo que pasa por encima y las cajas que van en las manos.
func _dibujar_carga() -> void:
	if _claraboyas > 0.0:
		var hoja := Datos.arte("rastrero_hoja")
		var celda := Vector2(hoja.get_width() / 4.0, hoja.get_height() / 6.0)
		for c: Vector2 in CLARABOYAS:
			var r := Rect2(m(c.x, c.y) - Vector2(104, 76), Vector2(208, 152))
			_lona.draw_rect(r, Color(0.62, 0.74, 0.95, 0.15))
			_lona.draw_rect(r, Color(0.05, 0.06, 0.08, 0.35), false, 6.0)
			_lona.draw_line(r.position + Vector2(104, 0), r.end - Vector2(104, 0), Color(0.05, 0.06, 0.08, 0.3), 5.0)
			for s in _pasan:
				if r.grow(-16.0).has_point(s.p):
					var cuadro: int = posmod(int(op.tiempo * 14.0) + int(s.f), 16)
					_lona.draw_set_transform(s.p, s.g, Vector2(1.9, -1.9))
					_lona.draw_texture_rect_region(hoja, Rect2(-38, -28.5, 76, 57), Rect2(Vector2(cuadro % 4, cuadro / 4) * celda, celda), Color(0, 0, 0, 0.62))
					_lona.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for u in _llevan:
		if not is_instance_valid(u):
			continue
		for g: Dictionary in u.gente:
			_lona.draw_set_transform(g.p + Vector2.from_angle(g.g) * 13.0, g.g, Vector2.ONE)
			_lona.draw_rect(Rect2(-6, -11, 13, 22), Color(0.05, 0.05, 0.04, 0.8))
			_lona.draw_rect(Rect2(-5, -10, 11, 20), Color(0.30, 0.33, 0.20))
			_lona.draw_line(Vector2(0, -10), Vector2(0, 10), Color(0.62, 0.58, 0.34), 2.0)
	_lona.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# --- 2. Los cinco de Ruiz ---

var _reparte := 0
var _listos := false

func _los_cinco(seguido: bool) -> void:
	if seguido:
		_sigue("LA BASE · 02:40")
	else:
		await _abre("LA BASE · 02:40", m(1632, 1290), NORTE, 1.0)
		for i in 2:
			_camion(1626.0 - i * 3.0, 1300.0 + i * 11.0, NORTE)
		await volver()
		_enganchar(_camiones)
	_formar_a_ruiz()
	orden = "LLEVE LOS CAMIONES A LA BASE"
	_presion = 130
	_ritmo = 4.0
	dice("El sargento Ruiz sostiene el centro de la base con cinco tanques y sin munición. Llévele esos camiones.", "control")
	await _llegar(1668, 1180, 560.0)
	dice("Blindado Uno, aquí Ruiz. Cero proyectiles. Los estamos frenando con el casco. No me voy: atrás tengo heridos.", "ruiz")
	await _llegar(1700, 1086, 620.0)
	# Se abre en plena entrada, con los camiones detrás.
	_presion = 40
	_rasgar(ENTRADA, 24, 5.0)
	op.sacudida = 14.0
	dice("¡Grieta en la entrada! ¡Se abrió ahí mismo!", "acosta")
	orden = "CIERRE LA GRIETA DE LA ENTRADA"
	destino = _grieta(ENTRADA).p
	op.bengala(_grieta(ENTRADA).p + Vector2(0, -200), 20.0, 1500.0)
	await hasta(func() -> bool:
		_pierden_camiones()
		return _cerrada(ENTRADA))
	op.tablero.cambiar_tema()
	dice("Vienen detrás de la carga. ¡No la suelten!", "mori")
	orden = "ENTRE A LA BASE"
	_presion = 170
	_ritmo = 3.5
	await _llegar(1786, 978, 520.0)
	await _llegar(1786, 866, 460.0)
	orden = "LLEGUE HASTA RUIZ"
	op.principal.datos.oidos["ruiz"] = 1
	for u in _tanques + _tropa:
		u.intocable = u in _tanques
	for i in 4:
		_carga(m(CRUCE.x, CRUCE.y), i * PI / 2.0, 1500.0, 70, 1.3)
	op.bengala(m(CRUCE.x, CRUCE.y - 12), 26.0, 1500.0)
	await _llegar(CRUCE.x, CRUCE.y, 700.0)
	op.tablero.cambiar_tema()
	_presion = 0
	_columna = []
	dice("¡Llegaron! ¡Camiones al centro! ¡De a uno, que los demás siguen girando!", "ruiz")
	var suyos := _en_pie(_camiones)
	for i in suyos.size():
		suyos[i].intocable = true
		_enviar(suyos[i], m(CRUCE.x - 6 + i * 12, CRUCE.y), 1.2)
	destino = m(CRUCE.x, CRUCE.y + 6)
	_cruce()
	# Recargan de a uno: el que está lleno espera a los demás.
	for i in 5:
		_reparte = i + 1
		orden = "CUBRA LA RECARGA · TANQUE %d DE 5" % _reparte
		op.sonido("recarga", -1.0, 0.7)
		await espera(3.0 if _corto else 11.0)
		if i == 2:
			dice("Tres llenos. Que nadie dispare todavía. Los cinco a la vez.", "ruiz")
	op.tablero.cambiar_tema()
	orden = ""
	var blanco: Vector2 = op.marea.monton(m(CRUCE.x, CRUCE.y), 1300.0, 260.0, op.en_pie)
	if blanco == Vector2.INF:
		blanco = m(CRUCE.x - 34, CRUCE.y)
	dice("¡Ahora!", "ruiz")
	await espera(0.7)
	for ronda in 2:
		for i in _tanques.size():
			var u := _tanques[i]
			if is_instance_valid(u):
				u.torre = (blanco - u.position).angle()
				op.unidades.canonazo(u, blanco + Vector2((i - 2) * 130.0, randf_range(-90, 90)))
		op.sacudida = 30.0
		Calidad.vibrar(350)
		await espera(2.2)
	for u in _tanques:
		if is_instance_valid(u):
			u.sin_proyectiles = false
	_listos = true
	dice("¡Ambulancias, salgan por el hueco! ¡Ya, ya, ya!", "ruiz")
	_salen_ambulancias()
	await espera(4.0)
	_rasgar(ESTE, 30, 4.5)
	orden = "CIERRE LA GRIETA DEL ESTE"
	destino = _grieta(ESTE).p
	dice("Otra grieta, en la avenida del este. Esa es suya, capitán. Yo cubro la salida.", "ruiz")
	op.aviacion.pasada(m(1980, 840), true)
	await hasta(func() -> bool: return _cerrada(ESTE))
	op.tablero.cambiar_tema()
	_listos = false
	orden = "LIMPIE EL CRUCE"
	destino = m(CRUCE.x, CRUCE.y)
	await hasta(func() -> bool: return op.marea.activas() < 40, 4.0 if _corto else 40.0)
	await _segundo_tanque()

# Los cinco, sus heridos y las ambulancias. Lejos de usted nadie los toca: se les oye por radio.
func _formar_a_ruiz() -> void:
	limpiar(1898, 838, 1956, 884, ["coche", "fi_", "barric"])
	limpiar(1874, 792, 1902, 832, ["fi_ambulancia"])
	for q: Array in FORMAN:
		var u := aliado("tanque", q[0], q[1], q[2])
		u.maxima = 5200.0
		u.vida = 5200.0
		u.sin_proyectiles = true
		u.intocable = true
		u.correa = 330.0
		u.vigila = m(q[0], q[1]) + Vector2.from_angle(q[2]) * 600.0
		_tanques.append(u)
	for q: Array in [[1912, 838, NORTE], [1900, 866, PI]]:
		var u := aliado("peloton", q[0], q[1], q[2], [], 5)
		u.vida *= 2.0
		u.maxima = u.vida
		u.intocable = true
		_tropa.append(u)
	for i in 3:
		var u := aliado("ambulancia", 1897.0, 806.0 + i * 13.0, PI / 2.0)
		u.intocable = true
		u.oculta = true
		_ambulancias.append(u)
	for q: Array in [[1816, 836, "madre"], [1828, 836, "soldado"], [1840, 836, "joven"], [1852, 836, "hombre"]]:
		persona(q[2], q[0], q[1], NORTE)
	for p: Array in [[1902, 836], [1960, 842], [1898, 890], [1962, 884], [1880, 852]]:
		op.hogueras.prender(m(p[0], p[1]), randf_range(50.0, 90.0), 400.0)

var _ambulancias: Array[Node2D] = []

# Por las cuatro calles a la vez, mientras dure.
func _cruce() -> void:
	var van := _acto
	var vuelta := 0
	while van == _acto and orden != "LIMPIE EL CRUCE":
		vuelta += 1
		_carga(m(CRUCE.x, CRUCE.y), vuelta * PI / 2.0 + randf_range(-0.2, 0.2), 1500.0, 80 + mini(vuelta, 12) * 6, randf_range(1.2, 1.45))
		if vuelta == 9:
			op.colosos.nacer(afuera(m(CRUCE.x - 60, CRUCE.y), 200.0), 640.0)
		if vuelta == 14:
			op.aviacion.bombardeo(m(CRUCE.x, CRUCE.y + 50), true)
		await espera(3.4)

func _salen_ambulancias() -> void:
	var van := _acto
	for u in _ambulancias.duplicate():
		if not is_instance_valid(u):
			continue
		u.ir(camino([[1897, 846], [1890, 858], [1790, 858], [1700, 858], [1650, 858]]), 1.25)
		op.sonido("arranque", -6.0, 1.1)
		await espera(1.8)
	await espera(24.0)
	if van == _acto:
		dice("Las tres ambulancias salieron. Diecinueve heridos. Gracias, capitán.", "ruiz")

func _segundo_tanque() -> void:
	op.tablero.cambiar_tema()
	dice("Control, aquí Ruiz. Cinco tanques cargados y en servicio. El cruce es nuestro.", "ruiz")
	if op.escuadra.size() < 2:
		var t: Node2D = op.aparcar(_refuerzo(), m(1842, 867), 0.0)
		limpiar(1828, 858, 1856, 871, ["fi_", "coche"])
		var pena := persona("pena", 1845, 863, NORTE)
		orden = "VAYA POR SU SEGUNDO TANQUE"
		_presion = 60
		dice("En el patio de blindados queda uno que enciende. Es suyo. Peña lo conduce mejor de lo que cree.", "ruiz")
		await _llegar(1842, 862, 330.0)
		op.unidades.quitar(pena)
		op.sonido("arranque", 0.0, 0.8)
		op.sumar(t)
		op.tablero.anunciar("%s EN LA ESCUADRA" % str(t.v.nombre).to_upper())
		await espera(1.0)
		await ensenar_escuadra()
	orden = ""
	destino = Vector2.ZERO
	_presion = 50
	# La base queda abierta para quien quiera recorrerla: en los garajes también hay de los otros.
	for q: Array in [[1735, 935, 30], [1705, 925, 24], [1965, 800, 34], [1960, 920, 26]]:
		var g := soltar(m(q[0], q[1]), q[2], op.marea.VAGA, 120.0)
		if g >= 0:
			op.marea.meta[g] = m(q[0], q[1])
			op.marea.brio[g] = 0.4

# --- 3. Limpiar la ciudad falsa ---

func _el_sector(seguido: bool) -> void:
	if seguido:
		_sigue("CAMINO A LA CIUDAD FALSA · 03:30")
	else:
		await _abre("CAMINO A LA CIUDAD FALSA · 03:30", m(1926, 838), NORTE, 1.0)
		for i in 5:
			var u := aliado("tanque", 1926 + (i % 2) * 7.0 - 3.0, 852 + i * 10.0, NORTE)
			_tanques.append(u)
		await volver()
	for u in _tanques:
		if is_instance_valid(u):
			u.intocable = true
			u.sin_proyectiles = false
			u.correa = 260.0
	_camiones.clear()
	_enganchar(_tanques, 300.0, 640.0)
	orden = "SALGA DE LA BASE POR EL NORTE"
	_presion = 80
	_ritmo = 4.5
	dice("Hay doce familias refugiadas en la ciudad de práctica. Los de Ruiz van con usted. Limpie el sector y mando los camiones.", "control")
	dice("En los garajes del oeste quedó chatarra, por si quiere pasar. Hay un taller que todavía sirve.", "ruiz")
	await _llegar(1918, 742, 460.0)
	_presion = 120
	orden = "TOME LA CARRETERA DEL OESTE"
	await _llegar(1650, 742, 460.0)
	_transmision()
	await _llegar(1500, 692, 520.0)
	op.bengala(m(1400, 690), 18.0, 1500.0)
	await _llegar(1388, 690, 420.0)
	_presion = 50
	_rasgar(CARRETERA, 34, 4.5)
	op.sacudida = 14.0
	orden = "CIERRE LA GRIETA DE LA CARRETERA"
	destino = _grieta(CARRETERA).p
	dice("¡Se abre en la carretera! ¡Nos están esperando!", "wilk")
	await hasta(func() -> bool: return _cerrada(CARRETERA))
	op.tablero.cambiar_tema()
	orden = "LLEGUE A LA CIUDAD FALSA"
	_presion = 140
	await _llegar(1180, 690, 520.0)
	op.colosos.nacer(afuera(m(1000, 660), 240.0), 640.0)
	await _llegar(960, 652, 520.0)
	await _llegar(842, 640, 480.0)
	op.tablero.cambiar_tema()
	op.guardar_punto({"etapa": 3, "v": 12, "perdidos": perdidos})
	op.tablero.anunciar("LA CIUDAD FALSA · 04:00")
	dice("Tres grietas en el sector. Nosotros aguantamos la plaza. Las grietas son suyas, en el orden que quiera.", "ruiz")
	_columna = []
	for i in _tanques.size():
		if is_instance_valid(_tanques[i]):
			_tanques[i].correa = 420.0
			_enviar(_tanques[i], m(PLAZA.x - 30 + i * 15, PLAZA.y - 18 + (i % 2) * 22), 1.3)
	_presion = 150
	_ritmo = 3.8
	_llamada()
	var avisado := 0
	while true:
		await op.cuadro
		var quedan := SECTOR.filter(func(g: int) -> bool: return not _cerrada(g))
		if quedan.is_empty():
			break
		var va: int = SECTOR.size() - quedan.size()
		orden = "LIMPIE EL SECTOR · GRIETA %d DE 3" % [va + 1]
		quedan.sort_custom(func(a: int, b: int) -> bool: return op.tanque.position.distance_to(_grieta(a).p) < op.tanque.position.distance_to(_grieta(b).p))
		destino = _grieta(quedan[0]).p
		for g: int in quedan:
			if _grieta(g).has("dormida") and op.tanque.position.distance_to(_grieta(g).p) < 1500.0 and not _anunciadas.has(g):
				_anunciadas[g] = true
				_rasgar(g, 32, 4.5, 2.2)
				if g == 15:
					dice("Esa está adentro del galpón. Entre por la puerta grande o tire desde afuera.", "wilk")
		if va > avisado:
			avisado = va
			var bal := presion_balance()
			var n_col := maxi(1, roundi(bal * 1.15))
			for _k in n_col:
				op.colosos.nacer(afuera(op.tanque.position + Vector2(1400, 0).rotated(randf() * TAU), 240.0), (680.0 + 90.0 * va) * clampf(bal * 0.78, 1.0, 1.8))
			if va == 1:
				op.aviacion.pasada(destino, randf() < 0.5)
	op.tablero.cambiar_tema()
	_presion = 0
	orden = "ACABE CON LOS QUE QUEDAN"
	destino = Vector2.ZERO
	await hasta(func() -> bool: return op.marea.activas() < 25 and op.colosos.lista.is_empty(), 3.0 if _corto else 35.0)
	dice("Control, Blindado Uno. Sector limpio.", "wilk")

# La oyen mientras manejan: el teléfono sale en la esquina y la carretera sigue.
func _transmision() -> void:
	var van := _acto
	op.pantalla.llamar(Datos.arte("retrato_tina_puerta"), "EN VIVO · 41.018 viendo", true, 190.0)
	dice("Permiso, mi coronel. Hay una niña transmitiendo en vivo. La están viendo cuarenta y una mil personas y nadie sabe dónde está.", "pena")
	dice("Hay miles de niños en esta situación, soldado.", "control")
	dice("Sí, señor. Pero esta está aquí. Yo entrené en esa calle. Es nuestra ciudad de práctica.", "pena")
	dice("Mi papá salió a buscar ayuda. Me dijo que no apagara el teléfono, que así él me iba a poder ver.", "tina_puerta")
	dice("Cada casa de práctica tiene un teléfono de campaña, por cable. Si el cable sigue entero, le suena a ella.", "pena")
	dice("Páselo a la radio de Blindado Uno.", "control")
	await espera(34.0)
	if van == _acto and not orden.begins_with("LIMPIE EL SECTOR"):
		op.pantalla.colgar()

func _llamada() -> void:
	var van := _acto
	await espera(5.0)
	for i in 3:
		op.sonido("telefono", -6.0)
		await espera(2.2)
	if van != _acto:
		return
	op.pantalla.llamar(Datos.arte("retrato_tina_puerta"), "EN VIVO · 40.215 viendo", true, 190.0)
	dice("¿Hola?", "tina_puerta")
	dice("Hola, Tina. Me llamo Aiko. Soy la operadora de radio de un tanque y vamos para tu casa. Te estoy viendo en tu video.", "mori")
	dice("¿Y a mi papá lo ve?", "tina_puerta")
	dice("Todavía no. No cuelgues este teléfono, ¿sí? Pase lo que pase.", "mori")
	for t: Array in [["¿Ese ruido son ustedes?", "Sí. El que suena más fuerte es el nuestro.", 38.0], ["Se apagó la luz de la calle.", "Mejor. Quédate lejos de la ventana. Cuéntame qué hay en tu cuarto.", 36.0], ["Un oso. Se llama Sargento.", "Entonces ya somos dos militares cuidándote.", 34.0]]:
		await espera(t[2])
		if van != _acto:
			return
		dice(t[0], "tina_puerta")
		dice(t[1], "mori")
	op.pantalla.rotular("EN VIVO · 39.870 viendo")

# --- 4. Las familias y Tina ---

func _familias(seguido: bool) -> void:
	if seguido:
		_sigue("LAS FAMILIAS · 04:50")
	else:
		await _abre("LAS FAMILIAS · 04:50", m(722, 800), PI / 2.0, 1.0)
		for i in 5:
			var u := aliado("tanque", PLAZA.x - 30 + i * 15, PLAZA.y - 18 + (i % 2) * 22, PI / 2.0)
			u.intocable = true
			u.correa = 420.0
			_tanques.append(u)
		await volver()
	op.pantalla.llamar(Datos.arte("retrato_tina_puerta"), "EN VIVO · 39.870 viendo", true, 190.0)
	limpiar(560, 859, 860, 878, ["coche", "fi_furgoneta", "fi_auto", "fi_motos", "fi_camioneta", "fi_camion", "fi_barricada"])
	_camiones.clear()
	for i in 6:
		var t := _camion(912.0 + i * 11.0, 868.0, PI, 2800.0)
		t.ir(camino([[860, 868], [628.0 + i * 24.0, 868.0]]), 1.35)
	orden = "RECIBA A LOS CAMIONES EN LA CALLE DEL SUR"
	dice("Van seis camiones por la calle del sur. Las familias salen cuando los vean.", "control")
	_presion = 70
	_ritmo = 4.0
	await _llegar(700, 862, 620.0)
	op.tablero.cambiar_tema()
	await hasta(func() -> bool: return _en_pie(_camiones).all(func(t: Node2D) -> bool: return t.llego()), 25.0)
	orden = "DEFIENDA A LAS FAMILIAS"
	_suben = 0
	_evacuar()
	_presion = 170
	_ritmo = 3.4
	var va := 0.0
	var vistos := 6
	var vuelta := 0
	var toca := 4.0
	while va < (10.0 if _corto else 78.0):
		var delta: float = await op.cuadro
		va += delta
		toca -= delta
		var quedan := _en_pie(_camiones).size()
		if quedan < vistos:
			perdidos += vistos - quedan
			vistos = quedan
			op.tablero.cambiar_tema()
			dice(["¡Le dieron a un camión! ¡Había gente ahí!", "¡Otro camión! ¡No, no, no!", "Perdimos otro, capitán."][clampi(perdidos - 1, 0, 2)], "conductor")
		if quedan == 0:
			await _perdio("NO QUEDÓ NINGÚN CAMIÓN", "Las familias estaban a bordo.")
			return
		if toca <= 0.0:
			toca = 8.0
			vuelta += 1
			# Por las dos puntas de la calle, a la vez.
			_carga(m(700, 868), 0.0 if vuelta % 2 == 0 else PI, 1700.0, 90 + vuelta * 6, 1.35)
			if vuelta == 4 or vuelta == 8:
				var bal_v := presion_balance()
				var cantidad_c := maxi(1, roundi(bal_v * 0.9))
				for ci in cantidad_c:
					var lado_c := 1.0 if (vuelta == 4) == (ci % 2 == 0) else -1.0
					op.colosos.nacer(afuera(m(700 + 90 * lado_c, 868), 240.0), 680.0 * clampf(bal_v * 0.78, 1.0, 1.8))
			if vuelta == 6:
				op.aviacion.pasada(m(700, 900), true)
	_presion = 0
	op.tablero.cambiar_tema()
	await hasta(func() -> bool: return op.marea.activas() < 40 and op.colosos.lista.is_empty(), 3.0 if _corto else 40.0)
	perdidos += vistos - _en_pie(_camiones).size()
	if _en_pie(_camiones).is_empty():
		await _perdio("NO QUEDÓ NINGÚN CAMIÓN", "Las familias estaban a bordo.")
	await _calle_de_tina()

# La calle más cercana hacia el sur de la casa.
func _fachada(p: Vector2) -> Vector2:
	for i in 14:
		if op.guia.libre(p + Vector2(0, i * 32.0)):
			return p + Vector2(0, i * 32.0)
	return p

var _suben := 0

# Las familias salen por turnos, corren entre los disparos y suben al camión que tengan más cerca.
func _evacuar() -> void:
	var van := _acto
	for c: Array in CASAS:
		if van != _acto:
			return
		_familia(m(c[0], c[1]), ["madre", "nino", "hombre", "abuela", "joven", "nino"].slice(0, c[2]), van)
		await espera(1.0 if _corto else 8.5)

func _familia(de: Vector2, artes: Array, van: int) -> void:
	var u := op.unidades.crear("gente", de, PI / 2.0, artes) as Node2D
	u.intocable = true
	u.oculta = true
	var a := _mas_cerca(de)
	if a == null:
		return
	u.ir(PackedVector2Array([a.position + Vector2(0, 70.0 if de.y > a.position.y else -70.0)]), 1.7)
	await hasta(func() -> bool: return not is_instance_valid(u) or u.llego(), 24.0)
	if van == _acto and is_instance_valid(u):
		op.unidades.quitar(u)
		_suben += artes.size()
		op.tablero.anunciar("%d PERSONAS A BORDO" % _suben)

func _mas_cerca(p: Vector2) -> Node2D:
	var suyos := _en_pie(_camiones)
	if suyos.is_empty():
		return null
	suyos.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.position.distance_to(p) < b.position.distance_to(p))
	return suyos[0]

func _calle_de_tina() -> void:
	var puerta := _fachada(m(CASA_TINA.x, CASA_TINA.y))
	op.tablero.cambiar_tema()
	orden = "VAYA A LA CASA DE TINA"
	destino = puerta + Vector2(0, 120)
	dice("Falta una casa. La de Tina.", "mori")
	await hasta(func() -> bool: return op.tanque.position.distance_to(puerta) < 520.0, 40.0)
	# Lo que está en la puerta habla con la voz de su papá.
	vaciar()
	# Su puerta, en el frente de la casa: ahí toca y por ahí sale ella.
	var casa: Dictionary = {}
	for o: Dictionary in op.mundo.cercanos(m(CASA_TINA.x, CASA_TINA.y), 420.0):
		if str(o.tipo).begins_with("fi_casa") and (casa.is_empty() or o.p.distance_to(m(CASA_TINA.x, CASA_TINA.y)) < casa.p.distance_to(m(CASA_TINA.x, CASA_TINA.y))):
			casa = o
	var umbral: Vector2 = puerta if casa.is_empty() else casa.p + Vector2(0, float(casa.t.y) * 0.5 + 34.0)
	op.cine(true)
	op.camara = umbral + Vector2(0, 70)
	op.acerca = 1.9
	# Los tanques reculan a los lados para dejar libre la salida de Tina.
	var lado := -1.0
	for t: Node2D in op.escuadra:
		if t.position.distance_to(umbral) < 420.0:
			op.create_tween().tween_property(t, "position", op.mundo.ajustar(umbral + Vector2(300.0 * lado, 270.0), t.radio), 1.4).set_trans(Tween.TRANS_SINE)
			lado = -lado if lado < 0.0 else -2.0
	await espera(0.6)
	await habla("¿Ya es seguro salir? Mi papá dijo que me quedara adentro hasta que llegaran los tanques.", "tina_puerta")
	if perdidos > 0:
		await habla("Tuvimos bajas en el convoy, Tina. Pero todavía hay camiones en pie y te vamos a sacar de aquí.", "mori")
	else:
		await habla("Despejamos la calle. Todos los camiones están enteros. Quédate cerca de mí.", "mori")
	await espera(0.6)
	# Mori baja del tanque a buscarla y la lleva al camión.
	var x := umbral.x / 25.6
	var y := umbral.y / 25.6
	op.camara = umbral + Vector2(30, 110)
	op.acerca = 2.9
	var tina := persona("tina", x, y - 0.4, PI / 2.0, "telefono")
	var mori := persona("mori", x + 5.0, y + 6.5, NORTE)
	tina.ir(camino([[x + 1.1, y + 3.0]]), 0.5)
	mori.ir(camino([[x + 1.4, y + 4.4]]), 0.7)
	await hasta(func() -> bool: return mori.llego(), 7.0)
	mori.vigila = tina.position
	tina.vigila = mori.position
	op.pantalla.colgar()
	await habla("¿Usted es la del teléfono?", "tina")
	await habla("Sí. Soy yo. Conecté tu teléfono a nuestra antena, para que tu papá te pueda seguir viendo.", "mori")
	await habla("¿Lo van a buscar?", "tina")
	await espera(0.8)
	await habla("Sí.", "mori")
	if perdidos > 0:
		await habla("¿Y ese camión que se quema?", "tina")
		await habla("No mires. Ven conmigo.", "mori")
	var sube := _mas_cerca(puerta)
	if sube != null:
		tina.pose = ""
		op.acerca = 1.6
		tina.ir(PackedVector2Array([sube.position + Vector2(0, -60)]), 0.95)
		mori.ir(PackedVector2Array([sube.position + Vector2(40, -66)]), 0.95)
		await hasta(func() -> bool: return tina.llego(), 9.0)
	op.unidades.quitar(tina)
	op.unidades.quitar(mori)
	await volver()
	if op.escuadra.size() < 3:
		# Llega manejando desde el norte, no aparece al lado.
		var t: Node2D = op.aparcar(_refuerzo(), op.mundo.ajustar(afuera(m(722, 800), 150.0), 80.0), PI / 2.0)
		op.sumar(t)
		op.tablero.anunciar("%s EN LA ESCUADRA" % str(t.v.nombre).to_upper())
		dice("Blindado Uno, aquí Whitlock. Es el último que tenía listo, y lo llevo yo misma.", "nora")
		await ensenar_escuadra()

# --- 5. Los helicópteros ---

func _helicopteros(seguido: bool) -> void:
	if seguido:
		_sigue("CAMINO AL LAGO SECO · 05:40")
		_camiones = _en_pie(_camiones)
	else:
		await _abre("CAMINO AL LAGO SECO · 05:40", m(722, 900), PI / 2.0, 1.0)
		for i in clampi(6 - perdidos, 1, 6):
			_camion(720.0 + (i % 2) * 6.0, 886.0 - i * 10.0, PI / 2.0, 2800.0)
		await volver()
	op.atmosfera.pasar_a(0.34, 120.0, true)
	var salieron := _camiones.size()
	for t in _camiones:
		t.oculta = false
	_enganchar(_camiones, 240.0)
	orden = "LLEVE LA COLUMNA AL LAGO SECO"
	_presion = 90
	_ritmo = 4.5
	dice("Los helicópteros bajan en el lago seco. Es el único terreno abierto que nos queda. Un minuto en tierra, ni uno más.", "control")
	dice("Llevo gente atrás, capitán. Lo sigo a donde vaya.", "conductor")
	await _llegar_todos(742, 1010, salieron)
	await _llegar_todos(790, 1128, salieron, 380.0)
	_presion = 40
	_rasgar(LAGUNA, 30, 4.5)
	orden = "CIERRE LA GRIETA DEL CAMINO"
	destino = _grieta(LAGUNA).p
	dice("¡Grieta adelante! ¡Paren la columna!", "wilk")
	await hasta(func() -> bool:
		_contar_columna(salieron)
		return _cerrada(LAGUNA))
	op.tablero.cambiar_tema()
	_presion = 0
	orden = "LLEVE LA COLUMNA AL LAGO SECO"
	dice("Sin contacto por ninguna parte.", "mori")
	dice("Nos atacaron toda la noche. ¿Por qué ahora no?", "wilk")
	await _llegar_todos(850, 1300, salieron)
	await _llegar_todos(880, 1392, salieron, 300.0)
	perdidos += salieron - _en_pie(_camiones).size()
	await _un_minuto()

func _contar_columna(salieron: int) -> void:
	var quedan := _en_pie(_camiones).size()
	if quedan == 0 and not op.terminado:
		op.perder("NO QUEDÓ NINGÚN CAMIÓN", "Las familias estaban a bordo.")
	if quedan < salieron - _dichos:
		_dichos = salieron - quedan
		dice("¡Perdimos un camión de la columna!", "conductor")

var _dichos := 0

func _llegar_todos(x: float, y: float, salieron: int, radio: float = 420.0) -> void:
	destino = m(x, y)
	await _acortar(radio)
	await hasta(func() -> bool:
		_contar_columna(salieron)
		return op.tanque.position.distance_to(destino) < radio)

var _filas: Array[Node2D] = []
var _naves: Array[Dictionary] = []

func _un_minuto() -> void:
	var centro := m(LAGO.x, LAGO.y)
	op.tablero.cambiar_tema()
	_columna = []
	vaciar()
	orden = "ESPERE A LOS HELICÓPTEROS"
	destino = centro + Vector2(0, -200)
	limpiar(LAGO.x - 44, LAGO.y - 36, LAGO.x + 44, LAGO.y + 40, ["fi_", "coche"])
	var suyos := _en_pie(_camiones)
	for i in suyos.size():
		suyos[i].intocable = true
		_enviar(suyos[i], centro + Vector2((i - (suyos.size() - 1) * 0.5) * 190.0, 640.0), 1.4)
	# El lago está vacío. Nada se mueve hasta el borde de la vista.
	op.cine(true)
	await viaje(op.ojo, op.zoom, centro, 0.24, 3.0)
	await habla("El lago está vacío. Ni una.", "acosta")
	op.atmosfera.pasar_a(0.0, 40.0, true)
	_naves.clear()
	for i in 4:
		var x := (i - 1.5) * 470.0
		_naves.append(op.aviacion.traer(centro + Vector2(x, -40.0 if i % 2 == 0 else 60.0), centro + Vector2(-2900.0 + x, 2100.0 + i * 260.0), 6.4 + i * 0.6, NORTE + (i - 1.5) * 0.05))
	op.suave = 0.8
	op.acerca = 0.66
	op.camara = centro
	await hasta(func() -> bool: return _naves.all(func(n: Dictionary) -> bool: return n.alto <= 0.0), 14.0)
	op.tablero.salta_todo = false
	await habla("Halcón Uno en tierra. Rampas abajo. Sesenta segundos.", "piloto")
	_filas.clear()
	for i in 7:
		var u := aliado("gente", LAGO.x - 21 + i * 7.0, LAGO.y + 21.0, NORTE, ["madre", "nino", "hombre", "abuela", "joven", "nino"])
		u.intocable = true
		u.oculta = true
		_filas.append(u)
	var tina := persona("tina", LAGO.x + 5.0, LAGO.y + 13.0, NORTE, "telefono")
	await volver()
	orden = "CUBRA EL EMBARQUE"
	destino = centro + Vector2(0, -330)
	_embarcar(centro)
	await espera(4.0 if _corto else 15.0)
	op.sacudida = 4.0
	op.sonido("golpe", -8.0, 0.3)
	Calidad.vibrar(250)
	await espera(2.4)
	op.tablero.cambiar_tema()
	dice("¿Oyen eso?", "acosta")
	for i in 5:
		op.sacudida = 3.0 + i * 1.6
		op.sonido("golpe", -7.0 + i, 0.28)
		await espera(0.7)
	await _uno_solo(centro, tina)
	# Veinte segundos con todo encima.
	orden = "PROTEJA EL DESPEGUE"
	destino = centro
	_cuida = {"nombre": "HALCONES", "p": centro, "r": 520.0, "vida": 1000.0, "total": 1000.0, "cae": ["NO SALIÓ NADIE", "La Horda llegó a los rotores con la gente a bordo."]}
	dice("¡Vienen de todos lados! ¡Rampa arriba, rampa arriba!", "piloto")
	op.aviacion.pasada(centro + Vector2(0, -900), true)
	var queda := 8.0 if _corto else 21.0
	while queda > 0.0:
		queda -= await op.cuadro
		_cuida.nombre = "HALCONES · 0:%02d" % ceili(maxf(0.0, queda))
	_cuida = {}
	op.tablero.cambiar_tema()
	for u in _filas:
		if is_instance_valid(u):
			op.unidades.quitar(u)
	if is_instance_valid(tina):
		op.unidades.quitar(tina)
	op.cine(true)
	op.camara = centro
	op.acerca = 0.6
	for i in 4:
		op.aviacion.llevar(_naves[i], centro + Vector2(3700, -2500 + i * 420))
	await habla("¡Halcones en el aire! ¡Los llevamos a todos! La niña viene conmigo. ¡Salgan de ahí, Blindado Uno!", "piloto")
	op.trepadores.lista.clear()
	await volver()

func _embarcar(centro: Vector2) -> void:
	var van := _acto
	for i in _filas.size():
		if van != _acto or not is_instance_valid(_filas[i]):
			return
		_abordar(_filas[i], centro + Vector2((clampi(i / 2, 0, 3) - 1.5) * 470.0, 150.0))
		await espera(1.6)

func _abordar(u: Node2D, a: Vector2) -> void:
	u.ir(PackedVector2Array([a]), 1.35)
	await hasta(func() -> bool: return not is_instance_valid(u) or u.llego(), 24.0)
	if is_instance_valid(u):
		op.unidades.quitar(u)

# Uno solo, quieto, a lo lejos. Después ruge y el horizonte entero se levanta en polvo.
func _uno_solo(centro: Vector2, tina: Node2D) -> void:
	op.cine(true)
	op.suave = 0.7
	var el := centro + Vector2(-260, -1900)
	op.colosos.nacer(el, 900.0)
	var suyo: Dictionary = op.colosos.lista[-1]
	suyo.descansa = 999.0
	suyo.g = PI / 2.0
	await viaje(op.ojo, op.zoom, centro + Vector2(-120, -900), 0.21, 5.0)
	await viaje(op.ojo, op.zoom, el + Vector2(0, 120), 0.60, 3.4)
	await habla("¿Por qué no se mueve?", "tina")
	if is_instance_valid(tina):
		tina.ir(PackedVector2Array([centro + Vector2(235, 150)]), 1.6)
	await espera(1.4)
	op.sonido("rugido", 7.0, 0.30)
	op.sacudida = 20.0
	Calidad.vibrar(900)
	suyo.golpe = 1.0
	for i in op.tantas(40):
		op.humo.soltar(el + Vector2.from_angle(randf() * TAU) * randf_range(60, 200), Vector2.from_angle(randf() * TAU) * randf_range(80, 300), 40.0, 90.0, randf_range(1.0, 2.2), Color(0.66, 0.58, 0.46, 0.4))
	await espera(2.6)
	_horizonte(centro, [1500, 2600, 3600, 4200][clampi(Calidad.nivel, 0, 3)])
	op.sonido("aullido", 5.0, 0.6)
	op.suave = 1.0
	await viaje(op.ojo, op.zoom, centro + Vector2(0, -250), 0.17, 3.2)
	var va := 0.0
	while va < 3.4 and not op.tablero.salta_todo:
		var delta: float = await op.cuadro
		va += delta
		op.sacudida = maxf(op.sacudida, 6.0)
	suyo.descansa = 30.0
	await volver()
	dice("¡Contacto en los trescientos sesenta grados!", "acosta")

# Miles, desde más allá de lo que se alcanza a ver, y el polvo que levantan.
func _horizonte(centro: Vector2, cuantas: int) -> void:
	var lados: Array[int] = []
	for i in 40:
		lados.append(op.marea.nueva_manada(op.marea.ATACA, op.tanque.position, randf_range(1.25, 1.6)))
	for i in cuantas:
		var a := randf() * TAU
		var p := centro + Vector2.from_angle(a) * Vector2(3250, 2150) * (1.0 + 0.05 * sin(a * 9.0) + 0.28 * pow(randf(), 1.4))
		if op.mundo.dentro(p):
			op.marea.nacer(p, op.manadas.VIDA, lados[int(a / TAU * 40.0) % 40])
	_polvo = 9.0
	_polvo_en = centro

var _polvo := 0.0
var _polvo_en := Vector2.ZERO

func _levantar_polvo(delta: float) -> void:
	if _polvo <= 0.0:
		return
	_polvo -= delta
	var r := lerpf(0.55, 1.0, clampf(_polvo / 9.0, 0.0, 1.0))
	for i in op.tantas(delta * 150.0 + randf()):
		var d := Vector2.from_angle(randf() * TAU)
		op.humo.soltar(_polvo_en + d * Vector2(3150, 2050) * r * randf_range(0.96, 1.12), -d * randf_range(60, 200) + Vector2(0, -30), randf_range(150, 260), 120.0, randf_range(2.4, 4.4), Color(0.70, 0.61, 0.48, 0.34))

# --- 6. El escape ---

func _escape(seguido: bool) -> void:
	if seguido:
		_sigue("ABRA PASO · 06:20")
	else:
		await _abre("ABRA PASO · 06:20", m(LAGO.x, LAGO.y - 4), NORTE, 0.0, true)
		_horizonte(op.tanque.position, [1500, 2600, 3600, 4200][clampi(Calidad.nivel, 0, 3)])
		await volver()
	_camiones.clear()
	op.colosos.lista = op.colosos.lista.filter(func(c: Dictionary) -> bool: return op.distancia(c.p) < 1200.0)
	orden = "ROMPA EL CERCO HACIA LA CIUDAD"
	dice("No los vamos a parar a todos. Vuelvan a la ciudad falsa. Les abrimos el camino desde arriba.", "halcon")
	dice("¡Derecho al norte y sin frenar!", "wilk")
	var meta := m(728, 985)
	destino = m(764, 1210)
	var aire := 1.5
	var turno := 0
	var cierra := false
	var olvida := 0.0
	var jefe_de_la_salida := {}
	while op.tanque.position.distance_to(meta) > 520.0 or cierra and op.colosos.lista.any(func(c: Dictionary) -> bool: return is_same(c, jefe_de_la_salida)):
		var delta: float = await op.cuadro
		var y: float = op.tanque.position.y / 25.6
		var falta := clampf((y - 985.0) / 415.0, 0.0, 1.0)
		if y < 1235.0 and destino != meta:
			destino = meta
		# De lado a lado mientras quede lago; se va raleando hacia las primeras casas.
		_presion = int(lerpf(90.0, 900.0, falta * falta))
		_ritmo = lerpf(3.5, 1.2, falta)
		# Los que se quedaron atrás dejan el sitio a los que salen por delante.
		olvida -= delta
		if olvida <= 0.0:
			olvida = 1.0
			for g in op.marea.MANADAS:
				if op.marea.vivos[g] > 0 and op.distancia(op.marea.centro[g]) > 2600.0:
					op.marea.olvidar(g)
		aire -= delta
		if aire <= 0.0 and not op.escena:
			aire = 7.5
			turno += 1
			var frente: Vector2 = op.tanque.position + op.tanque.position.direction_to(destino) * 1050.0
			# Tiran donde más hay, sin quemarle el camino.
			if op.marea.monton(frente, 1500.0, 620.0, op.en_pie) == Vector2.INF:
				aire = 1.0
				turno -= 1
			elif turno % 3 == 2:
				op.aviacion.bombardeo(frente, turno % 2 == 0)
			else:
				op.aviacion.pasada(frente, turno % 2 == 0)
			if turno == 1:
				dice("Entrando por delante de ustedes. ¡Sigan el fuego!", "halcon")
		if not cierra and y < 1165.0:
			cierra = true
			var sale := afuera(m(738, 1060), 160.0)
			op.colosos.nacer(sale, 1100.0)
			jefe_de_la_salida = op.colosos.lista[-1]
			op.sonido("rugido", 5.0, 0.4)
			op.tablero.cambiar_tema()
			dice("¡El Caudillo nos cierra la salida! ¡Hay que tumbarlo!", "acosta")
			orden = "TUMBE AL CAUDILLO"
		if cierra and orden == "TUMBE AL CAUDILLO":
			if op.colosos.lista.any(func(c: Dictionary) -> bool: return is_same(c, jefe_de_la_salida)):
				destino = jefe_de_la_salida.p
			else:
				orden = "LLEGUE A LAS PRIMERAS CASAS"
				destino = meta
	op.tablero.cambiar_tema()
	_presion = 60
	_ritmo = 4.0
	dice("Se están quedando atrás. No nos siguen a la ciudad.", "mori")

# --- 7. El Cerco ---

func _el_cerco(seguido: bool) -> void:
	if seguido:
		_sigue("LA CIUDAD FALSA · 06:40")
	else:
		await _abre("LA CIUDAD FALSA · 06:40", m(722, 960), NORTE, 0.0, true)
		await volver()
	orden = "VUELVA CON RUIZ"
	_presion = 70
	_ritmo = 4.0
	dice("Hace dos horas a Tina la veían cuarenta mil personas. Ahora son nueve mil.", "mori")
	dice("Se habrán ido a dormir.", "acosta")
	dice("No, Bruno. Están cayendo las ciudades.", "mori")
	await _llegar(722, 832, 430.0)
	_presion = 0
	var boca: Vector2 = _boca.p
	var b: Vector2 = boca / 25.6
	_boca.vida = float(_boca.total) * (0.1 if _corto else 1.0)
	_boca["dormida"] = true
	_boca.vivo = false
	_boca.abre = 0.0
	_fase = 1 if _corto else 3
	_aguanta = 0.0
	limpiar(b.x - 26, b.y - 24, b.x + 26, b.y + 40, ["coche", "fi_mercado", "fi_toldo", "fi_furgoneta", "fi_auto", "fi_patrulla", "fi_barricada", "fi_llantas", "fi_fuente"])
	op.cine(true)
	op.camara = boca + Vector2(0, 260)
	op.acerca = 0.62
	await espera(0.9)
	vaciar()
	# Los cinco, en columna hacia el norte por la avenida.
	for u in _tanques:
		if is_instance_valid(u):
			op.unidades.quitar(u)
	_tanques.clear()
	for i in 5:
		var u := aliado("tanque", b.x + (i % 2) * 2.0 - 1.0, b.y - 2 + i * 9.0, NORTE)
		u.intocable = true
		u.callada = true
		u.maxima = 4200.0
		u.vida = 4200.0
		u.ir(PackedVector2Array([u.position + Vector2(0, -2000)]), 0.2)
		_tanques.append(u)
	await habla("Extracción completa. A todas las unidades: regresen al museo.", "control")
	await habla("Copiado, Control. Mis cinco tanques ya van en columna.", "ruiz")
	op.sonido("radio", 2.0, 0.6)
	await habla("A los tanques de la avenida: salgan de ahí. Se va a abrir una grieta debajo de ustedes. Tienen un minuto.", "kern")
	await habla("¿Quién está en esta frecuencia? Identifíquese.", "control")
	await habla("Elena Kern, estación de Goldstone. Cincuenta segundos.", "kern")
	dice("¡Ya la oyeron! ¡A toda marcha!", "ruiz")
	for u in _tanques:
		u.velocidad = 1.5
	op.camara = boca
	op.acerca = 0.74
	# Sincroniza la apertura con el cruce físico de los dos últimos tanques cerca de la grieta.
	var espera_cruce := 0.0
	while espera_cruce < 6.0:
		espera_cruce += await op.cuadro
		op.sacudida = maxf(op.sacudida, 4.0 + espera_cruce * 1.6)
		if _tanques.size() > 4 and is_instance_valid(_tanques[4]) and _tanques[4].position.y <= boca.y + 180.0:
			break
		if fmod(espera_cruce, 0.65) < 0.03:
			op.sonido("golpe", -3.0, 0.36)
	op.sonido("desgarro", 6.0, 0.7)
	op.abrir_grieta(_boca, 3.2)
	await _tragar_dos(boca)
	op.principal.datos.oidos["06:41"] = 1
	_tanques.resize(3)
	await habla("¡Perdí dos tanques! ¡Hay algo saliendo de ahí abajo!", "ruiz")
	op.camara = op.tanque.position
	op.acerca = 1.15
	await habla("Blindado Uno, siga hacia el museo. No puedo perderlo a usted también. Es una orden.", "control")
	await espera(2.2)
	await habla("Espero instrucciones, capitán.", "wilk")
	await volver()
	for i in 3:
		_tanques[i].intocable = false
		_tanques[i].callada = false
		_tanques[i].correa = 200.0
		_tanques[i].ir(PackedVector2Array([boca + Vector2.from_angle(NORTE + (i - 1) * 0.75) * 760.0]), 0.8)
	orden = "VUELVA POR RUIZ"
	_presion = 60
	destino = boca + Vector2(0, 620)
	for i in 3:
		_carga(op.tanque.position, NORTE + randf_range(-0.7, 0.7), 1400.0, 60)
	await hasta(func() -> bool: return op.tanque.position.distance_to(boca) < 1250.0)
	op.cine(true)
	op._salto.visible = false
	op.camara = boca
	op.acerca = 0.78
	await espera(1.1)
	await _salen_dedos(7)
	op.sonido("rugido", 6.0, 0.30)
	await espera(1.0)
	await habla("Creí que le habían ordenado irse.", "ruiz")
	await habla("Tuvimos problemas con la radio, sargento.", "acosta")
	await volver()
	cerco = true
	_presion = 0
	orden = "ROMPA LOS DEDOS"
	destino = boca
	dice("¡El centro está tapado! ¡Los dedos primero!", "wilk")
	var sale := 3.0
	var va := 0.0
	var obus := 9.0
	var nora := false
	while _boca.vivo:
		var delta: float = await op.cuadro
		va += delta
		sale -= delta
		obus -= delta
		orden = "ROMPA LOS DEDOS" if _dedos.any(func(f: Dictionary) -> bool: return not f.roto) else "¡DISPARE AL CENTRO!"
		if sale <= 0.0:
			sale = 5.6
			var bal_c := presion_balance()
			# El Cerco combina brotes desde la grieta con ataques simultáneos desde el perímetro externo.
			brotar(_boca, extra_oleada(22 + (3 - _fase) * 10), 1.32)
			_carga(boca, randf() * TAU, 1500.0, 48 + (3 - _fase) * 24, 1.35)
			if op.colosos.lista.size() < maxi(1, roundi(bal_c)):
				op.colosos.nacer(afuera(boca + Vector2.from_angle(randf() * TAU) * 1400.0, 220.0), 680.0 * clampf(bal_c * 0.76, 1.0, 1.8))
		if not nora and va > 14.0:
			nora = true
			dice("Aquí Whitlock. El obús del museo alcanza esa avenida. Denme coordenadas.", "nora")
			dice("Van las coordenadas. Tire a lo que se mueva.", "mori")
			obus = 6.0
		elif nora and obus <= 0.0:
			obus = 12.0
			for i in 4:
				_obuses.append({"p": boca + Vector2.from_angle(randf() * TAU) * randf_range(520.0, 820.0), "t": 1.6 + i * 0.5, "silba": false})
	op.tablero.cambiar_tema()
	cerco = false
	for f in _dedos:
		f.roto = true
	orden = ""
	destino = Vector2.ZERO
	await espera(3.0)
	op.marea.apagar(op.tanque.position, 9000.0, -1)
	op.colosos.apagar(op.tanque.position, 9000.0, -1, true)
	await espera(1.6)
	_dedos.clear()
	op.hallazgos.poner("aleacion", boca + Vector2(0, 260), 4, "")
	op.cine(true)
	op.camara = op.tanque.position.lerp(boca, 0.5)
	op.acerca = 0.7
	ruiz = maxi(1, _en_pie(_tanques).size())
	op.principal.datos.oidos["cerco"] = 1
	await habla("Blindado Uno. ¿Qué quedó en el suelo?", "control")
	await habla("Un metal. Está tibio.", "wilk")
	await habla("Recójanlo todo. Y no lo comenten por radio.", "control")
	await espera(1.4)
	await habla("Con todo respeto, mi coronel: %s. Se lo informo porque no lo preguntó." % ["quedo yo. Tres hombres", "quedamos dos tanques. Seis hombres", "quedamos tres tanques. Nueve hombres"][ruiz - 1], "ruiz")
	await volver()

# El suelo se los lleva: resbalan hacia el centro, girando, cada vez más chicos.
func _tragar_dos(boca: Vector2) -> void:
	var va := 0.0
	var de := [_tanques[4].position, _tanques[3].position]
	for i in 2:
		_tanques[4 - i].parar()
		_tanques[4 - i].z_index = -1
	while va < 3.2:
		var delta: float = await op.cuadro
		va += delta
		for i in 2:
			var u := _tanques[4 - i]
			var k := clampf((va - 0.7 - i * 0.7) / 1.6, 0.0, 1.0)
			u.position = (de[i] as Vector2).lerp(boca, ease(k, 2.2))
			u.rumbo += delta * k * 2.4
			u.torre = u.rumbo
			u.scale = Vector2.ONE * lerpf(1.0, 0.08, ease(k, 3.0))
			if randf() < k * 0.6:
				op.fuego.soltar(u.position, Vector2.from_angle(randf() * TAU) * 260.0, 4.0, 0.0, 0.5, Color(1.0, 0.76, 0.42), op.fuego.CHISPA)
		op.sacudida = maxf(op.sacudida, 12.0)
	for i in 2:
		op.unidades.quitar(_tanques[4 - i])
	op.sonido("explosion", 2.0, 0.4)
	Calidad.vibrar(500)

# --- Los dedos: se clavan en el borde, golpean y se pueden romper ---

# {p, d: hacia dónde, k: cuánto salió, vida, total, roto, alza: 0 clavado y 1 en alto, t, va}
var _dedos: Array[Dictionary] = []
const LARGO_DEDO := 400.0

func _salen_dedos(cuantos: int) -> void:
	var boca: Vector2 = _boca.p
	_dedos.clear()
	for i in cuantos:
		var d := Vector2.from_angle(-2.75 + i * TAU / cuantos)
		var aguanta := 330.0 + 60.0 * (3 - _fase)
		_dedos.append({"p": boca, "d": d, "k": 0.0, "vida": aguanta, "total": aguanta, "roto": false, "alza": 0.0, "t": randf_range(3.0, 9.0), "va": "clava", "duele": 0.0})
		op.sonido("topetazo", 4.0, 0.34)
		op.sonido("golpe", 2.0, 0.3)
		op.sacudida = 9.0 + i * 2.0
		Calidad.vibrar(180)
		for k in op.tantas(12):
			op.humo.soltar(boca + d * 430.0, Vector2.from_angle(randf() * TAU) * randf_range(20, 160), 30.0, 70.0, randf_range(0.9, 1.8), Color(0.44, 0.38, 0.30, 0.5))
		await espera(0.42)
	# Con los dedos encima, el centro no se toca.
	_boca["suelo"] = float(_boca.vida)

func _punta(f: Dictionary) -> Vector2:
	return f.p + f.d * (95.0 + LARGO_DEDO)

# Cada explosión propia pasa por aquí: hiere el dedo que alcance.
func estalla(donde: Vector2, radio: float, dano: float) -> void:
	if _dedos.is_empty() or not cerco:
		return
	for f in _dedos:
		if f.roto:
			continue
		var cerca := Geometry2D.get_closest_point_to_segment(donde, f.p + f.d * 90.0, _punta(f))
		if cerca.distance_to(donde) > radio * 0.7 + 48.0:
			continue
		f.vida -= minf(dano, 190.0)
		f.duele = 1.0
		op.impactos.manchar(cerca, 90.0, 1)
		for i in op.tantas(9):
			op.restos.soltar(cerca, Vector2.from_angle(randf() * TAU) * randf_range(80, 420), randf_range(3, 9), 0.0, randf_range(4, 16), Color(0.20, 0.14, 0.10), op.restos.TERRON)
		if f.vida <= 0.0:
			f.roto = true
			f.va = "clava"
			op.sonido("rugido", 3.0, 0.55)
			op.sonido("topetazo", 4.0, 0.5)
			op.sacudida = maxf(op.sacudida, 22.0)
			Calidad.vibrar(260)
			for i in op.tantas(30):
				var q: Vector2 = f.p + f.d * randf_range(120.0, 480.0)
				op.restos.soltar(q, Vector2.from_angle(randf() * TAU) * randf_range(60, 480), randf_range(5, 16), 0.0, randf_range(6, 24), Color(0.24, 0.18, 0.14), op.restos.TERRON)
				op.humo.soltar(q, Vector2.from_angle(randf() * TAU) * randf_range(20, 130), 30.0, 70.0, randf_range(0.9, 2.0), Color(0.34, 0.28, 0.22, 0.5))
			if _dedos.all(func(x: Dictionary) -> bool: return x.roto):
				_boca["suelo"] = float(_boca.total) * (_fase - 1) / 3.0 if _fase > 1 else -INF
				op.tablero.cambiar_tema()
				dice("¡Quedó abierto! ¡Al centro, al centro!", "acosta")

func _mover_dedos(delta: float) -> void:
	for f in _dedos:
		f.k = move_toward(f.k, 0.0 if f.roto else 1.0, delta * (1.1 if f.roto else 3.0))
		f.duele = maxf(0.0, f.duele - delta * 3.0)
		if f.roto or not cerco or op.escena:
			continue
		f.t -= delta
		match f.va:
			"clava":
				f.alza = move_toward(f.alza, 0.0, delta * 2.0)
				if f.t <= 0.0:
					var t: Node2D = op.acosado(_punta(f))
					var hacia: float = (t.position - f.p).angle()
					var lejos: float = t.position.distance_to(f.p)
					if lejos < 640.0 and absf(angle_difference((f.d as Vector2).angle(), hacia)) < 0.6:
						f.va = "alza"
						f.t = 1.05
						op.sonido("rugido", -6.0, 1.1)
					else:
						f.t = 0.5
			"alza":
				# Se levanta y lo busca; al final ya no corrige y se puede esquivar.
				f.alza = move_toward(f.alza, 1.0, delta * 1.6)
				if f.t > 0.35:
					var t: Node2D = op.acosado(_punta(f))
					f.d = (f.d as Vector2).rotated(clampf(angle_difference((f.d as Vector2).angle(), (t.position - f.p).angle()), -0.7 * delta, 0.7 * delta))
				if f.t <= 0.0:
					f.va = "clava"
					f.t = randf_range(4.5, 8.0)
					f.alza = 0.0
					_golpea(f)

func _golpea(f: Dictionary) -> void:
	var a: Vector2 = f.p + f.d * 260.0
	var b: Vector2 = _punta(f) + f.d * 70.0
	op.sonido("explosion", -3.0, 0.55)
	op.sonido("topetazo", 5.0, 0.4)
	op.sacudida = maxf(op.sacudida, 20.0)
	for i in op.tantas(20):
		var q := a.lerp(b, randf())
		op.humo.soltar(q, Vector2.from_angle(randf() * TAU) * randf_range(60, 300), 34.0, 80.0, randf_range(0.8, 1.8), Color(0.50, 0.44, 0.35, 0.5))
	for t: Node2D in op.en_pie.duplicate() + op.unidades.blancos.duplicate():
		var cerca := Geometry2D.get_closest_point_to_segment(t.position, a, b)
		if cerca.distance_to(t.position) > t.radio + 70.0:
			continue
		if t.has_method("herida"):
			t.herida(260.0)
		else:
			op.herir(62.0, cerca, true, t)
			op.empujar((t.position - cerca).normalized() * 40.0, t)

func _dibujar_dedos() -> void:
	if _dedos.is_empty():
		return
	var piel := Datos.arte("fi_cerco_palma")
	for f in _dedos:
		var d: Vector2 = f.d
		var n := d.orthogonal()
		if f.k <= 0.01:
			continue
		var largo: float = LARGO_DEDO * ease(f.k, 0.35) * (1.0 - 0.10 * f.alza)
		var dobla := sin(op.tiempo * 1.3 + d.x * 5.0) * 16.0
		var ejes := PackedVector2Array()
		var anchos := PackedFloat32Array()
		for i in 19:
			var u := i / 18.0
			var alza: float = pow(sin(pow(u, 0.8) * PI), 0.8) * 92.0 + f.alza * 190.0 * pow(u, 1.5)
			ejes.append(f.p + d * (95.0 + largo * u) + n * dobla * u * u + Vector2(0, -alza * f.k))
			var nudo := exp(-pow((u - 0.36) * 11.0, 2.0)) + exp(-pow((u - 0.70) * 13.0, 2.0))
			anchos.append(lerpf(58.0, 23.0, u) * (1.0 + 0.24 * nudo))
		# La sombra cae al suelo, más lejos cuanto más alto va el dedo.
		var suelo := PackedVector2Array()
		for lado: float in [-1.0, 1.0]:
			for i in 19:
				var j: int = i if lado < 0.0 else 18 - i
				var u := j / 18.0
				suelo.append(f.p + d * (95.0 + largo * u) + n * (dobla * u * u + lado * anchos[j]) + Vector2(44, 40) * (sin(u * PI) + 2.2 * f.alza * u))
		if f.k > 0.3 and not Geometry2D.triangulate_polygon(suelo).is_empty():
			_lona.draw_colored_polygon(suelo, Color(0, 0, 0, 0.34))
		var garra := ejes[18]
		var va := (ejes[18] - ejes[16]).normalized()
		var m2 := va.orthogonal()
		_lona.draw_primitive(PackedVector2Array([garra - m2 * 21.0, garra + va * 46.0 - m2 * 15.0, garra + va * 96.0 + m2 * 8.0, garra + m2 * 21.0]), PackedColorArray([Color(0.26, 0.22, 0.19), Color(0.15, 0.13, 0.12), Color(0.04, 0.035, 0.03), Color(0.10, 0.085, 0.08)]), PackedVector2Array())
		# La piel, con luz en el lomo y sombra en los costados.
		var puntos := PackedVector2Array()
		var tonos := PackedColorArray()
		var uves := PackedVector2Array()
		var caras := PackedInt32Array()
		for i in 19:
			var u := i / 18.0
			var va2: Vector2 = (ejes[mini(18, i + 1)] - ejes[maxi(0, i - 1)]).normalized().orthogonal()
			var nudo := exp(-pow((u - 0.36) * 11.0, 2.0)) + exp(-pow((u - 0.70) * 13.0, 2.0))
			for j in 7:
				var e := j / 3.0 - 1.0
				puntos.append(ejes[i] + va2 * anchos[i] * e)
				var luz := lerpf(0.20, 1.0, sqrt(maxf(0.0, 1.0 - pow(e * va2.y * 0.5 + absf(e) * 0.75, 2.0)))) * (1.0 + 0.22 * nudo)
				luz *= smoothstep(-0.12, 0.22, u)
				# Herido se oscurece y enseña la carne; al recibir un golpe da un respingo claro.
				var sano: float = clampf(float(f.vida) / float(f.total), 0.0, 1.0)
				tonos.append(Color(luz * (0.92 + 0.5 * f.duele), luz * lerpf(0.52, 0.86, sano), luz * lerpf(0.44, 0.80, sano), smoothstep(0.0, 0.07, u)))
				uves.append(Vector2(lerpf(0.36, 0.80, u), 0.47 + 0.15 * e))
				if i > 0 and j > 0:
					var q := i * 7 + j
					caras.append_array([q - 8, q - 7, q, q - 8, q, q - 1])
		RenderingServer.canvas_item_add_triangle_array(_lona.get_canvas_item(), caras, puntos, tonos, uves, PackedInt32Array(), PackedFloat32Array(), piel.get_rid())

# Por tercios: al perder uno se encoge, da un respiro y vuelve a clavar los dedos.
func _resistir(delta: float) -> void:
	if _aguanta > 0.0:
		_aguanta -= delta
		if _aguanta <= 0.0:
			_fase -= 1
			_salen_dedos(5 if _fase == 2 else 3)
		return
	if _fase <= 1 or _dedos.any(func(f: Dictionary) -> bool: return not f.roto) or float(_boca.vida) > float(_boca.suelo) + 1.0:
		return
	_aguanta = 4.0
	op.sacudida = 20.0
	op.sonido("rugido", 4.0, 0.42)
	op.estallido.soltar_onda(_boca.p, 900.0, 0.0)
	op.aliviar(0.22)
	op.colosos.nacer(_boca.p + Vector2(-60.0, 330.0), 640.0)
	dice("Se está encogiendo. No pare." if _fase == 3 else "Un esfuerzo más, capitán. Ya casi no abre.", "wilk")

# --- 8. Goldstone ---

func _goldstone(seguido: bool) -> void:
	if seguido:
		_sigue("CAMINO A GOLDSTONE · 07:10")
	else:
		await _abre("CAMINO A GOLDSTONE · 07:10", m(622, 660), NORTE, 0.0, true)
		await volver()
	orden = "LLEGUE A GOLDSTONE"
	_presion = 90
	_ritmo = 4.0
	dice("Control, la doctora supo de esa grieta un minuto antes de que se abriera. ¿Quién es?", "mori")
	dice("Elena Kern. Física. El ejército la contrató hace dos años para un programa de señales, en las antenas de Goldstone. Vaya por ella, a cualquier costo.", "control")
	await _llegar(560, 575, 420.0)
	await _llegar(470, 556, 420.0)
	# Se abren detrás, una tras otra: lo vienen cazando.
	_rasgar(CAZAN[0], 26, 5.0, 1.8)
	op.tablero.cambiar_tema()
	dice("¡Se abrió detrás! ¡Justo donde estábamos!", "acosta")
	await _llegar(372, 512, 380.0)
	_rasgar(CAZAN[1], 26, 5.0, 1.6)
	dice("Otra. Nos están midiendo la velocidad. ¡No pare, capitán!", "wilk")
	dice("Control, Goldstone. Primero la munición. Después la energía. Ahora vienen por las antenas. Los oigo desde aquí.", "kern")
	await _llegar(298, 402, 360.0)
	_rasgar(CAZAN[2], 26, 5.0, 1.4)
	await _llegar(262, 352, 420.0)
	op.tablero.cambiar_tema()
	_presion = 0
	var centro := m(250, 340)
	orden = "DEFIENDA LAS ANTENAS"
	destino = m(258, 350)
	_cuida = {"nombre": "ESTACIÓN GOLDSTONE", "p": m(250, 326), "r": 330.0, "vida": 900.0, "total": 900.0, "cae": ["GOLDSTONE CALLÓ", "Sin las antenas, nadie sabrá dónde se abre la próxima."]}
	for q: Array in [[238, 334, 1.8], [264, 334, 1.2]]:
		_tropa.append(aliado("peloton", q[0], q[1], q[2], [], 5))
	var ataques := 2 if _corto else 12
	for i in ataques:
		orden = "DEFIENDA LAS ANTENAS · ATAQUE %d DE %d" % [i + 1, ataques]
		_carga(centro, [PI / 2.0, 0.3, 2.8][i % 3], 1500.0, 90 + i * 8, 1.35)
		_carga(centro, [PI / 2.0, 0.3, 2.8][(i + 1) % 3], 1700.0, 50 + i * 6, 1.25)
		if i == 2:
			dice("Vienen por tres lados. Dejan uno libre. Quieren que se vayan.", "kern")
		if i == 3 or i == 6 or i == 9 or i == 10 or (i == 5 and presion_balance() >= 1.5):
			var bal_g := presion_balance()
			for ci in maxi(1, roundi(bal_g * 0.85)):
				op.colosos.nacer(afuera(centro + Vector2((900 if (i + ci) % 2 == 0 else -900), 1300), 200.0), 720.0 * clampf(bal_g * 0.78, 1.0, 1.8))
		if i == 5:
			op.aviacion.pasada(m(250, 372), false)
		if i == 9:
			op.aviacion.bombardeo(m(250, 396), true)
		if i == ataques - 1:
			op.tablero.cambiar_tema()
			dice("Eso es todo lo que les queda en el valle. ¡Aguanten este!", "kern")
		await espera(7.0)
	# Termina cuando cae el último, no antes.
	orden = "ACABE CON EL ÚLTIMO ATAQUE"
	await hasta(func() -> bool: return op.marea.activas() < 12 and op.colosos.lista.is_empty(), 2.0 if _corto else 90.0)
	_cuida = {}
	op.tablero.cambiar_tema()
	orden = ""
	destino = Vector2.ZERO
	await espera(1.0)
	dice("No viene nadie más. ¿Oyen? Nada.", "acosta")
	await espera(3.4)
	await _con_kern()

func _con_kern() -> void:
	op.cine(true)
	op.pantalla.fundir(true, 0.8)
	await espera(1.0)
	vaciar()
	op.unidades.limpiar()
	for o: Dictionary in op.mundo.cercanos(m(250, 321), 200.0):
		if o.tipo == "fi_porton_cerrado" and o.vivo and o.solido:
			op.alturas.quitar(o)
	colocar(m(250, 338), NORTE)
	op.camara = m(247, 312)
	op.ojo = op.camara
	op.acerca = 1.55
	op.pantalla.fundir(false, 0.9)
	var kern := persona("kern", 241.2, 312, PI, "")
	var wilk := persona("wilk", 251, 326, NORTE)
	var acosta := persona("acosta", 249, 327, NORTE)
	var mori := persona("mori", 247, 326, NORTE)
	for p: Array in [["tecnico", 243, 307.4, NORTE], ["tecnico", 256, 307.4, NORTE], ["cientifica", 264, 313.6, NORTE]]:
		persona(p[0], p[1], p[2], p[3], "escribe")
	mori.ir(camino([[247, 318], [243.3, 313.3]]), 0.62)
	wilk.ir(camino([[250, 318], [244.7, 312.0]]), 0.6)
	acosta.ir(camino([[249, 318], [245.0, 313.8]]), 0.6)
	op.suave = 0.6
	op.atmosfera._foco(m(241.5, 312), 330.0, Color(1.0, 0.88, 0.68), 0.7, 0.8, "sala")
	op.camara = m(241.6, 314.6)
	op.acerca = 3.3
	await hasta(func() -> bool: return mori.llego() and wilk.llego() and acosta.llego(), 9.0)
	for u: Node2D in [mori, wilk, acosta]:
		u.vigila = kern.position
	kern.vigila = mori.position
	await habla("Si puede oírlas antes, ¿por qué no nos avisó de la primera?", "mori")
	await habla("Porque no sabía qué estaba oyendo. Antes de cada grieta llega una señal de once segundos. Con la primera la recibí igual que ustedes. Necesité tres para demostrar que no era coincidencia.", "kern")
	await habla("Desde entonces he enviado once avisos a su centro de mando. Con hora y coordenadas.", "kern")
	await habla("Nosotros no recibimos ninguno.", "mori")
	await habla("Esta noche entraron miles de alertas falsas, doctora.", "control")
	kern.vigila = m(243, 305)
	await espera(1.8)
	await habla("¿Y cómo sabía qué buscar?", "wilk")
	kern.vigila = wilk.position
	await habla("Porque yo diseñé la máquina que abrió la primera. Se llama el Anillo. Advertí que podía rasgar el espacio y me despidieron. Llevo dos años apuntando estas antenas hacia allá, sin permiso, por si alguien lo encendía.", "kern")
	await habla("Ayer lo encendieron.", "kern")
	kern.vigila = m(238, 312)
	kern.pose = "senala"
	await habla("Munición. Energía. Comunicaciones. Puentes. En cada ciudad, el mismo orden. Eso no es instinto. Es un procedimiento.", "kern")
	await habla("Ahora comparen con las luces. Hay una sobre cada lugar que dejó de responder. Mi hipótesis es que esto no es solo una invasión. Están limpiando el terreno.", "kern")
	await habla("¿Para quién?", "mori")
	kern.pose = ""
	await habla("No tengo datos para contestar eso.", "kern")
	mori.pose = "telefono"
	op.pantalla.llamar(Datos.arte("retrato_tina"), "EN VIVO · 1 persona viendo", true, 190.0)
	await habla("Queda una persona. En todo el mundo, una sola persona la sigue viendo.", "mori")
	kern.vigila = mori.position
	await habla("¿Una niña, en una casa? A medianoche mis técnicos recogieron a un hombre en la carretera. Iba a pie, buscando ayuda. No ha soltado ese teléfono.", "kern")
	var andres := persona("andres", 264, 303.6, PI / 2.0, "telefono")
	op.camara = m(262, 306.4)
	op.acerca = 3.3
	await espera(1.6)
	await habla("Me deja verla, pero no me deja llamarla. Le prometí que la iba a estar mirando.", "andres")
	op.pantalla.colgar()
	# Sin cortes: el helicóptero junto a la antena, la niña corriendo, y él a la mitad.
	var pista := m(292, 338)
	limpiar(276, 322, 330, 356, ["fi_josue", "fi_roca", "fi_cactus", "coche", "fi_pena"])
	var nave: Dictionary = op.aviacion.traer(pista, pista + Vector2(2600, 1500), 5.6, PI)
	op.suave = 0.7
	op.camara = pista + Vector2(-140, 40)
	op.acerca = 1.0
	andres.pose = ""
	andres.position = m(262, 328)
	for g: Dictionary in andres.gente:
		g.p = andres.position
	await hasta(func() -> bool: return nave.alto <= 0.0, 9.0)
	await espera(1.2)
	var tina := persona("tina", 288.5, 338.5, PI)
	andres.ir(camino([[269, 333], [276.1, 337.3]]), 0.5)
	await espera(1.4)
	op.acerca = 3.2
	op.camara = m(277.4, 339)
	tina.ir(camino([[276.95, 337.35]]), 1.7)
	await espera(0.5)
	andres.velocidad = 1.7
	await hasta(func() -> bool: return tina.llego() and andres.llego(), 9.0)
	op.acerca = 4.3
	op.camara = m(276.5, 338.4)
	andres.pose = "abraza"
	tina.pose = "abraza"
	andres.vigila = tina.position
	tina.vigila = andres.position
	op.principal.sonido.musica(0.0)
	await espera(1.6)
	await habla("Cacahuate.", "andres")
	await espera(2.4)
	# La cámara sube hasta que la luz se enciende por debajo de ella.
	op.suave = 1.0
	var de: Vector2 = op.ojo
	await viaje(de, op.zoom, m(276, 300), 0.16, 9.0)
	op.pantalla.encender_luz()
	op.sonido("latido", 2.0, 0.4)
	await espera(3.4)
	await habla("Doctora, usted dijo que aparecen donde ya no queda nadie. Nosotros estamos vivos.", "acosta")
	await espera(0.9)
	await habla("Todavía.", "kern")
	await espera(1.8)
	op.pantalla.llamar(Datos.arte("retrato_tina_puerta"), "EN VIVO · 0 viendo", true, 210.0)
	op.pantalla.telefono.negro = true
	await habla("Capitán... Tina apagó su teléfono hace diez minutos. La transmisión sigue abierta.", "mori")
	await espera(1.6)
	op.pantalla.rotular("EN VIVO · 1 persona viendo")
	op.sonido("toque", 0.0, 0.4)
	await espera(1.0)
	await habla("Y hay alguien viéndola.", "mori")
	await espera(1.4)
	op.pantalla._tapa = 0.0
	op.pantalla._tapa_va = 0.0

# --- 9. De vuelta en el museo ---

func _de_vuelta() -> void:
	await _abre("EL MUSEO", m(2076, 1318), 0.0, 0.0, true)
	_completar(9)
	op.pantalla.apagar_luz()
	if Vector2(_mesa).is_zero_approx():
		_centro_de_mando()
	var nora := persona("nora", 2086, 1313.9, NORTE, "escribe")
	var wilk := persona("wilk", 2080.4, 1315.6, 0.0)
	var acosta := persona("acosta", 2081.2, 1313.0, 0.0)
	var mori := persona("mori", 2090.6, 1313.4, PI, "telefono")
	for u: Node2D in [wilk, acosta]:
		u.vigila = nora.position
	op.camara = m(2085.6, 1312.8)
	op.ojo = op.camara
	op.acerca = 3.2
	op.apagar_motor(true)
	await espera(2.6)
	await habla("Treinta años cuidé los nombres de otra guerra. Hoy empecé con los de esta.", "nora")
	nora.pose = ""
	nora.vigila = wilk.position
	mori.vigila = nora.position
	op.suave = 0.4
	op.acerca = 1.1
	op.camara = m(2080, 1315)
	await habla("Tiene tres tanques, capitán. Prepárelos bien. Mañana va a haber más nombres.", "nora")
	var datos: Dictionary = op.principal.datos
	if not Misiones.superada(datos, op.principal.mision):
		# Los dos que llegaron por el camino ya son suyos; el que falte lo entrega la misión.
		for t: Node2D in op.escuadra:
			if not Guardado.tiene(datos, t.v.id) and t.v.id != Misiones.premia(datos, op.principal.mision):
				Guardado.agregar(datos, t.v.id)
	op.pantalla.fundir(true, 1.4)
	await espera(1.7)

# --- Cada cuadro ---

func avanzar(delta: float) -> void:
	op.alturas.avanzar(delta)
	_caer_techo(delta)
	_mover_dedos(delta)
	_seguir_columna(delta)
	_acosar(delta)
	_levantar_polvo(delta)
	for i in range(_pasan.size() - 1, -1, -1):
		_pasan[i].t += delta
		_pasan[i].p += Vector2.from_angle(_pasan[i].g) * 210.0 * delta
		if _pasan[i].t > 1.9:
			_pasan.remove_at(i)
	_lona.queue_redraw()
	if cerco and _boca.vivo:
		_resistir(delta)
	for i in range(_obuses.size() - 1, -1, -1):
		var o := _obuses[i]
		o.t -= delta
		if o.t < 1.15 and not o.silba:
			o.silba = true
			op.sonido("silbido", -5.0, randf_range(0.88, 1.15))
		if o.t <= 0.0:
			_obuses.remove_at(i)
			op.explotar(o.p, 180.0, 280.0, true, {}, Vector2.INF, 3, false, 215.0)
	if _cuida.is_empty() or op.escena:
		op.marea.objetivo_prioritario = Vector2.INF
		op.marea.peso_prioritario = 0.0
		return
	# En Goldstone el 70% de la horda prioriza destruir las antenas.
	op.marea.objetivo_prioritario = _cuida.p
	op.marea.peso_prioritario = 0.70
	_muerde -= delta
	if _muerde <= 0.0:
		_muerde = 0.5
		var cerca: Vector2i = op.marea.golpear(_cuida.p, _cuida.p, _cuida.r, 0.0, 30)
		if cerca.x > 0:
			_cuida.vida -= minf(cerca.x, 11.0) * 0.65
			op.sonido("bala_metal", -6.0, 0.7)
		if _cuida.vida <= 0.0:
			op.perder(_cuida.cae[0], _cuida.cae[1])

# Solo para las pruebas: el camino entero, de punta a punta.
func _recorrer() -> void:
	for tramo: Array in [[1850, 1325], [1626, 1308], [1700, 1086], [1786, 978], [1786, 866], [1926, 860], [1918, 742], [1650, 742], [1388, 690], [960, 652], [700, 862], [790, 1128], [880, 1392], [728, 985], [622, 660], [470, 556], [262, 352]]:
		orden = "LLEGA: %d, %d" % tramo
		destino = m(tramo[0], tramo[1])
		await hasta_cerca(destino, 400.0)
	print("RESULTADO recorrido a los %d s" % int(op.tiempo))
	get_tree().quit()
