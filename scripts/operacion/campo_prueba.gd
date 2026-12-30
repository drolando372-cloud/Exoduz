# El laboratorio de pruebas: campo de tiro controlado por grietas cerrables y oleadas medidas.
# Solo usa los enemigos reales existentes (Rastreadores y Caudillos), con un registro extensible
# para conectar futuras unidades cuando estén listas sus imágenes y sonidos.
extends "res://scripts/operacion/mision.gd"

const NORTE := -PI / 2.0
const PUESTOS := [1930, 1980, 2030, 2130, 2180]
const BLINDADOS := [1955, 2005, 2055, 2105, 2155]
const PELOTONES := [1942, 1992, 2018, 2068, 2092, 2142]
# Posiciones de las grietas (máximo 3 visibles a la vez en grietas_negras.gd / cielo.gdshader).
const PUNTOS_GRIETA := [Vector2(2064, 366), Vector2(2008, 372), Vector2(2120, 372)]
const VIDA_GRIETA := 3200.0
const REAPERTURAS := [-1.0, 12.0, 25.0, 45.0]
const INTERVALOS := [6.0, 12.0, 20.0, 30.0]
# Autos cruzados en el camino a la línea y árboles sueltos alrededor.
const AUTOS := [["coche_0", 2081, 437, 0.3], ["coche_3", 2074, 419, 1.4], ["coche_5", 2088, 425, -0.5], ["coche_2", 2006, 453.4, 0.2], ["coche_7", 2098, 446, 0.9], ["coche_4", 2020, 456.6, 3.0], ["coche_1", 2104, 428, 1.8], ["coche_6", 2016, 438, -0.8], ["coche_0", 2146, 436, 2.8], ["coche_2", 1975, 436, 0.6], ["coche_4", 2172, 437, 1.2]]
# Árboles por debajo de los que se pasa: tipo, lugar, giro, ancho de la copa y altura.
const ARBOLES := [["fi_josue_alto", 2062, 431, 1.0, 270, 175], ["fi_josue_alto", 2074, 427, 0.4, 285, 190], ["fi_josue_joven", 2061, 420, 2.0, 190, 135], ["fi_josue_alto", 2079, 414, 2.4, 260, 170], ["fi_josue_seco", 2020, 430, 0.8, 210, 150], ["fi_josue_alto", 2008, 440, 1.7, 270, 180], ["fi_josue_alto", 1970, 444, 1.6, 275, 180], ["fi_josue_joven", 1957, 449, 0.2, 200, 140], ["fi_josue_alto", 2093, 418, 2.9, 260, 170], ["fi_josue_joven", 2150, 446, 2.7, 190, 135], ["fi_josue_alto", 2140, 421, 0.9, 270, 180]]
const COPAS := {"fi_josue_alto": "alto_copa_mezquite", "fi_josue_joven": "alto_copa_josue", "fi_josue_seco": "alto_copa_seca"}
# Por dónde suben los refuerzos sin meterse en un edificio.
const CARRILES := [1935, 1968, 2016, 2069, 2100, 2147, 2190]

var hora := 0.0
var _tanques: Array = []
var _blindados: Array = []
var _pelotones: Array = []
# Cada ranura: {o: Dictionary, pos: Vector2, reabre_en: float, abriendo: bool, cerrada_antes: bool}
var _ranuras: Array[Dictionary] = []
var _grietas_objetivo := 0
var _grietas_cerradas := 0
var _oleada_reloj := 4.0
var _salva := 16.0
var _aire := 24.0
var _bombas := 48.0
var _luz := 0.0
var _refuerzo := 10.0
var _obuses: Array[Dictionary] = []
# Medición en tiempo real.
var _cuadros := 0
var _suma := 0.0
var _fps := 60.0
var _aguanto := 0
var _bien := 0.0
var _rotulo: Label
var _reloj_real := 0

