# Motas de polvo entre la cámara y el suelo: pasan más rápido que él y dan la altura.
extends Node2D

const CUANTAS := 34
const CORRE := 1.32
var op: Node
var _motas: Array[Vector3] = []

func _ready() -> void:
	for i in CUANTAS:
		_motas.append(Vector3(randf(), randf(), randf()))

func _process(_delta: float) -> void:
	visible = Calidad.nivel > 0 and Calidad.recorte < 2
	if visible:
		queue_redraw()

func _draw() -> void:
	var r: Rect2 = op.vista
	var luz: float = lerpf(0.34, 0.13, op.atmosfera.noche)
	for m in _motas:
		var hondo := CORRE + m.z * 0.35
		var p := m * 9000.0
		# Cada una da la vuelta al salir de la vista.
		var x := fposmod(p.x - r.get_center().x * hondo - op.tiempo * (46.0 + 60.0 * m.z), r.size.x + 80.0) - 40.0
		var y := fposmod(p.y - r.get_center().y * hondo + op.tiempo * 13.0 + 9.0 * sin(op.tiempo * 0.9 + p.x), r.size.y + 80.0) - 40.0
		Trazo.halo(self, r.position + Vector2(x, y), 3.0 + 6.0 * m.z, Color(1.0, 0.90, 0.72, luz * (1.0 - 0.5 * m.z)))
