# Lo común a todas las misiones: hablar, esperar, mirar a un sitio y enseñar un control.
# Cada misión es un guion que se lee de arriba abajo en su propio archivo.
extends Node

# Un color por clase de objetivo, en la flecha, el aro del suelo y el mapa.
const MIRAR := Color("f0c23a")
const RESCATAR := Color("58c46a")
const CERRAR := Color("e2492f")

var op: Node
# Lo que toca hacer y adónde lleva la flecha.
var orden := ""
var destino := Vector2.ZERO
var ensena := true
# La horda del Cerco no para hasta que cierras su grieta.
var cerco := false
# Las oleadas empiezan cuando ya sabes defenderte.
var oleadas := false
# Ningún Coloso aparece antes de que te lo presenten.
var con_colosos := false
# Cuánta horda se esconde junto a tu ruta: 0, nadie; 1, lo normal desde la misión 2.
var emboscada := 0.0
# De cuántos es el grupo que sale cuando llevas un rato sin ver a nadie; 0, ninguno.
var goteo := 16
# Cuántos defienden la grieta al acercarte: primera tanda y segunda.
var guardia := [120, 80]
# Cuánto duele cada golpe y hasta dónde puede bajar la integridad.
var dureza := 1.0
var piso := 0.0
var _hecho := {}

# Amarillo: ir a mirar. Verde: rescatar. Rojo: terminar con algo o cerrarlo.
func tinte() -> Color:
	if op.abierto:
		return MIRAR
	var verbo := orden.get_slice(" ", 0)
	if verbo in ["CIERRA", "DERRIBA", "AGUANTA", "DEFIENDE", "LIMPIA", "DISPARA", "ELIMINA", "APÚNTALE"]:
		return CERRAR
	if verbo in ["RESCATA", "ESCOLTA", "RECOGE", "AYUDA", "SUBE", "ENTREGA"]:
		return RESCATAR
	return MIRAR

func empezar(_desde_puesto: bool) -> void:
	pass

func avanzar(_delta: float) -> void:
	pass

# Cada explosión que hace daño, propia o de un aliado.
func estalla(_donde: Vector2, _radio: float, _dano: float) -> void:
	pass

# Qué parte del premio se cobra al ganar.
var premio := 1.0

# Cuánto llevas del recorrido, de 0 a 1: la horda crece con eso.
func trecho() -> float:
	return clampf(op.tanque.position.x / op.mundo.largo, 0.0, 1.0)

# --- Director dinámico de balanceo (escuadra vs amenaza viva) ---

# Suma el poder real de los vehículos activos en escuadra usando Piezas.poder,
# tripulación/experiencia y bonos de mejoras.
func poder_escuadra() -> float:
	var total := 0.0
	var datos: Dictionary = op.principal.datos
	var xp_bono := 1.0 + clampf(float(datos.get("xp", 0)) / 1800.0, 0.0, 0.65)
	for t: Node2D in op.en_pie:
		if is_instance_valid(t) and t.get("v") is Dictionary:
			var id := str(t.v.get("id", "m4a3e8"))
			var p := Guardado.piezas(datos, id)
			var base := float(Piezas.poder(Datos.vehiculo(id), p))
			# Pondera más arma, motor, blindaje y torreta mejorados.
			var extra_mejoras := 0.0
			for slot: String in p.keys():
				if int(p[slot]) > 0:
					extra_mejoras += 24.0 * float(int(p[slot]))
			total += (base + extra_mejoras) * xp_bono
	return maxf(100.0, total)

# Estima el poder hostil actualmente vivo en el mapa (rastreros + colosos + grietas activas).
func poder_amenaza() -> float:
	var rastreros := float(op.marea.activas()) * 0.55
	var colosos := float(op.colosos.lista.size()) * 85.0
	var grietas := 0.0
	for o: Dictionary in op.especiales:
		if o.tipo == "grieta" and o.vivo:
			grietas += 40.0
	return rastreros + colosos + grietas

