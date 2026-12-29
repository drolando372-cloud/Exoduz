# Misión 1, «La noche más larga»: de las dos de la mañana a las siete y media. El almacén de
# munición, los cinco de Ruiz, la ciudad falsa, el lago, El Cerco y Goldstone. Cada escena se
# arma sola desde cero: así se retoma cualquiera.
extends "res://scripts/operacion/mision.gd"

const Guia := preload("res://scripts/operacion/guia.gd")
const NORTE := -PI / 2.0
# El Cerco se conoce con tanques sin mejorar.
const CERCO_PRIMERA_VEZ := 0.85
const ALMACEN := Rect2(1530, 1270, 80, 48)
const VIGAS := [1541.0, 1552.5, 1564.0, 1575.5, 1587.0, 1598.5]
const CRUCE := Vector2(1460, 672)
# Casas con familias del sector: dónde y cuántos.
const CASAS := [[500, 600, 5], [545, 560, 5], [590, 655, 6], [770, 600, 6], [790, 700, 5], [745, 790, 5], [610, 800, 5], [520, 840, 5]]
const CASA_TINA := Vector2(700, 850)
const PLAZA := Vector2(628, 648)
const LAGO := Vector2(880, 1400)
const ANTENA := Vector2(300, 200)

var _boca := {}
var _camiones: Array[Node2D] = []
var _tanques: Array[Node2D] = []
var _tropa: Array[Node2D] = []
# Lo que hay que cuidar: {nombre, p, r, vida, total, cae: qué se lee si se pierde}
var _cuida := {}
var _muerde := 0.0
# Rastreadores agarrados a las vigas del almacén.
var _techo: Array[Dictionary] = []
var _lona: Node2D
var _obuses: Array[Dictionary] = []
var _persianas: Array[Dictionary] = []
# El Cerco: en qué tercio va y cuánto le queda de respiro.
var _fase := 3
var _aguanta := 0.0
var ruiz := 3
var _primera := true
# Cuenta de escenas: lo que quedó corriendo de una anterior se calla.
var _acto := 0
# Solo para las pruebas: combates breves, para repasar las escenas.
var _corto := OS.get_cmdline_user_args().has("--corto")

func empezar(_desde_puesto: bool) -> void:
	dureza = 0.55
	op.tablero.marcados = true
	for o: Dictionary in op.especiales:
		if o.has("dormida"):
			_boca = o
	if not Misiones.superada(op.principal.datos, op.principal.mision):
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
	for dato: Array in [["chatarra", 1552, 1304, 40], ["chatarra", 1586, 1282, 40], ["chatarra", 1836, 1330, 45], ["chatarra", 1500, 720, 45], ["chatarra", 838, 547, 45], ["aleacion", 560, 640, 2], ["chatarra", 820, 1180, 50], ["aleacion", 300, 420, 2]]:
		op.hallazgos.poner(dato[0], m(dato[1], dato[2]), dato[3], "")
	if OS.get_cmdline_user_args().has("--recorrido"):
		_recorrer()
		return
	_historia(int(guardado("etapa", 1)))

func _historia(etapa: int) -> void:
	for i in range(etapa, 9):
		if i > etapa:
			op.guardar_punto({"etapa": i})
		match i:
			1: await _almacen()
			2: await _los_cinco()
			3: await _el_sector()
			4: await _el_convoy()
			5: await _amanece()
			6: await _el_cerco()
			7: await _goldstone()
			8: await _de_vuelta()
	op.ganar()

func trecho() -> float:
	return clampf(1.0 - op.tanque.position.x / op.mundo.largo, 0.05, 0.9)

func parte() -> String:
	return ""

func jefe() -> Dictionary:
	if cerco and _boca.vivo:
		return {"nombre": "EL CERCO", "parte": float(_boca.vida) / float(_boca.total), "cortes": [1.0 / 3.0, 2.0 / 3.0]}
	if not _cuida.is_empty():
		return {"nombre": _cuida.nombre, "parte": float(_cuida.vida) / float(_cuida.total), "cortes": []}
	return super()

# --- Herramientas de esta noche ---

# Fundido a negro, todo limpio y la escuadra en su sitio, entera y en marcha.
func _abre(titulo: String, donde: Vector2, rumbo: float, noche: float, amanece: bool = false) -> void:
	_acto += 1
	orden = ""
	destino = Vector2.ZERO
	op.cine(true)
	if _primera:
		op.pantalla._tapa = 1.0
	op.pantalla.fundir(true, 0.7)
	await espera(0.1 if _primera else 0.9)
	_primera = false
	op.tablero.salta_todo = false
	op.pantalla.cerrar()
	op.pantalla.telefono = {}
	op.unidades.limpiar()
	vaciar()
	op.colosos.lista.clear()
	op.trepadores.lista.clear()
	_techo.clear()
	_camiones.clear()
	_tanques.clear()
	_tropa.clear()
	_obuses.clear()
	_cuida = {}
	cerco = false
	op.permite.canon = true
	op.permite.artilleria = true
	for t: Node2D in op.escuadra:
		t.caido = false
		t.deshecho = false
		t.faros = true
		t.marcha = 0.0
		t.integridad = maxf(t.integridad, t.maxima * 0.6)
	_completar(int(guardado("etapa", 1)))
	colocar(donde, rumbo)
	op.amplia = 1.0
	op.suave = 1.0
	op.camara = donde
	op.acerca = 1.0
	op.ojo = donde
	op.atmosfera.noche = noche
	op.atmosfera.hora = noche
	op.atmosfera.alba = 1.0 if amanece else 0.0
	op.pantalla.fundir(false, 1.1)
	op.tablero.anunciar(titulo)

# Al retomar una escena, los refuerzos que ya habían llegado salen con usted.
func _completar(etapa: int) -> void:
	var faltan: int = (3 if etapa >= 4 else 2 if etapa == 3 else 1) - op.escuadra.size()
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

func _camion(x: float, y: float, giro: float) -> Node2D:
	var t := aliado("camion", x, y, giro)
	t.maxima = 2600.0
	t.vida = 2600.0
	t.callada = true
	_camiones.append(t)
	return t

func _en_pie(lista: Array[Node2D]) -> Array[Node2D]:
	return lista.filter(func(u: Variant) -> bool: return is_instance_valid(u) and not u.caido and u.agoniza < 0.0)

# Una carga que sale de un lado del mapa, siempre fuera de la vista.
func _carga(centro: Vector2, a: float, lejos: float, cuantos: int, brio: float = 1.2) -> void:
	if op.marea.cantidad > (1500 if Calidad.nivel > 0 else 950):
		return
	var p := centro + Vector2.from_angle(a) * lejos
	for i in 14:
		if op.mundo.rutas.libre(p) and op.distancia(p) > 560.0:
			break
		p = centro + Vector2.from_angle(a + randf_range(-0.6, 0.6)) * (lejos + randf_range(-160.0, 260.0))
	var g := soltar(p, int(cuantos * (1.0 if Calidad.nivel > 0 else 0.65)), op.marea.ATACA, 60.0 + cuantos * 1.3)
	if g >= 0:
		op.marea.brio[g] = brio

