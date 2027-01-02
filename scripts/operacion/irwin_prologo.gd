# Prólogo: el último ejercicio, once segundos, la línea, la avenida y el museo. Todo ocurre en el
# mapa; la cámara va y viene sin que cambie el dibujo. Sigue el guion aprobado escena por escena.
extends "res://scripts/operacion/campo_prueba.gd"

# Árboles por debajo de los que se pasa: tipo, lugar, giro, ancho de la copa y altura.
const ARBOLES := [["fi_josue_alto", 2062, 431, 1.0, 270, 175], ["fi_josue_alto", 2074, 427, 0.4, 285, 190], ["fi_josue_joven", 2061, 420, 2.0, 190, 135], ["fi_josue_alto", 2079, 414, 2.4, 260, 170], ["fi_josue_seco", 2020, 430, 0.8, 210, 150], ["fi_josue_alto", 2008, 440, 1.7, 270, 180], ["fi_josue_alto", 1970, 444, 1.6, 275, 180], ["fi_josue_joven", 1957, 449, 0.2, 200, 140], ["fi_josue_alto", 2093, 418, 2.9, 260, 170], ["fi_josue_joven", 2150, 446, 2.7, 190, 135], ["fi_josue_alto", 2140, 421, 0.9, 270, 180]]
const COPAS := {"fi_josue_alto": "alto_copa_mezquite", "fi_josue_joven": "alto_copa_josue", "fi_josue_seco": "alto_copa_seca"}

# Los siete de la línea, de oeste a este; el hueco de 2080 es el suyo.
const TANQUES := [[7, 1880], [6, 1930], [5, 1980], [4, 2030], [3, 2130], [2, 2180]]
const PUESTO := Vector2(2080, 402)
const RUTA_BUS := [[2059, 762], [2059, 1190], [2047.5, 1215], [2047.5, 1256], [2052, 1300], [2068, 1319], [2104, 1319]]
const GRIETA_LINEA := Vector2(2080, 349)

var _boca := {}
var _brecha := {}
var _numeros := {}
var _bus: Node2D
var _dispara := false
# La batalla: qué puerta se golpea, si el muro tira y cuánto falta para el siguiente golpe.
var _golpean := 0.0
var _golpe_en := 0.0
var _muro_tira := false
# El ciclo de la grieta del patio: abierta del todo solo mientras deja salir a uno.
var _ciclo := -1.0
var _intacta := 0.0
# Afuera del portón: cuántos se mantienen golpeando, y cuándo suelta otra tanda la grieta de la línea.
var _afuera := 0
var _llega := 0.0
var _suelta_en := 0.0
var _obus := {}
# Estado de la horda de la línea (antes heredado de campo_prueba.gd).
var _tope := 0
var _vierte := 0.0

func empezar(_desde_puesto: bool) -> void:
	dureza = 0.42
	piso = 0.34
	op.permite.canon = false
	op.permite.artilleria = false
	op.permite.a10 = false
	op.permite.geran3 = false
	for o: Dictionary in op.especiales:
		if o.tipo == "grieta":
			if o.grupo == 1:
				_boca = o
			else:
				_brecha = o
	var i := 0
	for a: Array in ARBOLES:
		var o: Dictionary = op.mundo._poner(a[0], m(a[1], a[2]), a[3], float(a[4]))
		op.mundo._archivar(o)
		op.alturas.copa(o, COPAS[a[0]] if i % 3 > 0 or a[0] != "fi_josue_alto" else "alto_copa_josue", a[4], a[5])
		i += 1
	_levantar()
	_patio()
	cielo_abierto()
	_historia(int(guardado("etapa", 1)))

func trecho() -> float:
	return 0.05

func parte() -> String:
	return ""

func convoy_estado() -> Array:
	if _bus == null or not is_instance_valid(_bus) or _bus.oculta:
		return []
	return [{
		"num": "BUS",
		"vida": maxf(0.0, _bus.vida),
		"maxima": maxf(1.0, _bus.maxima),
		"caido": _bus.caido,
		"frenado": false
	}]

func _historia(etapa: int) -> void:
	if etapa <= 1:
		await _ejercicio()
		await _once_segundos()
	if etapa <= 2:
		await _la_linea(etapa == 2)
	if etapa <= 3:
		await _la_avenida(etapa == 3)
		await _el_museo()
	await _la_entrada(etapa == 4)

func _hora(cual: float) -> void:
	op.atmosfera.noche = cual
	op.atmosfera.hora = cual

# --- 1. El último ejercicio ---

func _formar_linea() -> void:
	for dato: Array in TANQUES:
		_numeros[dato[0]] = _en_linea("tanque", dato[1], 402)
	for x: int in BLINDADOS:
		_blindados.append(_en_linea("blindado", x, 418))
	for x: int in PELOTONES:
		_pelotones.append(_en_linea("peloton", x, 408, 6))
	for u: Node2D in op.unidades.lista:
		u.intocable = true
		u.callada = true

func _blanco(x: float, y: float) -> Dictionary:
	var o: Dictionary = op.mundo._poner("fi_blancos", m(x, y))
	op.mundo._archivar(o)
	return o

func _ejercicio() -> void:
	_formar_linea()
	var blancos := [_blanco(2080, 378), _blanco(2063, 380), _blanco(2097, 380)]
	op.cine(true)
	op.tablero.anunciar("FORT IRWIN, CALIFORNIA · 16:30")
	_practicar()
	dice("Blindado Uno, aquí Control. Último ejercicio de la jornada. Ocupe su puesto en la línea. Cambio.", "control")
	dice("Motor en temperatura. Cuando ordene, capitán.", "wilk")
	await viaje(m(1985, 640), 0.115, m(2040, 470), 0.17, 5.0)
	await viaje(m(2040, 470), 0.17, op.tanque.position, 0.52, 6.5)
	await volver()
	orden = "VAYA A SU PUESTO"
	destino = m(PUESTO.x, PUESTO.y)
	await leccion("mover", "ARRASTRE PARA CONDUCIR\nEl tanque va hacia donde empuja la palanca")
	await hasta(func() -> bool: return op.tanque.position.distance_to(op.mundo.inicio) > 420.0)
	await leccion("orden", "SU ORDEN\nAquí lee lo que toca hacer. La flecha amarilla lo lleva.")
	await leccion("mapa", "SU MAPA\nTóquelo cuando quiera ver todo el lugar.")
	await hasta_cerca(destino, 110.0)
	op.permite.canon = true
	destino = blancos[0].p
	orden = "DISPARE A LOS BLANCOS"
	dice("Blanco al frente, ochocientos metros. Cañón cargado.", "acosta")
	if blancos[0].vivo:
		await leccion("apuntar", "ARRASTRE PARA APUNTAR\nLa torreta gira despacio: espere a que llegue al círculo.", func() -> Vector2: return blancos[0].p)
	op.apuntar_a(blancos[0].p)
	await leccion("fuego", "TOQUE FUEGO\nEl proyectil cae donde está la mira", func() -> Vector2: return blancos[0].p)
	await hasta(func() -> bool: return blancos.any(func(o: Dictionary) -> bool: return not o.vivo))
	await espera(0.5)
	dice("Impacto. Blanco destruido.", "acosta")
	await leccion("texto", "LA AMETRALLADORA\nDispara sola hacia donde usted apunta.\nEl cañón es para lo grande y para los montones.")
	await hasta(func() -> bool:
		var quedan := blancos.filter(func(o: Dictionary) -> bool: return o.vivo)
		if not quedan.is_empty():
			destino = quedan[0].p
		return quedan.is_empty())
	destino = Vector2.ZERO
	orden = ""
	await espera(1.0)
	await habla("Control, Blindado Uno. Tres blancos, tres impactos. Cambio.", "mori")
	await habla("Recibido, Blindado Uno. Buen tiro. Aseguren las armas y regresen a la base.", "control")

