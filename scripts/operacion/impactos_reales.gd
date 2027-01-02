# Impactos a plena luz: arena que salta, bola de fuego, polvo rasante y humo que se lleva el
# viento. Mismo trato que impactos.gd, otra hoja. Para cambiar el arte basta con reemplazar
# `fx_real.png` (4 x 4) e `impactos_suelo.png` (una fila por suelo) respetando las casillas.
extends "res://scripts/operacion/impactos.gd"

enum { H0, H1, H2, H3, F0, F1, F2, F3, ARENA_0, ARENA_1, BLANCO, LENGUA, CHISPAS, ROSCA, SANGRE, VIDRIO }
# Fila de cada suelo en la hoja de hoyos (multi-bioma: tierra/barro/arena, asfalto, hormigon/nieve).
const FILA := {"tierra": 0, "barro": 0, "arena": 0, "asfalto": 1, "hormigon": 2, "nieve": 2}
const POLVOS := {
	"tierra": Color(0.54, 0.44, 0.34),
	"barro": Color(0.42, 0.35, 0.27),
	"arena": Color(0.80, 0.67, 0.49),
	"asfalto": Color(0.34, 0.34, 0.34),
	"hormigon": Color(0.52, 0.52, 0.51),
	"nieve": Color(0.86, 0.90, 0.94)}

# BUG-20: tinte del hoyo por bioma. Sobre asfalto, concreto fracturado gris carbón.
const BIOMA := {
	"tierra": Color(0.47, 0.43, 0.39),
	"barro": Color(0.40, 0.36, 0.32),
	"arena": Color(0.98, 0.94, 0.88),
	"asfalto": Color(0.62, 0.62, 0.63),
	"hormigon": Color(0.56, 0.56, 0.55),
	"nieve": Color(0.95, 0.97, 1.0)}

func _init() -> void:
	hoja = "fx_real"
	sombreador = "lamina_real"

func _ready() -> void:
	super()
	(material as ShaderMaterial).set_shader_parameter("ruido", Datos.arte("ruido"))

func suelo(p: Vector2) -> String:
	var cual := super(p)
	return "asfalto" if cual == "tierra" and op.mundo.en_asfalto(p) else cual

# Hoyos 3×2 (Edificios v2.5, sec. 5): arriba los medianos, abajo los grandes. La hoja de tierra es
# gris y toma el color de cada bioma; su gris medio es 0,47, de ahí el realce.
const TINTE_HOYO := {
	"tierra": Color("6e5a44"),
	"barro": Color("6e5a44"),
	"arena": Color("c9a978"),
	"nieve": Color("b8c2c8")}
const REALCE := 1.6

func hoyo(donde: Vector2, ancho: float, grande: bool = false) -> void:
	var cual: String = suelo(donde)
	var firme: bool = cual == "asfalto" or cual == "hormigon"
	var t := Color.WHITE
	if not firme:
		t = TINTE_HOYO[cual]
		t = Color(t.r * REALCE, t.g * REALCE, t.b * REALCE)
	op.mundo.crater("crateres_asfalto" if firme else "crateres_tierra", donde, ancho * randf_range(0.85, 1.15), Rect2(randi_range(0, 2) * 256.0, 256.0 if grande else 0.0, 256.0, 256.0), t)

# De lo que abarca la explosión a lo que mide su hoyo: 3-5 m los de cañón, mortero, 155 mm y MLRS;
# 7-12 m los de Geran-3, FAB-500 e Hipersónico.
const HOYO_GRANDE := 320.0
# Medida del próximo hoyo en px, cuando el arma la fija (los tres del Geran-3). Se gasta al usarla.
var ancho_hoyo := 0.0
func _hoyo_de(donde: Vector2, radio: float) -> void:
	if radio >= HOYO_GRANDE:
		hoyo(donde, lerpf(7.0, 12.0, clampf((radio - HOYO_GRANDE) / 300.0, 0.0, 1.0)) * 25.6, true)
	else:
		hoyo(donde, lerpf(3.0, 5.0, clampf((radio - 50.0) / 210.0, 0.0, 1.0)) * 25.6)

func _marcar(donde: Vector2, ancho: float, columna: int) -> void:
	var cual: String = suelo(donde)
	var fila: int = FILA[cual]
	var lado: float = ancho * randf_range(0.82, 1.18)
	var t: Color = BIOMA[cual]
	op.mundo.marcar("impactos_suelo", donde, lado, false, INF, Rect2(columna * 256.0, fila * 256.0, 256.0, 256.0), Color(t * randf_range(0.9, 1.06), randf_range(0.82, 1.0)))