func empezar(_desde_puesto: bool) -> void:
	guardia = [0, 0]
	goteo = 0
	dureza = 0.42
	op.manadas.sordas = true
	op.mundo.nidos.clear()
	op.permite.motor = false
	op.permite.artilleria = true
	op.permite.a10 = true
	op.avisos_dados["apagado"] = true
	if int(Misiones.ajuste("apoyo")) == 1:
		op.recarga_artilleria = 5.0
		op.recarga_a10 = 5.0
	else:
		op.recarga_artilleria = op.RECARGA_ARTILLERIA
		op.recarga_a10 = op.RECARGA_A10
	op.artilleria = op.recarga_artilleria
	op.a10 = op.recarga_a10
	hora = op.atmosfera.noche
	var i := 0
	for a: Array in AUTOS + ARBOLES:
		var o: Dictionary = op.mundo._poner(a[0], m(a[1], a[2]), a[3], float(a[4]) if a.size() > 4 else 0.0)
		op.mundo._archivar(o)
		if a.size() > 4:
			op.alturas.copa(o, COPAS[a[0]] if i % 3 > 0 or a[0] != "fi_josue_alto" else "alto_copa_josue", a[4], a[5])
			i += 1
	_levantar()
	op.alturas.levantar_mapa()
	colocar(m(1948, 455), 0.0)
	if int(Misiones.ajuste("remolque")) == 1:
		_preparar_remolque()
	for x: int in _centrales(PUESTOS, "tanques"):
		_tanques.append(_en_linea("tanque", x, 402))
	for x: int in _centrales(BLINDADOS, "blindados"):
		_blindados.append(_en_linea("blindado", x, 416))
	for x: int in _centrales(PELOTONES, "pelotones"):
		_pelotones.append(_en_linea("peloton", x, 407, 6))
	op.invulnerable = op.invulnerable or int(Misiones.ajuste("dano")) == 1
	_preparar_grietas()
	_rotulo = Estilo.texto("", 18, Estilo.HUESO)
	_rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	op._capa.add_child(_rotulo)
	op._capa.move_child(_rotulo, 1)
	_actualizar_rotulo()
	_guion()

# Prepara un vehículo aliado averiado junto al jugador y un taller cercano para probar el cable.
func _preparar_remolque() -> void:
	var id_aliado := "m4a3e8" if str(op.tanque.v.id) != "m4a3e8" else "brdm1"
	var averiado: Node2D = op.aparcar(id_aliado, m(1958, 455), 0.0)
	op.sumar(averiado)
	averiado.caido = true
	averiado.integridad = 0.0
	averiado.faros = false
	averiado.auxilio = 0.0
	op._contar()
	var hay_taller := false
	for e: Dictionary in op.especiales:
		if e.tipo == "estacion" and e.p.distance_to(m(2040, 449)) < 600.0:
			hay_taller = true
			break
	if not hay_taller:
		var t: Dictionary = op.mundo._poner("estacion", m(2040, 449), 0.0)
		t["reserva"] = 2.0
		t.solido = false
		t["dentro"] = true
		op.especiales.append(t)
		op.mundo.cruz(t.p)

# Los primeros puestos desde el centro de la línea hacia fuera.
func _centrales(puestos: Array, clave: String) -> Array:
	var orden_x := puestos.duplicate()
	orden_x.sort_custom(func(a: int, b: int) -> bool: return absi(a - 2070) < absi(b - 2070))
	return orden_x.slice(0, int(Misiones.ajuste(clave)))

# Prepara las ranuras reales de grietas cerrables en el campo norte.
func _preparar_grietas() -> void:
	_grietas_objetivo = clampi(int(Misiones.ajuste("grietas")), 0, PUNTOS_GRIETA.size())
	_ranuras.clear()
	var existentes: Array[Dictionary] = []
	for o: Dictionary in op.especiales:
		if o.tipo == "grieta":
			existentes.append(o)
	for i in _grietas_objetivo:
		var pos := m(PUNTOS_GRIETA[i].x, PUNTOS_GRIETA[i].y)
		var g: Dictionary
		if i < existentes.size():
			g = existentes[i]
			op.mundo.trasladar(g, pos, 0.0)
		else:
			g = op.mundo._poner("grieta", pos, 0.0, 480.0)
			g["grupo"] = 30 + i
			g["clave"] = op.especiales.size()
			g["total"] = VIDA_GRIETA
			g.vida = VIDA_GRIETA
			g["abre"] = 0.0
			g["dormida"] = true
			g.vivo = false
			g.solido = false
			op.mundo._archivar(g)
			op.especiales.append(g)
		g["total"] = VIDA_GRIETA
		g.vida = VIDA_GRIETA
		g["dormida"] = true
		g.vivo = false
		g.solido = false
		g["abre"] = 0.0
		g.erase("carga")
		g.erase("sello")
		_ranuras.append({"o": g, "pos": pos, "reabre_en": 0.0, "abriendo": false, "cerrada_antes": true})