# Factor de presión (>= 1.0 hasta 4.0): dificultad sustancialmente más dura según tu poder real.
func presion_balance() -> float:
	var escuadra := poder_escuadra()
	var amenaza := poder_amenaza()
	var ventaja := escuadra / maxf(70.0, amenaza)
	var escala_escuadra := clampf(escuadra / 120.0, 1.0, 3.2)
	return clampf(escala_escuadra * lerpf(0.95, 1.55, clampf((ventaja - 0.5) / 1.4, 0.0, 1.0)), 1.0, 4.0)

# Ajusta el tamaño de una tanda de enemigos según el poder relativo actual.
func extra_oleada(base: int) -> int:
	return maxi(base, roundi(float(base) * clampf(presion_balance() * 0.9, 1.0, 3.4)))

# Lo que se añade al resumen al ganar.
func parte() -> String:
	return ""

# Lo que se cuenta en el parte del final: [dibujo, qué, cuánto].
func cuentas() -> Array:
	return []

# El puesto acaba de quedar asegurado.
func tras_puesto() -> void:
	pass

# Solo un jefe lleva barra de vida: {nombre, parte, cortes}. Colosos y grietas normales no.
func jefe() -> Dictionary:
	return {}

# --- Herramientas del guion ---

# Metros del plano a unidades del juego.
static func m(x: float, y: float) -> Vector2:
	return Vector2(x, y) * 25.6

static func camino(puntos: Array) -> PackedVector2Array:
	var lista := PackedVector2Array()
	for p: Array in puntos:
		lista.append(m(p[0], p[1]))
	return lista

func aliado(tipo: String, x: float, y: float, giro: float = 0.0, artes: Array = [], cuantos: int = 0) -> Node2D:
	return op.unidades.crear(tipo, m(x, y), giro, artes, cuantos)

# Por dónde se quedó la partida, si el guion guardó algo.
func guardado(clave: String, por: Variant) -> Variant:
	var dato: Variant = op.principal.datos.puestos.get(op.principal.mision)
	return dato.get(clave, por) if dato is Dictionary and op.principal.desde_puesto else por

func colocar(p: Vector2, rumbo: float) -> void:
	op.mundo.datos["rumbo"] = rumbo
	op._formar(p)
	op.punteria = Vector2.from_angle(rumbo) * 420.0
	op.ojo = op.tanque.position

# Toda la que hay suelta se va hacia un sitio, sin buscar pelea.
func marchar(hacia: Vector2, brio: float, cruzando: bool = false) -> void:
	var t: Vector2 = op.tanque.position
	for g in op.marea.MANADAS:
		if op.marea.vivos[g] <= 0:
			continue
		op.marea.modo[g] = op.marea.VAGA
		op.marea.meta[g] = t + (t - op.marea.centro[g]).normalized() * 2200.0 if cruzando else hacia
		op.marea.brio[g] = brio

func vaciar() -> void:
	for g in op.marea.MANADAS:
		if op.marea.vivos[g] > 0:
			op.marea.olvidar(g)

func _p(clave: String) -> Vector2:
	return op.mundo._v(op.mundo.datos.pasos[clave])

# En una escena que se está saltando no se detiene.
func espera(segundos: float) -> void:
	var queda := segundos
	while queda > 0.0 and not (op.escena and (op.tablero.saltando or op.tablero.salta_todo)):
		queda -= await op.cuadro

# Espera a que se cumpla algo; con `tope` no se queda esperando para siempre.
func hasta(cierto: Callable, tope: float = INF) -> void:
	var queda := tope
	while queda > 0.0 and not cierto.call() and not (op.escena and op.tablero.salta_todo):
		queda -= await op.cuadro

# Llegar a un sitio abre otro tema: lo que quedaba por decir del anterior se olvida.
func hasta_x(x: float) -> void:
	await hasta(func() -> bool: return op.tanque.position.x > x)
	op.tablero.cambiar_tema()

