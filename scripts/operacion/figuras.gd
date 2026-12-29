# Cómo se ve y se mueve cualquier persona del juego: un solo modelo visto desde arriba, armado
# con piezas (zapatos, piernas, brazos y cuerpo) que mueve el código según lo que avanza. El pie
# que apoya no resbala. Vale para soldados, tripulación, civiles y personajes.
class_name Figuras

const Piezas := preload("res://scripts/operacion/piezas_gente.gd")
enum { QUIETO, CAMINA, CORRE }
# Un poco más grandes que en la realidad: a esta altura de cámara, a escala no se distinguirían.
const METRO := 25.6 * 1.35
const PUNTO := METRO / 125.0
# paso (m), apoyo, giro del cuerpo, brazo, codo, abre (grados), adelanta, separa los pies
const MODOS := [[0.34, 0.60, 0.0, 0.0, 0.34, 7.0, 0.0, 0.095], [0.34, 0.60, 5.0, 0.66, 0.34, 7.0, 0.02, 0.095], [0.44, 0.38, 9.0, 0.80, 0.62, -14.0, 0.09, 0.08]]
const ROPA := {
	"cientifico": ["traje", "traje"], "cientifica": ["traje", "traje"], "tecnico": ["azul", "azul"], "oficinista": ["traje", "traje"], "abrigo": ["traje", "traje"],
	"estudiante": ["azul", "azul"], "abuela": ["claro", "claro"], "gorra": ["claro", "claro"], "playera": ["corto", "corto"], "playero": ["corto", "corto"],
	"kern": ["traje", "traje"], "policia": ["azul", "azul"], "nora": ["vaquero", "pardo"], "marisol": ["pardo", "vaquero"], "wilk": ["arena", "arena"],
	"acosta": ["arena", "arena"], "mori": ["arena", "arena"], "tina": ["vaquero", "vaquero"], "andres": ["vaquero", "pardo"], "ibarra": ["pardo", "pardo"],
	"nino": ["vaquero", "vaquero"], "madre": ["pardo", "pardo"], "anciano": ["pardo", "pardo"], "joven": ["vaquero", "vaquero"], "hombre": ["pardo", "pardo"],
	"soldado": ["camo", "camo"], "pena": ["camo", "camo"], "piloto": ["arena", "arena"]}
# Lo que hacen las manos: [largo, ángulo] de la izquierda y de la derecha, y lo que llevan.
const POSES := {
	"senala": [[], [1.0, 4.0], []], "telefono": [[0.62, 24.0], [0.62, -24.0], [["telefono", 0.36, 0.0, 0.0]]],
	"abraza": [[0.92, 30.0], [0.92, -30.0], []], "alto": [[1.0, -34.0], [1.0, 34.0], []], "ofrece": [[], [0.86, -10.0], [["llaves", 0.50, 0.16, 0.4]]],
	"escribe": [[0.5, 18.0], [0.72, -20.0], []], "bebe": [[0.46, 46.0], [0.46, -46.0], [["bebe", 0.24, 0.0, 1.45]]], "asoma": [[0.70, -12.0], [0.70, 12.0], []],
	"carga": [[0.72, 8.0], [0.72, -8.0], []]}

# Metros de cada ciclo, en unidades del juego: con esto la fase sale de la distancia.
static func ciclo(modo: int, talla: float = 1.0) -> float:
	var m: Array = MODOS[modo]
	return 2.0 * float(m[0]) / float(m[1]) * METRO * talla

static func talla(quien: String) -> float:
	return 0.76 if quien == "tina" or quien == "nino" else 1.0

static func _pie(f: float, apoyo: float) -> Vector2:
	f = fposmod(f, 1.0)
	if f < apoyo:
		return Vector2(1.0 - 2.0 * f / apoyo, 0.0)
	var u := (f - apoyo) / (1.0 - apoyo)
	return Vector2(-1.0 + 2.0 * u * u * (3.0 - 2.0 * u), sin(PI * u))

# Una pieza: su punto (ancla, 0.5) cae en `p`, en metros. `giro` en radianes; `mide`, en metros.
static func _pon(l: CanvasItem, hoja: Texture2D, base: Transform2D, pieza: String, p: Vector2, mide: Vector2, giro: float, ancla: float, color: Color, espejo: bool = false) -> void:
	var t := base * Transform2D(giro, p)
	if espejo:
		t = t * Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2.ZERO)
	l.draw_set_transform_matrix(t)
	l.draw_texture_rect_region(hoja, Rect2(-mide.x * ancla, -mide.y * 0.5, mide.x, mide.y), Piezas.ZONAS[pieza], color)

static func _mide(pieza: String) -> Vector2:
	return (Piezas.ZONAS[pieza] as Rect2).size / 125.0