# Los de al lado también practican.
func _practicar() -> void:
	_dispara = true
	while _dispara and not op.terminado:
		await espera(randf_range(1.2, 2.6))
		if _dispara and not op.tablero.salta_todo:
			var u: Node2D = _numeros.values().pick_random()
			op.unidades.canonazo(u, u.position + Vector2(randf_range(-90, 90), -880))
		else:
			await op.cuadro

# --- 2. Once segundos ---

func _once_segundos() -> void:
	_dispara = false
	op.permite.canon = false
	op.cine(true)
	op.camara = op.tanque.position
	op.acerca = 0.95
	op.principal.sonido.musica(0.0)
	op.principal.sonido.musica_estado("silencio")
	op.atmosfera.pasar_a(0.24, 40.0)
	op.tablero.anunciar("17:12")
	var intro_script: GDScript = load("res://scripts/interfaz/intro_diagnostico.gd")
	var intro: CanvasLayer = intro_script.new() as CanvasLayer
	op.add_child(intro)
	await intro.terminada
	op.pantalla.cerrar()
	op.sacudida = 0.0
	await espera(0.6)
	await habla("Capitán, se cayeron todos los satélites de golpe. Y esa señal entró hasta por la radio que estaba apagada.", "mori")
	await _el_primero()

func _el_anillo() -> void:
	var p: Control = op.pantalla
	var ancho: float = maxf(p.size.x / 1344.0, p.size.y / 756.0)
	p.abrir("fondo_anillo", 28.0, Vector2(672, 378), ancho, Vector2(0.10, 0.12))
	op.tablero.anunciar("CÁRPATOS · 03:12")
	# Sentados mirando a sus pantallas, en las sillas que ya están dibujadas.
	for s: Array in [["tecnico", 262, 206, 2.7, "escribe"], ["cientifico", 238, 318, 3.3, "escribe"], ["cientifica", 377, 221, 2.7, "escribe"], ["tecnico", 345, 320, 3.2, "escribe"], ["cientifico", 459, 318, 3.2, "escribe"],
			["cientifico", 240, 447, 3.1, "escribe"], ["tecnico", 268, 563, 2.6, "escribe"], ["cientifica", 354, 448, 3.1, "escribe"], ["cientifico", 480, 497, 2.7, "escribe"], ["tecnico", 372, 122, 1.4, "escribe"]]:
		p.persona(s[0], Vector2(s[1], s[2]), s[3], s[4])
	var el: Dictionary = p.persona("cientifico", Vector2(505, 376), 0.0, "senala")
	var ella: Dictionary = p.persona("cientifica", Vector2(486, 250), 0.35, "")
	p.persona("oficinista", Vector2(512, 462), 0.3, "bebe")
	# Dos técnicos caminan por la pasarela de la máquina.
	for s: Array in [[700, 180, 30.0], [860, 580, -26.0]]:
		var g: Dictionary = p.persona("tecnico", Vector2(s[0], s[1]), 0.0)
		g.v = Vector2(s[2], 0)
	await espera(2.2)
	await _acercar(Vector2(470, 350), ancho * 1.55, 2.6)
	await habla("Campo estable al noventa y ocho por ciento. Subiendo a potencia máxima.", "operador")
	ella.v = Vector2(26, 120).normalized() * 48.0
	ella["hasta"] = Vector2(500, 336)
	await espera(1.2)
	ella.pose = "alto"
	await habla("Espere. El receptor ya registró la prueba. Completa. Once segundos exactos.", "operadora")
	el.pose = ""
	el.g = -1.4
	await habla("No puede ser. Todavía no la hemos empezado.", "operador")
	await _acercar(Vector2(760, 378), ancho * 1.12, 1.6)
	# Se va la luz; cuando vuelve, no hay nadie, y en la máquina falta el suelo.
	op.sonido("apagado", 4.0, 0.6)
	p.luz = 0.0
	op.sacudida = 6.0
	await espera(1.5)
	p.gente.clear()
	p.partir(Vector2(937, 380), 128.0)
	p.grieta.abre = 0.99
	for k: float in [0.5, 0.0, 0.7, 0.15]:
		p.luz = k
		op.sonido("toque", -4.0, 0.5)
		await espera(0.12)
	p.luz = 0.82
	op.sacudida = 0.0
	await _acercar(Vector2(330, 360), ancho * 1.6, 3.4)
	await espera(0.6)
	await _acercar(Vector2(937, 380), ancho * 1.9, 3.2)
	await espera(1.0)

func _acercar(a: Vector2, z: float, dura: float) -> void:
	var p: Control = op.pantalla
	var de: Vector2 = p.foco
	var z0: float = p.zoom
	var va := 0.0
	while va < dura and not op.tablero.salta_todo:
		va += await op.cuadro
		var k := smoothstep(0.0, 1.0, minf(1.0, va / dura))
		p.foco = de.lerp(a, k)
		p.zoom = lerpf(z0, z, k)

func _nueve_luces() -> void:
	# Bajan de los blindados y miran hacia arriba.
	for x: float in [2074, 2087]:
		persona("wilk" if x < 2080 else "acosta", x, 405, -PI / 2.0)
	persona("mori", 2080, 395.5, -PI / 2.0, "telefono")
	for u in _pelotones:
		u.vigila = u.position + Vector2(260, -240)
	op.camara = m(2080, 403)
	op.acerca = 1.15
	await espera(1.6)
	op.pantalla.llamar(Datos.foto("cine_luces"), "Aiko Mori · grabando", true, 380.0)
	op.sonido("toque")
	await habla("Control, tenemos luces sobre el campo de tiro. Cuento nueve. ¿Hay aviones nuestros en la zona?", "acosta")
	await habla("Negativo, Blindado Uno. El radar no muestra nada.", "control")
	await habla("Mi hermana me está escribiendo desde Tokio. Dice que allá también están.", "mori")
	op.pantalla.colgar()
	await espera(0.4)

func _ciudades() -> void:
	var p: Control = op.pantalla
	var todos := ["oficinista", "abrigo", "estudiante", "abuela", "gorra", "madre", "joven", "hombre", "nino", "anciano"]
	var ancho: float = maxf(p.size.x / 1024.0, p.size.y / 505.0)
	# Lugar, rótulo, dónde se abre, radio, por dónde se camina, cuántos y quiénes.
	var gentio := 1.0 if Calidad.nivel > 0 else 0.55
	for c: Array in [["fondo_tokio", "TOKIO · 10:12", Vector2(505, 262), 120.0, [Rect2(385, 60, 270, 390), Rect2(20, 215, 980, 110), Rect2(610, 330, 90, 110), Rect2(330, 330, 80, 100)], 250, todos],
			["fondo_paris", "PARÍS · 02:12", Vector2(345, 415), 112.0, [Rect2(215, 20, 72, 450), Rect2(735, 20, 72, 450), Rect2(230, 455, 560, 40), Rect2(230, 4, 560, 34), Rect2(275, 150, 90, 200), Rect2(395, 380, 230, 80)], 120, ["abrigo", "oficinista", "estudiante", "madre", "joven", "anciano"]],
			["fondo_rio", "RÍO DE JANEIRO · 22:12", Vector2(800, 225), 122.0, [Rect2(10, 90, 1000, 160), Rect2(10, 255, 1000, 145)], 230, ["playera", "playero", "gorra", "joven", "nino", "playera", "playero"]],
			["fondo_nueva_york", "NUEVA YORK · 20:12", Vector2(690, 240), 116.0, [Rect2(20, 200, 985, 118), Rect2(485, 40, 120, 165), Rect2(620, 20, 190, 180), Rect2(405, 300, 130, 200), Rect2(170, 320, 200, 160)], 230, todos + ["policia"]]]:
		p.abrir(c[0], 10.5, c[2] + Vector2(20, 0), ancho * 1.12, Vector2(0.55, 0.35))
		p.calles.assign(c[4])
		if c[0] == "fondo_paris":
			p.torre = {"r": Rect2(285, 26, 450, 442), "punta": Vector2(512, 248), "cede": 0.0}
		p.multitud(c[4], int(c[5] * gentio), c[6], 7, "telefono")
		op.tablero.anunciar(c[1])
		await _acercar(c[2] + Vector2(10, 0), ancho * 1.2, 1.2)
		p.partir(c[2], c[3])
		op.sonido("desgarro", 5.0, 0.62)
		op.sonido("estalla_lejos", 2.0, 0.7)
		op.sonido("multitud", 0.0)
		op.sacudida = 12.0
		if c[0] == "fondo_paris":
			op.sonido("reja", 4.0, 0.4)
			await _acercar(Vector2(430, 330), ancho * 1.05, 3.4)
		else:
			await _acercar(c[2], ancho * 1.05, 2.5)
	p.cerrar()