# Abre una grieta específica y deja su colisión/render listos para que el jugador pueda cerrarla.
func _abrir_ranura(r: Dictionary) -> void:
	if r.abriendo:
		return
	r.abriendo = true
	r.cerrada_antes = false
	var o: Dictionary = r.o
	o.erase("carga")
	o.erase("sello")
	o.erase("dormida")
	o.vivo = true
	o.solido = true
	o.vida = o.total
	o.abre = 0.02
	op.mundo.trasladar(o, r.pos, 0.0)
	await op.abrir_grieta(o, 2.2)
	r.abriendo = false

# Lo que se cruza por encima del camino a la línea.
func _levantar() -> void:
	var alto: Node2D = op.alturas
	for o: Dictionary in op.mundo.cercanos(m(2045, 436), 120.0):
		if o.tipo == "fi_torre":
			op.mundo.rutas.pintar(op.mundo, o, -1)
			o.solido = false
			o["dentro"] = true
	for x: int in [1956, 1975, 2010, 2029, 2048, 2084, 2106]:
		alto.farola(m(x, 459.8), NORTE)
	alto.farola(m(2075.5, 437), PI)
	alto.farola(m(2058.5, 424), 0.0)
	var linea := []
	for p: Array in [[1938, 447, 1.57], [1972, 447, 1.57], [2012, 446, 1.2], [2036, 464, 1.2], [2072, 464, 1.57], [2110, 464, 1.57]]:
		linea.append(alto.poste(m(p[0], p[1]), p[2]))
	for i in linea.size() - 1:
		alto.cable(linea[i], linea[i + 1])
	alto.viaducto(1992.5 * 25.6, 420.0 * 25.6, 490.0 * 25.6, 235.0, 25.0 * 25.6, 165.0)
	alto.red(m(2068, 445), 330.0, 0.0)
	alto.red(m(2087, 434), 310.0, 1.57)
	op.mundo._archivar(op.mundo._poner("fi_patrulla", m(2089, 432), NORTE))
	alto.caja("edi_taller", m(2046, 440), 33.3 * 25.6, Rect2(20, 0, 764, 262), 125.0, "edi_taller_techo", Rect2(24, 262, 756, 36), true)
	alto._solido(m(2042.5, 445.6), 0.0, Vector2(105, 185))
	alto._solido(m(2035.0, 445.2), 0.0, Vector2(80, 95))
	alto.caja("edi_almacen", m(2122, 441), 30.0 * 25.6, Rect2(0, 20, 434, 252), 110.0, "", Rect2(), false)
	alto.porton(m(1966, 455), 390.0, PI / 2.0)
	alto.torre_agua(m(2162, 442), 235.0)

func _en_linea(tipo: String, x: float, y: float, cuantos: int = 0) -> Node2D:
	var u := aliado(tipo, x, y, NORTE, [], cuantos)
	u.vigila = u.position + Vector2(0, -900)
	u.vida *= 2.2 if cuantos > 0 else 1.6
	u.maxima = u.vida
	return u

func _guion() -> void:
	op.tablero.anunciar("LABORATORIO DE PRUEBAS")
	orden = "PRUEBA DE GRIETAS Y ARMAS" if _grietas_objetivo > 0 else "PRUEBA LIBRE DE CAMPO"
	destino = m(2064, 402)
	op.amplia = 0.90
	await espera(1.0)
	if _grietas_objetivo > 0:
		for i in _ranuras.size():
			_abrir_ranura(_ranuras[i])
			await espera(0.45)
		dice("Grietas abiertas en el campo norte. Puede cerrarlas a cañonazos, con artillería o A-10.", "wilk")
		op.bengala(m(2064, 368), 14.0, 1400.0)
	else:
		dice("Modo libre sin grietas. Use la pausa para abrir oleadas o cambiar la batalla.", "wilk")
	if int(Misiones.ajuste("remolque")) == 1:
		dice("Tiene un aliado averiado al lado. Acérquese para probar el cable de remolque y el taller.", "wilk")

func avanzar(delta: float) -> void:
	_medir()
	op.marea.ascuas.visible = false
	op.alturas.avanzar(delta)
	_actualizar_grietas(delta)
	_actualizar_oleadas(delta)
	_apoyar(delta)
	_reforzar(delta)

