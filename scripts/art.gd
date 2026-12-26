# Todo el dibujo vectorial del juego.
class_name Art

static func glow(c: CanvasItem, pos: Vector2, radius: float, color: Color) -> void:
	for i in 3:
		c.draw_circle(pos, radius * (1.0 - i * 0.25), Color(color, 0.07 + i * 0.05))

static func floor_decor() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var list := []
	for i in 320:
		list.append({"pos": Vector2(rng.randf(), rng.randf()) * Config.WORLD_SIZE, "radius": rng.randf_range(10.0, 70.0), "egg": i % 6 == 0})
	return list

static func ground(c: CanvasItem, decor: Array, view: Rect2) -> void:
	var world := Config.WORLD_SIZE
	c.draw_rect(Rect2(-800, -800, world + 1600, world + 1600), Color("05070b"))
	c.draw_rect(Rect2(0, 0, world, world), Color("151b24"))
	for i in range(0, int(world) + 1, 160):
		c.draw_line(Vector2(i, 0), Vector2(i, world), Color(0.4, 0.6, 0.8, 0.07), 2.0)
		c.draw_line(Vector2(0, i), Vector2(world, i), Color(0.4, 0.6, 0.8, 0.07), 2.0)
	for d in decor:
		if not view.grow(90.0).has_point(d.pos):
			continue
		if d.egg:
			glow(c, d.pos, d.radius * 0.8, Color("84cc16"))
			c.draw_circle(d.pos, d.radius * 0.25, Color("3f6212"))
		else:
			c.draw_circle(d.pos, d.radius, Color(0, 0, 0, 0.22))
			c.draw_arc(d.pos, d.radius, PI, TAU, 20, Color(0.7, 0.8, 0.9, 0.12), 3.0)
	c.draw_rect(Rect2(0, 0, world, world), Color("ef4444"), false, 8.0)

static func enemy(c: CanvasItem, pos: Vector2, radius: float, type: int, color: Color, angle: float, time: float, elite: bool) -> void:
	c.draw_circle(pos + Vector2(4, 6), radius, Color(0, 0, 0, 0.35))
	c.draw_set_transform(pos, angle, Vector2.ONE)
	var dark := color.darkened(0.6)
	var legs := 2 if type == 1 else 3
	for side in [-1.0, 1.0]:
		for i in legs:
			var root := Vector2((i - 1) * radius * 0.45, side * radius * 0.5)
			var swing := sin(time * 14.0 + i * 2.0 + side) * radius * 0.25
			c.draw_line(root, root + Vector2(swing, side * radius * 0.85), color.darkened(0.25), 3.0)
	var shape: PackedVector2Array
	match type:
		1: shape = PackedVector2Array([Vector2(1, -0.5), Vector2(1, 0.5), Vector2(0.3, 1), Vector2(-0.9, 0.8), Vector2(-0.9, -0.8), Vector2(0.3, -1)])
		2: shape = PackedVector2Array([Vector2(1.2, 0), Vector2(0, 0.8), Vector2(-1, 0.5), Vector2(-0.6, 0), Vector2(-1, -0.5), Vector2(0, -0.8)])
		3: shape = PackedVector2Array([Vector2(1.5, 0), Vector2(-0.4, 0.55), Vector2(-1.3, 0.2), Vector2(-1.3, -0.2), Vector2(-0.4, -0.55)])
		4: shape = PackedVector2Array([Vector2(0.9, -0.4), Vector2(0.9, 0.4), Vector2(0.2, 1), Vector2(-0.8, 0.7), Vector2(-1, 0), Vector2(-0.8, -0.7), Vector2(0.2, -1)])
		_: shape = PackedVector2Array([Vector2(1.2, 0), Vector2(0.2, 0.75), Vector2(-1, 0.45), Vector2(-0.7, 0), Vector2(-1, -0.45), Vector2(0.2, -0.75)])
	for i in shape.size():
		shape[i] *= radius
	c.draw_colored_polygon(shape, dark)
	var outline := shape.duplicate()
	outline.append(shape[0])
	c.draw_polyline(outline, color, 2.5)
	if type == 4:
		c.draw_circle(Vector2(-radius * 0.2, 0), radius * (0.4 + 0.12 * sin(time * 10.0)), Color("fde047"))
	for side in [-1.0, 1.0]:
		c.draw_circle(Vector2(radius * 0.6, side * radius * 0.22), maxf(2.0, radius * 0.13), Color("fef08a"))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if elite:
		c.draw_arc(pos, radius + 8.0, time * 2.0, time * 2.0 + 5.0, 32, Color("f59e0b"), 4.0)

