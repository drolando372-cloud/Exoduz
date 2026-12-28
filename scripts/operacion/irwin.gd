# Misión 1, Fort Irwin: del museo a las antenas en la primera noche, y quién sale contigo.
extends "res://scripts/operacion/mision.gd"

# El Cerco se conoce con un solo tanque, quizá sin mejoras; con los de Ruiz al lado, se nota menos.
const CERCO_PRIMERA_VEZ := 0.85

# Las nueve casas con gente: [metros, civiles, generador que las alumbra].
const CASAS := [
	[500, 600, 5, 0], [545, 560, 4, 0], [590, 655, 5, 0],
	[770, 600, 6, 1], [790, 700, 4, 1], [745, 790, 5, 2],
	[610, 800, 4, 2], [520, 840, 4, 2], [700, 850, 4, 2]]
const DE_TINA := 8
const GENERADORES := [[530, 616], [765, 616], [592, 789]]
const PUERTA := 100.0
const CAMIONES := [[752, 1118], [764, 1118], [776, 1118], [788, 1118]]
const LAGO := [[780, 1112], [880, 1400], [900, 1590]]
# Los que van por las orillas del camino: [llave, metros, radio].
const DESVIOS := {"hospital": [1850, 806, 520.0], "hangar": [1970, 798, 420.0], "garajes": [1731, 930, 420.0], "loma": [1205, 765, 620.0], "helicoptero": [1090, 1200, 520.0], "tres_luces": [820, 566, 380.0], "autos": [833, 562, 260.0]}

var _fase := 3
var _aguanta := 0.0
var _boca := {}
var _casas: Array[Dictionary] = []
var _generadores: Array[Dictionary] = []
var _camiones: Array[Node2D] = []
var _tanques: Array[Node2D] = []
var _tropa: Array[Node2D] = []
var _calles: AStarGrid2D
# Lo que se decide por el camino y vuelve después.
var ruiz := 0
var doctor := false
var salvados := 0
var tina := false
var _vistos := {}

func empezar(desde_puesto: bool) -> void:
	guardia = [150, 90]
	dureza = 0.75
	op.tablero.marcados = true
	for o: Dictionary in op.especiales:
		if o.has("dormida"):
			_boca = o
	_medir_cerco()
	_repartir()
	ruiz = int(guardado("ruiz", 0))
	doctor = bool(guardado("doctor", false))
	salvados = int(guardado("salvados", 0))
	tina = bool(guardado("tina", false))
	if OS.get_cmdline_user_args().has("--recorrido"):
		_recorrer()
		return
	var etapa: int = int(guardado("etapa", 0))
	if desde_puesto:
		etapa = maxi(etapa, 2)
	_guion(etapa)

func _medir_cerco() -> void:
	if not Misiones.superada(op.principal.datos, op.principal.mision):
		_boca.total = float(_boca.total) * CERCO_PRIMERA_VEZ
		_boca.vida = _boca.total

func jefe() -> Dictionary:
	if cerco and _boca.vivo:
		return {"nombre": "EL CERCO", "parte": float(_boca.vida) / float(_boca.total), "cortes": [1.0 / 3.0, 2.0 / 3.0]}
	return super()

func _guion(etapa: int) -> void:
	if etapa < 2:
		await _refugio()
		await _deposito()
		await _cruce()
		await _puente()
		await _al_tunel()
	if etapa < 3:
		await _ciudad(etapa == 2)
		await _convoy()
	else:
		colocar(m(780, 1080), -PI / 2.0)
	await _el_cerco()
	await _goldstone()

func trecho() -> float:
	return clampf(1.0 - op.tanque.position.x / op.mundo.largo, 0.05, 0.9)

func _guardar(etapa: int) -> void:
	op.guardar_punto({"etapa": etapa, "ruiz": ruiz, "doctor": doctor, "salvados": salvados, "tina": tina})

func parte() -> String:
	var lineas := ["Sacaste a %d de 41 personas." % salvados]
	if ruiz > 0:
		lineas.append("Ruiz llegó con %d de sus cinco tanques." % ruiz)
		if doctor:
			lineas.append("Ruiz volvió por el doctor Ibarra.")
	elif doctor:
		lineas.append("Nadie volvió por el doctor Ibarra.")
	lineas.append("Tina está con su papá." if tina else "Andrés sigue contando.")
	return "\n" + " ".join(lineas)

# Lo que hay para encontrar.
func _repartir() -> void:
	for dato: Array in [["chatarra", 1552, 1304, 40, ""], ["chatarra", 1586, 1296, 40, ""], ["pagina", 1545, 1282, 0, "deposito"],
			["chatarra", 1972, 772, 60, ""], ["pagina", 1962, 776, 0, "hangar"], ["pagina", 1862, 812, 0, "hospital"], ["chatarra", 1836, 812, 40, ""],
			["chatarra", 1705, 914, 45, ""], ["chatarra", 1757, 914, 45, ""], ["pagina", 1731, 914, 0, "garaje"],
			["pagina", 1205, 754, 0, "loma"], ["chatarra", 1198, 760, 45, ""], ["aleacion", 1090, 1206, 3, ""], ["pagina", 1100, 1196, 0, "helicoptero"],
			["pagina", 820, 568, 0, "tres_luces"], ["pagina", 838, 547, 0, "taller"], ["chatarra", 828, 547, 45, ""],
			["chatarra", 1462, 700, 35, ""], ["pagina", 240, 316, 0, "goldstone"], ["pagina", 262, 306, 0, "minuto"]]:
		op.hallazgos.poner(dato[0], m(dato[1], dato[2]), dato[3], dato[4])

# --- 1. El refugio ---

