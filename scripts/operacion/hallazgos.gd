# Lo que hay tirado por el mapa: chatarra, aleación y páginas para la libreta de Mori.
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
			op.tablero.anunciar("LIBRETA: %s" % str(Libreta.PAGINAS[h.id][0]).to_upper())

func _draw() -> void:
	for h in lista:
		if not op.vista.grow(80.0).has_point(h.p):
			continue
		var dibujo := Datos.arte(ARTE[h.tipo])
		var lado := 58.0 if h.tipo != "pagina" else 40.0
		var t := Vector2(lado, lado * dibujo.get_height() / dibujo.get_width())
		draw_set_transform(h.p + Vector2(3, 5), h.g, Vector2.ONE)
		draw_texture_rect(dibujo, Rect2(-t * 0.5, t), false, Color(0, 0, 0, 0.5))
		draw_set_transform(h.p, h.g, Vector2.ONE)
		draw_texture_rect(dibujo, Rect2(-t * 0.5, t), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Un destello breve por encima de la niebla, para que se adivine de cerca.
func brillar(lienzo: Node2D) -> void:
	for h in lista:
		var lejos: float = op.tanque.position.distance_to(h.p)
		if lejos > 900.0:
			continue
		var k := pow(maxf(0.0, sin(op.tiempo * 2.2 + h.p.x)), 14.0) * (1.0 - lejos / 900.0)
		if k > 0.02:
			var r: float = 26.0 * k * op.trazo
			for d: Vector2 in [Vector2(r, 0), Vector2(0, r)]:
				lienzo.draw_line(h.p - d, h.p + d, Color(1.0, 0.92, 0.70, 0.9 * k), 2.5 * op.trazo)