func _el_primero() -> void:
	op.tablero.anunciar("FORT IRWIN · 17:14")
	op.camara = Vector2(m(2080, 372))
	op.suave = 0.45
	op.acerca = 0.92
	await espera(1.6)
	var boca := m(GRIETA_LINEA.x, GRIETA_LINEA.y)
	op.camara = m(2080, 358)
	op.acerca = 0.85
	op.sonido("desgarro", 5.0, 0.6)
	await op.abrir_grieta(_brecha, 2.6)
	op.suave = 1.0
	await espera(1.2)
	var g: int = op.marea.nueva_manada(op.marea.VAGA, boca, 0.4)
	_brecha["suelta"] = op.tiempo
	op.marea.nacer(boca, op.manadas.VIDA, g, 1.6)
	op.marea.brio[g] = 0.45
	op.marea.meta[g] = boca + Vector2(0, 260)
	op.sonido("garras", 0.0, 0.8)
	op.acerca = 1.35
	await espera(2.0)
	# Mira a cada tanque, uno por uno.
	for x: float in [-120.0, 90.0, 0.0]:
		op.marea.meta[g] = boca + Vector2(x, 270)
		op.sonido("chasquidos", -4.0, 0.8)
		await espera(0.9)
	var el := aliado("peloton", 2078, 392, NORTE, ["soldado"])
	el.intocable = true
	el.callada = true
	el.oculta = true
	el.ir(camino([[2078, 368]]), 1.1)
	op.camara = m(2079, 360)
	op.acerca = 1.45
	await espera(2.8)
	el.pose = "alto"
	op.marea.meta[g] = boca + Vector2(0, 260)
	await habla("¿Qué... qué es esa cosa? ¡Atención, no es humano!", "soldado")
	op.marea.brio[g] = 5.0
	op.marea.meta[g] = el.position
	op.sonido("chillido", 4.0, 0.9)
	await espera(0.55)
	op.sonido("muerte", 2.0, 1.1)
	op.sacudida = 12.0
	Calidad.vibrar(250)
	el.intocable = false
	el.herida(99999.0)
	await espera(0.7)
	for u: Node2D in op.unidades.lista:
		u.callada = false
	op.marea.brio[g] = 1.0
	op.marea.modo[g] = op.marea.ATACA
	await habla("¡Hombre caído! ¡Hombre caído!", "acosta")
	await habla("A todas las unidades: esto no es un ejercicio. Carguen munición de guerra y formen en la línea.", "control")
	_guardar(2)

func _guardar(etapa: int, mas: Dictionary = {}) -> void:
	var dato := {"etapa": etapa}
	dato.merge(mas)
	op.guardar_punto(dato)

# --- 3. Mantener la línea ---

func _la_linea(retoma: bool) -> void:
	# Los que bajaron ya están otra vez adentro.
	for u: Node2D in op.unidades.lista.duplicate():
		if u.tipo == "gente":
			op.unidades.quitar(u)
	if retoma:
		_formar_linea()
		_hora(0.24)
		colocar(m(PUESTO.x, PUESTO.y), NORTE)
		_brecha.erase("dormida")
		_brecha.vivo = true
		_brecha.abre = 1.0
	for u: Node2D in op.unidades.lista:
		u.callada = false
	op.atmosfera.pasar_a(1.0, 34.0)
	await volver()
	op.tablero.anunciar("17:30")
	op.permite.canon = true
	orden = "MANTENGA SU PUESTO"
	destino = m(PUESTO.x, PUESTO.y)
	cerco = true
	_tope = 170
	brotar(_brecha, 45)
	soltar(m(2110, 320), 60, op.marea.ATACA, 220.0)
	dice("A todas las unidades: nadie abandona la línea. Artillería en camino, diez segundos.", "control")
	await espera(9.0)
	# 1. La nube de polvo y la artillería.
	_tope = 420
	op.permite.artilleria = true
	op.artilleria = op.RECARGA_ARTILLERIA
	var ahi := func() -> Vector2: return m(clampf(op.tanque.position.x / 25.6, 2050, 2110), 372)
	orden = "MARQUE DÓNDE CAE LA ARTILLERÍA"
	await leccion("artilleria", "MANTENGA SALVA Y ARRASTRE\nSuelte cuando el círculo esté sobre la marca", ahi)
	dice("Artillería, Blindado Uno. Coordenadas enviadas. Fuego de eficacia.", "mori")
	var c: Vector2 = ahi.call()
	for i in 12:
		_obuses.append({"p": c + Vector2(randfn(0.0, 420.0), randfn(0.0, 150.0) - 60.0), "t": 1.8 + i * 0.24 + randf() * 0.2, "silba": false})
	orden = "MANTENGA SU PUESTO"
	await espera(9.0)
	# 2. Los siete a la vez.
	_tope = 760
	dice("¡Contacto en todo el frente! ¡Fuego a discreción!", "acosta")
	for ronda in 3:
		for u: Variant in _numeros.values():
			if is_instance_valid(u) and not u.caido:
				op.unidades.canonazo(u, u.position + Vector2(randf_range(-160, 160), randf_range(-780, -560)))
		op.sacudida = maxf(op.sacudida, 12.0)
		await espera(2.6)
	await espera(7.0)
	# 3. Las bengalas: cuántos son.
	op.sonido("aullido", 3.0, 0.62)
	for x: int in [1950, 2030, 2080, 2130, 2205]:
		op.bengala(m(x, 356), 17.0, 1700.0)
	_tope = 1900 if Calidad.nivel > 0 else 1300
	var baja := 0.0
	while baja < 5.0:
		var delta: float = await op.cuadro
		baja += delta
		op.amplia = lerpf(1.0, 0.52, smoothstep(0.0, 5.0, baja))
	# Nadie lo explica: la luz los muestra hasta donde alcanza.
	await espera(9.0)
	baja = 0.0
	while baja < 3.0:
		var delta: float = await op.cuadro
		baja += delta
		op.amplia = lerpf(0.52, 0.86, smoothstep(0.0, 3.0, baja))
	# 4. Los aviones y el muro de fuego.
	op.aviacion.bombardeo(m(op.tanque.position.x / 25.6, 366), true)
	await espera(0.8)
	op.aviacion.bombardeo(m(op.tanque.position.x / 25.6, 354), false)
	await espera(1.6)
	for i in 13:
		op.hogueras.prender(m(1998 + i * 14 + randf_range(-3, 3), 366 + randf_range(-4, 4)), randf_range(52.0, 84.0), 26.0)
	await espera(6.0)
	for u in _pelotones:
		if is_instance_valid(u):
			u.intocable = false
	await _cae(_numeros[6])
	dice("Blindado Seis, aquí Blindado Siete. Responda. Blindado Seis, responda.", "radio")
	await espera(4.0)
	await _cae(_blindados[0])
	await espera(3.0)
	await _cae(_numeros[7])
	op.tablero.cortar(1.4)
	await espera(3.0)
	await _cae(_numeros[2])
	await _cae(_blindados[4])
	# 5. Una columna que no pelea.
	await _la_columna()
	await _cae(_numeros[5])
	await _cae(_blindados[1])
	dice("Último proyectil en la recámara, capitán. Después de este no tenemos nada.", "acosta")
	var tiros: float = op.espera_tiro
	await hasta(func() -> bool:
		var antes := tiros
		tiros = op.espera_tiro
		return tiros > antes + 0.2, 9.0)
	op.permite.canon = false
	await _cae(_numeros[4])
	await _cae(_blindados[3])
	await espera(2.0)
	dice("Control a todas las unidades: la línea está rota. Repliéguense a la base. Que Dios los acompañe.", "control")
	orden = "REPLIÉGUESE A LA BASE"
	destino = m(2069, 470)
	await hasta(func() -> bool: return op.tanque.position.y > 428.0 * 25.6, 22.0)
	op.cine(true)
	op.pantalla.fundir(true, 1.2)
	await espera(1.6)
	_tope = 0
	cerco = false
	vaciar()
	op.colosos.lista.clear()
	op.amplia = 1.0
	op.unidades.limpiar()

