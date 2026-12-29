# Lo que hay tirado por el mapa: chatarra, aleación y balizas militares negras de Mori.
# Se recoge pasando por encima.
extends Node2D

const ALCANCE := 135.0
const ARTE := {"chatarra": "i_chatarra", "aleacion": "i_aleacion", "pagina": "mapa_papel"}
var op: Node
var lista: Array[Dictionary] = []

func poner(tipo: String, p: Vector2, cuanto: int = 0, id: String = "") -> void:
	if tipo == "pagina" and op.principal.datos.paginas.has(id):
		return
	lista.append({"tipo": tipo, "p": p, "n": cuanto, "id": id, "g": fposmod(p.x * 0.37, TAU)})

func avanzar() -> void:
	for i in range(lista.size() - 1, -1, -1):
		var h := lista[i]
		if op.tanque.position.distance_to(h.p) < ALCANCE and not op.tanque.caido:
			lista.remove_at(i)
			_tomar(h)
	queue_redraw()

func _tomar(h: Dictionary) -> void:
	op.sonido("recarga", -4.0, 1.2)
	for i in op.tantas(8):
		op.fuego.soltar(h.p, Vector2.from_angle(randf() * TAU) * randf_range(60, 260), 3.0, 0.0, 0.4, Color(1.0, 0.85, 0.5), op.fuego.CHISPA)
	match h.tipo:
		"chatarra":
			op._recoger(h.n)
		"aleacion":
			op.botin.aleacion += h.n
		"pagina":
			op.principal.datos.paginas[h.id] = 1
			Guardado.guardar(op.principal.datos)
			op.apuntar(h.id)

func _draw() -> void:
	for h in lista:
		if not op.vista.grow(100.0).has_point(h.p):
			continue
		if h.tipo == "pagina":
			_dibujar_baliza(h.p, h.g)
			continue
		var dibujo := Datos.arte(ARTE[h.tipo])
		var lado := 58.0
		var t := Vector2(lado, lado * dibujo.get_height() / dibujo.get_width())
		draw_set_transform(h.p + Vector2(3, 5), h.g, Vector2.ONE)
		draw_texture_rect(dibujo, Rect2(-t * 0.5, t), false, Color(0, 0, 0, 0.5))
		draw_set_transform(h.p, h.g, Vector2.ONE)
		draw_texture_rect(dibujo, Rect2(-t * 0.5, t), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Caja negra militar con franja táctica, antena corta y LED de pulso discreto.
func _dibujar_baliza(p: Vector2, g: float) -> void:
	var pulso := 0.5 + 0.5 * sin(op.tiempo * 4.2 + p.x * 0.01)
	var aro_r := lerpf(24.0, 48.0, fposmod(op.tiempo * 0.65 + p.x * 0.003, 1.0))
	var aro_a := (1.0 - fposmod(op.tiempo * 0.65 + p.x * 0.003, 1.0)) * 0.42
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_arc(p, aro_r, 0.0, TAU, 28, Color(0.95, 0.66, 0.22, aro_a), 2.5, true)
	draw_set_transform(p + Vector2(4, 6), g, Vector2.ONE)
	draw_rect(Rect2(-21, -15, 42, 30), Color(0, 0, 0, 0.52))
	draw_set_transform(p, g, Vector2.ONE)
	draw_rect(Rect2(-21, -15, 42, 30), Color("1d2124"))
	draw_rect(Rect2(-21, -15, 42, 30), Color("5c656c"), false, 2.0)
	# Franja naranja/ámbar de caja negra y asas laterales.
	draw_rect(Rect2(-15, -15, 30, 5), Color("d9822b"))
	draw_rect(Rect2(-24, -7, 3, 14), Color("3c4348"))
	draw_rect(Rect2(21, -7, 3, 14), Color("3c4348"))
	# Antena plegada.
	draw_line(Vector2(14, -4), Vector2(28, -18), Color("8c969c"), 2.0, true)
	# LEDs de estado (ámbar intermitente + cian tenue).
	draw_circle(Vector2(-8, 2), 3.6, Color(1.0, 0.68, 0.20, 0.55 + 0.45 * pulso))
	draw_circle(Vector2(4, 2), 2.6, Color(0.32, 0.88, 0.94, 0.4 + 0.4 * (1.0 - pulso)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Baliza visible sutilmente por encima de la niebla hasta 1400 u. para premiar la exploración.
func brillar(lienzo: Node2D) -> void:
	for h in lista:
		var lejos: float = op.tanque.position.distance_to(h.p)
		var alcance := 1400.0 if h.tipo == "pagina" else 900.0
		if lejos > alcance:
			continue
		var fade := 1.0 - lejos / alcance
		if h.tipo == "pagina":
			var pulso := pow(maxf(0.0, sin(op.tiempo * 3.1 + h.p.x * 0.01)), 4.0) * fade
			var onda := fposmod(op.tiempo * 0.55 + h.p.x * 0.002, 1.0)
			lienzo.draw_arc(h.p, lerpf(18.0, 54.0, onda) * op.trazo, 0.0, TAU, 24, Color(0.98, 0.68, 0.24, (1.0 - onda) * 0.45 * fade), 2.0 * op.trazo, true)
			lienzo.draw_circle(h.p, 6.0 * op.trazo, Color(1.0, 0.72, 0.28, (0.35 + 0.65 * pulso) * fade))
			continue
		var k := pow(maxf(0.0, sin(op.tiempo * 2.2 + h.p.x)), 14.0) * fade
		if k > 0.02:
			var r: float = 26.0 * k * op.trazo
			for d: Vector2 in [Vector2(r, 0), Vector2(0, r)]:
				lienzo.draw_line(h.p - d, h.p + d, Color(1.0, 0.92, 0.70, 0.9 * k), 2.5 * op.trazo)
