# Impactos a plena luz: arena que salta, bola de fuego, polvo rasante y humo que se lleva el
# viento. Mismo trato que impactos.gd, otra hoja. Para cambiar el arte basta con reemplazar
# `fx_real.png` (4 x 4) e `impactos_suelo.png` (una fila por suelo) respetando las casillas.
extends "res://scripts/operacion/impactos.gd"

enum { H0, H1, H2, H3, F0, F1, F2, F3, ARENA_0, ARENA_1, BLANCO, LENGUA, CHISPAS, ROSCA, SANGRE, VIDRIO }
# Fila de cada suelo en la hoja de hoyos. Columnas: 0 y 1 cañón, 2 artillería, 3 balas.
const FILA := {"tierra": 0, "asfalto": 1, "hormigon": 2}
const POLVOS := {"tierra": Color(0.80, 0.67, 0.49), "asfalto": Color(0.46, 0.44, 0.42), "hormigon": Color(0.78, 0.76, 0.72)}

func _init() -> void:
	hoja = "fx_real"
	sombreador = "lamina_real"

func suelo(p: Vector2) -> String:
	var cual := super(p)
	return "asfalto" if cual == "tierra" and op.mundo.en_asfalto(p) else cual

func hoyo(donde: Vector2, ancho: float, grande: bool = false) -> void:
	_marcar(donde, ancho, 2 if grande else randi() & 1)

func _marcar(donde: Vector2, ancho: float, columna: int) -> void:
	var fila: int = FILA[suelo(donde)]
	op.mundo.marcar("impactos_suelo", donde, ancho, false, INF if columna == 3 else randi_range(0, 3) * 0.18 - 0.27, Rect2(columna * 256.0, fila * 256.0, 256.0, 256.0), Color(1, 1, 1, randf_range(0.82, 1.0)))

func _humo(p: Vector2, lado: float, crece: float, dura: float, color: Color, espera: float = 0.0, va: Vector2 = Vector2.ZERO) -> void:
	lamina(randi() & 3, p, lado, crece, dura, color, espera, INF, va)

func estallar(donde: Vector2, radio: float, desde: Vector2 = Vector2.INF) -> void:
	hoyo(donde, radio * randf_range(0.80, 1.30), radio > 170.0)
	if not op.vista.grow(radio * 2.5).has_point(donde):
		return
	var polvo: Color = POLVOS[suelo(donde)]
	var va := (donde - desde).normalized() if desde != Vector2.INF else Vector2.ZERO
	# Rasante: el golpe barre el suelo antes de que suba nada.
	lamina(ROSCA, donde, radio * 0.35, radio * 1.75, 0.95, Color(polvo, 0.75))
	lamina(ARENA_0 + (randi() & 1), donde + va * radio * 0.15, radio * 0.35, radio * 1.45, 0.85, Color(polvo.darkened(0.28), 1.0), 0.01)
	lamina(ARENA_0 + (randi() & 1), donde + va * radio * 0.25, radio * 0.25, radio * 0.95, 1.25, Color(polvo.darkened(0.55), 0.95), 0.05)
	for i in 2 + op.tantas(3.0):
		var a := (va * 0.5 + Vector2.from_angle(_girado())).limit_length(1.0)
		_humo(donde + a * radio * 0.25, radio * 0.32, radio * 0.62, randf_range(2.6, 4.6), Color(polvo.lerp(Color(0.20, 0.18, 0.165), randf_range(0.35, 0.8)), 0.80), 0.10 + i * 0.05, a * radio * randf_range(0.8, 2.0) + Vector2(0, -radio * 0.35))
	lamina(F3, donde, radio * 0.42, radio * 0.50, 0.85, Color.WHITE, 0.13, INF, Vector2(0, -radio * 0.5))
	lamina(F2, donde, radio * 0.36, radio * 0.52, 0.52, Color.WHITE, 0.07, INF, Vector2(0, -radio * 0.3))
	lamina(F1, donde, radio * 0.30, radio * 0.45, 0.32, Color.WHITE, 0.02)
	lamina(F0, donde, radio * 0.35, radio * 0.35, 0.17, Color.WHITE)
	lamina(BLANCO, donde, radio * 1.1, radio * 0.7, 0.13, Color.WHITE)
	# El humo oscuro sube el último y tapa lo que queda del fuego.
	for i in 2:
		_humo(donde + Vector2(randf_range(-0.2, 0.2), -0.1) * radio, radio * 0.42, radio * 0.62, randf_range(2.8, 4.4), Color(0.17, 0.155, 0.145, 0.85), 0.42 + i * 0.16, Vector2(randf_range(-0.2, 0.5), -0.7) * radio)