func _refugio() -> void:
	op.escena = true
	oleadas = false
	goteo = 0
	op.manadas.sordas = true
	var pena := aliado("gente", 2152, 1293, PI / 2.0, ["soldado_sentado"])
	pena.intocable = true
	pena.oculta = true
	for y: int in [1314, 1325, 1336]:
		var u := aliado("peloton", 1975, y, PI, [], 3)
		u.vigila = m(1900, y)
		u.intocable = true
	for dato: Array in [[2070, 1287, 6], [2084, 1294, 7], [2099, 1287, 7], [2110, 1298, 6]]:
		var u := aliado("gente", dato[0], dato[1], PI / 2.0, ["madre", "nino", "joven", "hombre", "anciano", "nino", "madre"].slice(0, dato[2]))
		u.intocable = true
		u.oculta = true
	op.tablero.anunciar("FORT IRWIN · 21:04")
	await espera(1.4)
	await habla("Cuatro horas de niebla. Lo que se queda adentro mucho rato… deja de estar.", "nora")
	await habla("Hay sesenta personas aquí y la salida del sur ya no existe. Alguien en esas antenas sabía la hora exacta. Vayan y pregúntenle.", "nora")
	await mirar(pena.position, Color(1.0, 0.82, 0.55, 0.30), 420.0, 1.8)
	await habla("Le estoy diciendo que voy tarde. No, no tiene batería. Ya sé que no tiene batería.", "pena")
	await volver()
	for o: Dictionary in op.mundo.cercanos(m(2160, 1299), 200.0):
		if o.tipo == "fi_porton_cerrado" and o.vivo:
			op.romper(o)
	await ensenar_ordenes()
	op.manadas.sordas = false
	orden = "VE A LA BRECHA DEL MURO"
	destino = m(1992, 1326)
	await espera(3.0)
	dice("Goldstone a quien me oiga. Va a haber otra oleada en dos minutos. Dura poco.")
	dice("¿Cómo sabía eso?", "acosta")
	await hasta_cerca(destino, 420.0)
	orden = "AGUANTA LA OLEADA"
	op.bengala(m(1915, 1326), 14.0)
	var total := 0
	for p: Array in [[1902, 1326], [1896, 1348], [1904, 1302]]:
		total += 1
		var g := soltar(m(p[0], p[1]), 70, op.marea.ATACA, 180.0)
		op.marea.brio[g] = 1.15
		await espera(5.0)
	await hasta(func() -> bool: return op.marea.cantidad < 30, 45.0)
	dice("Se fueron. Duró poco, como dijo.", "wilk")
	await espera(3.0)
	orden = "SAL POR LA AVENIDA"
	destino = m(1880, 1328)
	goteo = 20
	_desvios()
	dice("¿Hola? Mi papá dijo que apretara el botón y contara hasta mil. Ya conté tres veces.", "tina")
	dice("Hola. Soy Aiko. ¿Dónde estás?", "mori")
	dice("En el pueblo de mentira. ¿Ustedes son soldados de mentira o de verdad?", "tina")
	emboscada = 0.5
	await hasta(func() -> bool: return op.tanque.position.distance_to(destino) < 500.0 or op.tanque.position.x < 1800.0 * 25.6)

# --- 2. El depósito ---

func _deposito() -> void:
	orden = "ATRAVIESA EL DEPÓSITO"
	destino = m(1624, 1308)
	await hasta(func() -> bool: return op.tanque.position.x < 1690.0 * 25.6)
	var dormidos: Array[int] = []
	for p: Array in [[1596, 1283, 22], [1569, 1282, 24], [1580, 1303, 22], [1543, 1281, 22]]:
		dormidos.append(soltar(m(p[0], p[1]), p[2], op.marea.DUERME, 120.0))
	await hasta(func() -> bool: return op.tanque.position.distance_to(destino) < 420.0)
	emboscada = 0.0
	goteo = 0
	op.manadas.calmar()
	dice("La puerta está cerrada. Empújela o tírela, pero después nada de ruido.", "wilk")
	orden = "ABRE LA PUERTA"
	destino = m(1601, 1308)
	await hasta(func() -> bool: return op.tanque.position.x < 1607.0 * 25.6, 90.0)
	op.tablero.cambiar_tema()
	dice("No son bultos.", "wilk")
	dice("La salida está al fondo. Son ochenta metros.", "mori")
	dice("Ochenta metros es muchísimo.", "acosta")
	orden = "CRUZA SIN DESPERTARLOS"
	destino = m(1522, 1279)
	await hasta(func() -> bool:
		return op.tanque.position.x < 1527.0 * 25.6 or dormidos.any(func(g: int) -> bool: return op.marea.vivos[g] > 0 and op.marea.modo[g] != op.marea.DUERME))
	if op.tanque.position.x > 1527.0 * 25.6:
		op.sonido("aullido", 3.0, 0.9)
		orden = "SAL DEL DEPÓSITO"
		for p: Array in [[1630, 1306], [1510, 1262], [1508, 1292]]:
			soltar(m(p[0], p[1]), 84, op.marea.ATACA, 150.0)
		await hasta(func() -> bool: return op.tanque.position.x < 1527.0 * 25.6)
	op.tablero.cambiar_tema()
	oleadas = true
	op.manadas.reloj = 26.0
	goteo = 22
	emboscada = 0.6

# --- 3. El cruce ---

func _cruce() -> void:
	orden = "SIGUE EL CAUCE AL NORTE"
	destino = m(1440, 970)
	dice("Voy por seiscientos doce. ¿Les falta mucho?", "tina")
	dice("Cuentas muy rápido.", "mori")
	dice("Me salto el cuatrocientos. Suena feo.", "tina")
	await hasta(func() -> bool: return op.tanque.position.y < 1010.0 * 25.6)
	oleadas = false
	op.manadas.calmar()
	for dato: Array in [[1446, 662, -1.9], [1460, 656, -1.5], [1474, 662, -1.1], [1450, 678, 2.6], [1472, 679, 0.5]]:
		var u := aliado("tanque", dato[0], dato[1], dato[2])
		u.intocable = true
		_tanques.append(u)
	dice("¡No vemos nada! ¡Díganos para dónde!", "ruiz")
	dice("Sargento, si los guiamos, nos oyen a nosotros.", "mori")
	orden = "AYUDA AL PELOTÓN DE RUIZ"
	destino = m(1460, 692)
	# Se puede pasar de largo. Ellos no.
	var solos := 75.0
	while op.tanque.position.distance_to(m(1460, 670)) > 760.0 and solos > 0.0:
		var delta: float = await op.cuadro
		if op.tanque.position.distance_to(destino) < 3200.0:
			solos -= delta
		if op.tanque.position.x < 1330.0 * 25.6:
			break
	op.tablero.cambiar_tema()
	if op.tanque.position.distance_to(m(1460, 670)) <= 900.0:
		await _guiar_a_ruiz()
	else:
		for u in _tanques:
			u.intocable = false
			soltar(u.position + Vector2(randf_range(-300, 300), -420), 70, op.marea.ATACA, 160.0)
		dice("¡Díganos para dónde! ¡Dígan…", "ruiz")
		op.tablero.cortar(3.0)
	oleadas = true
	op.manadas.reloj = 34.0