# Quietos y mirándolo a usted, hasta que alguien los suelte.
func _congelar(segundos: float, tardan: float = 0.0) -> void:
	var mar: Node2D = op.marea
	for k in mar.vida.size():
		if mar.vida[k] > 0.0:
			mar.espera[k] = 3.0 * (segundos + randf() * tardan)

func _perdio(titulo: String, texto: String) -> void:
	op.perder(titulo, texto)
	await hasta(func() -> bool: return false)

# --- 1. Lo que dejaron en pie ---

func _almacen() -> void:
	await _abre("FORT IRWIN · 02:00", m(1968, 1325), PI, 1.0)
	_centro_de_mando()
	for p: Array in [["pena", 2089.5, 1304, NORTE, "escribe"], ["soldado", 2096, 1304.2, NORTE, "escribe"], ["nora", 2083.5, 1315.4, NORTE, "senala"], ["policia", 2090, 1314, PI, ""], ["hombre", 2072, 1307, 0.4, "carga"], ["joven", 2066, 1312, 0.1, "carga"]]:
		persona(p[0], p[1], p[2], p[3], p[4])
	for x: float in [1962.0, 1955.0]:
		_camion(x + 22.0, 1318.5 if x > 1960.0 else 1331.5, PI)
	op.camara = m(2088, 1308)
	op.ojo = op.camara
	op.acerca = 2.2
	op.suave = 0.5
	await espera(1.6)
	await habla("Blindado Uno, su tripulación es la única que ha cerrado una grieta. Por eso esta misión es suya.", "control")
	op.camara = m(1974, 1325)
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
	orden = "LLEGUE AL ALMACÉN DE MUNICIÓN"
	destino = m(1622, 1308)
	for i in 2:
		_camiones[i].oculta = true
		_enviar(_camiones[i], m(1636 + i * 13, 1308), 0.94)
	for dato: Array in [[1862, 1322, 60], [1780, 1316, 80], [1718, 1300, 90]]:
		var g := soltar(m(dato[0], dato[1]), dato[2], op.marea.VAGA, 200.0)
		if g >= 0:
			op.marea.meta[g] = m(dato[0], dato[1])
			op.marea.brio[g] = 0.4
	var sale := 9.0
	while op.distancia(destino) > 330.0:
		sale -= await op.cuadro
		_despertar(820.0)
		if sale <= 0.0:
			sale = 8.0
			_carga(op.tanque.position, PI + randf_range(-1.2, 1.2), 980.0, 46)
	op.tablero.cambiar_tema()
	await hasta(func() -> bool: return op.marea.activas() < 24, 14.0)
	for t in _camiones:
		if op.tanque.position.distance_to(t.position) > 1500.0:
			t.position = op.mundo.ajustar(m(1690, 1308 + randf_range(-6, 6)), 50.0)
			t.rumbo = PI
	orden = "CUBRA A LOS CAMIONES MIENTRAS CARGAN"
	destino = m(1585, 1303)
	_camiones[0].ir(camino([[1618, 1308], [1600, 1308], [1589, 1308]]), 0.7)
	_camiones[1].ir(camino([[1636, 1308], [1618, 1308], [1605, 1308]]), 0.6)
	await hasta(func() -> bool: return _camiones.all(func(t: Node2D) -> bool: return t.llego()) and op.tanque.position.x < 1607.0 * 25.6, 50.0)
	# Cargan a mano, caja por caja.
	var brazos: Array[Node2D] = []
	for p: Array in [[1586, 1304, "soldado"], [1592, 1303.5, "joven"], [1602, 1304, "hombre"], [1607, 1303.5, "soldado"]]:
		var u := persona(p[2], p[0], p[1], PI / 2.0, "carga")
		u.ir(camino([[p[0], p[1] - 1.4], [p[0], p[1]], [p[0], p[1] - 1.4], [p[0], p[1]]]), 0.5)
		brazos.append(u)
	for i in 3:
		op.sonido("recarga", -2.0, 0.8)
		_carga(m(1660, 1308), randf_range(-0.5, 0.5), 700.0, 40)
		await espera(5.0)
	dice("Segundo camión cargado. Listos para salir.", "conductor")
	await espera(3.4)
	await _emboscada(brazos)

# El patio del museo es ahora el centro de mando.
var _mesa := Vector2.ZERO
func _centro_de_mando() -> void:
	_mesa = m(2086, 1312)
	limpiar(2060, 1285, 2112, 1330, ["fi_"])
	for p: Array in [["fi_mesas", 2076, 1304, 0.0], ["fi_consola", 2090, 1301, 0.0], ["fi_consola", 2096, 1301, 0.0], ["fi_mesa_mapa", 2086, 1312, 0.0]]:
		op.mundo._archivar(op.mundo._poner(p[0], m(p[1], p[2]), p[3]))

func _despertar(cerca: float) -> void:
	for g in op.marea.MANADAS:
		if op.marea.vivos[g] > 0 and op.marea.modo[g] == op.marea.VAGA and op.distancia(op.marea.centro[g]) < cerca:
			op.marea.modo[g] = op.marea.ATACA
			op.marea.brio[g] = 1.25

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

