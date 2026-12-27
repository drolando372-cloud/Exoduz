# Lo común a todas las misiones: hablar, esperar, mirar a un sitio y enseñar un control.
# Cada misión es un guion que se lee de arriba abajo en su propio archivo.
extends Node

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
# Cuántos defienden la grieta al acercarte: primera tanda y segunda.
var guardia := [120, 80]
# Cuánto duele cada golpe y hasta dónde puede bajar la integridad.
var dureza := 1.0
var piso := 0.0
var _hecho := {}

func empezar(_desde_puesto: bool) -> void:
	pass

func avanzar(_delta: float) -> void:
	pass

# El puesto acaba de quedar asegurado.
func tras_puesto() -> void:
	pass

# Lo que se muestra con barra de vida: {nombre, parte, cortes}. Vacío si no hay nada.
func jefe() -> Dictionary:
	for c: Dictionary in op.colosos.lista:
		if con_colosos and _hecho.has("coloso") and not cerco and op.tanque.position.distance_to(c.p) < 1400.0:
			return {"nombre": "COLOSO", "parte": float(c.vida) / float(c.total), "cortes": []}
	for g: Dictionary in op.grietas(1):
		if op.permite.artilleria and op.tanque.position.distance_to(g.p) < 1050.0:
			return {"nombre": "GRIETA", "parte": float(g.vida) / float(g.total), "cortes": []}
	return {}

func premio(_primera: bool) -> Dictionary:
	return {}

# --- Herramientas del guion ---

func _p(clave: String) -> Vector2:
	return op.mundo._v(op.mundo.datos.pasos[clave])

func espera(segundos: float) -> void:
	var queda := segundos
	while queda > 0.0:
		queda -= await op.cuadro

# Espera a que se cumpla algo; con `tope` no se queda esperando para siempre.
func hasta(cierto: Callable, tope: float = INF) -> void:
	var queda := tope
	while queda > 0.0 and not cierto.call():
		queda -= await op.cuadro

func hasta_x(x: float) -> void:
	await hasta(func() -> bool: return op.tanque.position.x > x)

func hasta_cerca(p: Vector2, radio: float) -> void:
	await hasta(func() -> bool: return op.tanque.position.distance_to(p) < radio)

# Lo dice y sigue el juego.
func dice(mensaje: String, quien: String = "kern") -> void:
	op.tablero.radio(mensaje, quien)

# Lo dice y el guion espera a que termine.
func habla(mensaje: String, quien: String = "kern") -> void:
	op.tablero.radio(mensaje, quien)
	await hasta(func() -> bool: return not op.tablero.hablando(), 20.0)

# El tanque se detiene y la cámara va a un lugar mientras se habla de él.
func mirar(p: Vector2, luz: Color = Color(0.62, 0.66, 0.60, 0.20), radio: float = 520.0, acerca: float = 1.2) -> void:
	op.escena = true
	op.acerca = acerca
	op.camara = p
	op.mandos.soltar()
	op.alumbrado = {"p": p, "c": luz, "r": radio} if luz.a > 0.0 else {}
	await espera(1.3)

func volver() -> void:
	op.camara = Vector2.INF
	op.alumbrado = {}
	await espera(0.9)
	op.escena = false

func leccion(foco: String, texto: String) -> void:
	if not ensena:
		return
	op.leccion.mostrar(foco, texto)
	await op.leccion.cerrada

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
