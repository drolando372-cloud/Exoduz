# Dibujo barato para el teléfono. Arcos, círculos y líneas quebradas de Godot crean un
# polígono nuevo en cada cuadro; aquí todo sale de tramos y texturas que se agrupan solos.
class_name Trazo

# Sombra larga del sol bajo: cuánto se alarga por cada unidad de alto y hacia dónde. En cero no
# hay sol y cada cual dibuja solo su sombra corta.
static var sol := Vector2.ZERO
# Cuánto se nota: en el crepúsculo no hay sombras.
static var fuerza := 1.0

# La silueta repetida hacia donde cae la luz: densa junto al objeto y suave en la punta.
static func sombra_sol(l: CanvasItem, textura: Texture2D, p: Vector2, giro: float, tamano: Vector2, alto: float, ancla: Vector2 = Vector2(0.5, 0.5)) -> void:
	if sol == Vector2.ZERO or fuerza < 0.04:
		return
	var cae := sol * alto
	var pasos := clampi(int(cae.length() / 9.0) + 1, 3, 9)
	for i in pasos:
		l.draw_set_transform(p + cae * (i + 1.0) / pasos, giro, Vector2.ONE)
		l.draw_texture_rect(textura, Rect2(-tamano * ancla, tamano), false, Color(0.05, 0.035, 0.07, (0.70 / pasos + 0.03) * fuerza))

static func quebrada(l: CanvasItem, puntos: PackedVector2Array, color: Color, ancho: float) -> void:
	for i in range(1, puntos.size()):
		l.draw_line(puntos[i - 1], puntos[i], color, ancho)

static func arco(l: CanvasItem, p: Vector2, r: float, a: float, b: float, color: Color, ancho: float, pasos: int = 0) -> void:
	if pasos <= 0:
		pasos = clampi(int(absf(b - a) * 5.5), 1, 40)
	var antes := p + Vector2.from_angle(a) * r
	for i in pasos:
		var ahora := p + Vector2.from_angle(a + (b - a) * (i + 1) / pasos) * r
		l.draw_line(antes, ahora, color, ancho)
		antes = ahora

static func disco(l: CanvasItem, p: Vector2, r: float, color: Color) -> void:
	l.draw_texture_rect(Datos.arte("disco"), Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, color)

static func halo(l: CanvasItem, p: Vector2, r: float, color: Color) -> void:
	l.draw_texture_rect(Datos.arte("luz"), Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, color)

# Triángulo o cuadrilátero convexo.
static func lamina(l: CanvasItem, puntos: PackedVector2Array, color: Color) -> void:
	var tintas := PackedColorArray()
	for i in puntos.size():
		tintas.append(color)
	l.draw_primitive(puntos, tintas, PackedVector2Array())

static func guiones(l: CanvasItem, a: Vector2, b: Vector2, color: Color, ancho: float, raya: float) -> void:
	var largo := a.distance_to(b)
	if largo < 1.0:
		return
	var d := (b - a) / largo
	var x := 0.0
	while x < largo:
		l.draw_line(a + d * x, a + d * minf(x + raya, largo), color, ancho)
		x += raya * 2.0