func _emboscada(brazos: Array[Node2D]) -> void:
	vaciar()
	op.cine(true)
	op.camara = m(1604, 1306)
	op.acerca = 0.9
	await espera(0.7)
	op.sonido("reja", 5.0, 0.6)
	for o in _persianas:
		_cerrar_persiana(o)
	op.sacudida = 13.0
	op.sonido("golpe", 5.0, 0.4)
	Calidad.vibrar(200)
	var azar := RandomNumberGenerator.new()
	azar.seed = 11
	for x: float in VIGAS:
		for i in 17:
			_techo.append({"p": m(x + azar.randf_range(-1.3, 1.3), 1273.5 + i * 2.6 + azar.randf_range(-0.7, 0.7)), "g": PI / 2.0 * (1.0 if azar.randf() < 0.5 else -1.0) + azar.randf_range(-0.4, 0.4), "s": azar.randf_range(0.95, 1.35), "f": azar.randi() & 63, "ve": 0.0, "cae": -1.0, "tarda": azar.randf_range(0.0, 26.0)})
	await espera(1.0)
	# Se encienden las lámparas de emergencia: por fin se ve el techo.
	for x: float in [1547.0, 1570.0, 1593.0]:
		op.atmosfera._foco(m(x, 1294), 760.0, Color(1.0, 0.66, 0.36), 1.0, 1.0, "emergencia")
		op.sonido("toque", -2.0, 0.6)
		await espera(0.28)
	op.sonido("chasquidos", 2.0, 0.7)
	# La cámara sube: primero una, después todas.
	var va := 0.0
	op.suave = 0.45
	op.camara = m(1572, 1294)
	op.acerca = 0.62
	while va < 4.6:
		var delta: float = await op.cuadro
		va += delta
		for c in _techo:
			c.ve = move_toward(c.ve, 1.0 if va * 26.0 > absf(c.p.x / 25.6 - 1604.0) else 0.0, delta * 1.4)
		if randf() < delta * 2.4:
			op.sonido("garras", -6.0, randf_range(0.7, 1.2))
		if op.tablero.salta_todo:
			break
	for c in _techo:
		c.ve = 1.0
	op.suave = 1.0
	await habla("Es una emboscada. Lo dejaron en pie para que viniéramos.", "mori")
	op.sonido("chillido", 5.0, 0.8)
	op.sonido("aullido", 3.0, 0.9)
	for u in brazos:
		if is_instance_valid(u):
			op.unidades.quitar(u)
	for c in _techo:
		c.cae = 0.0
	await volver()
	dice("¡Contacto arriba! ¡Están en el techo!", "acosta")
	# La del lado de los camiones: ahí mismo entraron.
	var salida: Dictionary = _persianas[0] if _persianas[0].p.x > _persianas[1].p.x else _persianas[1]
	orden = "ABRA UNA SALIDA"
	destino = salida.p
	var afuera := 7.0
	while salida.vivo and _persianas.all(func(o: Dictionary) -> bool: return o.vivo):
		afuera -= await op.cuadro
		_pierden_camiones()
		if afuera <= 0.0:
			afuera = 9.0
			_carga(m(1660, 1308), randf_range(-0.8, 0.8), 500.0, 50)
	for o in _persianas:
		if not o.vivo:
			salida = o
	orden = "SAQUE LOS CAMIONES"
	var lado: float = 1.0 if salida.p.x > 1570.0 * 25.6 else -1.0
	destino = salida.p + Vector2(lado * 1100.0, 0)
	_enviar(_camiones[0], salida.p + Vector2(lado * 1250.0, 60.0), 1.1)
	_enviar(_camiones[1], salida.p + Vector2(lado * 1000.0, -60.0), 1.1)
	for i in 3:
		_carga(destino, randf_range(-1.6, 1.6), 900.0, 60)
	await hasta(func() -> bool:
		_pierden_camiones()
		return op.distancia(destino) < 420.0 and _en_pie(_camiones).any(func(t: Node2D) -> bool: return absf(t.position.x - salida.p.x) > 500.0), 60.0)
	dice("Los tenemos afuera. Control, la carga va completa.", "mori")
	await espera(3.0)

func _pierden_camiones() -> void:
	if not _camiones.is_empty() and _en_pie(_camiones).is_empty() and not op.terminado:
		op.perder("SE PERDIÓ LA MUNICIÓN", "Los dos camiones ardieron. El cruce se queda sin proyectiles.")

# Los del techo: un bulto oscuro en la viga y después, cayendo, cada vez más chico y más nítido.
func _dibujar_techo() -> void:
	_dibujar_dedos()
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

# --- 2. Los cinco de Ruiz ---

func _los_cinco() -> void:
	await _abre("EL CRUCE · 03:00", m(1652, 744), -2.6, 1.0)
	for dato: Array in [[1446, 662, -2.3], [1462, 654, -1.5], [1478, 664, -0.7], [1450, 684, 2.4], [1474, 686, 0.7]]:
		var u := aliado("tanque", dato[0], dato[1], dato[2])
		u.maxima = 5200.0
		u.vida = 5200.0
		# Sin proyectiles: solo estorban con el casco.
		u.callada = true
		_tanques.append(u)
	for p: Array in [[1455, 672], [1467, 676]]:
		var u := aliado("peloton", p[0], p[1], NORTE, [], 5)
		u.maxima = 400.0
		u.vida = 26.0 * 9.0
		_tropa.append(u)
	for i in 2:
		_camion(1662 + i * 14, 750 + i * 6, -2.6)
	for p: Array in [[1430, 640], [1496, 636], [1420, 694], [1510, 700], [1462, 628]]:
		op.hogueras.prender(m(p[0], p[1]), randf_range(50.0, 90.0), 400.0)
	for i in 4:
		_carga(m(CRUCE.x, CRUCE.y), i * TAU / 4.0 + 0.5, 700.0, 60)
	op.camara = m(CRUCE.x, CRUCE.y)
	op.ojo = op.camara
	op.acerca = 0.62
	op.bengala(m(CRUCE.x, CRUCE.y - 14), 26.0, 1500.0)
	await espera(1.0)
	await habla("El sargento Ruiz sostiene el cruce con cinco tanques y sin munición. Si cae el cruce, cae el museo. Llévele los camiones.", "control")
	op.camara = _tanques[1].position
	op.acerca = 1.0
	await habla("Blindado Uno, aquí Ruiz. Cero proyectiles. Los estamos frenando con los cascos de los tanques. No sé cuánto más.", "ruiz")
	await volver()
	orden = "LLEVE LOS CAMIONES HASTA RUIZ"
	destino = m(1476, 692)
	for i in 2:
		_enviar(_camiones[i], m(1458 + i * 11, 673), 1.12)
	var sale := 2.0
	while not _en_pie(_camiones).any(func(t: Node2D) -> bool: return t.position.distance_to(m(CRUCE.x, CRUCE.y)) < 420.0):
		sale -= await op.cuadro
		_pierden_camiones()
		if sale <= 0.0:
			sale = 5.0
			var suyos := _en_pie(_camiones)
			if randf() < 0.5 and not suyos.is_empty():
				_carga(suyos[0].position, randf() * TAU, 900.0, 46)
			else:
				_carga(m(CRUCE.x, CRUCE.y), randf() * TAU, 860.0, 50)
	op.tablero.cambiar_tema()
	dice("¡Formen el círculo! ¡Camiones al centro! ¡Recarguen, recarguen!", "ruiz")
	orden = "DEFIENDA EL CÍRCULO"
	destino = m(1476, 700)
	for t in _en_pie(_camiones):
		t.intocable = true
	for i in 4:
		op.sonido("recarga", -1.0, 0.7)
		_carga(m(CRUCE.x, CRUCE.y), i * 1.7, 880.0, 70, 1.3)
		await espera(3.6)
	# Los cinco a la vez.
	for u in _en_pie(_tanques):
		u.callada = false
	for ronda in 2:
		for u in _en_pie(_tanques):
			op.unidades.canonazo(u, u.position + u.position.direction_to(m(CRUCE.x, CRUCE.y)) * -randf_range(560.0, 780.0))
		op.sacudida = 26.0
		Calidad.vibrar(300)
		await espera(2.4)
	op.bengala(m(1500, 640), 22.0, 1700.0)
	op.bengala(m(1420, 700), 24.0, 1700.0)
	for i in (2 if _corto else 9):
		_carga(m(CRUCE.x, CRUCE.y), i * 2.4, 940.0, 130 + i * 12, 1.35)
		_carga(m(CRUCE.x, CRUCE.y), i * 2.4 + 2.6, 1040.0, 90 + i * 8, 1.2)
		if i == 3:
			op.aviacion.pasada(m(1460, 640), true)
			dice("Halcones sobre el cruce. Agachen la cabeza.", "halcon")
		if i == 5:
			op.colosos.nacer(m(1520, 610), 620.0)
		if i == 7:
			op.aviacion.bombardeo(m(1455, 626), true)
		await espera(5.4)
	await hasta(func() -> bool: return op.marea.activas() < 40 and op.colosos.lista.is_empty(), 2.0 if _corto else 45.0)
	orden = ""
	destino = Vector2.ZERO
	op.tablero.cambiar_tema()
	await habla("Control, aquí Ruiz. %s. El cruce es nuestro." % ["Me queda un tanque en servicio", "Me queda un tanque en servicio", "Dos tanques en servicio", "Tres tanques en servicio", "Cuatro tanques en servicio", "Cinco tanques en servicio"][_en_pie(_tanques).size()], "ruiz")
	await _llega_refuerzo(2, "Blindado Uno, aquí Whitlock. Va un segundo tanque hacia su posición. Lo llevo yo misma.")

