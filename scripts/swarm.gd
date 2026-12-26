# Enjambre masivo: datos en bloque, cuadrícula espacial y un solo MultiMesh.
extends MultiMeshInstance2D

const CAPACITY := 5000
const CELL := 32.0
const RADIUS := 9.0
const SPEED := 105.0

var count := 0
var visible_count := 0
var side := int(Config.WORLD_SIZE / CELL) + 1
var pos := PackedVector2Array()
var hp := PackedFloat32Array()
var head := PackedInt32Array()
var next := PackedInt32Array()
var buffer := PackedFloat32Array()
var frame := 0
var fallen: Array[Vector2] = []

func _ready() -> void:
	pos.resize(CAPACITY)
	hp.resize(CAPACITY)
	next.resize(CAPACITY)
	head.resize(side * side)
	head.fill(-1)
	buffer.resize(CAPACITY * 8)
	var points := PackedVector2Array([Vector2(13, 0), Vector2(-2, 8), Vector2(-10, 6), Vector2(-6, 0), Vector2(-10, -6), Vector2(-2, -8)])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = Geometry2D.triangulate_polygon(points)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.mesh = mesh
	multimesh.instance_count = CAPACITY
	multimesh.visible_instance_count = 0
	# Límites fijos para que la horda nunca se recorte al mover la cámara.
	var edge := Config.WORLD_SIZE + 4000.0
	multimesh.custom_aabb = AABB(Vector3(-2000, -2000, -10), Vector3(edge, edge, 20))
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, Rect2(-2000, -2000, edge, edge))
	modulate = Color("e1495b")

func clear() -> void:
	count = 0
	fallen.clear()
	head.fill(-1)
	multimesh.visible_instance_count = 0

func add(at: Vector2, health: float) -> void:
	if count >= CAPACITY:
		return
	pos[count] = at.clamp(Vector2.ZERO, Vector2.ONE * Config.WORLD_SIZE)
	hp[count] = health
	count += 1

func _cell(value: float) -> int:
	return clampi(int(value / CELL), 0, side - 1)

# Mueve, separa y reconstruye la cuadrícula.
func advance(delta: float, target: Vector2, speed_mult: float, view: Rect2) -> void:
	frame += 1
	# Las bajas del cuadro anterior se compactan aquí para no romper índices.
	var i := 0
	while i < count:
		if hp[i] <= 0.0:
			count -= 1
			pos[i] = pos[count]
			hp[i] = hp[count]
		else:
			i += 1
	head.fill(-1)
	var near := view.grow(120.0)
	var shown := 0
	for k in count:
		var p := pos[k]
		var to := target - p
		var dist := to.length()
		var dir := to / maxf(dist, 0.001)
		var on_screen := near.has_point(p)
		# Lejos de la vista se actualizan uno de cada cuatro cuadros.
		if on_screen or (k + frame) % 4 == 0:
			var travel := SPEED * speed_mult * delta * (1.0 if on_screen else 4.0)
			var move := dir if dist > 20.0 else Vector2.ZERO
			if on_screen:
				var other := head[_cell(p.y) * side + _cell(p.x)]
				var checked := 0
				while other >= 0 and checked < 3:
					var away := p - pos[other]
					var gap := away.length_squared()
					if gap < 256.0 and gap > 0.01:
						move += away / sqrt(gap) * 0.7
					other = next[other]
					checked += 1
			p += move.limit_length(1.0) * travel
			pos[k] = p
		var cell := _cell(p.y) * side + _cell(p.x)
		next[k] = head[cell]
		head[cell] = k
		if near.has_point(p):
			var o := shown * 8
			buffer[o] = dir.x
			buffer[o + 1] = -dir.y
			buffer[o + 3] = p.x
			buffer[o + 4] = dir.y
			buffer[o + 5] = dir.x
			buffer[o + 7] = p.y
			shown += 1
	visible_count = shown
	multimesh.buffer = buffer
	multimesh.visible_instance_count = shown

# Daña hasta `limit` criaturas en la zona de un segmento. Devuelve [golpes, bajas].
func hit(a: Vector2, b: Vector2, radius: float, damage: float, limit: int) -> Vector2i:
	var hits := 0
	var kills := 0
	for y in range(_cell(minf(a.y, b.y) - radius), _cell(maxf(a.y, b.y) + radius) + 1):
		for x in range(_cell(minf(a.x, b.x) - radius), _cell(maxf(a.x, b.x) + radius) + 1):
			var k := head[y * side + x]
			while k >= 0:
				if hp[k] > 0.0 and Geometry2D.get_closest_point_to_segment(pos[k], a, b).distance_squared_to(pos[k]) <= radius * radius:
					hp[k] -= damage
					hits += 1
					if hp[k] <= 0.0:
						kills += 1
						if fallen.size() < 24:
							fallen.append(pos[k])
					if hits >= limit:
						return Vector2i(hits, kills)
				k = next[k]
	return Vector2i(hits, kills)

# Criatura viva más cercana a un punto; Vector2.INF si no hay.
func nearest(at: Vector2, radius: float) -> Vector2:
	var best := Vector2.INF
	var best_d := radius * radius
	for y in range(_cell(at.y - radius), _cell(at.y + radius) + 1):
		for x in range(_cell(at.x - radius), _cell(at.x + radius) + 1):
			var k := head[y * side + x]
			while k >= 0:
				var d := at.distance_squared_to(pos[k])
				if hp[k] > 0.0 and d < best_d:
					best_d = d
					best = pos[k]
				k = next[k]
	return best

# Daña todo lo que esté dentro de un abanico. Devuelve las bajas.
func cone(origin: Vector2, dir: Vector2, half_angle: float, reach: float, damage: float) -> int:
	var kills := 0
	var limit := cos(half_angle)
	for k in count:
		if hp[k] <= 0.0:
			continue
		var to := pos[k] - origin
		var dist := to.length()
		if dist < reach and dist > 0.01 and dir.dot(to / dist) > limit:
			hp[k] -= damage
			if hp[k] <= 0.0:
				kills += 1
				if fallen.size() < 24:
					fallen.append(pos[k])
	return kills