func _la_columna() -> void:
	# Pasan de largo entre la infantería y van derecho a la munición, detrás de la línea.
	var g := soltar(m(2200, 362), 150, op.marea.VAGA, 170.0)
	if g < 0:
		return
	op.marea.brio[g] = 1.9
	op.marea.meta[g] = m(2160, 412)
	await op.cuadro
	op.camara = m(2160, 396)
	op.escena = true
	op.mandos.soltar()
	op.acerca = 0.66
	var quien := aliado("peloton", 2166, 411, NORTE, [], 6)
	quien.intocable = true
	quien.oculta = true
	quien.callada = true
	await hasta(func() -> bool: return op.marea.centro[g].distance_to(m(2160, 412)) < 260.0, 7.0)
	op.marea.meta[g] = m(2124, 441)
	dice("Pasaron al lado de la infantería y no la tocaron.", "wilk")
	op.camara = m(2134, 428)
	await hasta(func() -> bool: return op.marea.centro[g].distance_to(m(2124, 441)) < 330.0, 7.0)
	await espera(1.2)
	dice("Fueron directo a la munición. Sabían dónde estaba.", "mori")
	for i in 7:
		var p := m(2122 + randf_range(-13, 13), 441 + randf_range(-7, 7))
		op.unidades.estallar(p, "artilleria" if i % 3 == 0 else "medio")
		op.hogueras.prender(p, randf_range(50.0, 90.0), 60.0)
		op.sacudida = 34.0
		await espera(0.34)
	await espera(2.2)
	op.camara = Vector2.INF
	op.escena = false

func _cae(u: Variant) -> void:
	if not is_instance_valid(u) or u.caido:
		return
	u.intocable = false
	u.herida(99999.0)
	await espera(0.6)

# --- 4. La avenida ---

func _la_avenida(retoma: bool) -> void:
	_hora(1.0)
	op.escena = true
	if not retoma:
		_guardar(3)
	colocar(m(2020, 690), PI / 2.0)
	op.tanque.integridad = maxf(op.tanque.integridad, op.tanque.maxima * 0.62)
	op.permite.canon = false
	op.permite.artilleria = false
	piso = 0.20
	dureza = 0.45
	_incendiar_base()
	_gente_del_museo()
	_bus = aliado("autobus", 2040, 738, 0.8)
	_bus.maxima = 7500.0
	_bus.vida = 7500.0
	_bus.callada = true
	_bus.oculta = true
	op.cine(true)
	op.pantalla.fundir(true, 0.01)
	await espera(0.2)
	op.pantalla.fundir(false, 1.4)
	op.tablero.anunciar("LA BASE · 17:50")
	op.sonido("telefono", -2.0)
	dice("Aquí Whitlock, desde el museo. Transmito por todas las frecuencias. Tengo muros de piedra, munición y gente adentro. Necesitamos evacuación.", "nora")
	await viaje(m(2055, 960), 0.16, m(2034, 712), 0.50, 7.5)
	await hasta(func() -> bool: return not op.tablero.hablando(), 6.0)
	await habla("Capitán, capto una señal de auxilio civil en la avenida al norte.", "mori")
	await habla("¡Por favor, no me dejen atrás! ¡Traigo veintidós niños de la escuela!", "marisol")
	await habla("La vemos, señora. No se detenga. Nosotros vamos delante.", "acosta")
	await volver()
	_bus.oculta = false
	_bus.ir(camino(RUTA_BUS), 0.60)
	orden = "ABRA PASO AL AUTOBÚS"
	for dato: Array in [[2050, 905, 40], [2066, 1010, 55], [2052, 1110, 60]]:
		var g := soltar(m(dato[0], dato[1]), dato[2], op.marea.VAGA, 170.0)
		if g >= 0:
			op.marea.meta[g] = m(2059, dato[1] - 20)
			op.marea.brio[g] = 0.5
	var va := 0.0
	var sale := 5.0
	var cuantos := 16
	var dicho := 0
	var ventanas := false
	var subidos := false
	var chatarra := false
	var antes: float = _bus.vida
	while not _bus.llego():
		var delta: float = await op.cuadro
		va += delta
		sale -= delta
		if not is_instance_valid(_bus) or _bus.caido or _bus.agoniza >= 0.0:
			op.perder("EL AUTOBÚS NO LLEGÓ", "Marisol traía veintidós niños.")
			await hasta(func() -> bool: return false)
		var separado: float = op.distancia(_bus.position)
		# Con el tanque al lado casi no lo tocan; si usted se va, dura poco.
		if _bus.vida < antes and (separado < 1100.0 or dicho == 3):
			_bus.vida += (antes - _bus.vida) * 0.72
		antes = _bus.vida
		_bus.velocidad = (0.98 if _bus.position.y < 1120.0 * 25.6 else 1.15) if separado < 900.0 or dicho == 3 else 0.4
		# Hay que ir delante: la flecha marca la avenida, no el autobús.
		destino = m(2059, minf(1190.0, _bus.position.y / 25.6 + 24.0)) if dicho < 3 else m(2050, 1300)
		for g in op.marea.MANADAS:
			if op.marea.vivos[g] > 0 and op.marea.modo[g] == op.marea.VAGA and op.marea.centro[g].distance_to(op.tanque.position) < 800.0:
				op.marea.modo[g] = op.marea.ATACA
				op.marea.brio[g] = 1.3
		if not ventanas and _bus.vida < _bus.maxima * 0.72 or not ventanas and va > 42.0:
			ventanas = true
			dice("¡Están rompiendo las ventanas! ¡Agáchense, mis amores, al piso, todos al piso!", "marisol")
		if not subidos and op.trepadores.cuantos(op.tanque) >= 5:
			subidos = true
			dice("Los tengo encima del casco. Estamos perdiendo velocidad.", "wilk")
			await leccion("texto", "SE LE SUBEN AL CASCO\nMientras más lleve encima, más lo frenan.\nNo se quede quieto: gire, péguese a un muro o deje que la ametralladora lo limpie.")
		if not chatarra and int(op.botin.chatarra) > 4 and va > 14.0:
			chatarra = true
			dice("Recoja ese blindaje, capitán. Con eso puedo mantenernos en marcha.", "wilk")
			await leccion("botin", "CHATARRA\nSe recoge automáticamente al eliminar enemigos:\ncon ella se repara y se mejora el tanque.")
		if sale <= 0.0 and op.marea.cantidad < (420 if Calidad.nivel > 0 else 300) and separado < 1300.0:
			sale = 6.5
			cuantos = mini(80, cuantos + 8)
			var lado: float = [-1.0, 1.0, 0.0].pick_random()
			var p: Vector2 = _bus.position + (Vector2(0, -950) if lado == 0.0 else Vector2(lado * 820.0, 260.0))
			var g := soltar(p if op.mundo.rutas.libre(p) else _bus.position + Vector2(0, -950), cuantos, op.marea.ATACA, 130.0)
			if g >= 0:
				op.marea.brio[g] = 1.35
		if dicho == 0 and _bus.position.y > 900.0 * 25.6:
			dicho = 1
			_estalla_al_lado(m(2030, 960))
		elif dicho == 1 and _bus.position.y > 1035.0 * 25.6:
			dicho = 2
			_muro_tira = true
			dice("Vehículos en la avenida, aquí Whitlock, desde el museo. Les abro el portón veinte segundos. El muro los cubre. No se detengan.", "nora")
		elif dicho == 2 and _bus.position.y > 1105.0 * 25.6:
			dicho = 3
			_abrir_hojas()
			# El autobús ya no cierra el paso: se puede entrar a su lado.
			_bus.radio = 14.0
			orden = "ENTRE AL MUSEO"
			_obus_del_muro()
	orden = "ENTRE AL MUSEO"
	destino = m(2050, 1292)
	await hasta(func() -> bool: return op.tanque.position.y > 1248.0 * 25.6, 60.0)
	if op.tanque.position.y < 1244.0 * 25.6:
		op.perder("EL PORTÓN SE CERRÓ", "Nora no pudo esperar más. Había gente adentro.")
		await hasta(func() -> bool: return false)
	_bus.intocable = true
	_bus.oculta = true
	_muro_tira = false
	_afuera = 950 if Calidad.nivel > 0 else 620
	for i in 9:
		_llega = 0.0
		_apretar(0.01)