func _guiar_a_ruiz() -> void:
	orden = "DEFIENDE A LOS TANQUES DE RUIZ"
	op.apagar_motor(false)
	dice("¡Aquí! ¡Tiren a donde apuntan mis faros!", "acosta")
	op.bengala(m(1460, 630), 13.0)
	for u in _tanques:
		u.intocable = false
		u.maxima = 1900.0
		u.vida = 1900.0
	var por_salir := [[1395, 640, 110], [1520, 630, 110], [1460, 590, 130], [1390, 700, 110], [1530, 690, 110], [1460, 590, 130]]
	var va := 0.0
	var sale := 0.0
	while not por_salir.is_empty() or op.marea.activas() > 60 and va < 110.0:
		var delta: float = await op.cuadro
		va += delta
		sale -= delta
		if sale <= 0.0 and not por_salir.is_empty():
			var p: Array = por_salir.pop_front()
			var g := soltar(m(p[0], p[1]), p[2], op.marea.ATACA, 200.0)
			if g >= 0:
				op.marea.brio[g] = 1.15
			sale = 9.0
			if por_salir.size() % 2 == 0:
				op.bengala(m(p[0], p[1]).lerp(m(1460, 670), 0.4), 11.0)
		if _en_pie(_tanques).is_empty():
			break
	ruiz = _en_pie(_tanques).size()
	op.tablero.cambiar_tema()
	if ruiz > 0:
		dice("Le debo %s. Dígame dónde %s quiere." % [["un tanque", "dos tanques", "tres tanques", "cuatro tanques", "cinco tanques"][ruiz - 1], "lo" if ruiz == 1 else "los"], "ruiz")
		dice("Vaya al hospital. Hay heridos." if doctor else "Reúna a los que encuentre. Nos vemos en la ciudad falsa.", "mori")
		op._recoger(60)
		for u in _en_pie(_tanques):
			u.intocable = true
			u.ir(PackedVector2Array([u.position, m(1500, 700), m(1560, 720)]), 0.7)
	else:
		dice("Los tuvimos ahí mismo.", "acosta")

func _en_pie(lista: Array[Node2D]) -> Array[Node2D]:
	return lista.filter(func(u: Variant) -> bool: return is_instance_valid(u) and not u.caido and u.agoniza < 0.0)

# --- 4. Bajo el puente ---

func _puente() -> void:
	orden = "SIGUE HACIA EL CAÑÓN"
	destino = m(1300, 672)
	emboscada = 0.0
	await hasta(func() -> bool: return op.tanque.position.x < 1318.0 * 25.6)
	oleadas = false
	goteo = 0
	op.manadas.calmar()
	op.manadas.sordas = true
	_alejar()
	for u in _en_pie(_tanques):
		op.unidades.quitar(u)
	_tanques.clear()
	dice("Eso no es un motor.", "wilk")
	op.sonido("rugido", 0.0, 0.32)
	op.sacudida = 6.0
	Input.vibrate_handheld(220)
	orden = "ESCÓNDETE BAJO EL PUENTE"
	destino = m(1238, 640)
	await hasta_cerca(destino, 150.0)
	orden = "APAGA EL MOTOR"
	destino = Vector2.ZERO
	op.permite.motor = true
	if not op.motor_parado:
		await leccion("apagar", "TOCA MOTOR PARA APAGARLO\nSin motor ni faros no te oyen ni te ven")
	await hasta(func() -> bool: return op.motor_parado)
	op.escena = true
	op.mandos.soltar()
	orden = ""
	# Algo enorme cruza por encima. Nadie lo ve: se oye y cae polvo.
	op.camara = op.tanque.position
	op.acerca = 1.5
	for i in 7:
		op.sacudida = 11.0 - absf(i - 3.0) * 1.6
		op.sonido("golpe", 2.0 - absf(i - 3.0) * 2.0, 0.34)
		op.sonido("rugido", -4.0 - absf(i - 3.0) * 2.0, 0.28)
		Input.vibrate_handheld(260)
		for k in op.tantas(10):
			op.humo.soltar(op.tanque.position + Vector2(randf_range(-240, 240), randf_range(-150, 150)), Vector2(randf_range(-12, 12), 40), 14.0, 40.0, randf_range(1.2, 2.4), Color(0.42, 0.38, 0.32, 0.35))
		await espera(1.25)
	await habla("Los rastreadores se detuvieron. Lo están esperando.", "mori")
	await _emboscada_del_caudillo()
	await habla("¿Bruno?", "wilk")
	await habla("Tenían seis tanques ahí afuera. Seis. Y él ni siquiera los tocó.", "acosta")
	op.alumbrado = {}
	vaciar()
	op.colosos.lista.clear()
	op.camara = Vector2.INF
	op.escena = false
	op.manadas.sordas = false
	con_colosos = true
	orden = "ENCIENDE EL MOTOR"
	await hasta(func() -> bool: return not op.motor_parado)

# Lo que se ve desde el puente: un cebo, dos que lo persiguen y el cerco por tres lados.
func _emboscada_del_caudillo() -> void:
	var aqui := Vector2(1205, 716)
	var suyos: Array[Node2D] = []
	for i in 6:
		var a := -PI / 2.0 + (i - 2.5) * 0.42
		var u := aliado("tanque", aqui.x + (i - 2.5) * 11.0, aqui.y + absf(i - 2.5) * 3.0, a)
		u.intocable = true
		suyos.append(u)
	op.camara = m(aqui.x, aqui.y - 4.0)
	op.acerca = 0.6
	op.alumbrado = {"p": m(aqui.x, aqui.y), "c": Color(0.72, 0.70, 0.60, 0.5), "r": 1500.0}
	await espera(1.6)
	var cebo := soltar(m(aqui.x + 6, aqui.y - 34), 40, op.marea.ATACA, 130.0)
	dice("Son pocos. ¡Se están yendo! Tres y cuatro, síganlos.", "radio")
	await espera(4.2)
	op.marea.modo[cebo] = op.marea.VAGA
	op.marea.meta[cebo] = m(aqui.x + 90, aqui.y - 60)
	op.marea.brio[cebo] = 1.9
	for i in [3, 4]:
		suyos[i].ir(camino([[aqui.x + 40 + i * 4, aqui.y - 28], [aqui.x + 95, aqui.y - 50 + i * 5]]), 1.1)
	await espera(5.0)
	for i in [3, 4]:
		suyos[i].intocable = false
		suyos[i].herida(99999.0)
	dice("Tres, conteste. Cuatro.", "radio")
	await espera(3.4)
	# Entonces aparece él, y no se mueve.
	var jefe_suyo := m(aqui.x - 5, aqui.y - 34)
	op.acerca = 0.85
	op.alumbrado = {"p": jefe_suyo, "c": Color(0.74, 0.76, 0.62, 0.8), "r": 1000.0, "aparta": true}
	op.colosos.nacer(jefe_suyo, 900.0)
	op.colosos.lista[-1].g = PI / 2.0
	op.colosos.lista[-1].descansa = 99.0
	op.camara = m(aqui.x - 5, aqui.y - 27)
	op.sonido("rugido", 5.0, 0.36)
	op.sacudida = 14.0
	Input.vibrate_handheld(700)
	await espera(1.4)
	await habla("Ahí. El grande. No se mueve.", "mori")
	op.acerca = 0.6
	op.alumbrado = {"p": m(aqui.x, aqui.y - 8), "c": Color(0.72, 0.70, 0.60, 0.5), "r": 1700.0}
	var lados := [[-62, 6], [58, 4], [0, 52]]
	for lado: Array in lados:
		var g := soltar(m(aqui.x + lado[0], aqui.y + lado[1]), 170 if Calidad.nivel > 0 else 110, op.marea.VAGA, 260.0)
		op.marea.meta[g] = m(aqui.x - 4, aqui.y)
		op.marea.brio[g] = 1.6
	op.sonido("aullido", 4.0, 0.7)
	op.camara = m(aqui.x - 6, aqui.y - 6)
	await espera(4.2)
	for i in [0, 5, 2, 1]:
		suyos[i].intocable = false
		suyos[i].herida(99999.0)
		await espera(1.9)
	await espera(3.0)
	marchar(m(1205, 480), 1.8)

