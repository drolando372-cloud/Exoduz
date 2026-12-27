# Lo que tiene luz propia: las venas de la grieta y el neón de los puestos.
# Va por encima de criaturas y cadáveres para que nada lo tape.
extends Node2D

var op: Node
var _venas: Texture2D
var _redonda: Texture2D
# Varas de luz química que alguien fue dejando: [lugar, giro, brillo].
var _varas := {}

func _ready() -> void:
	_venas = Datos.arte("grieta_brillo")
	_redonda = Datos.arte("luz")
	var suma := CanvasItemMaterial.new()
	suma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = suma

# Dos golpes y un silencio, como un corazón enfermo. Va de 0 a 1.
static func latido(t: float) -> float:
	var f := fposmod(t, 1.7)
	return clampf(exp(-pow((f - 0.16) / 0.10, 2.0)) + 0.62 * exp(-pow((f - 0.48) / 0.13, 2.0)), 0.0, 1.0)

# Con poca energía el neón titubea; sin energía se apaga.
static func energia(reserva: float, t: float) -> float:
	if reserva <= 0.0:
		return 0.0
	if reserva < 0.16 and fposmod(t * 1.9, 1.0) < 0.28 + 0.2 * sin(t * 13.0):
		return 0.25
	return 0.94 + 0.06 * sin(t * 47.0)

func _process(delta: float) -> void:
	for clave: Vector2i in _varas.keys():
		var v: Array = _varas[clave]
		v[2] = move_toward(v[2], 1.0 if op.guia.varas.has(clave) else 0.0, delta * 1.3)
		if v[2] <= 0.0:
			_varas.erase(clave)
	for clave: Vector2i in op.guia.varas:
		if not _varas.has(clave):
			var azar := float((clave.x * 7919 + clave.y * 104729) % 628) / 100.0
			_varas[clave] = [op.guia.varas[clave] + Vector2.from_angle(azar * 3.0) * 16.0, azar, 0.01]
	queue_redraw()

func _draw() -> void:
	var t: float = op.tiempo
	for o: Dictionary in op.especiales:
		var p: Vector2 = o.p
		if not op.vista.grow(420.0).has_point(p):
			continue
		if o.tipo == "grieta" and o.vivo:
			var golpe := latido(t + p.x * 0.01)
			var lado: Vector2 = Vector2(o.t) * (1.0 + 0.035 * golpe)
			draw_set_transform(p, o.g, Vector2.ONE)
			draw_texture_rect(_venas, Rect2(-lado * 0.5, lado), false, Color(1, 1, 1, 0.42 + 0.58 * golpe))
			var boca: Vector2 = lado * (0.34 + 0.10 * golpe)
			draw_texture_rect(_redonda, Rect2(-boca * 0.5, boca), false, Color(1.0, 0.05, 0.12, 0.45 + 0.5 * golpe))
		elif o.tipo == "estacion":
			_neon(p, Vector2(o.t) * 0.54, o.g, energia(o.reserva, t), Estilo.TALLER, true)
		elif o.tipo == "puesto_control":
			_neon(p, Vector2(o.t) * 0.47, o.g, energia(1.0, t), Estilo.PUESTO, false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var fuerza := 0.55 + 0.45 * minf(1.0, op.pista)
	for v: Array in _varas.values():
		var p: Vector2 = v[0]
		var lejos: float = p.distance_to(op.tanque.position)
		if lejos > 1000.0:
			continue
		var k: float = v[2] * fuerza * clampf((lejos - 120.0) / 90.0, 0.0, 1.0) * (0.92 + 0.08 * sin(t * 2.0 + v[1]))
		var d := Vector2.from_angle(v[1]) * 15.0
		Trazo.halo(self, p, 120.0, Color(0.34, 0.78, 0.26, 0.42 * k))
		Trazo.halo(self, p, 40.0, Color(0.50, 0.95, 0.38, 0.55 * k))
		draw_line(p - d, p + d, Color(0.55, 0.95, 0.40, 0.95 * k), 9.0)
		draw_line(p - d * 0.8, p + d * 0.8, Color(0.92, 1.0, 0.80, k), 4.2)

# Tubos en las esquinas; la cruz dice que ahí se repara.
func _neon(p: Vector2, medio: Vector2, giro: float, fuerza: float, color: Color, cruz: bool) -> void:
	if fuerza <= 0.0:
		return
	draw_set_transform(p, giro, Vector2.ONE)
	var largo := minf(medio.x, medio.y) * (0.34 if cruz else 0.26)
	var nucleo := color.lerp(Color.WHITE, 0.35)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var e := Vector2(medio.x * sx, medio.y * sy)
			for punta: Vector2 in [e - Vector2(largo * sx, 0), e - Vector2(0, largo * sy)]:
				draw_line(e, punta, Color(color, 0.13 * fuerza), 15.0)
				draw_line(e, punta, Color(color, 0.30 * fuerza), 6.0)
				draw_line(e, punta, Color(nucleo, 0.55 * fuerza), 2.4)
	draw_set_transform(p, 0.0, Vector2.ONE)
	if cruz:
		for d: Vector2 in [Vector2(17, 0), Vector2(0, 17)]:
			draw_line(-d, d, Color(color, 0.22 * fuerza), 15.0)
			draw_line(-d, d, Color(nucleo, 0.62 * fuerza), 5.5)
	else:
		# Galón doble de mando.
		for y: float in [-9.0, 7.0]:
			for lado: float in [-1.0, 1.0]:
				draw_line(Vector2(0, y), Vector2(lado * 20.0, y + 13.0), Color(color, 0.22 * fuerza), 13.0)
				draw_line(Vector2(0, y), Vector2(lado * 20.0, y + 13.0), Color(nucleo, 0.60 * fuerza), 4.5)
