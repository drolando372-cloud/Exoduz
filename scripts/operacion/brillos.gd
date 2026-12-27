# Lo que tiene luz propia: las venas de la grieta, los puestos y los talleres.
# Va por encima de criaturas y cadáveres para que nada lo tape.
extends Node2D

# Hasta dónde repara un taller, desde su centro.
const CURA := 400.0
const RESERVA := 0.5
const GRANATE := Color("5c0808")
var op: Node
var _venas: Texture2D

func _ready() -> void:
	_venas = Datos.arte("grieta_brillo")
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
	queue_redraw()

func _draw() -> void:
	var t: float = op.tiempo
	for o: Dictionary in op.especiales:
		var p: Vector2 = o.p
		if not op.vista.grow(420.0).has_point(p):
			continue
		if o.tipo == "grieta" and o.vivo:
			var golpe := latido(t + p.x * 0.01)
			var lado: Vector2 = Vector2(o.t) * float(o.abre) * op.mundo.entereza(o) * (1.0 + 0.035 * golpe)
			draw_set_transform(p, o.g, Vector2.ONE)
			var traga := float(o.get("carga", 0.0))
			draw_texture_rect(_venas, Rect2(-lado * 0.5, lado), false, Color(1, 1, 1, minf(1.0, 0.34 + 0.60 * golpe + traga)))
			if traga > 0.0:
				# A punto de reventar: las venas se ponen casi blancas.
				draw_texture_rect(_venas, Rect2(-lado * 0.5, lado), false, Color(1.0, 0.9, 0.7, traga * traga))
		elif o.tipo == "grieta" and t - float(o.get("sello", -99.0)) < 6.0:
			# Las venas siguen ardiendo un rato después de cerrarse.
			var queda: float = 1.0 - (t - o.sello) / 6.0
			var lado := Vector2(o.t) * (1.0 + 0.10 * queda)
			draw_set_transform(p, o.g, Vector2.ONE)
			draw_texture_rect(_venas, Rect2(-lado * 0.5, lado), false, Color(1, 1, 1, queda * queda * (0.85 + 0.15 * sin(t * 23.0))))
		elif o.tipo == "estacion":
			var fuerza := energia(o.reserva, t)
			_circulo(p, float(o.reserva) / RESERVA, fuerza, t)
			_neon(p, Vector2(o.t) * 0.54, o.g, fuerza, GRANATE, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if op.mundo.puesto != Vector2.INF:
		_neon(op.mundo.puesto, Vector2(240, 400), 0.0, op.energia_puesto(), Estilo.SODIO, false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Grietas pequeñas: laten más flojo que las grandes.
	for i in op.mundo.bocas.size():
		var b: Vector2 = op.mundo.bocas[i]
		if op.vista.grow(160.0).has_point(b) and op.manadas.boca_viva(i):
			var golpe := latido(t + b.x * 0.013)
			var lado := Vector2(230, 230) * (1.0 + 0.05 * golpe)
			draw_texture_rect(_venas, Rect2(b - lado * 0.5, lado), false, Color(1, 1, 1, 0.40 + 0.60 * golpe))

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