# Otro tanque de los que Nora cuidó entra en la escuadra.
func _llega_refuerzo(cuantos: int, aviso: String) -> void:
	if op.escuadra.size() >= cuantos:
		return
	vaciar()
	op.cine(true)
	var lugar: Vector2 = op.mundo.ajustar(op.tanque.position + Vector2(520, 170), 80.0)
	var t: Node2D = op.aparcar(_refuerzo(), lugar, PI)
	t.faros = true
	op.camara = lugar
	op.acerca = 1.05
	op.sonido("arranque", 0.0, 0.8)
	var nora := persona("nora" if cuantos == 2 else "pena", lugar.x / 25.6 - 2.0, lugar.y / 25.6 + 3.6, PI, "ofrece")
	await habla(aviso, "nora")
	op.sumar(t)
	await volver()
	op.unidades.quitar(nora)
	op.tablero.anunciar("%s EN LA ESCUADRA" % str(t.v.nombre).to_upper())
	await ensenar_escuadra()
	await espera(2.0)

# --- 3. El sector ---

func _el_sector() -> void:
	await _abre("CENTRO DE MANDO · 04:00", m(730, 641), PI, 1.0)
	var p: Control = op.pantalla
	op.camara = m(PLAZA.x, PLAZA.y)
	op.ojo = op.camara
	op.acerca = 0.5
	op.suave = 0.4
	for i in 3:
		_camion(622 + i * 9.0, 636 + i * 5.0, PI / 2.0)
		_camiones[i].intocable = true
	for q: Array in [[612, 640, PI], [644, 652, 0.0], [628, 664, PI / 2.0], [630, 628, NORTE]]:
		_tropa.append(aliado("peloton", q[0], q[1], q[2], [], 5))
	for c: Array in CASAS + [[CASA_TINA.x, CASA_TINA.y, 1]]:
		_encender_casa(m(c[0], c[1]))
	p.llamar(Datos.arte("retrato_tina_puerta"), "EN VIVO · 41.018 viendo", true, 210.0)
	await habla("Permiso, mi coronel. Hay una niña transmitiendo en vivo. La están viendo cuarenta y una mil personas y nadie sabe dónde está.", "pena")
	await habla("Hay miles de niños en esta situación, soldado.", "control")
	await habla("Sí, señor. Pero esta está aquí. Yo entrené en esa calle. Es nuestra ciudad de práctica.", "pena")
	op.camara = m(CASA_TINA.x, CASA_TINA.y + 6)
	op.acerca = 0.85
	await habla("Mi papá salió a buscar ayuda. Me dijo que no apagara el teléfono, que así él me iba a poder ver.", "tina_puerta")
	await espera(2.2)
	await habla("Hay doce familias refugiadas en ese sector. Sáquelas de ahí, Blindado Uno.", "control")
	op.camara = m(690, 641)
	await habla("Mi coronel, cada casa de práctica tiene un teléfono de campaña. Va por cable hasta el puesto de control. Por ahí nos daban las órdenes. Si el cable sigue entero, le suena a ella.", "pena")
	await habla("Páselo a la radio de Blindado Uno.", "control")
	await volver()
	orden = "DEFIENDA EL SECTOR"
	destino = m(PLAZA.x + 12, PLAZA.y)
	await hasta(func() -> bool: return op.distancia(destino) < 520.0, 30.0)
	_evacuar()
	_llamada()
	var va := 0.0
	var sale := 0.0
	var vuelta := 0
	while va < (8.0 if _corto else 96.0):
		var delta: float = await op.cuadro
		va += delta
		sale -= delta
		if sale <= 0.0:
			sale = 5.4
			vuelta += 1
			_carga(m(PLAZA.x, PLAZA.y), vuelta * 2.1, 900.0, 60 + vuelta * 6, 1.25)
			if vuelta == 8 or vuelta == 14:
				op.colosos.nacer(m(PLAZA.x + (110 if vuelta == 8 else -110), PLAZA.y - 20), 640.0)
			if vuelta == 11:
				op.bengala(m(PLAZA.x, PLAZA.y - 24), 22.0, 1600.0)
	await _calle_de_tina()

func _encender_casa(p: Vector2) -> void:
	var f := _fachada(p)
	op.atmosfera._foco(f, 460.0, Color(1.0, 0.76, 0.42), 0.6, 0.9, "casa")
	op.ventanas.append({"p": f + Vector2(0, -34), "k": 1.0})

# La calle más cercana hacia el sur de la casa.
func _fachada(p: Vector2) -> Vector2:
	for i in 14:
		if op.guia.libre(p + Vector2(0, i * 32.0)):
			return p + Vector2(0, i * 32.0)
	return p

# Las familias salen por turnos, corren entre los disparos y suben.
func _evacuar() -> void:
	var van := _acto
	for i in CASAS.size():
		if van != _acto:
			return
		var c: Array = CASAS[i]
		var artes := ["madre", "nino", "hombre", "abuela", "joven", "nino"].slice(0, c[2])
		_familia(_fachada(m(c[0], c[1])), artes, _camiones[i % 3], van)
		await espera(9.5)

func _familia(de: Vector2, artes: Array, a: Node2D, van: int) -> void:
	var u := op.unidades.crear("gente", de, PI / 2.0, artes) as Node2D
	u.intocable = true
	u.oculta = true
	var via: PackedVector2Array = await _ruta(de, a.position)
	if van != _acto or not is_instance_valid(u):
		return
	u.ir(via, 1.9)
	await hasta(func() -> bool: return not is_instance_valid(u) or u.llego() or u.position.distance_to(a.position) < 130.0, 34.0)
	if van == _acto and is_instance_valid(u):
		op.unidades.quitar(u)
		op.tablero.anunciar("%d A BORDO" % artes.size())

func _llamada() -> void:
	var p: Control = op.pantalla
	await espera(6.0)
	for i in 3:
		op.sonido("telefono", -6.0)
		await espera(2.4)
	dice("¿Hola?", "tina_puerta")
	dice("Hola, Tina. Me llamo Aiko. Soy la operadora de radio de un tanque y vamos para tu casa. Te estoy viendo en tu video.", "mori")
	dice("¿Y a mi papá lo ve?", "tina_puerta")
	dice("Todavía no. No cuelgues este teléfono, ¿sí? Pase lo que pase.", "mori")
	await espera(30.0)
	p.rotular("EN VIVO · 39.870 viendo")
	for i in 3:
		op.sonido("golpe", -6.0, 1.5)
		await espera(0.4)
	dice("Es la voz de mi papá. Dice que le abra.", "tina_puerta")
	dice("No abras todavía. ¿Tu papá te dice de alguna forma especial?", "mori")
	dice("Cacahuate.", "tina_puerta")
	dice("Pregúntale cómo te dice.", "mori")