func _alejar() -> void:
	for g in op.marea.MANADAS:
		if op.marea.vivos[g] > 0 and op.distancia(op.marea.centro[g]) > 700.0:
			op.marea.olvidar(g)

# --- 5. Cuatro minutos ---

func _al_tunel() -> void:
	orden = "HUYE HACIA EL TÚNEL"
	destino = m(930, 322)
	op.atmosfera.ahogo = 0.35
	dice("Se va a espesar. Tienen cuatro minutos. Salgan de ahí.")
	dice("¿A cuánto vamos?", "acosta")
	dice("No le voy a decir a cuánto vamos.", "wilk")
	var va := 0.0
	var sale := 6.0
	var dicho := 0
	while op.tanque.position.distance_to(destino) > 230.0:
		var delta: float = await op.cuadro
		va += delta
		sale -= delta
		var falta: float = op.tanque.position.distance_to(destino)
		var cerca := clampf(1.0 - falta / 12500.0, 0.0, 1.0)
		if sale <= 0.0 and op.marea.cantidad < (1500 if Calidad.nivel > 0 else 1000):
			# Siempre detrás o a los lados: no se le gana, se le corre.
			sale = lerpf(6.0, 2.6, cerca)
			var a: float = op.tanque.rumbo + PI + randf_range(-1.1, 1.1)
			var p: Vector2 = op.tanque.position + Vector2.from_angle(a) * randf_range(820.0, 1050.0)
			if op.mundo.rutas.libre(p) and not op.mundo.rutas.encerrado(p):
				var g := soltar(p, int(lerpf(45.0, 125.0, cerca) + va * 0.2), op.marea.ATACA, 170.0)
				if g >= 0:
					op.marea.brio[g] = 1.2 if va < 240.0 else 1.7
		if dicho == 0 and va > 60.0:
			dicho = 1
			dice("Tres minutos.", "mori")
		elif dicho == 1 and va > 150.0:
			dicho = 2
			dice("Se está cerrando. ¡Uno y medio!", "mori")
		elif dicho < 3 and cerca > 0.72:
			dicho = 3
			dice("Ahora sí. De a uno, por favor.", "acosta")
			for p: Array in [[985, 372], [1040, 395]]:
				var g := soltar(m(p[0], p[1]), 150, op.marea.ATACA, 220.0)
				if g >= 0:
					op.marea.brio[g] = 1.25
	# La boca se viene abajo detrás de ustedes.
	op.escena = true
	op.mandos.soltar()
	op.sacudida = 40.0
	Input.vibrate_handheld(900)
	op.sonido("explosion", 5.0, 0.4)
	for i in op.tantas(40):
		op.restos.soltar(op.tanque.position + Vector2(randf_range(-160, 160), randf_range(-60, 60)), Vector2.from_angle(randf() * TAU) * randf_range(60, 300), randf_range(5, 16), 0.0, randf_range(6, 20), Color(0.30, 0.26, 0.21), op.restos.TERRON)
	op.tablero.cambiar_tema()
	op.ilustrar("cine_4")
	await espera(1.4)
	vaciar()
	op.atmosfera.ahogo = 0.0
	op.manadas.sordas = true
	await habla("Se cayó. No hay vuelta.", "wilk")
	await habla("Mi papá está afuera. Dice que le abra.", "tina_puerta")
	await habla("No abras. ¿Cómo te dice tu papá?", "mori")
	await habla("Cacahuate.", "tina_puerta")
	await habla("¿Y el que está afuera?", "mori")
	await espera(1.2)
	await habla("Me dice Tina.", "tina_puerta")
	_guardar(2)

# --- 6. La ciudad falsa ---

func _ciudad(retoma: bool) -> void:
	colocar(m(800, 497), PI / 2.0)
	op.atmosfera.despejar(m(800, 520), 500.0)
	op.quitar_ilustracion()
	op.escena = false
	op.manadas.sordas = false
	con_colosos = true
	oleadas = false
	emboscada = 0.0
	goteo = 14
	_armar_ciudad()
	if retoma:
		_desvios()
	op.tablero.anunciar("LA CIUDAD FALSA")
	dice("Aquí entrenábamos para la guerra. Casas pintadas y actores.", "wilk")
	if ruiz > 0:
		dice("Capitán, estamos al sur del pueblo. Díganos.", "ruiz")
	else:
		op.mundo.caer("fi_tanque", m(646, 706), 230.0, 0.6)
	var hechos := 0
	while hechos < 3:
		var cual := _generador_cercano()
		orden = "ENCIENDE EL GENERADOR" if hechos == 0 else "ENCIENDE EL OTRO GENERADOR"
		destino = cual.p
		await hasta(func() -> bool:
			var otro := _generador_cercano()
			if otro.p != destino and op.tanque.position.distance_to(otro.p) + 300.0 < op.tanque.position.distance_to(destino):
				destino = otro.p
			return op.tanque.position.distance_to(destino) < 210.0)
		cual = _generadores.filter(func(g: Dictionary) -> bool: return g.p == destino)[0]
		await _prender(cual, hechos)
		hechos += 1
	await _cargar()