static func pet(c: CanvasItem, pos: Vector2, kind: int, scale: float, time: float) -> void:
	var color: Color = [Color("f59e0b"), Color("38bdf8"), Color("22c55e")][kind]
	glow(c, pos, 20.0 * scale, color)
	for side in [-1.0, 1.0]:
		var wing := pos + Vector2(side * 13.0, -3.0) * scale
		c.draw_line(pos, wing, Color("64748b"), 2.0 * scale)
		c.draw_line(wing + Vector2.from_angle(time * 20.0) * 6.0 * scale, wing - Vector2.from_angle(time * 20.0) * 6.0 * scale, Color(color, 0.8), 1.5 * scale)
	c.draw_circle(pos, 8.0 * scale, Color("1e293b"))
	c.draw_arc(pos, 8.0 * scale, 0.0, TAU, 24, color, 1.5 * scale)
	if kind == 2:
		c.draw_rect(Rect2(pos - Vector2(1.5, 5) * scale, Vector2(3, 10) * scale), color)
		c.draw_rect(Rect2(pos - Vector2(5, 1.5) * scale, Vector2(10, 3) * scale), color)
	else:
		c.draw_circle(pos, 3.0 * scale, color)

static func vehicle(c: CanvasItem, pos: Vector2, heading: float, aim: Vector2, color: Color, flash: float, kind: String, time: float, scale: float = 1.0) -> void:
	glow(c, pos, 70.0 * scale, Color("38bdf8"))
	c.draw_set_transform(pos, heading, Vector2.ONE * scale)
	match kind:
		"ruedas":
			for x in [-20.0, 0.0, 20.0]:
				for y in [-22.0, 22.0]:
					c.draw_circle(Vector2(x, y), 9.0, Color("0f172a"))
					c.draw_arc(Vector2(x, y), 5.0, time * 12.0, time * 12.0 + 4.0, 10, Color("64748b"), 2.0)
		"orugas":
			for y in [-27.0, 17.0]:
				c.draw_rect(Rect2(-32, y, 64, 10), Color("0f172a"))
				for i in 8:
					c.draw_rect(Rect2(-32 + fmod(i * 8.0 + time * 40.0, 62.0), y, 2, 10), Color("475569"))
		_:
			for y in [-22.0, 22.0]:
				glow(c, Vector2(-16, y), 16.0 + 3.0 * sin(time * 18.0), Color("22d3ee"))
				c.draw_rect(Rect2(-26, y - 5.0, 40, 10), Color("1e293b"))
	var hull := PackedVector2Array([Vector2(34, 0), Vector2(20, -17), Vector2(-24, -18), Vector2(-30, -8), Vector2(-30, 8), Vector2(-24, 18), Vector2(20, 17)])
	c.draw_colored_polygon(hull, Color("94a3b8"))
	var outline := hull.duplicate()
	outline.append(hull[0])
	c.draw_polyline(outline, Color("e2e8f0"), 2.0)
	c.draw_line(Vector2(-18, -9), Vector2(14, -9), Color("38bdf8"), 2.0)
	c.draw_line(Vector2(-18, 9), Vector2(14, 9), Color("38bdf8"), 2.0)
	# La torreta gira aparte del casco.
	c.draw_set_transform(pos, aim.angle(), Vector2.ONE * scale)
	for y in [-7.0, 3.0]:
		c.draw_rect(Rect2(6, y, 30, 4), Color("334155"))
		c.draw_rect(Rect2(32, y, 6, 4), color)
	c.draw_circle(Vector2.ZERO, 13.0, Color("475569"))
	c.draw_circle(Vector2(-2, 0), 5.0, color)
	if flash > 0.0:
		for y in [-5.0, 5.0]:
			c.draw_circle(Vector2(42, y), 8.0, Color(color, 0.8))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