func desplomar(donde: Vector2, radio: float) -> void:
	if not op.vista.grow(radio * 2.0).has_point(donde):
		return
	var polvo: Color = POLVOS[suelo(donde)]
	lamina(ROSCA, donde, radio * 0.4, radio * 1.1, 0.8, Color(polvo, 0.6))
	for i in maxi(2, op.tantas(3.0)):
		var a := Vector2.from_angle(_girado())
		_humo(donde + a * radio * 0.3, radio * 0.3, radio * 0.6, randf_range(1.2, 2.4), Color(polvo, 0.6), i * 0.06, a * radio)

# El chorro, los gases que siguen y el polvo que la onda levanta debajo del cañón.
func fogonazo(boca: Vector2, rumbo: float, largo: float) -> void:
	var d := Vector2.from_angle(rumbo)
	var polvo: Color = POLVOS[suelo(boca)]
	lamina(ROSCA, boca + d * largo * 0.6, largo * 0.8, largo * 3.0, 0.7, Color(polvo, 0.62))
	for i in 3 + op.tantas(3.0):
		_humo(boca + d * largo * (0.5 + i * 0.55), largo * 0.42, largo * 0.9, randf_range(0.9, 2.0), Color(0.80, 0.76, 0.69, 0.55), 0.03 + i * 0.012, d * largo * randf_range(4.0, 11.0) + d.orthogonal() * randf_range(-1.8, 1.8) * largo)
	lamina(LENGUA, boca + d * largo * 1.75, largo * 2.0, largo * 0.9, 0.12, Color.WHITE, 0.0, rumbo)
	lamina(F1, boca + d * largo * 0.9, largo * 0.6, largo * 0.9, 0.16, Color.WHITE, 0.03, INF, d * largo * 6.0)
	lamina(BLANCO, boca + d * largo * 0.4, largo * 1.5, largo * 1.4, 0.08, Color.WHITE)

func salpicar(donde: Vector2, hacia: Vector2, radio: float) -> void:
	lamina(SANGRE, donde + hacia * radio * 0.3, radio * 0.35, radio * 0.75, 0.4, Color.WHITE)
	manchar(donde + hacia * radio * randf_range(0.9, 1.5), radio * randf_range(1.0, 1.5), [5, 6, 7].pick_random(), hacia.angle())

# Una bala que no dio en nadie: el surtidor en la arena, o la chispa si dio en algo duro.
func bala(p: Vector2, d: Vector2, grueso: float = 1.0) -> void:
	if not op.vista.grow(60.0).has_point(p):
		return
	var firme := suelo(p)
	lamina(ARENA_0 + (randi() & 1), p, 7.0 * grueso, 25.0 * grueso, 0.38, Color(POLVOS[firme], 0.95), 0.0, INF, d * 40.0)
	if randf() < 0.5:
		_humo(p, 6.0 * grueso, 20.0 * grueso, 0.9, Color(POLVOS[firme], 0.5), 0.05, d * 30.0 + Vector2(0, -20))
	if firme != "tierra":
		lamina(CHISPAS, p, 9.0, 12.0, 0.12, Color.WHITE)
	if randf() < 0.10:
		_marcar(p, 78.0, 3)

func chispa(p: Vector2, lado: float = 14.0) -> void:
	lamina(CHISPAS, p, lado * 0.6, lado, 0.13, Color.WHITE)

func sangre(p: Vector2, d: Vector2, lado: float = 12.0) -> void:
	lamina(SANGRE, p + d * 6.0, lado * 0.5, lado, 0.28, Color(1, 1, 1, 0.9), 0.0, INF, d * 60.0)

func vidrio(p: Vector2, lado: float) -> void:
	lamina(VIDRIO, p, lado * 0.4, lado, 0.7, Color.WHITE)
	lamina(VIDRIO, p, lado * 0.3, lado * 0.6, 1.4, Color(1, 1, 1, 0.8))
	lamina(CHISPAS, p, lado * 0.4, lado * 0.5, 0.16, Color.WHITE)
