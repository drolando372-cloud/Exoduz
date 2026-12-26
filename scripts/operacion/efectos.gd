# Humo y fuego con una sola textura; `aditivo` para lo que brilla.
extends Node2D

var aditivo := false
var limite := 220
var _lista: Array[Dictionary] = []
var _humo: Texture2D

func _ready() -> void:
	_humo = Datos.arte("humo")
	if aditivo:
		var material_luz := CanvasItemMaterial.new()
		material_luz.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = material_luz

func soltar(donde: Vector2, velocidad: Vector2, tamano: float, crece: float, dura: float, color: Color) -> void:
	if _lista.size() >= limite:
		return
	_lista.append({"p": donde, "v": velocidad, "t": tamano, "c": crece, "d": dura, "r": dura, "k": color, "g": randf() * TAU})

func trazo(a: Vector2, b: Vector2, ancho: float, dura: float, color: Color) -> void:
	if _lista.size() < limite:
		_lista.append({"a": a, "b": b, "t": ancho, "d": dura, "r": dura, "k": color})

func _process(delta: float) -> void:
	for i in range(_lista.size() - 1, -1, -1):
		var e := _lista[i]
		e.r -= delta
		if e.r <= 0.0:
			_lista.remove_at(i)
			continue
		if e.has("p"):
			e.p += e.v * delta
			e.v *= 1.0 - minf(1.0, 3.0 * delta)
			e.t += e.c * delta
	queue_redraw()

func _draw() -> void:
	for e in _lista:
		var queda: float = e.r / e.d
		if e.has("a"):
			draw_line(e.a, e.b, Color(e.k, e.k.a * queda), e.t)
			continue
		var lado: float = e.t
		draw_set_transform(e.p, e.g, Vector2.ONE)
		draw_texture_rect(_humo, Rect2(-lado, -lado, lado * 2.0, lado * 2.0), false, Color(e.k, e.k.a * minf(1.0, queda * 1.6)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