func _generador_cercano() -> Dictionary:
	var libres := _generadores.filter(func(g: Dictionary) -> bool: return not g.anda)
	libres.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return op.distancia(a.p) < op.distancia(b.p))
	return libres[0]

func _armar_ciudad() -> void:
	for i in GENERADORES.size():
		_generadores.append({"p": m(GENERADORES[i][0], GENERADORES[i][1]), "anda": false, "i": i})
	for dato: Array in CASAS:
		_casas.append({"p": m(dato[0], dato[1]), "n": dato[2], "g": dato[3], "puerta": PUERTA, "luz": {}, "ventana": {}, "viva": true, "lista": false, "golpe": 0.0})
	# El plano de calles por donde andan los camiones.
	_calles = AStarGrid2D.new()
	_calles.region = Rect2i(172, 192, 168, 264)
	_calles.cell_size = Vector2(64, 64)
	_calles.offset = Vector2(32, 32)
	_calles.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_calles.update()
	for x in range(172, 340):
		for y in range(192, 456):
			if not op.guia.libre(Vector2(x + 0.5, y + 0.5) * 64.0):
				_calles.set_point_solid(Vector2i(x, y))

# Por las calles, de un punto a otro.
func _por_calle(de: Vector2, a: Vector2) -> PackedVector2Array:
	var desde := _suelta(de)
	var hasta_ahi := _suelta(a)
	var via := _calles.get_point_path(desde, hasta_ahi, true)
	var corta := PackedVector2Array()
	for i in via.size():
		if i % 4 == 3 or i == via.size() - 1:
			corta.append(via[i])
	return corta

func _suelta(p: Vector2) -> Vector2i:
	var c := Vector2i((p / 64.0).floor())
	c = c.clamp(_calles.region.position, _calles.region.end - Vector2i.ONE)
	for r in 14:
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var d := c + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == r and _calles.region.has_point(d) and not _calles.is_point_solid(d):
					return d
	return c

# Prende el generador: su ruido los llama, y las ventanas contestan.
func _prender(cual: Dictionary, vuelta: int) -> void:
	var va := 0.0
	while va < 2.6:
		var delta: float = await op.cuadro
		if op.tanque.position.distance_to(cual.p) < 260.0:
			va += delta
			if fmod(va, 0.8) < delta:
				op.sonido("arranque", -4.0, 1.2)
		op.sacudida = maxf(op.sacudida, 1.5)
	cual.anda = true
	op.ruido = 100.0
	op.sonido("arranque", 3.0, 0.8)
	op.atmosfera._foco(cual.p, 620.0, Color(1.0, 0.84, 0.58), 0.55, 0.9, "taller")
	var nuevas := _casas.filter(func(c: Dictionary) -> bool: return c.g == cual.i)
	op.tablero.cambiar_tema()
	if vuelta == 0:
		await habla("Si hay alguien ahí, encienda la luz. Una vez basta.", "mori")
	for c: Dictionary in nuevas:
		await espera(0.9)
		var antes: int = op.atmosfera.focos.size()
		# La luz sale a la calle por la fachada, que mira al sur.
		op.atmosfera._foco(_fachada(c.p), 560.0, Color(1.0, 0.76, 0.42), 0.75, 0.95, "casa")
		c.luz = op.atmosfera.focos[antes]
		c.ventana = {"p": _fachada(c.p) + Vector2(0, -34), "k": 1.0}
		op.ventanas.append(c.ventana)
		op.sonido("toque", 0.0, 0.8)
	if vuelta == 0:
		dice("Una. Dos. Tres. Hay gente en todas partes.", "acosta")
	if cual.i == CASAS[DE_TINA][3]:
		dice("Ya la prendí. ¿Me ven?", "tina")
		dice("Te vemos. Aléjate de la puerta y sigue contando.", "mori")
	var suyos := aliado("peloton", nuevas[0].p.x / 25.6, nuevas[0].p.y / 25.6 + 13.0, PI / 2.0, [], 4)
	_tropa.append(suyos)
	orden = "DEFIENDE LAS CASAS CON LUZ"
	# Los que estaban escondidos salen, unos hacia las puertas y otros hacia ti.
	var tanda: int = ([420, 540, 640] if Calidad.nivel > 0 else [320, 400, 480])[vuelta]
	var grupos := 6
	for i in grupos:
		var c: Dictionary = nuevas[i % nuevas.size()]
		var p := _escondite(c.p)
		var g := soltar(p, tanda / grupos, op.marea.VAGA if i % 3 != 2 else op.marea.ATACA, 130.0)
		if g >= 0:
			op.marea.meta[g] = c.p
			op.marea.brio[g] = 1.25
			c.golpe = 1.0
		if i == 3:
			op.sonido("aullido", 0.0, 0.9)
			op.tablero.alertar(p)
		await _defender(nuevas, 3.2)
	if vuelta == 2:
		op.colosos.nacer(_escondite(cual.p), 800.0)
	var tope := 55.0
	while op.marea.cantidad > 50 and tope > 0.0:
		tope -= 1.0
		await _defender(nuevas, 1.0)
	var vivas := _casas.filter(func(c: Dictionary) -> bool: return c.viva and not c.luz.is_empty()).size()
	op.tablero.anunciar("%d VENTANAS ENCENDIDAS" % vivas)

func _escondite(p: Vector2) -> Vector2:
	for i in 30:
		var d := p + Vector2.from_angle(randf() * TAU) * randf_range(620.0, 980.0)
		if op.mundo.rutas.libre(d) and not op.mundo.rutas.encerrado(d) and op.distancia(d) > 420.0:
			return d
	return p + Vector2(0, -700)

# Mientras pasan `segundos`, las puertas aguantan lo que tengan encima.
func _defender(cuales: Array, segundos: float) -> void:
	var va := 0.0
	while va < segundos:
		var delta: float = await op.cuadro
		va += delta
		var lejos := INF
		for c: Dictionary in cuales:
			if not c.viva:
				continue
			c.golpe -= delta
			if c.golpe <= 0.0:
				c.golpe = 0.5
				var encima: Vector2i = op.marea.golpear(c.p, c.p, 210.0, 0.0, 14)
				if encima.x > 0:
					c.puerta -= encima.x * 0.55
					op.sonido("golpe", -10.0, 1.4)
					# La lámpara tiembla: así se sabe cuál están forzando.
					c.luz.e = float(c.luz.base) * randf_range(0.45, 1.0)
					c.ventana.k = randf_range(0.35, 1.0)
				else:
					c.luz.e = c.luz.base
					c.ventana.k = 1.0
				if c.puerta <= 0.0:
					_perder_casa(c)
					continue
			if op.distancia(c.p) < lejos and op.marea.golpear(c.p, c.p, 420.0, 0.0, 1).x > 0:
				lejos = op.distancia(c.p)
				destino = c.p

