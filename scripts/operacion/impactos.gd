# Lo que se ve cuando algo revienta: fogonazo, bola de fuego, humo, tierra y cascotes
# dibujados a mano, y el hoyo que queda según el suelo. El daño se decide en otra parte.
extends "res://scripts/operacion/particulas.gd"

enum { DESTELLO, BOLA, BOLA_ROTA, ANILLO, FUEGO_HUMO, BRASAS, CHORRO, CASCOTE, HUMO_0, HUMO_1, HUMO_2, HUMO_3, TIERRA_0, TIERRA_1, TIERRA_2, TIERRA_3, TROZOS_0, TROZOS_1, TROZOS_2, SAVIA }
# Casillas de la hoja «impactos» para cada suelo. La artillería abre hoyos mayores.
const HOYOS := {"tierra": [0, 1, 2, 3], "asfalto": [8, 9, 10], "hormigon": [12, 13, 14]}
const HOYOS_GRANDES := {"tierra": [4, 5, 3], "asfalto": [6, 7], "hormigon": [6, 7]}
# El dibujo del hoyo ya trae su color; aquí se acerca al del suelo del juego.
const TINTES := {"tierra": Color(0.95, 0.92, 0.88), "asfalto": Color(0.80, 0.80, 0.80), "hormigon": Color(0.62, 0.61, 0.58)}
const POLVO := {"tierra": Color(0.46, 0.40, 0.34), "asfalto": Color(0.50, 0.49, 0.48), "hormigon": Color(0.82, 0.79, 0.74)}
var op: Node

func _init() -> void:
	hoja = "estallidos"
	sombreador = "lamina"

func _girado() -> float:
	return randf() * TAU

# `espera` son los segundos que tarda en aparecer.
func lamina(cual: int, donde: Vector2, lado: float, crece: float, dura: float, color: Color, espera: float = 0.0, giro: float = INF, velocidad: Vector2 = Vector2.ZERO) -> void:
	poner(donde, velocidad, Vector2(ahora + espera, dura), color, Color(lado, crece, _girado() if giro == INF else giro, float(cual)))

func suelo(p: Vector2) -> String:
	for losa: Rect2 in op.mundo.patios:
		if losa.has_point(p):
			return "hormigon"
	if op.mundo.via.has_point(p):
		return "asfalto"
	for losa: Rect2 in op.mundo.accesos:
		if losa.has_point(p):
			return "asfalto"
	return "asfalto" if op.mundo.en_asfalto(p) else "tierra"

# El hoyo se queda; `ancho` es el del dibujo entero, con lo que saltó fuera.
func hoyo(donde: Vector2, ancho: float, grande: bool = false) -> void:
	var firme := suelo(donde)
	var cual: int = (HOYOS_GRANDES if grande else HOYOS)[firme].pick_random()
	op.mundo.marcar("impactos", donde, ancho, false, INF, _casilla(cual, 256.0), TINTES[firme])

static func _casilla(cual: int, lado: float) -> Rect2:
	return Rect2((cual % 4) * lado, int(cual / 4.0) * lado, lado, lado)

# Una explosión nuestra. `desde` es de dónde vino el proyectil: la tierra salta hacia delante.
func estallar(donde: Vector2, radio: float, desde: Vector2 = Vector2.INF) -> void:
	var grande := radio > 170.0
	hoyo(donde, radio * (1.6 if grande else 1.0), grande)
	if not op.vista.grow(radio * 2.0).has_point(donde):
		return
	var polvo: Color = POLVO[suelo(donde)]
	# Lo que salta va debajo del fuego: primero se pinta la tierra.
	var rumbo := (donde - desde).angle() + PI / 4.0 if desde != Vector2.INF else INF
	lamina(TIERRA_0 + randi() % 4, donde, radio * 0.55, radio * 0.75, 0.75, Color(polvo.lightened(0.35), 0.95), 0.02, rumbo)
	lamina([TROZOS_0, TROZOS_1, TROZOS_2, CASCOTE].pick_random(), donde, radio * 0.25, radio * 0.95, 0.55, Color(polvo.lightened(0.2), 0.9), 0.04)
	lamina(BOLA, donde, radio * 0.30, radio * 0.55, 0.26, Color.WHITE, 0.03)
	lamina(BOLA_ROTA, donde, radio * 0.55, radio * 0.40, 0.42, Color.WHITE, 0.12)
	lamina(DESTELLO, donde, radio * 0.70, radio * 0.60, 0.15, Color.WHITE)
	lamina(FUEGO_HUMO, donde, radio * 0.75, radio * 0.35, 0.85, Color(0.95, 0.90, 0.86, 0.95), 0.32)
	lamina(BRASAS, donde, radio * 0.80, radio * 0.40, 1.5, Color(0.80, 0.74, 0.70, 0.75), 0.75)
	# El humo sale el último, se abre despacio y tapa lo que queda del fuego.
	for i in maxi(1, op.tantas(3.0 if grande else 2.0)):
		var a := Vector2.from_angle(_girado())
		lamina(HUMO_0 + randi() % 4, donde + a * radio * 0.25, radio * 0.45, radio * 0.75, randf_range(1.8, 3.0), Color(0.36, 0.33, 0.31, 0.62), 0.35 + i * 0.16, INF, a * radio * randf_range(0.5, 1.4))

