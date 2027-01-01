# Lo que hay tirado por el mapa: chatarra, aleación y balizas militares negras de Mori.
# Se recoge pasando por encima.
extends Node2D

const ALCANCE := 135.0
# Desde unos 45 metros se empieza a oír una baliza.
const OYE := 1150.0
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
	_pitar(get_process_delta_time())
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
			Guardado.guardar_aparte(op.principal.datos)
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

# Caja negra con una luz roja pequeña: se reconoce de cerca, y antes se oye.
func _dibujar_baliza(p: Vector2, g: float) -> void:
	draw_set_transform(p + Vector2(4, 6), g, Vector2.ONE)
	draw_rect(Rect2(-21, -15, 42, 30), Color(0, 0, 0, 0.52))
	draw_set_transform(p, g, Vector2.ONE)
	draw_rect(Rect2(-21, -15, 42, 30), Color("1d2124"))
	draw_rect(Rect2(-21, -15, 42, 30), Color("5c656c"), false, 2.0)
	draw_rect(Rect2(-24, -7, 3, 14), Color("3c4348"))
	draw_rect(Rect2(21, -7, 3, 14), Color("3c4348"))
	draw_line(Vector2(14, -4), Vector2(28, -18), Color("8c969c"), 2.0, true)
	if _prende():
		draw_circle(Vector2(-10, 2), 3.2, Color(1.0, 0.16, 0.10))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _prende() -> bool:
	return fposmod(op.tiempo, 1.1) < 0.18

# El pitido de radio: a más cerca, más fuerte y más seguido.
var _pitido := 0.0
func _pitar(delta: float) -> void:
	_pitido -= delta
	if _pitido > 0.0 or op.escena:
		return
	_pitido = 0.5
	for h in lista:
		var lejos: float = op.tanque.position.distance_to(h.p)
		if h.tipo == "pagina" and lejos < OYE:
			var cerca := 1.0 - lejos / OYE
			_pitido = lerpf(1.7, 0.45, cerca)
			op.sonido("baliza", lerpf(-26.0, -11.0, cerca))
			return

func brillar(lienzo: Node2D) -> void:
	for h in lista:
		var lejos: float = op.tanque.position.distance_to(h.p)
		var alcance := 520.0 if h.tipo == "pagina" else 900.0
		if lejos > alcance:
			continue
		if h.tipo == "pagina":
			if _prende():
				lienzo.draw_circle(h.p + Vector2(-10, 2).rotated(h.g), 4.5 * op.trazo, Color(1.0, 0.16, 0.10, 0.85))
			continue
		var k := pow(maxf(0.0, sin(op.tiempo * 2.2 + h.p.x)), 14.0) * (1.0 - lejos / alcance)
		if k > 0.02:
			var r: float = 26.0 * k * op.trazo
			for d: Vector2 in [Vector2(r, 0), Vector2(0, r)]:
				lienzo.draw_line(h.p - d, h.p + d, Color(1.0, 0.92, 0.70, 0.9 * k), 2.5 * op.trazo)