# La calle más cercana hacia el sur de la casa.
func _fachada(p: Vector2) -> Vector2:
	for i in 14:
		if op.guia.libre(p + Vector2(0, i * 32.0)):
			return p + Vector2(0, i * 32.0)
	return p

func _oscurecer(c: Dictionary) -> void:
	c.luz.base = 0.0
	c.luz.e = 0.0
	c.luz.ve = 0.0
	c.ventana.k = 0.0

func _perder_casa(c: Dictionary) -> void:
	c.viva = false
	_oscurecer(c)
	op.sonido("chillido", 0.0, 0.7)
	op.sonido("apagado", 2.0, 0.6)
	if is_same(c, _casas[DE_TINA]):
		op.tablero.cambiar_tema()
		dice("Setecientos dos, setecientos tres, setecientos…", "tina")
		op.tablero.cortar(4.0)

# Los camiones entran por el sur y cargan casa por casa.
func _cargar() -> void:
	var quedan := _casas.filter(func(c: Dictionary) -> bool: return c.viva)
	if quedan.is_empty():
		op.perder("NO QUEDÓ NINGUNA LUZ", "Los camiones esperaron en el lago hasta que alguien les dijo que no.")
		await hasta(func() -> bool: return false)
	op.tablero.cambiar_tema()
	dice("Aquí los camiones del lago. Vimos las luces. Entramos por el sur.", "chofer")
	for p: Array in CAMIONES:
		var t := aliado("camion", p[0], p[1], -PI / 2.0)
		t.maxima = 1100.0
		t.vida = 1100.0
		_camiones.append(t)
	orden = "ESCOLTA A LOS CAMIONES"
	for i in _camiones.size():
		_recoger(_camiones[i], i)
	var sale := 14.0
	var tope := 200.0
	while tope > 0.0 and _casas.any(func(c: Dictionary) -> bool: return c.viva and not c.lista) and not _en_pie(_camiones).is_empty():
		tope -= 0.5
		sale -= 0.5
		await _defender(_casas.filter(func(c: Dictionary) -> bool: return c.viva and not c.lista), 0.5)
		var suyos := _en_pie(_camiones)
		if suyos.is_empty():
			break
		suyos.sort_custom(func(a: Node2D, b: Node2D) -> bool: return op.distancia(a.position) < op.distancia(b.position))
		destino = suyos[0].position
		if sale <= 0.0 and op.marea.cantidad < 300:
			sale = 15.0
			var p := _escondite(suyos.pick_random().position)
			soltar(p, 55, op.marea.ATACA, 120.0)
	if _en_pie(_camiones).is_empty():
		_sin_camiones()

func _sin_camiones() -> void:
	op.perder("LOS CAMIONES NO SALIERON", "Desde las casas se ve cómo arden.")
	await hasta(func() -> bool: return false)

func _recoger(t: Node2D, orden_suyo: int) -> void:
	await espera(orden_suyo * 2.5)
	while is_instance_valid(t) and not t.caido:
		var libres := _casas.filter(func(c: Dictionary) -> bool: return c.viva and not c.lista and not c.has("de"))
		if libres.is_empty():
			break
		libres.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.p.distance_to(t.position) < b.p.distance_to(t.position))
		var c: Dictionary = libres[0]
		c["de"] = t
		t.ir(_por_calle(t.position, c.p), 1.0)
		await hasta(func() -> bool: return not is_instance_valid(t) or t.caido or t.llego())
		if not is_instance_valid(t) or t.caido:
			c.erase("de")
			return
		if not c.viva:
			continue
		var artes := ["madre", "nino", "hombre", "joven", "anciano", "nino"].slice(0, c.n)
		if is_same(c, _casas[DE_TINA]):
			artes = ["tina", "anciano", "joven", "madre"]
		var sitio := _suelta(c.p)
		var gente := op.unidades.crear("gente", Vector2(sitio) * 64.0 + Vector2(32, 32), 0.0, artes) as Node2D
		gente.oculta = true
		gente.intocable = true
		gente.ir(PackedVector2Array([t.position]), 1.1)
		await hasta(func() -> bool: return not is_instance_valid(t) or t.caido or gente.llego() or gente.position.distance_to(t.position) < 110.0, 14.0)
		op.unidades.quitar(gente)
		if not is_instance_valid(t) or t.caido:
			return
		c.lista = true
		_oscurecer(c)
		t.set_meta("lleva", int(t.get_meta("lleva", 0)) + int(c.n))
		op.tablero.anunciar("%d A BORDO" % c.n)
		if is_same(c, _casas[DE_TINA]):
			t.set_meta("tina", true)
			dice("Me subí. Voy por ochocientos.", "tina")
	# El que ya no tiene a quién recoger espera a los demás en la salida.
	if is_instance_valid(t) and not t.caido:
		t.ir(_por_calle(t.position, m(660 + orden_suyo * 9, 905)), 1.0)

# --- 7. El convoy ---

