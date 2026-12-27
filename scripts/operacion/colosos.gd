# Criaturas grandes y blindadas: pocas, lentas y con una embestida anunciada.
extends Node2D

const ANCHO := 190.0
const RADIO := 72.0
const BLINDAJE := 2
var op: Node
var lista: Array[Dictionary] = []
var _tex: Texture2D

func _ready() -> void:
	_tex = Datos.arte("coloso_hoja")
	var pintura := ShaderMaterial.new()
	pintura.shader = load("res://scripts/operacion/oculto.gdshader")
	material = pintura

func nacer(donde: Vector2, vida: float, manada: int = -1) -> void:
	lista.append({"p": donde, "manada": manada, "g": 0.0, "vida": vida, "total": vida, "fase": "acecha", "t": randf_range(2.0, 4.0), "d": Vector2.ZERO, "golpe": 0.0, "paso": randf() * TAU, "luz": 0.0})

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
		c.paso += delta * (13.0 if c.fase == "embiste" else 6.5)
		match c.fase:
			"acecha":
				var por: Vector2 = op.mundo.rutas.rumbo(c.p, hacia.normalized())
				c.p = op.mundo.rutas.deslizar(c.p, c.p + por * 88.0 * delta * (0.6 + 0.6 * absf(sin(c.paso * 0.5))))
				c.g = lerp_angle(c.g, por.angle(), minf(1.0, 3.0 * delta))
				if c.t <= 0.0 and lejos < 620.0 and op.atmosfera.sin_muros(c.p):
					c.fase = "anuncia"
					c.t = 1.2
					op.sonido("rugido", -2.0)
					# La embestida siempre se ve venir, incluso a oscuras.
					op.atmosfera.destello(c.p, 330.0, Color(1.0, 0.30, 0.20, 0.55), 1.1, 0.95)
			"anuncia":
				c.g = lerp_angle(c.g, hacia.angle(), minf(1.0, 5.0 * delta))
				if c.t <= 0.0:
					c.fase = "embiste"
					c.t = 0.95
					c.d = Vector2.from_angle(c.g)
			"embiste":
				c.p += c.d * 640.0 * delta
				if op.arrollar(c.p, 78.0):
					# Se estrella contra algo que no cede: queda aturdido.
					c.p -= c.d * 26.0
					c.fase = "acecha"
					c.t = 4.5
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
			op.cayo_coloso(c.p, c.manada)
			lista.remove_at(i)
	return golpes

func _draw() -> void:
	var lado := Vector2(230.0, 201.0)
	for c in lista:
		var cuadro := int(c.paso / TAU * 8.0) % 8
		var trozo := Rect2((cuadro % 4) * 256.0, int(cuadro / 4) * 224.0, 256.0, 224.0)
		draw_set_transform(c.p + Vector2(8, 12), c.g, Vector2.ONE)
		draw_texture_rect_region(_tex, Rect2(-lado * 0.5, lado), trozo, Color(0, 0, 0, 0.5))
		draw_set_transform(c.p, c.g, Vector2.ONE)
		var tinte := Color.WHITE.lerp(Color(1.5, 0.8, 0.7), c.luz)
		if c.fase == "anuncia":
			tinte = tinte.lerp(Color(1.5, 0.7, 0.6), 0.5 + 0.5 * sin(c.t * 40.0))
		draw_texture_rect_region(_tex, Rect2(-lado * 0.5, lado), trozo, tinte)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