func _calle_de_tina() -> void:
	var puerta := _fachada(m(CASA_TINA.x, CASA_TINA.y))
	op.tablero.cambiar_tema()
	marchar(m(CASA_TINA.x, CASA_TINA.y + 90), 2.0)
	var falso := soltar(puerta + Vector2(0, 40), 1, op.marea.VAGA, 4.0)
	op.marea.meta[falso] = puerta
	op.marea.brio[falso] = 0.1
	op.cine(true)
	op.camara = puerta
	op.acerca = 1.5
	await espera(2.4)
	await habla("Dice... «Tina, abre».", "tina_puerta")
	await habla("Ese no es tu papá. Aléjate de la puerta, despacio. Quédate conmigo. Capitán, por favor.", "mori")
	vaciar()
	var lejos := puerta.distance_to(op.tanque.position)
	for i in 4:
		var g := soltar(puerta + Vector2(randf_range(-330, 330), randf_range(60, 300)), 46, op.marea.VAGA, 150.0)
		if g >= 0:
			op.marea.meta[g] = puerta + Vector2(0, 60)
			op.marea.brio[g] = 0.5
	op.colosos.nacer(puerta + Vector2(260, 260), 520.0)
	await volver()
	orden = "LIMPIE LA CALLE DE TINA"
	destino = puerta + Vector2(0, 90)
	var va := 0.0
	while op.marea.cantidad > 14 or op.distancia(destino) > 620.0 or not op.colosos.lista.is_empty():
		va += (await op.cuadro) * (6.0 if _corto else 1.0)
		_despertar(700.0)
		if va > 100.0 + lejos / 100.0:
			break
	op.tablero.cambiar_tema()
	vaciar()
	# Baja del tanque a buscarla.
	op.cine(true)
	var x := puerta.x / 25.6
	var y := puerta.y / 25.6
	op.camara = puerta + Vector2(30, 135)
	op.acerca = 2.9
	var tina := persona("tina", x, y - 0.4, PI / 2.0, "telefono")
	var mori := persona("mori", x + 5.0, y + 6.5, NORTE)
	tina.ir(camino([[x + 1.1, y + 3.7]]), 0.5)
	mori.ir(camino([[x + 1.4, y + 5.1]]), 0.7)
	await hasta(func() -> bool: return mori.llego(), 7.0)
	mori.vigila = tina.position
	tina.vigila = mori.position
	op.pantalla.colgar()
	await habla("¿Usted es la del teléfono?", "tina")
	await habla("Sí. Soy yo. Conecté tu teléfono a nuestra antena, para que tu papá te pueda seguir viendo.", "mori")
	await habla("¿Lo van a buscar?", "tina")
	await espera(0.8)
	await habla("Sí.", "mori")
	op.unidades.quitar(tina)
	op.unidades.quitar(mori)
	await volver()
	await _llega_refuerzo(3, "El último que tenía listo. Se lo mandé con Peña. Conduce mejor de lo que cree.")

# --- 4. El convoy ---

func _el_convoy() -> void:
	await _abre("CAMINO AL LAGO SECO · 05:15", m(752, 1090), 1.3, 0.92)
	op.atmosfera.pasar_a(0.30, 95.0, true)
	for i in 3:
		_camion(742 - i * 3.0, 1076 - i * 15.0, 1.4)
		_camiones[i].oculta = true
	op.camara = op.tanque.position + Vector2(-60, -200)
	op.ojo = op.camara
	op.acerca = 0.75
	await espera(0.8)
	await habla("Los helicópteros aterrizan en el lago seco a las 06:15. Es el único terreno abierto que nos queda. Necesitan cuatro minutos en tierra para embarcar a esa gente.", "control")
	await habla("Llevo cuarenta y tres civiles atrás, capitán. Lo sigo a donde vaya.", "conductor")
	await volver()
	orden = "ESCOLTE EL CONVOY"
	for i in 3:
		_camiones[i].ir(camino([[770 - i, 1120], [810, 1200], [848, 1290], [868 - i * 6, 1382 - i * 14]]), 1.12)
	var dicho := 0
	while true:
		await op.cuadro
		var suyos := _en_pie(_camiones)
		destino = suyos[0].position + suyos[0].frente() * 260.0
		var y: float = suyos[0].position.y / 25.6
		if dicho == 0 and y > 1165.0:
			dicho = 1
			dice("Sin contacto en los últimos dos kilómetros.", "mori")
			dice("Nos atacaron toda la noche. ¿Por qué ahora no?", "wilk")
		elif dicho == 1 and y > 1310.0:
			dicho = 2
			dice("Punto de extracción a la vista. Cuarenta y tres. Están todos.", "conductor")
		if suyos[0].llego():
			break
	destino = m(LAGO.x, LAGO.y)
	await hasta(func() -> bool: return op.distancia(destino) < 700.0, 60.0)
	await espera(2.5)

# --- 5. Amanece ---

