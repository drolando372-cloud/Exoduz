# Rutas de la IA mecanizada sobre una cuadrícula nativa (AStarGrid2D): un camino por cuadro como
# mucho, así cuarenta unidades buscando paso a la vez no dan un tirón (PERF-01).
extends RefCounted

const CELDA := 64.0
var op: Node
var _red := AStarGrid2D.new()
# La de los que flotan: el canal y el puente caído no los detienen. Solo donde hay agua.
var _red_flota: AStarGrid2D
var _cuadro := -1

func preparar(operacion: Node) -> void:
	op = operacion
	_armar(_red)
	if op.mundo._vias.any(func(o: Dictionary) -> bool: return op.mundo.es(o, "agua")):
		_red_flota = AStarGrid2D.new()
		_armar(_red_flota)
	_pintar(_red.region)

func _armar(red: AStarGrid2D) -> void:
	red.region = Rect2i(0, 0, ceili(float(op.mundo.largo) / CELDA), ceili(float(op.mundo.alto) / CELDA))
	red.cell_size = Vector2.ONE * CELDA
	red.offset = Vector2.ONE * CELDA * 0.5
	red.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	red.update()

# Cerrada solo por el agua.
func _vadea(p: Vector2) -> bool:
	for o: Dictionary in op.mundo._vias:
		if op.mundo.es(o, "agua") and o.solido and op.mundo.toca(o, p, 78.0):
			return true
	return false

func _pintar(zona: Rect2i) -> void:
	zona = zona.intersection(_red.region)
	for y in range(zona.position.y, zona.end.y):
		for x in range(zona.position.x, zona.end.x):
			var c := Vector2i(x, y)
			var p := _red.get_point_position(c)
			var cerrada: bool = not op.guia.libre(p)
			_red.set_point_solid(c, cerrada)
			if _red_flota != null:
				_red_flota.set_point_solid(c, cerrada and not _vadea(p))

# Algo cayó o se levantó: solo se repasa alrededor.
func repasar(o: Dictionary) -> void:
	if op == null:
		return
	var r: float = Vector2(o.m).length() + 90.0
	_pintar(Rect2i(_celda((o.p as Vector2) - Vector2.ONE * r), Vector2i.ONE * (ceili(r * 2.0 / CELDA) + 1)))

func _celda(p: Vector2) -> Vector2i:
	return Vector2i((p / CELDA).floor())

func _abierta(c: Vector2i, red: AStarGrid2D) -> Vector2i:
	c = c.clamp(Vector2i.ZERO, red.region.size - Vector2i.ONE)
	if not red.is_point_solid(c):
		return c
	for r in range(1, 7):
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if maxi(absi(x), absi(y)) != r:
					continue
				var q := c + Vector2i(x, y)
				if red.is_in_boundsv(q) and not red.is_point_solid(q):
					return q
	return c

# Camino ya tensado, o vacío si este cuadro ya calculó otro (se pide de nuevo al siguiente).
func camino(de: Vector2, a: Vector2, flota: bool = false) -> PackedVector2Array:
	if op == null or _cuadro == Engine.get_process_frames():
		return PackedVector2Array()
	_cuadro = Engine.get_process_frames()
	var red := _red_flota if flota and _red_flota != null else _red
	var crudo: PackedVector2Array = red.get_point_path(_abierta(_celda(de), red), _abierta(_celda(a), red), true)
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
