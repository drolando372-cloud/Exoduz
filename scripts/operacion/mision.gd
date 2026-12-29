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

# Cuánto llevas del recorrido, de 0 a 1: la horda crece con eso.
func trecho() -> float:
	return clampf(op.tanque.position.x / op.mundo.largo, 0.0, 1.0)

# Lo que se añade al resumen al ganar.
func parte() -> String:
	return ""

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
	while queda > 0.0 and not (op.escena and op.tablero.saltando):
		queda -= await op.cuadro

# Espera a que se cumpla algo; con `tope` no se queda esperando para siempre.
func hasta(cierto: Callable, tope: float = INF) -> void:
	var queda := tope
	while queda > 0.0 and not cierto.call():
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

func volver() -> void:
	op.camara = Vector2.INF
	op.alumbrado = {}
	await espera(0.9)
	op.escena = false

# `donde` dice adónde hay que apuntar, cuando la lección pide acertar.
func leccion(foco: String, texto: String, donde: Callable = Callable()) -> void:
	if not ensena:
		return
	op.leccion.mostrar(foco, texto, donde)
	await op.leccion.cerrada

# La primera vez que sales acompañado.
func ensenar_ordenes() -> void:
	var datos: Dictionary = op.principal.datos
	if op.escuadra.size() < 2 or int(datos.ordenes) == 1:
		return
	await leccion("cambiar", "CAMBIA DE VEHÍCULO\nToca un compañero para conducirlo.\nEl que dejas te sigue y pelea solo.")
	await leccion("ordenes", "DALE UNA ORDEN\nQue te siga, que defienda donde estás\no que ataque lo que marca tu mira.")
	datos.ordenes = 1
	Guardado.guardar(datos)

func soltar(donde: Vector2, cuantos: int, como: int, ancho: float = -1.0) -> int:
	var g: int = op.marea.nueva_manada(como, op.tanque.position, 0.9)
	var r := ancho if ancho >= 0.0 else 20.0 + cuantos * 5.0
	for i in cuantos:
		op.marea.nacer(donde + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * r, op.manadas.VIDA, g)
	return g

func caidos(g: int) -> Callable:
	return func() -> bool: return op.marea.vivos[g] <= 0

func sellada(grupo: int) -> Callable:
	return func() -> bool: return op.grietas(grupo).is_empty()