# Controla el estado de las grietas: detecta cierres y programa reaperturas si corresponde.
func _actualizar_grietas(delta: float) -> void:
	var reabre_seg: float = REAPERTURAS[clampi(int(Misiones.ajuste("reabre")), 0, REAPERTURAS.size() - 1)]
	for r: Dictionary in _ranuras:
		var o: Dictionary = r.o
		if o.vivo:
			r.cerrada_antes = false
			continue
		if not r.cerrada_antes and not r.abriendo:
			r.cerrada_antes = true
			_grietas_cerradas += 1
			op.tablero.anunciar("GRIETA CERRADA (%d)" % _grietas_cerradas)
			if reabre_seg > 0.0:
				r.reabre_en = reabre_seg
		elif reabre_seg > 0.0 and r.reabre_en > 0.0 and not r.abriendo:
			r.reabre_en -= delta
			if r.reabre_en <= 0.0:
				_abrir_ranura(r)

# Emite oleadas controladas desde las grietas abiertas según tipo, cantidad, intervalo y tope.
func _actualizar_oleadas(delta: float) -> void:
	var tipo_idx := int(Misiones.ajuste("enemigo"))
	if tipo_idx == 3:
		return # Solo grietas
	var tope := int(Misiones.ajuste("tope"))
	if tope <= 0 and tipo_idx != 2:
		return
	var vivas: Array[Dictionary] = []
	for r: Dictionary in _ranuras:
		if r.o.vivo and not r.abriendo:
			vivas.append(r.o)
	if vivas.is_empty():
		return
	_oleada_reloj -= delta
	if _oleada_reloj > 0.0:
		return
	_oleada_reloj = INTERVALOS[clampi(int(Misiones.ajuste("intervalo")), 0, INTERVALOS.size() - 1)]
	var cantidad := int(Misiones.ajuste("oleada"))
	for o: Dictionary in vivas:
		_spawnear_desde_grieta(o, tipo_idx, cantidad, tope)

# Registro extensible de enemigos reales del proyecto.
# tipo_idx: 0 = Mixto, 1 = Rastreadores, 2 = Caudillos, 3 = Solo grietas
func _spawnear_desde_grieta(o: Dictionary, tipo_idx: int, cantidad: int, tope: int) -> void:
	match tipo_idx:
		0: # Mixto: Rastreadores + Caudillo ocasional (hasta 4 activos)
			var libres := maxi(0, mini(tope, op.marea.MAXIMO - 100) - op.marea.cantidad)
			if libres > 0:
				brotar(o, mini(cantidad, libres), 1.15)
			if op.colosos.lista.size() < 4:
				op.colosos.nacer(o.p + Vector2(randf_range(-160, 160), 120), 900.0)
		1: # Solo Rastreadores
			var libres := maxi(0, mini(tope, op.marea.MAXIMO - 100) - op.marea.cantidad)
			if libres > 0:
				brotar(o, mini(cantidad, libres), 1.15)
		2: # Solo Caudillos (usa el tamaño de oleada acotado para no colapsar el móvil)
			var tope_caudillos := mini(6, maxi(1, int(ceil(float(cantidad) / 25.0))))
			if op.colosos.lista.size() < tope_caudillos:
				op.colosos.nacer(o.p + Vector2(randf_range(-160, 160), 120), 900.0)

# Acción manual desde la pausa: reabre grietas cerradas y lanza una oleada inmediata.
func forzar_oleada() -> void:
	for r: Dictionary in _ranuras:
		if not r.o.vivo and not r.abriendo:
			r.reabre_en = 0.0
			_abrir_ranura(r)
	_oleada_reloj = 0.25
	op.tablero.anunciar("OLEADA SOLICITADA")

# Acción manual desde la pausa: limpia Rastreadores y Caudillos para empezar otra medición.
func limpiar_campo() -> void:
	vaciar()
	op.colosos.lista.clear()
	if op.trepadores != null:
		op.trepadores.lista.clear()
	op.tablero.anunciar("CAMPO DESPEJADO")

# --- Apoyo automático opcional ---

func _donde_mas() -> Vector2:
	if not _ranuras.is_empty():
		for r: Dictionary in _ranuras:
			if r.o.vivo:
				return r.o.p
	return m(2064, 366)