func hasta_cerca(p: Vector2, radio: float) -> void:
	await hasta(func() -> bool: return op.tanque.position.distance_to(p) < radio)
	op.tablero.cambiar_tema()

# Lo dice y sigue el juego.
func dice(mensaje: String, quien: String = "kern") -> void:
	op.tablero.radio(mensaje, quien, true)

# Lo dice y el guion espera a que termine.
func habla(mensaje: String, quien: String = "kern") -> void:
	op.tablero.cambiar_tema()
	op.tablero.radio(mensaje, quien, true)
	await hasta(func() -> bool: return not op.tablero.hablando(), 20.0)

# El tanque se detiene y la cámara va a un lugar mientras se habla de él.
func mirar(p: Vector2, luz: Color = Color(0.62, 0.66, 0.60, 0.34), radio: float = 520.0, acerca: float = 1.2) -> void:
	op.tablero.cambiar_tema()
	op.escena = true
	op.acerca = acerca
	op.camara = p
	op.mandos.soltar()
	# El mundo es oscuro: lo que se presenta tiene que verse entero.
	luz.a = minf(luz.a * 2.0, 0.9)
	op.alumbrado = {"p": p, "c": luz, "r": radio} if luz.a > 0.0 else {}
	await espera(1.3)

# La cámara viaja de un sitio a otro en un solo plano. Los zoom son los de verdad: 0.5 es el de jugar.
func viaje(de: Vector2, z0: float, a: Vector2, z1: float, dura: float) -> void:
	var va := 0.0
	while va < dura and not (op.escena and op.tablero.salta_todo):
		va += await op.cuadro
		var k := smoothstep(0.0, 1.0, minf(1.0, va / dura))
		# El tamaño cambia por proporción: así no acelera al acercarse.
		var z := z0 * pow(z1 / z0, k)
		var p := de.lerp(a, k if is_equal_approx(z0, z1) else (1.0 - z0 / z) / (1.0 - z0 / z1))
		op.zoom = z
		op.ojo = p
		op.camara = p
		op.acerca = z / op.ZOOM_ESCENA
	op.zoom = z1
	op.ojo = a
	op.camara = a
	op.acerca = z1 / op.ZOOM_ESCENA

# La manada de los que caen vivos de un casco: siempre hay una.
var _suelta := -1
func manada_suelta() -> int:
	if _suelta < 0 or op.marea.vivos[_suelta] <= 0:
		_suelta = op.marea.nueva_manada(op.marea.ATACA, op.tanque.position, 1.2)
	return maxi(0, _suelta)

# Alguien de pie en el mapa, solo, para una escena.
func persona(quien: String, x: float, y: float, giro: float = 0.0, pose: String = "") -> Node2D:
	var u := aliado("gente", x, y, giro, [quien])
	u.intocable = true
	u.oculta = true
	u.pose = pose
	u.radio = 9.0
	return u

# --- A cielo abierto ---

# Lo que comparten el prólogo y la misión 1: nadie los oye ni los huele, todo tiene altura.
func cielo_abierto() -> void:
	guardia = [0, 0]
	goteo = 0
	op.manadas.sordas = true
	op.mundo.nidos.clear()
	op.permite.motor = false
	op.avisos_dados["apagado"] = true
	op.marea.ascuas.visible = false
	for o: Dictionary in op.mundo.objetos:
		if o.tipo == "grieta_chica":
			op.alturas.quitar(o)
			o["dentro"] = true
	op.mundo.selladas.fill(true)
	op.mundo.quitar_adornos(Vector2.ZERO, INF, ["fi_herida_0", "fi_herida_1", "fi_herida_2", "fi_herida_3", "fi_cerco_palma", "fi_clavo_hueso"])
	op.alturas.levantar_mapa()