# Cascotes y polvo de algo que se viene abajo, sin fuego.
func desplomar(donde: Vector2, radio: float) -> void:
	if not op.vista.grow(radio * 2.0).has_point(donde):
		return
	lamina([TROZOS_0, TROZOS_1, TROZOS_2, CASCOTE].pick_random(), donde, radio * 0.35, radio * 0.70, 0.7, Color(0.78, 0.74, 0.70, 0.95))
	for i in maxi(1, op.tantas(2.0)):
		var a := Vector2.from_angle(_girado())
		lamina(HUMO_0 + randi() % 4, donde + a * radio * 0.2, radio * 0.45, radio * 0.7, randf_range(1.2, 2.2), Color(0.56, 0.52, 0.47, 0.55), i * 0.10, INF, a * radio)

# Lengua de fuego en la boca del cañón.
func fogonazo(boca: Vector2, rumbo: float, largo: float) -> void:
	lamina(CHORRO, boca + Vector2.from_angle(rumbo) * largo * 0.8, largo * 0.8, largo * 0.35, 0.13, Color.WHITE, 0.0, rumbo)

# Savia que salta de un cuerpo; la mancha se queda en el suelo.
func salpicar(donde: Vector2, hacia: Vector2, radio: float) -> void:
	lamina(SAVIA, donde + hacia * radio * 0.4, radio * 0.35, radio * 0.65, 0.35, Color.WHITE)
	manchar(donde + hacia * radio * randf_range(0.9, 1.5), radio * randf_range(1.0, 1.5), [5, 6, 7].pick_random(), hacia.angle())

func manchar(donde: Vector2, ancho: float, cual: int, giro: float = INF) -> void:
	op.mundo.marcar("heridas", donde, ancho, false, giro, _casilla(cual, 192.0), Color(0.85, 0.85, 0.85, 0.9))

# Charcos que arden, a ras de suelo; al consumirse dejan la costra negra.
func charcos(l: Node2D) -> void:
	var dibujo := Datos.arte("charco_fuego")
	for f: Dictionary in op.incendios:
		if not op.vista.grow(f.r * 2.0).has_point(f.p):
			continue
		var queda: float = clampf(f.t / (f.dura * 0.4), 0.0, 1.0)
		var lado: float = f.r * 2.3
		var giro := fposmod(f.p.x * 0.7, TAU)
		var late := 0.86 + 0.14 * sin(op.tiempo * 9.0 + f.p.x) * sin(op.tiempo * 5.3)
		l.draw_set_transform(f.p, giro, Vector2.ONE)
		var r := Rect2(-lado * 0.5, -lado * 0.5, lado, lado)
		l.draw_texture_rect_region(dibujo, r, Rect2(320, 0, 320, 320), Color(0.8, 0.78, 0.76, clampf((f.dura - f.t) * 1.5, 0.0, 1.0)))
		l.draw_texture_rect_region(dibujo, r, Rect2(0, 0, 320, 320), Color(1.0, 1.0, 1.0, late * queda * clampf((f.dura - f.t) * 3.0, 0.0, 1.0)))
	l.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func consumido(f: Dictionary) -> void:
	op.mundo.marcar("charco_fuego", f.p, f.r * 2.3, false, fposmod(f.p.x * 0.7, TAU), Rect2(320, 0, 320, 320), Color(0.62, 0.55, 0.52, 0.95))