func _abrir_hojas() -> void:
	op.sonido("reja", 3.0)
	op.alturas.abrir_porton()
	while op.alturas.acero.abre < 1.0:
		op.alturas.acero.abre = minf(1.0, op.alturas.acero.abre + (await op.cuadro) / 2.4)

func _incendiar_base() -> void:
	for p: Array in [[2036, 742], [2082, 830], [2028, 880], [2086, 968], [2030, 1010], [2090, 1085], [2026, 1140], [2094, 1165]]:
		op.hogueras.prender(m(p[0], p[1]), randf_range(60.0, 105.0), 400.0)

func _estalla_al_lado(p: Vector2) -> void:
	for i in 3:
		op.unidades.estallar(p + Vector2(randf_range(-160, 160), randf_range(-120, 120)), "medio")
		op.hogueras.prender(p, 80.0, 90.0)
		await espera(0.5)

# El obús tira por encima de usted mientras alguien siga en la avenida.
func _obus_del_muro() -> void:
	while _muro_tira and not op.terminado:
		if op.marea.cantidad > 20 and op.distancia(_obus.p) < 2600.0:
			var c := Vector2.INF
			for g in op.marea.MANADAS:
				var q: Vector2 = op.marea.centro[g]
				if op.marea.vivos[g] > 14 and q.y < 1205.0 * 25.6 and q.distance_to(op.tanque.position) > 420.0 and (not is_instance_valid(_bus) or q.distance_to(_bus.position) > 420.0) and q.distance_to(_obus.p) < 3400.0:
					c = q
			if c.is_finite():
				var boca: Vector2 = _obus.p + Vector2(0, -150)
				op.impactos.fogonazo(boca, NORTE, 60.0)
				op.atmosfera.destello(boca, 900.0, Color(1.0, 0.88, 0.66, 0.7), 0.2, 0.9)
				op.sonido("tiro_120", 0.0, 0.72)
				op.sacudida = maxf(op.sacudida, 9.0)
				_obuses.append({"p": c, "t": 1.1, "silba": false})
		await espera(4.2)

# --- 5. El museo ---

const EXHIBIDOS := [["m4a3e8", 2026, 1349], ["m26", 2047, 1349], ["t34_85m", 2026, 1362], ["brdm1", 2047, 1362], ["m8", 2067, 1349], ["kv2", 2067, 1362]]
var _exhibidos := {}
# Delante de cada pedestal, con el paso libre hacia el taller.
var SALIDAS := {"m4a3e8": m(2036, 1354), "m26": m(2057, 1349), "t34_85m": m(2036, 1356), "brdm1": m(2057, 1356), "m8": m(2057, 1354), "kv2": m(2057, 1356)}

# Lo que hay dentro de los muros esta noche.
func _patio() -> void:
	fuerte(false)
	op.alturas.porton_acero(m(PORTON[0], PORTON[2]), m(PORTON[1], PORTON[2]), 150.0)
	# Los que Nora cuidó treinta años, cada uno en su pedestal.
	limpiar(2018, 1342, 2074, 1370, ["fi_tanque_tapado", "fi_obus", "fi_josue"])
	for q: Array in EXHIBIDOS:
		op.mundo._archivar(op.mundo._poner("fi_pedestal", m(q[1], q[2]), 0.0))
		_exhibidos[q[0]] = op.aparcar(q[0], m(q[1], q[2]), 0.0)
	# Lo que se atraviesa en el carril del autobús.
	limpiar(2046, 1100, 2067, 1110, ["fi_camion_lona"])
	limpiar(2046, 1180, 2054, 1190, ["fi_pena"])
	limpiar(2028, 1238, 2186, 1360, ["fi_josue", "fi_roca", "fi_cactus", "fi_pena", "fi_autobus", "fi_tanque_abierto"])
	limpiar(1998, 1250, 2030, 1262, ["fi_tienda"])
	_obus = op.mundo._poner("fi_obus", m(2026, 1257), NORTE)
	op.mundo._archivar(_obus)

func _gente_del_museo() -> void:
	var artes := ["madre", "nino", "joven", "hombre", "anciano", "nino", "abuela", "gorra"]
	for dato: Array in [[2070, 1287, 6], [2084, 1286, 6], [2099, 1286, 7], [2110, 1290, 6]]:
		var quienes := []
		for i in int(dato[2]):
			quienes.append(artes[(i + int(dato[0])) % artes.size()])
		var u := aliado("gente", dato[0], dato[1], PI / 2.0, quienes)
		u.intocable = true
		u.oculta = true
	for p: Array in [["policia", 2036, 1250, 0.4], ["joven", 2028, 1266, -1.4], ["soldado", 2058, 1250, 2.8]]:
		persona(p[0], p[1], p[2], p[3])

