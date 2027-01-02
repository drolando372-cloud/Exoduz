# Rutas de la IA mecanizada sobre una cuadrícula nativa (AStarGrid2D): un camino por cuadro como
# mucho, así cuarenta unidades buscando paso a la vez no dan un tirón (PERF-01).
extends RefCounted

const CELDA := 64.0
var op: Node
var _red := AStarGrid2D.new()
var _cuadro := -1

func preparar(operacion: Node) -> void:
	op = operacion
	_red.region = Rect2i(0, 0, ceili(float(op.mundo.largo) / CELDA), ceili(float(op.mundo.alto) / CELDA))
	_red.cell_size = Vector2.ONE * CELDA
	_red.offset = Vector2.ONE * CELDA * 0.5
	_red.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_red.update()
	_pintar(_red.region)

func _pintar(zona: Rect2i) -> void:
	zona = zona.intersection(_red.region)
	for y in range(zona.position.y, zona.end.y):
		for x in range(zona.position.x, zona.end.x):
			var c := Vector2i(x, y)
			_red.set_point_solid(c, not op.guia.libre(_red.get_point_position(c)))

# Algo cayó o se levantó: solo se repasa alrededor.
func repasar(o: Dictionary) -> void:
	if op == null:
		return
	var r: float = Vector2(o.m).length() + 90.0
	_pintar(Rect2i(_celda((o.p as Vector2) - Vector2.ONE * r), Vector2i.ONE * (ceili(r * 2.0 / CELDA) + 1)))

func _celda(p: Vector2) -> Vector2i:
	return Vector2i((p / CELDA).floor())

func _abierta(c: Vector2i) -> Vector2i:
	c = c.clamp(Vector2i.ZERO, _red.region.size - Vector2i.ONE)
	if not _red.is_point_solid(c):
		return c
	for r in range(1, 7):
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if maxi(absi(x), absi(y)) != r:
					continue
				var q := c + Vector2i(x, y)
				if _red.is_in_boundsv(q) and not _red.is_point_solid(q):
					return q
	return c

# Camino ya tensado, o vacío si este cuadro ya calculó otro (se pide de nuevo al siguiente).
func camino(de: Vector2, a: Vector2) -> PackedVector2Array:
	if op == null or _cuadro == Engine.get_process_frames():
		return PackedVector2Array()
	_cuadro = Engine.get_process_frames()
	var crudo: PackedVector2Array = _red.get_point_path(_abierta(_celda(de)), _abierta(_celda(a)), true)
	var sale := PackedVector2Array()
	var i := 0
	var p := de
	while i < crudo.size():
		var j := mini(i + 18, crudo.size() - 1)
		while j > i and not op.guia.despejado(p, crudo[j]):
			j -= 3 if j - i > 6 else 1
		j = maxi(j, i)
		sale.append(crudo[j])
		p = crudo[j]
		i = j + 1
	return sale
