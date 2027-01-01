# Lo que tiene luz propia: los puestos y los talleres.
# Va por encima de criaturas y cadáveres para que nada lo tape.
extends Node2D

# Hasta dónde repara un taller, desde su centro.
const CURA := 400.0
const RESERVA := 0.5
const GRANATE := Color("5c0808")
var op: Node

func _ready() -> void:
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

func _process(_delta: float) -> void:
	# A plena vista no hay letreros de luz: el taller se conoce por su techo y su entrada.
	if op.abierto:
		visible = false
		set_process(false)
		return
	queue_redraw()

func _draw() -> void:
	var t: float = op.tiempo
	for o: Dictionary in op.especiales:
		var p: Vector2 = o.p
		if not op.vista.grow(420.0).has_point(p):
			continue
		if o.tipo == "estacion":
			_circulo(p, float(o.reserva) / RESERVA, energia(o.reserva, t), t)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if op.mundo.puesto != Vector2.INF:
		_neon(op.mundo.puesto, Vector2(240, 400), 0.0, op.energia_puesto(), Estilo.SODIO)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Suelo rojo oscuro hasta donde cura. El aro se va cerrando según lo que queda por reparar.
func _circulo(p: Vector2, queda: float, fuerza: float, t: float) -> void:
	if fuerza <= 0.0:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var suyo: Node2D = op.presa(p)
	var dentro: bool = suyo.position.distance_to(p) < CURA
	var late := (0.5 + 0.5 * sin(t * 5.0)) if dentro and suyo.integridad < suyo.maxima else 0.0
	Trazo.disco(self, p, CURA, Color(GRANATE, (0.20 + 0.10 * late) * fuerza))
	Trazo.arco(self, p, CURA, 0.0, TAU, Color(GRANATE, 0.30 * fuerza), 5.0)
	var fin := -PI / 2.0 + TAU * clampf(queda, 0.0, 1.0)
	Trazo.arco(self, p, CURA, -PI / 2.0, fin, Color(GRANATE, 0.35 * fuerza), 26.0)
	Trazo.arco(self, p, CURA, -PI / 2.0, fin, Color(GRANATE, (0.85 + 0.15 * late) * fuerza), 9.0)

# Tubos en las esquinas y galón doble de mando: el puesto de control.
func _neon(p: Vector2, medio: Vector2, giro: float, fuerza: float, color: Color) -> void:
	if fuerza <= 0.0:
		return
	draw_set_transform(p, giro, Vector2.ONE)
	var largo := minf(medio.x, medio.y) * 0.26
	var nucleo := color.lerp(Color.WHITE, 0.35)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var e := Vector2(medio.x * sx, medio.y * sy)
			for punta: Vector2 in [e - Vector2(largo * sx, 0), e - Vector2(0, largo * sy)]:
				draw_line(e, punta, Color(color, 0.13 * fuerza), 15.0)
				draw_line(e, punta, Color(color, 0.30 * fuerza), 6.0)
				draw_line(e, punta, Color(nucleo, 0.55 * fuerza), 2.4)
	draw_set_transform(p, 0.0, Vector2.ONE)
	for y: float in [-9.0, 7.0]:
		for lado: float in [-1.0, 1.0]:
			draw_line(Vector2(0, y), Vector2(lado * 20.0, y + 13.0), Color(color, 0.22 * fuerza), 13.0)
			draw_line(Vector2(0, y), Vector2(lado * 20.0, y + 13.0), Color(nucleo, 0.60 * fuerza), 4.5)