func _el_museo() -> void:
	orden = ""
	destino = Vector2.ZERO
	op.cine(true)
	op.sonido("reja", 5.0, 0.72)
	op.camara = m(2047.5, 1246)
	op.acerca = 0.92
	var patio_interior := Rect2(m(1950, 1236), m(2205 - 1950, 1420 - 1236))
	# Vacía por completo el interior del museo antes de bajar el portón.
	op.marea.limpiar_rect(patio_interior)
	var va := 0.0
	while va < 1.15:
		va += await op.cuadro
		var k := ease(clampf(va / 1.15, 0.0, 1.0), 2.3)
		op.alturas.acero.abre = clampf(1.0 - k, 0.0, 1.0)
	op.alturas.cerrar_porton()
	op.marea.limpiar_rect(patio_interior)
	op.sonido("golpe", 6.0, 0.36)
	op.sacudida = 16.0
	# Los que venían pegados afuera se estrellan contra el acero.
	for i in 5:
		op.sonido("rafaga", -4.0, randf_range(0.7, 0.8))
	op.marea.golpear(m(2047.5, 1226), m(2047.5, 1226), 8.0 * 25.6, 99999.0, 250)
	# Asegura una horda visible embistiendo el exterior del muro mientras sube la cámara.
	var g_ext: int = op.marea.nueva_manada(op.marea.ATACA, m(2047.5, 1236), 1.45)
	if g_ext >= 0:
		for n in (110 if Calidad.nivel > 0 else 65):
			var px := randf_range(2024.0, 2071.0)
			var py := randf_range(1110.0, 1218.0)
			op.marea.nacer(m(px, py), op.manadas.VIDA, g_ext)
	op.horda_en_escena = true
	for i in 3:
		op.sonido("aplasta", 3.0, 0.56)
		op.alturas.acero.golpe = 1.0
		await espera(0.38)
	_golpean = 1.0
	# La cámara trepa el muro: afuera sí se ve la horda cargando contra el portón.
	op.sonido("aullido", 5.0, 0.6)
	await viaje(m(2047.5, 1246), op.zoom, m(2047.5, 1196), 0.21, 5.2)
	await espera(2.4)
	op.horda_en_escena = false
	op.marea.limpiar_rect(patio_interior)
	op.tablero.anunciar("EL MUSEO · 18:15")
	op.pantalla.fundir(true, 0.35)
	await espera(0.4)
	op.pantalla.fundir(false, 0.5)
	# El tanque llega al centro del patio y ahí se queda.
	var fin := m(2084, 1337)
	op.camara = m(2084, 1330)
	op.acerca = 1.1
	op.tanque.position = op.tanque.position.lerp(fin, 0.75)
	var de: Vector2 = op.tanque.position
	op.tanque.rumbo = (fin - de).angle()
	op.tanque.torre = op.tanque.rumbo
	va = 0.0
	while va < 2.6:
		va += await op.cuadro
		op.tanque.position = de.lerp(fin, sin(minf(1.0, va / 2.6) * PI * 0.5))
		if randf() < 0.5:
			op.humo.soltar(op.tanque.position - op.tanque.position.direction_to(fin) * 80.0, Vector2(randf_range(-30, 60), -90), 36.0, 70.0, randf_range(2.0, 4.0), Color(0.08, 0.075, 0.07, 0.6))
	op.apagar_motor(true)
	op.sonido("apagado", 0.0, 0.8)
	_humea(op.tanque.position, 30.0)
	await habla("El motor murió, capitán. No lo puedo levantar.", "wilk")
	# Los niños bajan en fila, agarrados de la cuerda.
	op.camara = m(2098, 1313)
	op.acerca = 2.2
	var marisol := persona("marisol", 2097, 1312.5, -0.6)
	for i in 3:
		var fila := aliado("gente", 2104 + i * 2.2, 1314.5, PI, range(8 if i == 0 else 7).map(func(_k: int) -> String: return "nino"))
		fila.intocable = true
		fila.oculta = true
		for k in fila.gente.size():
			var par: int = k / 2
			var lado: float = -8.5 if k % 2 == 0 else 8.5
			fila.gente[k].d = Vector2(-par * 16.0, lado + sin(k * 1.7) * 2.0)
			fila.gente[k].p = fila.position + Vector2(par * 10.0, lado * 0.6)
		fila.ir(camino([[2095, 1313.5], [2091, 1308], [2089.5, 1301], [2082 + i * 5.0, 1294]]), 0.92 - i * 0.14)
	await espera(3.0)
	marisol.pose = "senala"
	await habla("Veintidós. Están los veintidós.", "marisol")
	op.atmosfera._foco(m(2085, 1331), 380.0, Color(1.0, 0.86, 0.62), 0.8, 0.9, "patio")
	# La tripulación baja y Nora cruza el patio con las llaves.
	var wilk := persona("wilk", 2081.5, 1332.8, -1.2)
	var acosta := persona("acosta", 2084.5, 1331.6, -1.4)
	var mori := persona("mori", 2087.3, 1332.4, -1.8)
	var nora := persona("nora", 2091, 1308, PI / 2.0)
	nora.ir(camino([[2090, 1313], [2085.5, 1328.2]]), 0.62)
	op.camara = m(2085, 1332.6)
	op.acerca = 3.0
	await hasta(func() -> bool: return nora.llego(), 11.0)
	nora.vigila = op.tanque.position
	await espera(1.0)
	nora.vigila = acosta.position
	for u: Node2D in [wilk, acosta, mori]:
		u.vigila = nora.position
	await habla("Sargento primero Whitlock, retirada. Ese portón aguanta diez minutos. ¿Cuántos quedan de su compañía?", "nora")
	await habla("Los que está viendo.", "acosta")
	for x: float in [2028.0, 2046.0]:
		op.atmosfera._foco(m(x, 1355), 560.0, Color(1.0, 0.84, 0.58), 0.9, 0.9, "exhibicion")
	op.camara = m(2037, 1359)
	op.acerca = 1.45
	op.suave = 0.5
	await habla("Entonces escuchen. Estos tanques los mantuve yo, treinta años, para que nadie olvidara a quienes murieron adentro. Nunca quise volver a ver uno en combate.", "nora")
	op.suave = 1.0
	op.camara = m(2085, 1332.6)
	op.acerca = 3.0
	nora.pose = "ofrece"
	await habla("Tienen combustible y tienen munición. Escoja uno, capitán. Cuando ese portón caiga, lo quiero a usted del otro lado.", "nora")
	op.tablero.salta_todo = false
	op._salto.visible = false
	var cual: String = await op.elegir_tanque()
	var datos: Dictionary = op.principal.datos
	if not Misiones.superada(datos, "prologo"):
		# La primera vez es suyo. Si repite el prólogo, solo se lo prestan.
		datos.garaje.clear()
		Guardado.agregar(datos, cual)
		datos.vehiculo = cual
	_afuera = 420 if Calidad.nivel > 0 else 300
	_guardar(4, {"tanque": cual})
	for u: Node2D in [wilk, acosta, mori, nora, marisol]:
		op.unidades.quitar(u)
	_casco_muerto()
	_sacar(cual)

func _casco_muerto() -> void:
	var o: Dictionary = op.mundo._poner("fi_tanque", m(2084, 1337), 0.25)
	op.mundo._archivar(o)
	_humea(o.p, 60.0)

func _humea(p: Vector2, dura: float) -> void:
	while dura > 0.0 and not op.terminado:
		dura -= await op.cuadro
		if randf() < 0.25:
			op.humo.soltar(p + Vector2(randf_range(-40, 40), randf_range(-20, 20)), Vector2(randf_range(10, 40), -70), 26.0, 60.0, randf_range(1.6, 3.2), Color(0.09, 0.085, 0.08, 0.5))

func _sacar(cual: String) -> void:
	if _exhibidos.has(cual):
		op.parados.erase(_exhibidos[cual])
		_exhibidos[cual].queue_free()
		_exhibidos.erase(cual)
	# Sale del sitio donde Nora lo cuidó treinta años.
	op.relevar(cual, SALIDAS.get(cual, m(2068, 1349)), 0.0)
	op.ojo = op.tanque.position
	op.camara = Vector2.INF
	op.alumbrado = {}
	op.apagar_motor(false)