func _amanece() -> void:
	var centro := m(LAGO.x, LAGO.y)
	await _abre("EL LAGO SECO · 06:15", centro + Vector2(0, 330), PI / 2.0, 0.36, true)
	limpiar(LAGO.x - 34, LAGO.y - 30, LAGO.x + 34, LAGO.y + 30, ["fi_", "coche"])
	op.atmosfera.pasar_a(0.0, 16.0, true)
	for i in 3:
		_camion(866 + i * 14.0, 1424, -PI / 2.0)
		_camiones[i].intocable = true
		_camiones[i].oculta = true
	var filas: Array[Node2D] = []
	for i in 7:
		var u := aliado("gente", 862 + i * 6.0, 1413, NORTE, ["madre", "nino", "hombre", "abuela", "joven", "nino"].slice(0, 6 if i < 6 else 7))
		u.intocable = true
		u.oculta = true
		filas.append(u)
	var tina := persona("tina", 884, 1408, NORTE, "telefono")
	var naves: Array[Dictionary] = []
	for i in 2:
		naves.append(op.aviacion.traer(centro + Vector2(-330 + i * 660, -60), centro + Vector2(-2600 - i * 700, -2300), 7.0 + i * 1.1, NORTE + (0.1 if i == 0 else -0.1)))
	op.camara = centro + Vector2(0, 40)
	op.ojo = op.camara
	op.acerca = 0.62
	await hasta(func() -> bool: return naves.all(func(n: Dictionary) -> bool: return n.alto <= 0.0), 14.0)
	op.tablero.salta_todo = false
	await espera(2.4)
	# Están por todos lados, quietos, hasta el borde de la pantalla.
	var cuantas: int = [1900, 3000, 4200, 4600][clampi(Calidad.nivel, 0, 3)]
	var lados: Array[int] = []
	for i in 40:
		lados.append(op.marea.nueva_manada(op.marea.ATACA, op.tanque.position, 0.9))
	for i in cuantas:
		var a := randf() * TAU
		# El borde de adelante es casi una línea; hacia atrás se van abriendo.
		var r := 1080.0 + 90.0 * sin(a * 7.0) + 60.0 * sin(a * 17.0 + 2.0) + 1700.0 * pow(randf(), 1.45)
		var p := centro + Vector2.from_angle(a) * Vector2(1.38, 1.0) * r
		if op.mundo.dentro(p):
			op.marea.nacer(p, op.manadas.VIDA, lados[int(a / TAU * 40.0) % 40])
	_congelar(600.0)
	op.tablero.salta_todo = false
	await viaje(centro, 0.44, centro + Vector2(0, -500), 0.135, 7.5)
	await habla("¿Por qué no se mueven?", "tina")
	await habla("Porque no nos esperaban a nosotros. Esperaban a que bajaran los helicópteros.", "mori")
	var el := centro + Vector2(-150, -1750)
	op.colosos.nacer(el, 900.0)
	var suyo: Dictionary = op.colosos.lista[-1]
	suyo.descansa = 999.0
	suyo.g = PI / 2.0
	await viaje(op.ojo, op.zoom, el, 0.62, 3.4)
	op.sonido("rugido", -4.0, 0.3)
	await espera(2.2)
	await habla("Control, aquí Halcón Uno. Rampa abajo, embarcando. Necesito cuatro minutos. Si uno solo de esos llega a los rotores, no sale nadie de aquí.", "piloto")
	await volver()
	_congelar(600.0)
	orden = "UBIQUE SUS TRES TANQUES ALREDEDOR DE LOS HELICÓPTEROS"
	destino = centro + Vector2(0, 420)
	for q: Array in [[852, 1392, PI], [908, 1392, 0.0], [866, 1374, NORTE], [896, 1374, NORTE], [858, 1420, 2.4], [902, 1422, 0.8]]:
		_tropa.append(aliado("peloton", q[0], q[1], q[2], [], 5))
	if op.escuadra.size() > 1:
		await leccion("texto", "TRES FRENTES\nDeje un tanque en cada lado. Toque la orden DEFIENDE para que se quede donde está,\ny la tarjeta de otro para manejarlo.")
	await espera(17.0)
	# Baja la cabeza y arrancan todos a la vez.
	op.cine(true)
	op._salto.visible = false
	op.camara = suyo.p
	op.acerca = 0.9
	await espera(1.0)
	op.sonido("rugido", 6.0, 0.42)
	op.sonido("aullido", 4.0, 0.7)
	op.sacudida = 22.0
	Calidad.vibrar(700)
	_congelar(0.2, 1.6)
	for g in op.marea.MANADAS:
		op.marea.brio[g] = randf_range(0.75, 1.5)
	op.acerca = 0.34
	op.camara = centro + Vector2(0, -500)
	await espera(2.6)
	suyo.descansa = 14.0
	await volver()
	dice("¡Contacto en los trescientos sesenta grados! ¡Vienen por los helicópteros!", "acosta")
	orden = "PROTEJA EL EMBARQUE"
	destino = centro + Vector2(0, 260)
	_cuida = {"nombre": "HALCONES · 4:00", "p": centro + Vector2(0, -60), "r": 430.0, "vida": 1000.0, "total": 1000.0, "cae": ["NO SALIÓ NADIE", "La Horda llegó a los rotores con la gente a bordo."]}
	await _cuatro_minutos(centro, filas, tina)
	op.tablero.cambiar_tema()
	_cuida = {}
	orden = ""
	destino = Vector2.ZERO
	op.cine(true)
	op.camara = centro
	op.acerca = 0.62
	dice("¡Rampa arriba! ¡Halcón Uno y Halcón Dos en el aire! Cuarenta y tres civiles a bordo. La niña viene conmigo.", "piloto")
	op.trepadores.lista.clear()
	for n in naves:
		op.aviacion.llevar(n, centro + Vector2(3600, -2600))
	_congelar(9.0, 0.6)
	await espera(5.0)
	# Miran subir los helicópteros y después dan la vuelta, toda junta.
	op.camara = centro + Vector2(0, -420)
	op.acerca = 0.30
	await espera(3.0)
	marchar(m(690, 900), 3.0)
	_congelar(0.1, 0.8)
	op.colosos.lista.clear()
	await habla("Hace dos horas a Tina la veían cuarenta mil personas. Ahora son nueve mil.", "mori")
	await habla("Se habrán ido a dormir.", "acosta")
	await habla("No, Bruno. Están cayendo las ciudades.", "mori")

func _cuatro_minutos(centro: Vector2, filas: Array[Node2D], tina: Node2D) -> void:
	var queda := 24.0 if _corto else 240.0
	var sale := 7.0
	var vuelta := 0
	var fila := 0
	var suben := 6.0
	var dicho := 0
	while queda > 0.0:
		var delta: float = await op.cuadro
		queda -= delta
		sale -= delta
		suben -= delta
		_cuida.nombre = "HALCONES · %d:%02d" % [int(queda) / 60, int(queda) % 60]
		if suben <= 0.0 and fila < filas.size():
			suben = 28.0
			var lado := -330.0 if fila % 2 == 0 else 330.0
			_abordar(filas[fila], centro + Vector2(lado, 170.0))
			fila += 1
		if sale <= 0.0 and queda > 9.0:
			vuelta += 1
			sale = lerpf(5.2, 3.0, 1.0 - queda / 240.0)
			_carga(centro, vuelta * 2.4 + randf_range(-0.3, 0.3), 1350.0, 80 + vuelta, randf_range(1.2, 1.5))
			if vuelta % 11 == 4:
				op.aviacion.pasada(centro + Vector2(0, -560 if vuelta % 2 == 0 else 640), vuelta % 2 == 0)
			if vuelta % 17 == 9:
				op.aviacion.bombardeo(centro + Vector2(0, -980), vuelta % 2 == 0)
			if vuelta % 15 == 12 and op.colosos.lista.size() < 3:
				op.colosos.nacer(centro + Vector2.from_angle(vuelta) * 1300.0, 560.0)
		if dicho == 0 and queda < 170.0:
			dicho = 1
			dice("Se están turnando los lados. Cuando uno afloja, aprieta el otro.", "wilk")
		elif dicho == 1 and queda < 120.0:
			dicho = 2
			dice("Dos minutos. Van veinte a bordo.", "piloto")
		elif dicho == 2 and queda < 60.0:
			dicho = 3
			dice("Un minuto. ¡No los dejen pasar!", "piloto")
			if is_instance_valid(tina):
				_abordar(tina, centro + Vector2(-330, 170))

func _abordar(u: Node2D, a: Vector2) -> void:
	u.ir(PackedVector2Array([a]), 1.2)
	await hasta(func() -> bool: return not is_instance_valid(u) or u.llego(), 20.0)
	if is_instance_valid(u):
		op.unidades.quitar(u)

# --- 6. El Cerco ---