# Muralla del museo. Al norte, el portón entre dos baluartes; `oeste` deja el paso de camiones.
const PORTON := [2043.2, 2051.8, 1236.0]
func fuerte(oeste: bool) -> void:
	var alto: Node2D = op.alturas
	limpiar(1945, 1230, 2210, 1425, ["fi_muro", "fi_torre"])
	var tramos := [[1950, 1236, PORTON[0], 1236], [PORTON[1], 1236, 2205, 1236], [2205, 1236, 2205, 1420], [1950, 1420, 2205, 1420]]
	tramos.append_array([[1950, 1236, 1950, 1312], [1950, 1337, 1950, 1420]] if oeste else [[1950, 1236, 1950, 1420]])
	for t: Array in tramos:
		alto.muralla(m(t[0], t[1]), m(t[2], t[3]), 58.0, 135.0)
	for p: Array in [[2039.6, 1237.4], [2055.4, 1237.4], [1951.5, 1238], [2203.5, 1238], [1951.5, 1418.5], [2203.5, 1418.5]]:
		alto.muralla(m(p[0] - 3.3, p[1]), m(p[0] + 3.3, p[1]), 176.0, 165.0)
	for p: Array in [["soldado", 2039.6, 1234.6, true], ["joven", 2055.4, 1234.6, true], ["hombre", 2024, 1236, false], ["soldado", 2070, 1236, false], ["policia", 2085, 1236, false], ["gorra", 2010, 1236, false]]:
		var v := {"p": m(p[1], p[2]), "h": 165.0 if p[3] else 122.0, "quien": p[0], "g": -PI / 2.0}
		if p[3]:
			v["arma"] = 0.0
		alto.vigias.append(v)
	# El patio tiene luz propia: los generadores de Nora no fallan.
	for f: Array in [[2037.5, 1247, 0.7], [2057.5, 1247, 2.4], [2037.0, 1229.5, -0.6], [2058.0, 1229.5, -2.5], [2066, 1296, 0.4], [2078, 1318, 0.8], [2106, 1306, 2.0], [2116, 1332, 2.6], [2092, 1348, -1.4], [2140, 1306, 0.5], [2178, 1306, 2.7], [2042, 1300, 0.0]]:
		alto.farola(m(f[0], f[1]), f[2])

# Las dos ametralladoras del muro barren la avenida mientras quede alguien en ella.
var _cinta := 0.0
func tirar_del_muro(delta: float) -> void:
	_cinta -= delta
	if _cinta > 0.0:
		return
	_cinta = 0.13
	for v: Dictionary in op.alturas.vigias:
		if not v.has("arma") or fposmod(op.tiempo + v.p.x, 2.7) > 2.1:
			continue
		var p: Vector2 = op.marea.cercana(v.p + Vector2(0, -420), 760.0)
		if not p.is_finite() or p.y > 1238.0 * 25.6:
			continue
		var d: Vector2 = (p - v.p).normalized()
		v.g = lerp_angle(v.g, d.angle(), 0.5)
		if absf(angle_difference(v.g, d.angle())) > 0.3:
			continue
		var fin := p + Vector2(randfn(0.0, 16.0), randfn(0.0, 16.0))
		v.arma = 0.05
		# Casi no matan: se ven, avisan y espantan. La pelea es de usted.
		op.marea.golpear(p, fin + d * 30.0, 12.0, 9.0, 2)
		op.fuego.trazo(op.alturas._alto(v.p, v.h) + d * 60.0, fin, 8.0, 0.06, Color(1.0, 0.74, 0.38, 1.0))
		op.impactos.bala(fin, d, 1.5)
		if randf() < 0.5 and op.distancia(v.p) < 1900.0:
			op.sonido("rafaga", -9.0 - op.distancia(v.p) / 260.0, randf_range(0.70, 0.76))

# Suelo despejado: lo que crece o estorba en un rectángulo (en metros) no está en esta historia.
func limpiar(x0: float, y0: float, x1: float, y1: float, tipos: Array) -> void:
	for o: Dictionary in op.mundo.objetos:
		if o.p.x > x0 * 25.6 and o.p.x < x1 * 25.6 and o.p.y > y0 * 25.6 and o.p.y < y1 * 25.6 and o.vivo:
			if tipos.any(func(t: String) -> bool: return str(o.tipo).begins_with(t)):
				op.alturas.quitar(o)

