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
	if op.escena:
		# Mientras te lo presentan, respira en su sitio.
		for c in lista:
			c.paso += delta * 1.4
		queue_redraw()
		return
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
		# Sin barra de vida, el daño se lee en el cuerpo: gotea savia al quedar malherido.
		var herido: float = 1.0 - float(c.vida) / float(c.total)
		if herido > 0.4 and randf() < delta * 9.0 * herido:
			op.restos.soltar(c.p, Vector2.from_angle(randf() * TAU) * randf_range(30.0, 150.0), randf_range(4.0, 9.0), 0.0, randf_range(5.0, 12.0), Color(0.16, 0.30, 0.06), op.restos.TERRON)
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
					op.atmosfera.destello(c.p, 330.0, Color(0.34, 0.90, 0.08, 0.16), 1.2, 0.95)
			"anuncia":
				c.g = lerp_angle(c.g, hacia.angle(), minf(1.0, 5.0 * delta))
				if c.t <= 0.0:
					c.fase = "embiste"
					c.t = 0.95
					c.d = Vector2.from_angle(c.g)
					op.atmosfera.destello(c.p, 420.0, Color(0.46, 1.0, 0.12, 0.22), 0.7, 0.95)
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
			op.herir(62.0 if fuerte else 26.0, c.p)
			op.empujar(hacia.normalized() * (46.0 if fuerte else 16.0))
			if fuerte:
				c.fase = "acecha"
				c.t = 3.0
	queue_redraw()

# Cayó la grieta de su manada: el Coloso se apaga con ella.
func apagar(donde: Vector2, radio: float, clave: int) -> void:
	for i in range(lista.size() - 1, -1, -1):
		var c := lista[i]
		if c.manada >= 0 and op.marea.raiz[c.manada] == clave and c.p.distance_to(donde) < radio:
			op.cayo_coloso(c.p, c.manada)
			lista.remove_at(i)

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

# La savia: un hilo en el espinazo al acechar; al cargar llena el cuerpo de la cola a la
# cabeza, y embiste cuando llega. Se dibuja sobre la niebla.
func savia(l: Node2D) -> void:
	var luz := Datos.arte("coloso_luz")
	var lado := Vector2(230.0, 201.0)
	for c in lista:
		var lejos: float = c.p.distance_to(op.tanque.position)
		if lejos > 1250.0 or not op.atmosfera.sin_muros(c.p):
			continue
		var lleno := 0.0
		var fuerza := 0.32 + 0.10 * sin(c.paso)
		if c.fase == "anuncia":
			lleno = 1.0 - clampf(c.t / 1.2, 0.0, 1.0)
			fuerza = 0.44
		elif c.fase == "embiste":
			lleno = 1.0
			fuerza = 0.52
		var cuadro := int(c.paso / TAU * 8.0) % 8
		l.draw_set_transform(c.p, c.g, Vector2.ONE)
		l.draw_texture_rect_region(luz, Rect2(-lado * 0.5, lado), Rect2((cuadro % 4) * 256.0, int(cuadro / 4) * 224.0, 256.0, 224.0), Color(lleno, 0.0, 0.0, fuerza * smoothstep(1250.0, 800.0, lejos)))
	l.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Cuencas y, al cargar, el suelo encendido por donde va a pasar.
func ojos(l: Node2D) -> void:
	for c in lista:
		var lejos: float = c.p.distance_to(op.tanque.position)
		if lejos > 1250.0 or not op.atmosfera.sin_muros(c.p):
			continue
		var d := Vector2.from_angle(c.g)
		var color: Color = Estilo.VENENO
		var fuerza := 0.6 + 0.15 * sin(c.paso)
		if c.fase == "anuncia":
			var sube: float = 1.0 - clampf(c.t / 1.2, 0.0, 1.0)
			fuerza = 0.8 + 0.2 * sin(c.t * 30.0)
			var ancho := d.orthogonal() * 58.0
			var fin: Vector2 = c.p + d * lerpf(120.0, 600.0, sube)
			var claro := Color(color, 0.0)
			l.draw_primitive(PackedVector2Array([c.p - ancho, c.p + ancho, fin + ancho * 0.7, fin - ancho * 0.7]), PackedColorArray([Color(color, 0.24 * sube), Color(color, 0.24 * sube), claro, claro]), PackedVector2Array())
		elif c.fase == "embiste":
			fuerza = 1.0
		for lado: float in [-1.0, 1.0]:
			var p: Vector2 = c.p + d * 74.0 + d.orthogonal() * 11.0 * lado
			Trazo.halo(l, p, 24.0, Color(color, 0.5 * fuerza))
			Trazo.disco(l, p, 3.8 * op.trazo, Color(color.lerp(Color.WHITE, 0.45), fuerza))

func _draw() -> void:
	var lado := Vector2(230.0, 201.0)
	for c in lista:
		var cuadro := int(c.paso / TAU * 8.0) % 8
		var trozo := Rect2((cuadro % 4) * 256.0, int(cuadro / 4) * 224.0, 256.0, 224.0)
		draw_set_transform(c.p + Vector2(8, 12), c.g, Vector2.ONE)
		draw_texture_rect_region(_tex, Rect2(-lado * 0.5, lado), trozo, Color(0, 0, 0, 0.5))
		draw_set_transform(c.p, c.g, Vector2.ONE)
		var tinte := Color.WHITE.lerp(Color(1.05, 1.3, 0.85), c.luz)
		if c.fase == "anuncia":
			tinte = tinte.lerp(Color(0.86, 1.08, 0.74), 0.5 + 0.3 * sin(c.t * 22.0))
		elif c.fase == "embiste":
			tinte = Color(0.92, 1.12, 0.78)
		# Se ennegrece con cada herida.
		tinte = tinte.darkened(0.42 * (1.0 - float(c.vida) / float(c.total)))
		draw_texture_rect_region(_tex, Rect2(-lado * 0.5, lado), trozo, tinte)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