# Orificios de 30 mm, de medio metro largo cada uno: se quedan hasta que el cupo los releva.
func orificio(donde: Vector2) -> void:
	var cual: String = suelo(donde)
	var t: Color = BIOMA[cual]
	op.mundo.orificio(donde, randf_range(165.0, 225.0), Rect2(768.0, int(FILA[cual]) * 256.0, 256.0, 256.0), Color(t * randf_range(0.70, 0.90), 1.0))

func _humo(p: Vector2, lado: float, crece: float, dura: float, color: Color, espera: float = 0.0, va: Vector2 = Vector2.ZERO) -> void:
	lamina(randi() & 3, p, lado, crece, dura, color, espera, INF, va)

# `radio` es hasta donde llega la onda de polvo; el fuego se queda en la mitad.
func estallar(donde: Vector2, radio: float, desde: Vector2 = Vector2.INF) -> void:
	if ancho_hoyo > 0.0:
		hoyo(donde, ancho_hoyo, true)
		ancho_hoyo = 0.0
	else:
		_hoyo_de(donde, radio)
	if not op.vista.grow(radio * 2.5).has_point(donde):
		return
	var polvo: Color = POLVOS[suelo(donde)]
	var va := (donde - desde).normalized() if desde != Vector2.INF else Vector2.ZERO
	# Peso (4E-1): de una granada (0) a 155 mm para arriba (1). Las pesadas son algo mayores y, sobre
	# todo, más lentas: destello, onda con polvo y columna, cada cosa a su tiempo.
	var peso := smoothstep(60.0, 240.0, radio)
	var lento := 1.0 + 0.75 * peso
	radio *= 1.0 + 0.15 * peso
	# 1. Destello térmico breve.
	lamina(BLANCO, donde, radio * 0.60, radio * 0.35, 0.09 + 0.05 * peso, Color.WHITE)
	# 2. La onda barre el suelo antes de que suba nada.
	lamina(ROSCA, donde, radio * 0.30, radio * 1.20, 1.5 * lento, Color(polvo.lightened(0.22), 0.92), 0.05 * peso)
	lamina(ROSCA, donde + va * radio * 0.1, radio * 0.20, radio * 0.72, 1.9 * lento, Color(polvo.lightened(0.05), 0.85), 0.06 + 0.10 * peso)
	# La tierra que sube: un hongo bajo y oscuro, sin puntas.
	for i in 3:
		_humo(donde + va * radio * 0.12 * i, radio * 0.16, radio * randf_range(0.36, 0.50), randf_range(0.9, 1.5) * lento, Color(polvo.darkened(0.42 - i * 0.08), 0.92), i * 0.02 + 0.06 * peso * i, (va + Vector2.from_angle(_girado()) * 0.7) * radio * 0.5 / lento)
	for i in 2 + op.tantas(3.0):
		var a := (va * 0.5 + Vector2.from_angle(_girado())).limit_length(1.0)
		_humo(donde + a * radio * 0.25, radio * 0.22, radio * 0.44, randf_range(2.2, 4.0) * lento, Color(polvo.lerp(Color(0.24, 0.215, 0.19), randf_range(0.15, 0.55)), 0.62), (0.10 + i * 0.05) * lento, (a * radio * randf_range(0.5, 1.2) + Vector2(0, -radio * 0.25)) / lento)
	lamina(F3, donde, radio * 0.24, radio * 0.30, 0.70 * lento, Color.WHITE, 0.13 * lento, INF, Vector2(0, -radio * 0.5 / lento))
	lamina(F2, donde, radio * 0.22, radio * 0.30, 0.42 * lento, Color.WHITE, 0.07 * lento, INF, Vector2(0, -radio * 0.3 / lento))
	lamina(F1, donde, radio * 0.20, radio * 0.28, 0.26 * lento, Color.WHITE, 0.02 * lento)
	lamina(F0, donde, radio * 0.24, radio * 0.22, 0.14 * lento, Color.WHITE)
	# 3. La columna: el humo oscuro sube el último, tapa el fuego y es lo que más tarda en irse.
	for i in 2 + (op.tantas(3.0) if peso > 0.35 else 0):
		_humo(donde + Vector2(randf_range(-0.2, 0.2), -0.1 - 0.05 * i) * radio, radio * 0.26, radio * (0.42 + 0.08 * peso), randf_range(2.4, 3.8) * (1.0 + 0.9 * peso), Color(polvo.lerp(Color(0.17, 0.155, 0.145), 0.72), 0.72), (0.42 + i * 0.20) * lento, Vector2(randf_range(-0.2, 0.5), -0.7) * radio / lento)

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
	lamina(ROSCA, boca + d * largo * 0.5, largo * 0.8, largo * 2.5, 1.1, Color(polvo.lightened(0.08), 0.55))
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
	lamina(ARENA_0 + (randi() & 1), p, 5.0 * grueso, 16.0 * grueso, 0.30, Color(POLVOS[firme], 0.85), 0.0, INF, d * 40.0)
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