func _la_entrada(retoma: bool) -> void:
	if retoma:
		_hora(1.0)
		_gente_del_museo()
		_bus = aliado("autobus", 2104, 1319, 0.0)
		_bus.intocable = true
		_bus.oculta = true
		_casco_muerto()
		_golpean = 1.0
		_afuera = 420
		_sacar(str(guardado("tanque", op.principal.datos.vehiculo)))
	await volver()
	op.permite.canon = true
	piso = 0.15
	dureza = 0.5
	op.sonido("arranque", 0.0, 0.8)
	# El taller, con la chatarra que trae.
	op.tanque.integridad = minf(op.tanque.integridad, op.tanque.maxima * 0.55)
	var taller: Dictionary = op.especiales.filter(func(o: Dictionary) -> bool: return o.tipo == "estacion")[0]
	for o: Dictionary in op.mundo.cercanos(m(2160, 1299), 200.0):
		if o.tipo == "fi_porton_cerrado" and o.vivo:
			op.alturas.quitar(o)
	orden = "ENTRE AL TALLER"
	destino = taller.p
	dice("Lleva años parado. Éntrelo a la fosa y lo dejo listo antes de que caiga ese portón.", "nora")
	await leccion("vida", "SU TANQUE\nAquí ve cuánto le queda. El costado rojo es por donde lo golpean.\nDentro de un taller se repara con chatarra.")
	await hasta(func() -> bool: return op.tanque.position.distance_to(taller.p) < 190.0)
	await hasta(func() -> bool: return op.tanque.integridad > op.tanque.maxima * 0.95 or taller.reserva <= 0.0, 16.0)
	taller.reserva = maxf(taller.reserva, 0.5)
	orden = "DEFIENDA LA ENTRADA"
	destino = m(2049, 1270)
	for y: Array in [[2036, 1262], [2060, 1262]]:
		var u := aliado("peloton", y[0], y[1], NORTE, [], 6)
		u.vigila = m(2047, 1200)
		u.vida *= 2.0
		u.maxima = u.vida
	# Los que llegaron vivos de la línea.
	for y: Array in [["tanque", 2034, 1274], ["blindado", 2064, 1276]]:
		var u := aliado(y[0], y[1], y[2], NORTE)
		u.vigila = m(2047, 1200)
		u.correa = 420.0
	_afuera = 620
	dice("¡Capitán, desde el muro no se ve el asfalto! ¡La avenida entera se está moviendo!", "soldado")
	await hasta(func() -> bool: return op.tanque.position.distance_to(destino) < 620.0, 60.0)
	await _embiste_el_caudillo()
	# Entran por el hueco los que estaban golpeando, y detrás siguen llegando.
	_muro_tira = true
	op.manadas.sordas = true
	for tanda: Array in [[520, 16.0], [680, 18.0], [840, 20.0]]:
		_afuera = int(tanda[0] * (1.0 if Calidad.nivel > 0 else 0.7))
		op.bengala(m(2053, 1218), 15.0, 1300.0)
		await espera(tanda[1])
	_afuera = 0
	await hasta(func() -> bool: return op.marea.cantidad < 90 and op.colosos.lista.is_empty(), 45.0)
	# De pronto se van, todos a la vez.
	orden = ""
	destino = Vector2.ZERO
	op.sonido("aullido", 4.0, 0.55)
	marchar(m(2059, 1080), 2.0)
	op.escena = true
	op.mandos.soltar()
	op.camara = m(2050, 1222)
	op.acerca = 0.72
	await habla("¿Se van?", "acosta")
	await habla("No. Están esperando algo.", "wilk")
	_muro_tira = false
	op.camara = _boca.p
	op.acerca = 0.9
	await espera(0.9)
	vaciar()
	op.sonido("desgarro", 4.0, 0.7)
	await op.abrir_grieta(_boca, 3.6)
	# Sube el primero, despacio, desde lo negro.
	brotar(_boca, 6, 0.8)
	op.acerca = 1.25
	await habla("¡No pudieron pasar por la entrada, así que excavaron por debajo del patio!", "mori")
	_intacta = float(_boca.vida)
	_ciclo = 0.0
	op.camara = Vector2.INF
	op.escena = false
	orden = "DESTRUYA EL NIDO"
	destino = _boca.p
	dice("¡Capitán, el nido se abre del todo cada vez que saca uno! ¡Ese es el momento! ¡Dispárele al centro!", "mori")
	await hasta(sellada(1))
	_ciclo = -1.0
	orden = ""
	destino = Vector2.ZERO
	op.tablero.cambiar_tema()
	await espera(0.9)
	op.marea.golpear(_boca.p, _boca.p, 9000.0, 99999.0, 5000)
	await espera(2.4)
	await habla("Nido destruido. Capitán... cayeron todos. Todos a la vez.", "acosta")
	await habla("Control, Blindado Uno. Si destruyes el nido, caen todos los que salieron de ahí. Repito: se pueden cortar de raíz. Tengo la grabación.", "mori")
	await habla("Envíela por todos los canales, Blindado Uno. El mundo entero necesita verla.", "control")
	op.hallazgos.poner("aleacion", _boca.p + Vector2(0, 210), 3)
	orden = "RECOJA LO QUE QUEDÓ EN EL SUELO"
	destino = _boca.p + Vector2(0, 210)
	var antes: int = int(op.botin.aleacion) + op.asegurado.aleacion
	await hasta(func() -> bool: return int(op.botin.aleacion) + op.asegurado.aleacion > antes, 60.0)
	orden = ""
	destino = Vector2.ZERO
	await leccion("botin", "UN METAL EXTRAÑO\nQueda donde se destruye un nido.\nEs lo que piden las mejores piezas.")
	await habla("Cuarenta años entre blindados y nunca toqué un metal así. Está tibio.", "nora")
	await _dos_mejoras()
	await _alba_del_museo()
	op.ganar()