func _convoy() -> void:
	orden = "ESCOLTA AL CONVOY AL LAGO"
	for c in _casas:
		if c.viva and not c.lista:
			_perder_casa(c)
	op.tablero.cambiar_tema()
	await hasta(func() -> bool: return _en_pie(_camiones).all(func(t: Node2D) -> bool: return t.llego()), 40.0)
	var i := 0
	for t in _en_pie(_camiones):
		var via := _por_calle(t.position, m(748, 1080))
		for p: Array in [[765 + i * 9, 1100], [780 + i * 5, 1125 + i * 14]]:
			via.append(m(p[0], p[1]))
		t.ir(via, 0.72)
		i += 1
	for u in _tropa:
		if is_instance_valid(u) and not u.caido:
			u.ir(_por_calle(u.position, m(690, 720)), 1.0)
	var ataques := [[0.28, -1.0], [0.62, 1.0]]
	var y0 := 905.0
	while true:
		await op.cuadro
		var suyos := _en_pie(_camiones)
		if suyos.is_empty():
			await _sin_camiones()
		suyos.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.position.y > b.position.y)
		destino = suyos[0].position
		var lleva := (suyos[0].position.y / 25.6 - y0) / 205.0
		if not ataques.is_empty() and lleva > ataques[0][0]:
			var lado: float = ataques.pop_front()[1]
			op.tablero.alertar(suyos[0].position + Vector2(lado * 900.0, 0))
			op.bengala(suyos[0].position + Vector2(lado * 420.0, 0), 11.0)
			for k in 3:
				var g := soltar(suyos[0].position + Vector2(lado * 940.0, (k - 1) * 330.0), 84, op.marea.ATACA, 160.0)
				if g >= 0:
					op.marea.brio[g] = 1.2
		if suyos.all(func(t: Node2D) -> bool: return t.llego()):
			break
	salvados = 0
	for t in _en_pie(_camiones):
		salvados += int(t.get_meta("lleva", 0))
		tina = tina or bool(t.get_meta("tina", false))
	op.tablero.cambiar_tema()
	await hasta(func() -> bool: return op.marea.activas() < 40, 25.0)
	op.escena = true
	op.mandos.soltar()
	op.camara = m(788, 1140)
	op.acerca = 0.9
	op.alumbrado = {"p": m(788, 1140), "c": Color(1.0, 0.84, 0.60, 0.5), "r": 900.0}
	var guia := aliado("gente", 800, 1128, PI, ["soldado_guia"])
	guia.intocable = true
	guia.oculta = true
	await espera(1.0)
	await habla("%s. Los conté dos veces." % ("Cuarenta y uno" if salvados >= 41 else str(salvados)), "chofer")
	if tina:
		await habla("Se lo presto. Por si mi papá llama.", "tina")
		await habla("Te lo devuelvo.", "mori")
		await habla("No prometa eso.", "wilk")
	await habla("Le dejamos planchas y aceite. Nosotros ya no vamos a pelear.", "chofer")
	op.aliviar(0.6)
	op.sonido("taller", 0.0)
	for t in _en_pie(_camiones):
		t.intocable = true
		t.oculta = true
		t.ir(camino([[850, 1300], [880, 1400], [900, 1585]]), 1.0)
	await espera(3.5)
	await volver()
	_guardar(3)

# --- 8. El Cerco ---

func _el_cerco() -> void:
	oleadas = false
	emboscada = 0.0
	goteo = 14
	con_colosos = true
	dureza = 0.75
	orden = "CRUZA LA CIUDAD HACIA EL OESTE"
	destino = m(668, 728)
	dice("Las antenas quedan al otro lado del pueblo. Derecho por la avenida.", "mori")
	await hasta(func() -> bool: return op.tanque.position.distance_to(_boca.p) < 1700.0)
	op.sacudida = 5.0
	op.sonido("desgarro", -14.0, 0.7)
	op.tablero.cambiar_tema()
	dice("El suelo. ¡El suelo!", "wilk")
	await hasta(func() -> bool: return op.tanque.position.distance_to(_boca.p) < 1200.0)
	op.escena = true
	op.mandos.soltar()
	op.acerca = 0.8
	op.camara = _boca.p
	op.alumbrado = {"p": _boca.p, "c": Color(0.74, 0.76, 0.62, 0.9), "r": 1500.0, "aparta": true}
	op.sacudida = 7.0
	await hasta(func() -> bool: return not op.tablero.hablando(), 5.0)
	op.sonido("desgarro", 3.0)
	await op.abrir_grieta(_boca, 3.6)
	op.sonido("aullido", 2.0, 0.8)
	op.tablero.anunciar("EL CERCO")
	await habla("Está debajo de ustedes. No dejen que se abra del todo.")
	for u in _tropa:
		if is_instance_valid(u):
			op.unidades.quitar(u)
	_tropa.clear()
	for p: Array in [[640, 745], [655, 752], [672, 756], [630, 730]]:
		_tropa.append(aliado("peloton", p[0], p[1], -PI / 3.0, [], 3))
	if ruiz > 0:
		for k in ruiz:
			var u := aliado("tanque", 628 - k * 3.0, 768 + k * 15.0, -PI / 3.0)
			u.ir(camino([[640 + k * 9.0, 752 + k * 3.0]]), 0.9)
			_tanques.append(u)
		await habla("¿Dónde los quiere, capitán?", "ruiz")
		await habla("A usted lo conozco.", "acosta")
	op.alumbrado = {}
	op.camara = Vector2.INF
	await espera(0.7)
	op.escena = false
	cerco = true
	dureza = 0.55
	_boca["suelo"] = float(_boca.total) * 2.0 / 3.0
	orden = "CIERRA EL CERCO"
	destino = _boca.p
	await hasta(sellada(2))
	op.tablero.cambiar_tema()
	cerco = false
	dureza = 0.75
	con_colosos = false
	orden = ""
	ruiz = _en_pie(_tanques).size() if ruiz > 0 else 0
	await espera(4.5)
	op.marea.apagar(op.tanque.position, 9000.0, -1)
	op.colosos.apagar(op.tanque.position, 9000.0, -1, true)
	if ruiz > 0:
		dice("Quedamos %d. Alcanza. Vaya, nosotros cuidamos el camino." % ruiz if ruiz > 1 else "Quedo yo. Alcanza. Vaya.", "ruiz")
		if doctor:
			dice("Si pasa por el hospital, sargento… ahí hay un doctor con turno hasta las siete.", "mori")

# El Cerco se resiste por tercios: en cada uno se encoge, da un respiro y vuelve con más.
func avanzar(delta: float) -> void:
	if not cerco or not _boca.vivo:
		return
	var total := float(_boca.total)
	if _aguanta > 0.0:
		_aguanta -= delta
		if _aguanta <= 0.0:
			_fase -= 1
			_boca["suelo"] = total * (_fase - 1) / 3.0 if _fase > 1 else -INF
		return
	if _fase <= 1 or float(_boca.vida) > float(_boca.suelo) + 1.0:
		return
	_aguanta = 5.0
	op.sacudida = 16.0
	op.sonido("rugido", 3.0, 0.55)
	op.atmosfera.destello(_boca.p, 1100.0, Color(0.42, 1.0, 0.10, 0.55), 1.1)
	op.ondas.append({"p": _boca.p, "r": 60.0, "tope": 900.0, "clave": -99})
	op.estallido.soltar_onda(_boca.p, 900.0, 0.0)
	for g in op.marea.MANADAS:
		if op.marea.vivos[g] > 0:
			op.marea.alertar(g, 1.2, 2.6)
	op.manadas._goteo = 5.0
	op.aliviar(0.2)
	op.colosos.nacer(_boca.p + Vector2(-60.0, 250.0), 700.0)
	dice("¡Le duele! Se está encogiendo. No pare." if _fase == 3 else "Ya casi. Un esfuerzo más, capitán.")