func volver() -> void:
	op.cine(false)
	op.suave = 1.0
	op.camara = Vector2.INF
	op.alumbrado = {}
	op.escena = true
	await espera(0.9)
	op.escena = false

# `donde` dice adónde hay que apuntar, cuando la lección pide acertar.
func leccion(foco: String, texto: String, donde: Callable = Callable()) -> void:
	if not ensena:
		return
	op.leccion.mostrar(foco, texto, donde)
	await op.leccion.cerrada

# La primera vez que sales acompañado.
func ensenar_escuadra() -> void:
	var datos: Dictionary = op.principal.datos
	if op.escuadra.size() < 2 or int(datos.ordenes) == 1:
		return
	await leccion("cambiar", "CAMBIE DE VEHÍCULO\nToque el botón de un compañero para conducirlo.\nEl que deja lo sigue y pelea solo.")
	datos.ordenes = 1
	Guardado.guardar(datos)

# Lo que el jugador alcanza a ver, con margen; en una escena, también lo que verá al volver.
func a_la_vista(p: Vector2, margen: float) -> bool:
	if op.vista.grow(margen).has_point(p):
		return true
	var mide: Vector2 = op.get_viewport_rect().size / (op.ZOOM_CERCA * op.amplia)
	return Rect2(op.tanque.position - mide * 0.5, mide).grow(margen).has_point(p)

# El sitio más parecido a `p` que no se ve. Nadie nace delante de los ojos de nadie.
func afuera(p: Vector2, margen: float) -> Vector2:
	if not a_la_vista(p, margen):
		return p
	var eje: Vector2 = op.tanque.position
	var a := (p - eje).angle() if p.distance_to(eje) > 10.0 else randf() * TAU
	for i in 16:
		var d := Vector2.from_angle(a + 0.32 * ((i + 1) / 2) * (1.0 if i % 2 == 0 else -1.0))
		var q := eje
		while a_la_vista(q, margen):
			q += d * 120.0
		if op.mundo.dentro(q) and op.guia.libre(q):
			return q
	return p

# Salen de la grieta, de pocos en pocos: suben desde lo negro, no aparecen en el borde.
func brotar(o: Dictionary, cuantos: int, brio: float = 1.2) -> void:
	var g: int = op.marea.nueva_manada(op.marea.ATACA, op.tanque.position, brio)
	var quedan := cuantos
	var r: float = float(o.t.x) * 0.5 * 0.6
	while quedan > 0 and o.vivo:
		var van := mini(quedan, 5)
		quedan -= van
		o["suelta"] = op.tiempo
		if g < 0 or op.marea.vivos[g] <= 0:
			g = op.marea.nueva_manada(op.marea.ATACA, op.tanque.position, brio)
		if g >= 0:
			# Viven de ella: cuando se cierra, caen.
			op.marea.raiz[g] = int(o.get("clave", -1))
		for i in van:
			op.marea.nacer(o.p + Vector2.from_angle(randf() * TAU) * randf() * r * 0.7, op.manadas.VIDA, g, randf_range(0.7, 1.1))
		await espera(0.28)

func soltar(donde: Vector2, cuantos: int, como: int, ancho: float = -1.0) -> int:
	var r := ancho if ancho >= 0.0 else 20.0 + cuantos * 5.0
	if op.abierto:
		donde = afuera(donde, r * 0.8 + 60.0)
	var g: int = op.marea.nueva_manada(como, op.tanque.position, 0.9)
	for i in cuantos:
		op.marea.nacer(donde + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * r, op.manadas.VIDA, g)
	return g

func caidos(g: int) -> Callable:
	return func() -> bool: return op.marea.vivos[g] <= 0

func sellada(grupo: int) -> Callable:
	return func() -> bool: return op.grietas(grupo).is_empty()