# Un Caudillo solo, contra el portón, tres veces y a la vista. A la tercera entra con él.
func _embiste_el_caudillo() -> void:
	op.cine(true)
	op._salto.visible = false
	op.camara = m(2047.5, 1214)
	op.acerca = 0.62
	_golpean = 0.0
	op.colosos.nacer(m(2047.5, 1178), 900.0)
	op.bengala(m(2058, 1208), 20.0, 1500.0)
	var c: Dictionary = op.colosos.lista[-1]
	c.g = PI / 2.0
	op.sonido("rugido", 4.0, 0.62)
	op.marea.espantar(m(2047.5, 1205), 130.0, 260.0)
	await espera(1.5)
	dice("¡Uno grande! ¡Va contra el portón!", "soldado")
	for i in 3:
		var de: Vector2 = c.p
		var a := m(2047.5, 1228.5 if i < 2 else 1232.0)
		var va := 0.0
		while va < 1.0:
			var delta: float = await op.cuadro
			va = minf(1.0, va + delta / 1.15)
			var antes: Vector2 = c.p
			c.p = de.lerp(a, ease(va, 1.8))
			op.colosos._pisar(c, antes, op.colosos.GALOPE)
			if randf() < 0.55:
				op.humo.soltar(c.p + Vector2(randf_range(-42, 42), -50), Vector2(randf_range(-50, 50), -70), 28.0, 62.0, 1.1, Color(0.46, 0.41, 0.33, 0.32))
		op.alturas.acero.golpe = 1.35
		op.sonido("golpe", 6.0, 0.36)
		op.sonido("topetazo", 4.0, 0.6)
		op.sonido("reja", 0.0, 0.7)
		op.sacudida = 16.0 + i * 7.0
		Calidad.vibrar(120)
		if i == 2:
			break
		await espera(0.55)
		de = c.p
		a = m(2047.5, 1196 - i * 4)
		va = 0.0
		while va < 1.0:
			va = minf(1.0, va + (await op.cuadro) / 1.25)
			var antes: Vector2 = c.p
			c.p = de.lerp(a, smoothstep(0.0, 1.0, va))
			op.colosos._pisar(c, antes, op.colosos.ZANCADA)
		await espera(0.28)
	op.alturas.abrir_porton()
	var a: Dictionary = op.alturas.acero
	op.sonido("topetazo", 4.0, 0.5)
	var sale_de: Vector2 = c.p
	var sale_a := m(2047.5, 1242.0)
	while a.cae < 1.0:
		var delta: float = await op.cuadro
		a.cae = minf(1.0, a.cae + delta * (0.8 + a.cae * 2.8))
		var antes: Vector2 = c.p
		c.p = sale_de.lerp(sale_a, smoothstep(0.0, 1.0, a.cae))
		op.colosos._pisar(c, antes, op.colosos.ZANCADA)
	op.sonido("explosion", 2.0, 0.5)
	op.sacudida = 34.0
	Calidad.vibrar(500)
	op.mundo.marcar("fi_porton_roto", m(2047.5, 1239.4), 236.0, true, 0.0, Rect2(), Color(0.72, 0.72, 0.72))
	op.mundo._zona_adornos = Rect2()
	for i in op.tantas(46):
		op.humo.soltar(m(2047.5 + randf_range(-6, 6), 1240), Vector2(randf_range(-160, 160), randf_range(-60, 190)), 40.0, 90.0, randf_range(1.4, 3.0), Color(0.42, 0.37, 0.30, 0.45))
	await espera(0.7)
	await volver()

func _dos_mejoras() -> void:
	var datos: Dictionary = op.principal.datos
	var id: String = op.tanque.v.id if op.tanque.v.has("id") else datos.vehiculo
	if Misiones.superada(datos, "prologo") or not Guardado.tiene(datos, id):
		return
	var cual: int = await op.preguntar("EL TALLER DE NORA", "«Con esto le hago una mejora, no dos. Escoja usted, capitán.»\n\nCada tanque tiene su árbol: arma, motor, blindaje y mira. Las demás las consigue después, en el taller.",
		["Arma reforzada · " + Piezas.efecto(0, 1), "Placas soldadas · " + Piezas.efecto(2, 1)])
	Guardado.poner_pieza(datos, id, [0, 2][cual], 1)
	Guardado.guardar(datos)
	op.sonido("taller", 0.0)
	op.tablero.anunciar("MEJORA INSTALADA")
	await espera(2.0)

# La cámara sube despacio: el patio, los muros, la avenida ardiendo y el museo en pie.
func _alba_del_museo() -> void:
	op.cine(true)
	await viaje(op.ojo, op.zoom, m(2075, 1262), 0.17, 6.0)
	op.pantalla.fundir(true, 1.4)
	await espera(1.7)

# --- Cada cuadro ---

func avanzar(delta: float) -> void:
	op.alturas.avanzar(delta)
	_verter(delta)
	_caen_obuses(delta)
	if _muro_tira:
		tirar_del_muro(delta)
	if _afuera > 0:
		_apretar(delta)
	if _golpean > 0.0:
		_golpe_en -= delta
		if _golpe_en <= 0.0:
			_golpe_en = randf_range(0.7, 1.7)
			op.alturas.acero.golpe = randf_range(0.5, 1.0)
			var lejos: float = op.distancia(m(2047.5, 1236))
			op.sonido("golpe", 1.0 - lejos / 260.0, randf_range(0.42, 0.55))
			op.sacudida = maxf(op.sacudida, 3.0)
			for i in 3:
				op.humo.soltar(m(2047.5 + randf_range(-9, 9), 1239), Vector2(randf_range(-20, 20), 40), 14.0, 40.0, 1.4, Color(0.46, 0.41, 0.33, 0.35))
	if _ciclo >= 0.0 and _boca.vivo:
		_latir(delta)

# Los que siguen llegando por la avenida, desde donde no se ven, hasta juntar `_afuera`.
func _apretar(delta: float) -> void:
	_llega -= delta
	if _llega > 0.0 or op.marea.cantidad >= _afuera:
		return
	_llega = 0.35
	var g := soltar(m(2050 + randf_range(-22, 26), randf_range(1118.0, 1196.0)), 36, op.marea.ATACA, 190.0)
	if g >= 0:
		op.marea.brio[g] = randf_range(1.1, 1.4)

# La horda de la línea viene del horizonte y de la grieta.
func _verter(delta: float) -> void:
	_vierte -= delta
	_suelta_en -= delta
	if _tope > 0 and _suelta_en <= 0.0 and _brecha.vivo and op.marea.cantidad < _tope:
		_suelta_en = 4.0
		brotar(_brecha, 14, 1.3)
	if _tope <= 0 or _vierte > 0.0 or op.marea.cantidad >= mini(_tope, op.marea.MAXIMO - 130):
		return
	_vierte = 0.16 if _tope >= 900 else 0.40
	var eje := clampf(op.tanque.position.x / 25.6, 1960.0, 2170.0)
	var x := clampf(eje + randfn(0.0, 24.0), 1868.0, 2232.0) if randf() < 0.7 else randf_range(1868.0, 2232.0)
	var g := soltar(m(x, randf_range(334.0, 344.0)), 104 if _tope >= 900 else 58, op.marea.ATACA, 230.0)
	if g >= 0:
		op.marea.brio[g] = randf_range(1.15, 1.5)

func _caen_obuses(delta: float) -> void:
	for i in range(_obuses.size() - 1, -1, -1):
		var o := _obuses[i]
		o.t -= delta
		if o.t < 1.15 and not o.silba:
			o.silba = true
			op.sonido("silbido", -7.0 - clampf(op.distancia(o.p) / 300.0, 0.0, 10.0), randf_range(0.88, 1.15))
		if o.t <= 0.0:
			_obuses.remove_at(i)
			op.explotar(o.p, 180.0, 280.0, true, {}, Vector2.INF, 3, false, 215.0)
	if op.atmosfera.noche > 0.4 and _tope > 0:
		_luz -= delta
		if _luz <= 0.0:
			_luz = 7.5
			op.bengala(m(clampf(op.tanque.position.x / 25.6 + randf_range(-34, 34), 1880, 2220), randf_range(362, 378)), 16.0, 1350.0)

# Casi cerrada aguanta todo; al abrirse para soltar uno, enseña el centro y ahí se le hace daño.
func _latir(delta: float) -> void:
	_ciclo += delta
	var k := fposmod(_ciclo, 4.2)
	var abre := 0.52
	if k < 0.5:
		abre = lerpf(0.52, 1.0, ease(k / 0.5, 0.4))
	elif k < 2.3:
		abre = 1.0 + 0.03 * sin(_ciclo * 30.0)
	elif k < 2.8:
		abre = lerpf(1.0, 0.52, (k - 2.3) / 0.5)
	_boca.abre = abre
	if abre < 0.9:
		_boca.vida = maxf(_boca.vida, _intacta)
	else:
		_intacta = _boca.vida
	if k < delta and op.marea.cantidad < 260:
		op.sonido("aullido", 0.0, 0.7)
		op.sacudida = maxf(op.sacudida, 7.0)
	if k > 0.5 and k < 2.3 and op.marea.cantidad < 260 and randf() < delta * 9.0:
		brotar(_boca, 3, 1.3)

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