func _el_cerco() -> void:
	await _abre("LA CIUDAD FALSA · 06:40", m(705, 985), NORTE, 0.0, true)
	var boca: Vector2 = _boca.p
	var b := boca / 25.6
	_boca.vida = float(_boca.total) * (0.1 if _corto else 1.0)
	_boca["dormida"] = true
	_boca.vivo = false
	_boca.abre = 0.0
	_fase = 1 if _corto else 3
	_aguanta = 0.0
	limpiar(b.x - 24, b.y - 20, b.x + 24, b.y + 20, ["coche", "fi_auto", "fi_patrulla", "fi_barricada", "fi_llantas", "fi_fuente"])
	for i in 5:
		var u := aliado("tanque", b.x + 14 + i * 11.0, b.y + (i % 2) * 5.0 - 2.0, PI)
		u.intocable = true
		u.callada = true
		u.maxima = 4200.0
		u.vida = 4200.0
		_tanques.append(u)
	op.camara = boca + Vector2(500, 0)
	op.ojo = op.camara
	op.acerca = 0.6
	await espera(0.6)
	for i in 5:
		_tanques[i].ir(camino([[b.x - 70 + i * 10.0, b.y + (i % 2) * 5.0 - 2.0]]), 0.34)
	await habla("Extracción completa. A todas las unidades: regresen al museo.", "control")
	await habla("Copiado, Control. Mis cinco tanques van por la avenida de la ciudad falsa.", "ruiz")
	op.sonido("radio", 2.0, 0.6)
	await habla("A los tanques de la avenida: salgan de ahí. Se va a abrir una grieta debajo de ustedes. Tienen un minuto.", "kern")
	await habla("¿Quién está en esta frecuencia? Identifíquese.", "control")
	await habla("Elena Kern, estación de Goldstone. Cincuenta segundos.", "kern")
	dice("¡Ya la oyeron! ¡A toda marcha!", "ruiz")
	for u in _tanques:
		u.velocidad = 1.5
	op.camara = boca
	op.acerca = 0.72
	for i in 5:
		op.sacudida = 5.0 + i * 2.0
		op.sonido("golpe", -4.0 + i, 0.36)
		await espera(0.5)
	# Los dos últimos se quedan en medio.
	for i in 2:
		var u := _tanques[4 - i]
		u.parar()
		u.position = boca + Vector2(150 - i * 260, 60 - i * 110)
	for i in 3:
		_tanques[i].position = boca + Vector2(-620 - i * 300, (i % 2) * 130.0 - 60.0)
	op.sonido("desgarro", 6.0, 0.7)
	op.abrir_grieta(_boca, 3.4)
	await espera(1.7)
	for i in 2:
		var u := _tanques[4 - i]
		op.unidades.estallar(u.position, "pesado", u)
		op.unidades.quitar(u)
		op.sacudida = 30.0
		Calidad.vibrar(500)
		await espera(0.7)
	_tanques.resize(3)
	await habla("¡Perdí dos tanques! ¡Hay algo saliendo de ahí abajo!", "ruiz")
	op.camara = op.tanque.position
	op.acerca = 1.15
	await habla("Blindado Uno, continúe hacia el museo. No puedo perderlo a usted también. Es una orden.", "control")
	await espera(2.6)
	await habla("Espero instrucciones, capitán.", "wilk")
	await volver()
	for i in 3:
		_tanques[i].intocable = false
		_tanques[i].callada = false
		_tanques[i].ir(PackedVector2Array([boca + Vector2.from_angle(PI + (i - 1) * 0.62) * 640.0]), 0.8)
	orden = "VUELVA POR RUIZ"
	destino = boca + Vector2(0, 620)
	for i in 3:
		_carga(op.tanque.position, NORTE + randf_range(-0.7, 0.7), 1000.0, 60)
	await hasta(func() -> bool: return op.tanque.position.distance_to(boca) < 1250.0)
	# Salen los dedos, uno por uno. Son siete.
	op.cine(true)
	op._salto.visible = false
	op.camara = boca
	op.acerca = 0.78
	await espera(1.1)
	for i in 7:
		var d := Vector2.from_angle(-2.75 + i * 0.86)
		_dedos.append({"p": boca, "d": d, "k": 0.0})
		op.sonido("topetazo", 4.0, 0.34)
		op.sonido("golpe", 2.0, 0.3)
		op.sacudida = 9.0 + i * 2.0
		Calidad.vibrar(180)
		for k in op.tantas(12):
			op.humo.soltar(boca + d * 430.0, Vector2.from_angle(randf() * TAU) * randf_range(20, 160), 30.0, 70.0, randf_range(0.9, 1.8), Color(0.44, 0.38, 0.30, 0.5))
		await espera(0.42)
	op.sonido("rugido", 6.0, 0.30)
	await espera(1.0)
	await habla("Creí que le habían ordenado irse.", "ruiz")
	await habla("Tuvimos problemas con la radio, sargento.", "acosta")
	await volver()
	cerco = true
	_boca["suelo"] = float(_boca.total) * 2.0 / 3.0 if _fase > 1 else -INF
	orden = "CIERRE EL CERCO"
	destino = boca
	var va := 0.0
	var sale := 3.0
	var obus := 9.0
	var nora := false
	while _boca.vivo:
		var delta: float = await op.cuadro
		va += delta
		sale -= delta
		obus -= delta
		if sale <= 0.0:
			sale = 5.0
			_carga(boca, randf() * TAU, 240.0 if randf() < 0.6 else 1000.0, 50 + (3 - _fase) * 25, 1.3)
		if not nora and va > 11.0:
			nora = true
			dice("Aquí Whitlock. El obús del museo alcanza esa avenida. Denme coordenadas.", "nora")
			dice("Van las coordenadas. Tire a lo que se mueva.", "mori")
			obus = 6.0
		elif nora and obus <= 0.0:
			obus = 11.0
			for i in 4:
				_obuses.append({"p": boca + Vector2.from_angle(randf() * TAU) * randf_range(420.0, 760.0), "t": 1.6 + i * 0.5, "silba": false})
	op.tablero.cambiar_tema()
	cerco = false
	_dedos.clear()
	orden = ""
	destino = Vector2.ZERO
	await espera(3.0)
	op.marea.apagar(op.tanque.position, 9000.0, -1)
	op.colosos.apagar(op.tanque.position, 9000.0, -1, true)
	await espera(1.6)
	op.hallazgos.poner("aleacion", boca + Vector2(0, 260), 4, "")
	op.cine(true)
	op.camara = op.tanque.position.lerp(boca, 0.4)
	op.acerca = 0.7
	await habla("Blindado Uno, confirme. ¿Cuánta aleación dejó?", "control")
	await espera(1.2)
	ruiz = maxi(1, _en_pie(_tanques).size())
	await habla("Con todo respeto, mi coronel: %s. Se lo informo porque no lo preguntó." % ["quedo yo. Tres hombres", "quedamos dos tanques. Seis hombres", "quedamos tres tanques. Nueve hombres"][ruiz - 1], "ruiz")

# Los siete dedos: se clavan en el borde y ahí se quedan mientras siga abierta.
var _dedos: Array[Dictionary] = []