func _apoyar(delta: float) -> void:
	for i in range(_obuses.size() - 1, -1, -1):
		var o := _obuses[i]
		o.t -= delta
		if o.t < 1.15 and not o.silba:
			o.silba = true
			op.sonido("silbido", -7.0 - clampf(o.p.distance_to(op.tanque.position) / 300.0, 0.0, 10.0), randf_range(0.88, 1.15))
		if o.t <= 0.0:
			_obuses.remove_at(i)
			op.explotar(o.p, 180.0, 280.0, true, {}, Vector2.INF, 3, false, 215.0)
	if op.atmosfera.noche > 0.4 and not op.tanque.caido:
		_luz -= delta
		if _luz <= 0.0:
			_luz = 8.0
			op.bengala(m(clampf(op.tanque.position.x / 25.6 + randf_range(-34, 34), 1880, 2220), randf_range(362, 378)), 16.0, 1350.0)
	if int(Misiones.ajuste("ia_apoyo")) != 1:
		return
	_salva -= delta
	_aire -= delta
	_bombas -= delta
	if _salva <= 0.0:
		_salva = randf_range(16.0, 24.0)
		var c := _donde_mas()
		dice("Fuego de batería en camino.", "control")
		for i in 9:
			_obuses.append({"p": c + Vector2(randfn(0.0, 320.0), randfn(0.0, 140.0) - 40.0), "t": 1.6 + i * 0.26 + randf() * 0.2, "silba": false})
	if _aire <= 0.0:
		_aire = randf_range(28.0, 36.0)
		op.aviacion.pasada(_donde_mas(), randf() < 0.5)
	if _bombas <= 0.0:
		_bombas = randf_range(58.0, 72.0)
		dice("Avión entrando sobre la zona.", "control")
		op.aviacion.bombardeo(_donde_mas() + Vector2(0, -100), randf() < 0.5)

# Por cada aliado caído de la línea llega otro desde atrás.
func _reforzar(delta: float) -> void:
	_refuerzo -= delta
	if _refuerzo > 0.0:
		return
	_refuerzo = 10.0
	for grupo: Array in [[_tanques, _centrales(PUESTOS, "tanques"), "tanque", 402.0, 0], [_blindados, _centrales(BLINDADOS, "blindados"), "blindado", 416.0, 0], [_pelotones, _centrales(PELOTONES, "pelotones"), "peloton", 407.0, 6]]:
		for i in grupo[0].size():
			var u: Variant = grupo[0][i]
			if is_instance_valid(u) and not u.caido:
				continue
			var x: float = grupo[1][i] + (8.5 if randf() < 0.5 else -8.5)
			var carril: float = CARRILES[0]
			for c: int in CARRILES:
				if absf(c - x) < absf(carril - x):
					carril = c
			var nuevo := _en_linea(grupo[2], carril, 474.0, grupo[4])
			nuevo.ir(camino([[carril, 440.0], [carril, 420.0], [x, grupo[3] + 5.0]]), 1.1)
			grupo[0][i] = nuevo
			return

func cambiar_hora() -> void:
	hora = 0.0 if hora >= 0.5 else 1.0
	op.atmosfera.pasar_a(hora, 14.0, hora < 0.5)

# --- Medición ---

func _grietas_vivas() -> int:
	var n := 0
	for r: Dictionary in _ranuras:
		if r.o.vivo:
			n += 1
	return n

func _actualizar_rotulo() -> void:
	if _rotulo == null:
		return
	var vivos: int = op.marea.cantidad
	var caudillos: int = op.colosos.lista.size()
	_rotulo.text = "GRIETAS %d/%d · CERRADAS %d · VIVOS %d · CAUDILLOS %d · FPS %d · BAJAS %d" % [_grietas_vivas(), _grietas_objetivo, _grietas_cerradas, vivos, caudillos, roundi(_fps), op.muertes.rastrero + op.muertes.coloso]
	_rotulo.position = Vector2(maxf(20.0, op.get_viewport_rect().size.x - _rotulo.size.x - 110.0), 34.0)

func _medir() -> void:
	var ahora := Time.get_ticks_usec()
	var paso := (ahora - _reloj_real) / 1e6
	_reloj_real = ahora
	if paso > 0.5:
		return
	_cuadros += 1
	_suma += paso
	if _suma < 1.0:
		return
	_fps = _cuadros / _suma
	_cuadros = 0
	_suma = 0.0
	var pide := float(Engine.max_fps) if Engine.max_fps > 0 else 60.0
	if _fps > pide * 0.85:
		_bien += 1.0
		if _bien >= 2.0:
			_aguanto = maxi(_aguanto, op.marea.cantidad)
	else:
		_bien = 0.0
	_actualizar_rotulo()

func parte() -> String:
	return "Grietas activas: %d/%d · Cerradas: %d · Rastreadores vivos: %d · Caudillos: %d · Bajas: %d · Pico estable: %d" % [_grietas_vivas(), _grietas_objetivo, _grietas_cerradas, op.marea.cantidad, op.colosos.lista.size(), op.muertes.rastrero + op.muertes.coloso, _aguanto]