# --- 9. Goldstone ---

func _goldstone() -> void:
	goteo = 9
	orden = "LLEGA A LAS ANTENAS"
	destino = m(320, 650)
	await hasta_cerca(destino, 700.0)
	destino = m(235, 395)
	dice("Escuchen el final. Eso no es ruido.")
	dice("Es más corto que el resto.", "mori")
	dice("Es una contestación.")
	for p: Array in [[222, 470], [255, 430]]:
		soltar(m(p[0], p[1]), 30, op.marea.VAGA, 200.0)
	await hasta_cerca(destino, 500.0)
	goteo = 0
	destino = m(250, 336)
	await hasta_cerca(destino, 210.0)
	orden = ""
	op.escena = true
	op.mandos.soltar()
	op.manadas.sordas = true
	vaciar()
	for o: Dictionary in op.mundo.cercanos(m(250, 321), 200.0):
		if o.tipo == "fi_porton_cerrado" and o.vivo:
			op.romper(o)
	var andres := aliado("gente", 258, 313, PI, ["andres_sentado"])
	andres.intocable = true
	andres.oculta = true
	await mirar(m(256, 312), Color(1.0, 0.86, 0.62, 0.40), 420.0, 2.1)
	await habla("Trescientos noventa y nueve. Quinientos.", "hombre")
	await habla("Creo que esto es suyo.", "mori")
	if tina:
		await habla("¿Papá? Vas muy lento.", "tina")
		await espera(1.2)
		await habla("Cacahuate.", "andres")
	else:
		await espera(2.4)
		await habla("Quinientos uno. Quinientos dos.", "andres")
	await habla("Capitán, venga. Tiene que oír las otras estaciones.")
	op.acerca = 0.42
	op.camara = Vector2(8700, 5600)
	op.alumbrado = {"p": Vector2(7900, 5100), "c": Color(0.62, 0.66, 0.68, 0.7), "r": 3000.0}
	await espera(1.0)
	await habla("París, dos y doce. Tokio, diez y doce. Río, veintidós y doce.", "radio")
	await habla("No son horas distintas. Es el mismo minuto.", "mori")
	await espera(2.4)
	op.ganar()

# --- Lo que hay a los lados del camino ---

# No se ordena: se oye por radio o se ve una luz, y cada quien decide.
func _desvios() -> void:
	if _vistos.has("andan"):
		return
	_vistos["andan"] = true
	for clave: String in DESVIOS:
		_vigilar(clave)
	if op.tanque.position.x > 1800.0 * 25.6:
		await espera(24.0)
		dice("…hospital de la base. Seis camillas y un volante. Si alguien pasa cerca…", "ibarra")

func _vigilar(clave: String) -> void:
	var dato: Array = DESVIOS[clave]
	var p := m(dato[0], dato[1])
	await hasta(func() -> bool: return op.tanque.position.distance_to(p) < float(dato[2]) and not op.escena)
	match clave:
		"hospital":
			doctor = true
			dice("Seis camillas y un volante. La cuenta es fácil.", "ibarra")
			dice("¿Y usted, doctor?", "wilk")
			dice("Yo tengo turno hasta las siete.", "ibarra")
			var quien := aliado("gente", 1850, 803, PI / 2.0, ["ibarra"])
			quien.intocable = true
			quien.oculta = true
			await _oleada(p, 350, 5)
			dice("Con eso alcanzan a salir. Gracias. Cierren la puerta al irse.", "ibarra")
			op._recoger(90)
		"hangar":
			for i in 3:
				soltar(m(1962 + i * 8, 776), 50, op.marea.DUERME, 110.0)
			dice("El hangar respira.", "acosta")
		"garajes":
			await hasta(func() -> bool: return op.tanque.position.y < 922.0 * 25.6 and op.tanque.position.distance_to(p) < 1000.0, 60.0)
			if op.tanque.position.distance_to(p) > 1000.0:
				return
			for i in 8:
				op.sonido("toque", 4.0, 1.6 if i % 2 == 0 else 1.2)
				op.ruido = 100.0
				await espera(0.4)
			dice("Yo no toqué nada.", "acosta")
			dice("Nadie dijo que fuera usted.", "wilk")
			await _oleada(p, 300, 4)
		"loma":
			dice("No hay sangre. No hay nada.", "mori")
			await _oleada(p, 120, 3)
		"helicoptero":
			dice("Si nos ven aquí, nos ven todos.", "wilk")
			await hasta(func() -> bool: return op.hallazgos.lista.all(func(h: Dictionary) -> bool: return h.tipo != "aleacion"), 60.0)
			await _oleada(p, 400, 5)
		"tres_luces":
			dice("Alguien la encendió.", "mori")
			dice("Vámonos. Por favor.", "acosta")
		"autos":
			dice("Hay herramienta buena aquí. Deme un minuto.", "wilk")
			await espera(3.0)
			op.aliviar(0.35)
			op.sonido("taller", 0.0)

func _oleada(p: Vector2, cuantos: int, partes: int) -> void:
	for i in partes:
		var g := soltar(_escondite(p), int(float(cuantos) / partes), op.marea.ATACA, 140.0)
		if g >= 0:
			op.marea.brio[g] = 1.15
		await espera(4.0)
	await hasta(func() -> bool: return op.marea.activas() < 40, 60.0)

# Solo para las pruebas: todas las zonas, de punta a punta.
func _recorrer() -> void:
	goteo = 0
	op.manadas.sordas = true
	for tramo: Array in [[1700, 1310], [1525, 1278], [1440, 970], [1460, 690], [1235, 650], [1050, 352], [930, 325]]:
		orden = "LLEGA: %d, %d" % tramo
		destino = m(tramo[0], tramo[1])
		await hasta_cerca(destino, 300.0)
	colocar(m(800, 497), PI / 2.0)
	for tramo: Array in [[800, 640], [625, 700], [650, 890], [780, 1112], [675, 700], [480, 640], [320, 650], [235, 390]]:
		orden = "LLEGA: %d, %d" % tramo
		destino = m(tramo[0], tramo[1])
		await hasta_cerca(destino, 300.0)
	print("RESULTADO recorrido a los %d s" % int(op.tiempo))
	get_tree().quit()