func _dibujar_dedos() -> void:
	if _dedos.is_empty():
		return
	var piel := Datos.arte("fi_cerco_palma")
	for f in _dedos:
		var d: Vector2 = f.d
		var n := d.orthogonal()
		var largo := 400.0 * ease(f.k, 0.35)
		var dobla := sin(op.tiempo * 1.3 + d.x * 5.0) * 16.0
		var ejes := PackedVector2Array()
		var anchos := PackedFloat32Array()
		for i in 19:
			var u := i / 18.0
			var alza := pow(sin(pow(u, 0.8) * PI), 0.8) * 92.0
			ejes.append(f.p + d * (95.0 + largo * u) + n * dobla * u * u + Vector2(0, -alza * f.k))
			var nudo := exp(-pow((u - 0.36) * 11.0, 2.0)) + exp(-pow((u - 0.70) * 13.0, 2.0))
			anchos.append(lerpf(58.0, 23.0, u) * (1.0 + 0.24 * nudo))
		# La sombra cae al suelo, más lejos cuanto más alto va el dedo.
		var suelo := PackedVector2Array()
		for lado: float in [-1.0, 1.0]:
			for i in 19:
				var j: int = i if lado < 0.0 else 18 - i
				var u := j / 18.0
				suelo.append(f.p + d * (95.0 + largo * u) + n * (dobla * u * u + lado * anchos[j]) + Vector2(44, 40) * sin(u * PI))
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
				tonos.append(Color(luz * 0.92, luz * 0.86, luz * 0.80, smoothstep(0.0, 0.07, u)))
				uves.append(Vector2(lerpf(0.36, 0.80, u), 0.47 + 0.15 * e))
				if i > 0 and j > 0:
					var q := i * 7 + j
					caras.append_array([q - 8, q - 7, q, q - 8, q, q - 1])
		RenderingServer.canvas_item_add_triangle_array(_lona.get_canvas_item(), caras, puntos, tonos, uves, PackedInt32Array(), PackedFloat32Array(), piel.get_rid())

# El Cerco se resiste por tercios: en cada uno se encoge, da un respiro y vuelve con más.
func _resistir(delta: float) -> void:
	var total := float(_boca.total)
	if _aguanta > 0.0:
		_aguanta -= delta
		if _aguanta <= 0.0:
			_fase -= 1
			_boca["suelo"] = total * (_fase - 1) / 3.0 if _fase > 1 else -INF
		return
	if _fase <= 1 or float(_boca.vida) > float(_boca.suelo) + 1.0:
		return
	_aguanta = 4.0
	op.sacudida = 20.0
	op.sonido("rugido", 4.0, 0.42)
	op.atmosfera.destello(_boca.p, 1100.0, Color(0.42, 1.0, 0.10, 0.55), 1.1)
	op.estallido.soltar_onda(_boca.p, 900.0, 0.0)
	op.aliviar(0.2)
	op.colosos.nacer(_boca.p + Vector2(-60.0, 330.0), 640.0)
	dice("Se está encogiendo. No pare." if _fase == 3 else "Un esfuerzo más, capitán. Ya casi no abre.", "wilk")

# --- 7. Goldstone ---

func _goldstone() -> void:
	await _abre("GOLDSTONE · 07:30", m(236, 520), NORTE, 0.0, true)
	op.camara = op.tanque.position
	op.acerca = 0.9
	await espera(0.6)
	await habla("Control, la doctora supo de esa grieta un minuto antes de que se abriera. ¿Quién es?", "mori")
	op.camara = m(ANTENA.x, ANTENA.y + 4)
	op.suave = 0.5
	op.acerca = 0.62
	await habla("Elena Kern. Física. Trabajó en una empresa privada y salió en malos términos. El ejército la contrató hace dos años para un programa de señales, en las antenas de Goldstone. Aquí al lado.", "control")
	await habla("Control, Goldstone. Primero fueron por la munición. Después por la energía. Ahora vienen por las antenas. Los oigo desde aquí.", "kern")
	op.suave = 1.0
	await habla("Esas antenas no se pueden mover, y sin ellas peleamos a ciegas. Blindado Uno: proteja a la doctora Kern a cualquier costo.", "control")
	await volver()
	orden = "LLEGUE A GOLDSTONE"
	var sitio := m(262, 352)
	destino = sitio
	_carga(op.tanque.position, NORTE, 1000.0, 70)
	var sale := 6.0
	while op.distancia(destino) > 420.0:
		sale -= await op.cuadro
		if sale <= 0.0:
			sale = 8.0
			_carga(op.tanque.position, NORTE + randf_range(-1.0, 1.0), 980.0, 60)
	op.tablero.cambiar_tema()
	orden = "DEFIENDA LAS ANTENAS"
	_cuida = {"nombre": "ESTACIÓN GOLDSTONE", "p": m(250, 326), "r": 330.0, "vida": 900.0, "total": 900.0, "cae": ["GOLDSTONE CALLÓ", "Sin las antenas, nadie sabrá dónde se abre la próxima."]}
	for q: Array in [[238, 334, 1.8], [264, 334, 1.2]]:
		_tropa.append(aliado("peloton", q[0], q[1], q[2], [], 5))
	for i in (2 if _corto else 17):
		_carga(m(250, 340), [PI / 2.0, 0.5, 2.6, 1.0, 2.1][i % 5], 1150.0, 76 + i * 5, 1.35)
		if i == 2:
			dice("Vienen por tres lados. Dejan uno libre. Quieren que se vayan.", "kern")
		if i == 5 or i == 11:
			op.colosos.nacer(m(250 + (70 if i == 5 else -60), 395), 700.0)
		if i == 8:
			op.aviacion.pasada(m(250, 372), false)
		if i == 14:
			op.aviacion.bombardeo(m(250, 388), true)
		await espera(5.0)
	await hasta(func() -> bool: return op.marea.activas() < 30 and op.colosos.lista.is_empty(), 2.0 if _corto else 45.0)
	_cuida = {}
	op.tablero.cambiar_tema()
	orden = ""
	destino = Vector2.ZERO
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

# --- 8. De vuelta en el museo ---

func _de_vuelta() -> void:
	await _abre("EL MUSEO", m(2076, 1318), 0.0, 0.0, true)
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
	for f in _dedos:
		f.k = move_toward(f.k, 1.0, delta * 3.0)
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
		return
	_muerde -= delta
	if _muerde <= 0.0:
		_muerde = 0.5
		var cerca: Vector2i = op.marea.golpear(_cuida.p, _cuida.p, _cuida.r, 0.0, 30)
		if cerca.x > 0:
			_cuida.vida -= minf(cerca.x, 9.0) * 0.5
			op.sonido("bala_metal", -6.0, 0.7)
		elif _cuida.vida < _cuida.total:
			_cuida.vida = minf(_cuida.total, _cuida.vida + 5.0)
		if _cuida.vida <= 0.0:
			op.perder(_cuida.cae[0], _cuida.cae[1])

# Solo para las pruebas: las zonas de la misión, de punta a punta.
func _recorrer() -> void:
	for tramo: Array in [[1700, 1310], [1590, 1303], [1700, 1306], [1652, 744], [1470, 692]]:
		orden = "LLEGA: %d, %d" % tramo
		destino = m(tramo[0], tramo[1])
		await hasta_cerca(destino, 300.0)
	print("RESULTADO recorrido a los %d s" % int(op.tiempo))
	get_tree().quit()
