# Criaturas grandes y blindadas: pocas, lentas y con una embestida anunciada.
extends Node2D

const ANCHO := 190.0
const RADIO := 72.0
const BLINDAJE := 2
var op: Node
var lista: Array[Dictionary] = []
var _tex: Texture2D

func _ready() -> void:
	_tex = Datos.arte("coloso")

func nacer(donde: Vector2, vida: float) -> void:
	lista.append({"p": donde, "g": 0.0, "vida": vida, "total": vida, "fase": "acecha", "t": randf_range(2.0, 4.0), "d": Vector2.ZERO, "golpe": 0.0, "paso": randf() * TAU, "luz": 0.0})

func avanzar(delta: float) -> void:
	var t: Node2D = op.tanque
	for i in range(lista.size() - 1, -1, -1):
		var c := lista[i]
		var hacia: Vector2 = t.position - c.p
		var lejos := hacia.length()
		if lejos > 2600.0:
			lista.remove_at(i)
			continue
		c.t -= delta
		c.golpe -= delta
		c.luz = maxf(0.0, c.luz - delta * 6.0)
		c.paso += delta * 3.0
		match c.fase:
			"acecha":
				c.p += hacia.normalized() * 88.0 * delta * (0.6 + 0.6 * absf(sin(c.paso)))
				c.g = lerp_angle(c.g, hacia.angle(), minf(1.0, 3.0 * delta))
				if c.t <= 0.0 and lejos < 620.0:
					c.fase = "anuncia"
					c.t = 0.9
					op.sonido("rugido", -2.0)
			"anuncia":
				c.g = lerp_angle(c.g, hacia.angle(), minf(1.0, 5.0 * delta))
				if c.t <= 0.0:
					c.fase = "embiste"
					c.t = 0.95
					c.d = Vector2.from_angle(c.g)
			"embiste":
				c.p += c.d * 640.0 * delta
				if c.t <= 0.0:
					c.fase = "acecha"
					c.t = randf_range(3.0, 4.5)
		if lejos < RADIO + t.radio and c.golpe <= 0.0:
			var fuerte: bool = c.fase == "embiste"
			c.golpe = 1.1
			op.herir(62.0 if fuerte else 26.0)
			op.empujar(hacia.normalized() * (46.0 if fuerte else 16.0))
			if fuerte:
				c.fase = "acecha"
				c.t = 3.0
	queue_redraw()

# Un arma que no penetra el blindaje hace solo el 30 % del daño.
func golpear(a: Vector2, b: Vector2, radio: float, dano: float, penetracion: int) -> int:
	var golpes := 0
	for i in range(lista.size() - 1, -1, -1):
		var c := lista[i]
		var cerca := Geometry2D.get_closest_point_to_segment(c.p, a, b)
		if cerca.distance_to(c.p) > RADIO + radio:
			continue
		golpes += 1
		c.vida -= dano * (1.0 if penetracion >= BLINDAJE else 0.3)
		c.luz = 1.0
		if c.vida <= 0.0:
			op.cayo_coloso(c.p)
			lista.remove_at(i)
	return golpes

func _draw() -> void:
	for c in lista:
		var tamano := Vector2(ANCHO, ANCHO * _tex.get_height() / _tex.get_width()) * (1.0 + 0.03 * sin(c.paso * 2.0))
		var s := 1.0 if sin(c.paso) > 0.0 else -1.0
		draw_set_transform(c.p + Vector2(7, 10), c.g, Vector2(1, s))
		draw_texture_rect(_tex, Rect2(-tamano * 0.5, tamano), false, Color(0, 0, 0, 0.5))
		draw_set_transform(c.p, c.g, Vector2(1, s))
		var tinte := Color.WHITE.lerp(Color(1.5, 0.8, 0.7), c.luz)
		if c.fase == "anuncia":
			tinte = tinte.lerp(Color(1.5, 0.7, 0.6), 0.5 + 0.5 * sin(c.t * 40.0))
		draw_texture_rect(_tex, Rect2(-tamano * 0.5, tamano), false, tinte)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