# `p` en las coordenadas del lienzo. `fase`, de 0 a 1; `t`, segundos, para que respire parado.
static func poner(l: CanvasItem, quien: String, p: Vector2, giro: float, modo: int, fase: float, t: float, pose: String = "", tinte: Color = Color.WHITE) -> void:
	var hoja := Datos.arte("gente_piezas")
	var k := METRO * talla(quien)
	var base := Transform2D(giro, Vector2(k, k), 0.0, p)
	var m: Array = MODOS[modo]
	var parado := modo == QUIETO
	var cuerpo := quien + "_cuerpo"
	var mide := _mide(cuerpo)
	var negro := Color(0.05, 0.035, 0.07)
	# Sombra: una mancha pegada a los pies y la silueta tendida hacia donde cae la luz.
	if Trazo.fuerza > 0.04 and Trazo.sol != Vector2.ZERO:
		# Con el sol bajo se alarga: más copias, para que sea una sola sombra y no pisadas.
		var cuantas := clampi(ceili(Trazo.sol.length() * 40.0 * talla(quien) / 9.0), 3, 9)
		for i in cuantas:
			var cae := Trazo.sol * 40.0 * talla(quien) * (i + 1) / float(cuantas)
			_pon(l, hoja, Transform2D(giro, Vector2(k, k), 0.0, p + cae), cuerpo, Vector2.ZERO, mide * lerpf(0.72, 0.96, i / float(cuantas - 1)), 0.0, 0.5, Color(negro, 0.30 * 3.0 / cuantas * Trazo.fuerza))
	_pon(l, hoja, Transform2D(giro, Vector2(k, k), 0.0, p + Vector2(2, 3)), cuerpo, Vector2.ZERO, mide * 1.06, 0.0, 0.5, Color(negro, 0.42))
	var onda := sin(TAU * fase)
	var r: float = 0.0 if parado else -deg_to_rad(m[2]) * onda
	var ropa: Array = ROPA.get(quien, ["pardo", "pardo"])
	var pierna: String = ropa[0] + "_pierna"
	var zapato: String = ropa[1] + "_zapato"
	var alto_pierna := _mide(pierna).y * 0.92
	for lado: float in [-1.0, 1.0]:
		var pie := Vector2(0.12 * lado, 0.0) if parado else _pie(fase + (0.0 if lado < 0.0 else 0.5), m[1])
		var x: float = pie.x * float(m[0]) + (0.0 if parado else 0.02)
		var y: float = lado * float(m[7])
		_pon(l, hoja, base, zapato, Vector2(x - 0.10, y), _mide(zapato) * (1.0 + 0.08 * pie.y), 0.0, 0.0, tinte)
		var largo: float = x + (0.01 if pie.x < 0.0 else -0.02) + 0.02
		var ancho := maxf(absf(largo) + 0.08, 0.20)
		_pon(l, hoja, base, pierna, Vector2(-0.02 + (-0.05 if largo >= 0.0 else 0.05), y), Vector2(ancho, alto_pierna), 0.0, 0.0, tinte, largo < 0.0)
	var manos: Array = POSES.get(pose, [[], [], []])
	if quien == "soldado" and pose == "":
		_pon(l, hoja, base, "fusil_brazos", Vector2(0.02, 0.03), _mide("fusil_brazos"), r * 0.5, 0.30, tinte)
	else:
		var brazo := quien + "_brazo"
		var suyo := _mide(brazo)
		var ancho_hombros := 0.258 * (1.1 if quien == "wilk" else 1.0)
		for i in 2:
			var lado := -1.0 if i == 0 else 1.0
			var hombro := Vector2(0.01, lado * ancho_hombros).rotated(r)
			if not manos[i].is_empty():
				_pon(l, hoja, base, brazo, hombro, Vector2(suyo.x * float(manos[i][0]), suyo.y), deg_to_rad(manos[i][1]), 0.0, tinte)
				continue
			var v: float = 0.10 + 0.04 * sin(t * 1.4 + lado) if parado else float(m[3]) * lado * sin(TAU * fase + PI * 0.5)
			if modo == CORRE:
				_pon(l, hoja, base, brazo, hombro + Vector2(-0.03 + v * 0.10, 0.0), Vector2(suyo.x * maxf(float(m[4]) * (0.75 + 0.35 * v), 0.3), suyo.y * 0.95), deg_to_rad(lado * float(m[5])), 0.0, tinte)
			else:
				var abre: float = lado * (0.35 if v >= 0.0 else -1.0) * float(m[5])
				_pon(l, hoja, base, brazo, hombro, Vector2(suyo.x * maxf(absf(v), float(m[4]) * 0.9), suyo.y * 0.95), deg_to_rad(abre), 0.0, tinte, v < 0.0)
	if quien == "anciano" and pose == "":
		_pon(l, hoja, base, "baston", Vector2(0.30, 0.32), _mide("baston") * Vector2(0.42, 0.8), 0.5, 0.0, tinte)
	var adelanta: float = 0.0 if parado else float(m[6]) + 0.012 * cos(2.0 * TAU * fase)
	var hincha := 1.0 + (0.008 * sin(t * 1.8) if parado else 0.0)
	_pon(l, hoja, base, cuerpo, Vector2(adelanta, 0.0), mide * hincha * Vector2(1.0, 1.1 if quien == "wilk" else 1.0), r, 0.5, tinte)
	for q: Array in manos[2]:
		_pon(l, hoja, base, q[0], Vector2(q[1], q[2]), _mide(q[0]), q[3], 0.5, tinte)
	l.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
