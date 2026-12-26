extends Node2D

const Controls := preload("res://scripts/touch_controls.gd")
const Sfx := preload("res://scripts/audio.gd")
const Title := preload("res://scripts/title.gd")
const Hub := preload("res://scripts/ui/hub.gd")
const Swarm := preload("res://scripts/swarm.gd")
const Bench := preload("res://scripts/bench.gd")
const CELL := 64.0

var save: Dictionary
var diff: Dictionary = {}
var ride: Dictionary = {}
var weapon: Dictionary = {}
var support: Dictionary = {}
var stats := {}
var enemies: Array[Dictionary] = []
var shots: Array[Dictionary] = []
var hazards: Array[Dictionary] = []
var strikes: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var splats: Array[Dictionary] = []
var fx: Array[Dictionary] = []
var grid := {}
var boss := {}
var boss_spawned := false
var player := Vector2.ZERO
var velocity := Vector2.ZERO
var facing := Vector2.RIGHT
var heading := 0.0
var kick := Vector2.ZERO
var drone_pos := Vector2.ZERO
var drone_left := 0.0
var hp := 0.0
var ammo := 0
var reload_left := 0.0
var fire_left := 0.0
var charge := 0
var spawn_left := 0.0
var ring_left := 0.0
var elapsed := 0.0
var kills := 0
var swarm_kills := 0
var big_damage := 0.0
var swarm_spawn := 0.0
var swarm_bite := 0.0
var front := 0
var front_angle := 0.0
var exit_pos := Vector2.ZERO
var exit_called := false
var exit_hold := 0.0
var shake := 0.0
var flash := 0.0
var hurt_flash := 0.0
var sector := 0
var playing := false
var decor: Array = []

var sfx: Node
var swarm: MultiMeshInstance2D
var ground: Node2D
var camera: Camera2D
var controls: Control
var hud: Label
var panel: VBoxContainer
var hub: Control
var title_screen: Control
var menu_bg: TextureRect
var fog: TextureRect
var hurt_overlay: ColorRect

func _ready() -> void:
	save = Save.load_data()
	decor = Art.floor_decor()
	sfx = Sfx.new()
	add_child(sfx)
	sfx.set_enabled(save.sound == 1)
	ground = Node2D.new()
	ground.show_behind_parent = true
	ground.draw.connect(_draw_ground)
	add_child(ground)
	swarm = Swarm.new()
	swarm.show_behind_parent = true
	add_child(swarm)
	camera = Camera2D.new()
	camera.zoom = Vector2.ONE * Config.ZOOM
	add_child(camera)
	var layer := CanvasLayer.new()
	add_child(layer)
	# Niebla de guerra: se ve claro alrededor del vehículo.
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 0.75, 1.0])
	gradient.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0.01, 0.03, 0), Color(0, 0.01, 0.03, 0.55), Color(0, 0.01, 0.03, 0.92)])
	var shade := GradientTexture2D.new()
	shade.gradient = gradient
	shade.fill = GradientTexture2D.FILL_RADIAL
	shade.fill_from = Vector2(0.5, 0.5)
	shade.fill_to = Vector2(1.0, 0.5)
	fog = TextureRect.new()
	fog.texture = shade
	fog.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fog)
	fog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hurt_overlay = ColorRect.new()
	hurt_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hurt_overlay.color = Color(0.8, 0.0, 0.0, 0.0)
	layer.add_child(hurt_overlay)
	hurt_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	controls = Controls.new()
	layer.add_child(controls)
	controls.action.connect(_on_action)
	menu_bg = TextureRect.new()
	menu_bg.texture = load("res://art/title_bg.jpg")
	menu_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	menu_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	menu_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_bg.modulate = Color(0.4, 0.4, 0.45)
	layer.add_child(menu_bg)
	menu_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud = Label.new()
	hud.position = Vector2(48, 20)
	hud.add_theme_font_size_override("font_size", 24)
	layer.add_child(hud)
	var center := CenterContainer.new()
	layer.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel = VBoxContainer.new()
	panel.add_theme_constant_override("separation", 12)
	center.add_child(panel)
	controls.support_released.connect(_call_support)
	hub = Hub.new()
	hub.setup(self)
	layer.add_child(hub)
	_menu()
	title_screen = Title.new()
	layer.add_child(title_screen)
	title_screen.start.connect(func() -> void:
		title_screen.visible = false
		sfx.play("level"))

# --- Menús ---

func _menu() -> void:
	playing = false
	swarm.clear()
	sfx.motor(-1.0)
	_close_panel()
	queue_redraw()
	menu_bg.visible = true
	hurt_overlay.color.a = 0.0
	hub.open()

func open_bench() -> void:
	playing = false
	hub.visible = false
	menu_bg.visible = false
	swarm.clear()
	queue_redraw()
	var bench := Bench.new()
	bench.game = self
	add_child(bench)

func _level_bonus(level: int) -> float:
	return 1.0 + 0.08 * level

func _start(index: int) -> void:
	sector = index
	diff = Config.SECTORS[index]
	ride = Config.VEHICLES[0]
	weapon = Config.WEAPONS[int(save.weapon)]
	support = Config.SUPPORTS[int(save.support)]
	stats = {"hp": ride.hp * _level_bonus(save.armor_lv), "speed": ride.speed * (1.0 + 0.04 * save.engine_lv),
		"radius": float(ride.radius), "damage": _level_bonus(save.weapon_lv[int(save.weapon)])}
	for list in [enemies, shots, hazards, strikes, particles, splats, fx]:
		list.clear()
	swarm.clear()
	boss = {}
	boss_spawned = false
	player = Vector2.ONE * Config.WORLD_SIZE * 0.5
	velocity = Vector2.ZERO
	heading = -PI / 2.0
	facing = Vector2.UP
	drone_pos = player
	drone_left = 1.0
	hp = stats.hp
	ammo = int(weapon.mag)
	reload_left = 0.0
	fire_left = 0.0
	charge = 0
	spawn_left = 0.8
	ring_left = 35.0
	elapsed = 0.0
	kills = 0
	swarm_kills = 0
	big_damage = 0.0
	swarm_spawn = 3.0
	swarm_bite = 0.0
	front_angle = randf() * TAU
	exit_called = false
	exit_hold = 0.0
	shake = 0.0
	hurt_flash = 0.0
	playing = true
	hub.visible = false
	_close_panel()

func _can_extract() -> bool:
	return kills >= diff.kills and (diff.boss == 0 or (boss_spawned and boss.is_empty()))

func _finish(extracted: bool) -> void:
	playing = false
	sfx.motor(-1.0)
	var earned := int((kills * 3 + swarm_kills / 5.0 + big_damage / 100.0) * diff.reward)
	earned = int(earned * (1.5 if extracted else 1.0 - diff.loss))
	save.exp += earned
	if extracted:
		save.extractions += 1
		sfx.play("win")
		if sector == save.unlocked_sector and sector < Config.SECTORS.size() - 1:
			save.unlocked_sector += 1
			save.sector = save.unlocked_sector
	else:
		save.deaths += 1
	Save.store(save)
	var heading_text := "EXTRACCIÓN COMPLETA" if extracted else "VEHÍCULO DESTRUIDO"
	_show_panel("%s\nTiempo %d s   Enjambre abatido %d   Amenazas %d\nExperiencia ganada: %d" % [heading_text, int(elapsed), swarm_kills, kills, earned],
		[["Reintentar", _start.bind(sector)], ["Volver a la base", _menu]])

func _on_action(id: String) -> void:
	if not playing or panel.visible:
		return
	if id == "pause":
		sfx.motor(-1.0)
		_show_panel("PAUSA", [["Continuar", _close_panel], ["Abandonar (cuenta como derrota)", _finish.bind(false)]])
	elif id == "extract" and not exit_called and _can_extract():
		exit_called = true
		sfx.play("alarm")
		exit_pos = player + Vector2.from_angle(randf() * TAU) * 700.0
		exit_pos = exit_pos.clamp(Vector2.ONE * 250.0, Vector2.ONE * (Config.WORLD_SIZE - 250.0))

# --- Bucle ---

func _process(delta: float) -> void:
	controls.visible = playing and not panel.visible
	hud.visible = playing
	fog.visible = playing
	if not playing or panel.visible:
		return
	delta = minf(delta, 0.05)
	elapsed += delta
	_update_player(delta)
	_update_horde(delta)
	_update_enemies(delta)
	_update_swarm(delta)
	_update_drone(delta)
	_update_boss(delta)
	_update_shots(delta)
	_update_strikes(delta)
	_update_hazards(delta)
	_update_exit(delta)
	_update_effects(delta)
	camera.position = player
	camera.offset = kick + Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	_update_hud()
	queue_redraw()
	if not playing:
		return
	if hp <= 0.0:
		_finish(false)

func _update_hud() -> void:
	var bullets := "recargando" if reload_left > 0.0 else str(ammo)
	var goal := "Extracción disponible" if _can_extract() else "Objetivo: %d/%d amenazas%s" % [kills, int(diff.kills), " + jefe" if diff.boss > 0 else ""]
	var text := "Integridad %d/%d   %s: %s\nSector %d · %s\nEnjambre %d · abatidos %d   FPS %d" % [
		ceili(hp), int(stats.hp), weapon.name, bullets, sector + 1, goal, swarm.count, swarm_kills, Engine.get_frames_per_second()]
	if not boss.is_empty():
		text += "\n%s: %d" % [Config.BOSS.name, ceili(boss.hp)]
	if exit_called:
		text += "\nZona de extracción a %d m" % int(player.distance_to(exit_pos) / 10.0)
	hud.text = text
	var needed := int(support.charge)
	controls.labels.support = "ORBITAL" if charge >= needed else "%d%%" % int(100.0 * charge / needed)
	controls.labels.extract = "EXTRAER" if _can_extract() and not exit_called else ""
	controls.queue_redraw()

func _update_player(delta: float) -> void:
	var move: Vector2 = controls.move
	var aim: Vector2 = controls.aim
	velocity = velocity.lerp(move * stats.speed, minf(1.0, float(ride.accel) * delta))
	if velocity.length() > 30.0:
		heading = lerp_angle(heading, velocity.angle(), minf(1.0, 8.0 * delta))
	player = (player + velocity * delta).clamp(Vector2.ONE * 40.0, Vector2.ONE * (Config.WORLD_SIZE - 40.0))
	sfx.motor(clampf(velocity.length() / stats.speed, 0.0, 1.0))
	fire_left -= delta
	if reload_left > 0.0:
		reload_left -= delta
		if reload_left <= 0.0:
			ammo = int(weapon.mag)
	if aim == Vector2.ZERO:
		return
	facing = aim.normalized()
	if fire_left <= 0.0 and reload_left <= 0.0:
		_fire()

func _fire() -> void:
	fire_left = 1.0 / float(weapon.rate)
	var power: float = weapon.damage * stats.damage
	var tint := Color(str(weapon.color))
	var muzzle := player + facing * 58.0
	var punch: float = weapon.kick
	flash = 0.09
	shake = maxf(shake, punch)
	kick = -facing * punch * 2.4
	velocity -= facing * punch * 5.0
	sfx.play(weapon.sound)
	if punch >= 12.0:
		Input.vibrate_handheld(30)
	if weapon.kind == "wave":
		_cone(muzzle, 0.62, float(weapon.range), power, tint)
	else:
		shots.append({"pos": muzzle, "vel": facing * 1350.0, "life": float(weapon.range) / 1350.0, "hostile": false,
			"damage": power, "color": tint, "pierce": 45, "hit_boss": false, "seen": []})
	ammo -= 1
	if ammo <= 0:
		reload_left = weapon.reload
		sfx.play("reload")

func _burst(pos: Vector2, color: Color, count: int, force: float) -> void:
	for i in mini(count, 300 - particles.size()):
		particles.append({"pos": pos, "vel": Vector2.from_angle(randf() * TAU) * randf_range(0.3, 1.0) * force, "life": randf_range(0.2, 0.5), "color": color})

func _update_effects(delta: float) -> void:
	shake = maxf(0.0, shake - 40.0 * delta)
	kick = kick.lerp(Vector2.ZERO, minf(1.0, 12.0 * delta))
	flash -= delta
	hurt_flash = maxf(0.0, hurt_flash - delta * 1.5)
	var low := 0.12 if hp < stats.hp * 0.3 else 0.0
	hurt_overlay.color.a = maxf(hurt_flash, low * (0.6 + 0.4 * sin(elapsed * 6.0)))
	if velocity.length() > 80.0 and particles.size() < 220:
		var back := player - Vector2.from_angle(heading) * 46.0
		particles.append({"pos": back + Vector2(randf_range(-14, 14), randf_range(-14, 14)), "vel": -velocity * 0.2, "life": 0.3, "color": Color("22d3ee")})
	for i in range(fx.size() - 1, -1, -1):
		fx[i].life -= delta
		if fx[i].life <= 0.0:
			fx.remove_at(i)
	for i in range(particles.size() - 1, -1, -1):
		var p := particles[i]
		p.pos += p.vel * delta
		p.vel *= 0.9
		p.life -= delta
		if p.life <= 0.0:
			particles.remove_at(i)

# --- Enjambre ---

func _update_swarm(delta: float) -> void:
	# La marea crece con el sector y el tiempo, y ataca por tres frentes.
	var wanted := mini(200 + int(elapsed * (18.0 + 3.0 * sector)), mini(1200 + 420 * sector, 4800))
	swarm_spawn -= delta
	if swarm_spawn <= 0.0:
		swarm_spawn = 0.25
		front = (front + 1) % 3
		if front == 0:
			front_angle += 0.15
		var angle := front_angle + front * TAU / 3.0
		for i in mini(130, wanted - swarm.count):
			var at := player + Vector2.from_angle(angle + randf_range(-0.6, 0.6)) * randf_range(1300.0, 1450.0)
			if at.x < 0.0 or at.y < 0.0 or at.x > Config.WORLD_SIZE or at.y > Config.WORLD_SIZE:
				at = player * 2.0 - at
			swarm.add(at, 9.0 * diff.hp)
	var view_size := get_viewport_rect().size / Config.ZOOM
	swarm.advance(delta, player, diff.speed, Rect2(player - view_size * 0.5, view_size))
	if velocity.length() > stats.speed * 0.3:
		var nose := player + Vector2.from_angle(heading) * 38.0
		var crushed: Vector2i = swarm.hit(nose, nose, stats.radius + 14.0, float(ride.ram), 24)
		if crushed.y > 0:
			_swarm_reward(crushed.y)
			velocity *= maxf(0.8, 1.0 - 0.011 * crushed.y)
			shake = maxf(shake, 4.0)
		for i in range(enemies.size() - 1, -1, -1):
			var e := enemies[i]
			if e.pos.distance_to(player) < e.radius + stats.radius + 6.0 and elapsed >= e.get("rammed", 0.0):
				e.rammed = elapsed + 0.6
				shake = maxf(shake, 9.0)
				velocity *= 0.75
				_damage_enemy(i, float(ride.ram))
	swarm_bite -= delta
	if swarm_bite <= 0.0:
		var touching: Vector2i = swarm.hit(player, player, stats.radius + 8.0, 0.0, 10)
		if touching.x > 0:
			swarm_bite = 0.4
			_hurt(2.0 * touching.x * diff.damage)
	for at in swarm.fallen:
		_burst(at, Color("e1495b"), 3, 170.0)
		if splats.size() >= 160:
			splats.pop_front()
		splats.append({"pos": at, "radius": randf_range(7.0, 15.0), "born": elapsed})
	swarm.fallen.clear()

func _swarm_reward(dead: int) -> void:
	swarm_kills += dead
	charge = mini(charge + dead, int(support.charge))

# --- Daño ---

func _ring(at: Vector2, radius: float, color: Color) -> void:
	if fx.size() < 90:
		fx.append({"a": at, "b": at, "width": radius, "color": color, "life": 0.25})

func _beam(a: Vector2, b: Vector2, width: float, damage: float, color: Color) -> void:
	var result: Vector2i = swarm.hit(a, b, width, damage, 2000)
	_swarm_reward(result.y)
	for j in range(enemies.size() - 1, -1, -1):
		var e := enemies[j]
		if Geometry2D.get_closest_point_to_segment(e.pos, a, b).distance_to(e.pos) < e.radius + width:
			_damage_enemy(j, damage)
	if not boss.is_empty():
		if Geometry2D.get_closest_point_to_segment(boss.pos, a, b).distance_to(boss.pos) < Config.BOSS.radius + width:
			_damage_boss(damage)
	if fx.size() < 90:
		fx.append({"a": a, "b": b, "width": width, "color": color, "life": 0.18})

func _blast(at: Vector2, radius: float, damage: float, color: Color) -> void:
	_beam(at, at, radius, damage, color)
	_ring(at, radius, color)
	_burst(at, color, 18, radius * 3.0)

func _cone(origin: Vector2, half_angle: float, reach: float, damage: float, color: Color) -> void:
	_swarm_reward(swarm.cone(origin, facing, half_angle, reach, damage))
	var limit := cos(half_angle)
	for j in range(enemies.size() - 1, -1, -1):
		var to: Vector2 = enemies[j].pos - origin
		if to.length() < reach and facing.dot(to.normalized()) > limit:
			_damage_enemy(j, damage)
	if not boss.is_empty():
		var far: Vector2 = boss.pos - origin
		if far.length() < reach and facing.dot(far.normalized()) > limit:
			_damage_boss(damage)
	for i in 3:
		fx.append({"arc": origin, "angle": facing.angle(), "half": half_angle, "width": reach * (0.4 + 0.3 * i), "color": color, "life": 0.18 + 0.05 * i})

func _damage_enemy(index: int, amount: float) -> void:
	var e := enemies[index]
	big_damage += minf(amount, e.hp)
	e.hp -= amount
	var tint := Color(str(Config.ENEMIES[e.type].color))
	if e.hp > 0.0:
		_burst(e.pos, tint, 3, 160.0)
		sfx.play("hit")
		return
	_burst(e.pos, tint, 14, 260.0)
	sfx.play("die")
	kills += 1
	charge = mini(charge + (20 if e.elite else 3), int(support.charge))
	enemies.remove_at(index)

func _damage_boss(amount: float) -> void:
	big_damage += minf(amount, boss.hp)
	boss.hp -= amount
	if boss.hp > 0.0:
		return
	_burst(boss.pos, Color("ef4444"), 90, 500.0)
	sfx.play("boom")
	shake = 24.0
	kills += 10
	boss = {}

func _hurt(amount: float) -> void:
	hurt_flash = 0.3
	shake = maxf(shake, 8.0)
	sfx.play("hurt")
	hp -= amount * (1.0 - Config.DEFENSE / (Config.DEFENSE + 85.0))

# --- Dron y apoyo orbital ---

func _update_drone(delta: float) -> void:
	drone_pos = drone_pos.lerp(player + Vector2.from_angle(elapsed * 1.8) * 90.0, minf(1.0, delta * 8.0))
	drone_left -= delta
	if drone_left > 0.0:
		return
	var reach := 620.0
	var target: Vector2 = swarm.nearest(drone_pos, reach * 0.5)
	for e in enemies:
		if drone_pos.distance_to(e.pos) < reach:
			target = e.pos
			break
	if not boss.is_empty() and drone_pos.distance_to(boss.pos) < reach:
		target = boss.pos
	if target == Vector2.INF:
		return
	drone_left = 0.75 - 0.05 * save.drone_lv
	var aim := (target - drone_pos).normalized()
	_beam(drone_pos, drone_pos + aim * reach, 16.0, 45.0 * _level_bonus(save.drone_lv), Color("22d3ee"))

func _call_support(offset: Vector2) -> void:
	if not playing or panel.visible or charge < int(support.charge):
		return
	charge = 0
	sfx.play("alarm")
	var target := (player + offset).clamp(Vector2.ZERO, Vector2.ONE * Config.WORLD_SIZE)
	var power: float = support.damage * _level_bonus(save.support_lv[int(save.support)])
	var meteors := int(save.support) == 1
	for i in (12 if meteors else 1):
		var spread := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * 360.0 if meteors else Vector2.ZERO
		strikes.append({"pos": target + spread, "left": 0.8 + i * 0.16, "radius": float(support.radius), "damage": power, "color": Color(str(support.color))})

func _update_strikes(delta: float) -> void:
	for i in range(strikes.size() - 1, -1, -1):
		var s := strikes[i]
		s.left -= delta
		if s.left > 0.0:
			continue
		_blast(s.pos, s.radius, s.damage, s.color)
		# Columna que cae desde órbita.
		fx.append({"a": s.pos + Vector2(120, -1600), "b": s.pos, "width": s.radius * 0.3, "color": s.color, "life": 0.4})
		sfx.play("boom")
		shake = maxf(shake, 22.0)
		Input.vibrate_handheld(40)
		strikes.remove_at(i)

# --- Proyectiles y peligros ---

func _update_shots(delta: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var s := shots[i]
		var start: Vector2 = s.pos
		s.pos += s.vel * delta
		s.life -= delta
		var done: bool = s.life <= 0.0
		if s.hostile:
			if Geometry2D.get_closest_point_to_segment(player, start, s.pos).distance_to(player) < stats.radius + 6.0:
				_hurt(s.damage)
				done = true
		else:
			var result: Vector2i = swarm.hit(start, s.pos, 30.0, s.damage, int(s.pierce))
			_swarm_reward(result.y)
			s.pierce -= result.x
			if s.pierce <= 0:
				done = true
			for j in range(enemies.size() - 1, -1, -1):
				var e := enemies[j]
				if Geometry2D.get_closest_point_to_segment(e.pos, start, s.pos).distance_to(e.pos) < e.radius + 14.0:
					done = true
			if not boss.is_empty() and Geometry2D.get_closest_point_to_segment(boss.pos, start, s.pos).distance_to(boss.pos) < Config.BOSS.radius + 14.0:
				done = true
			# Todo el daño a grandes lo hace la explosión final.
			if done:
				_blast(s.pos, 85.0, s.damage, s.color)
		if done:
			shots.remove_at(i)

func _update_hazards(delta: float) -> void:
	for i in range(hazards.size() - 1, -1, -1):
		var h := hazards[i]
		h.left -= delta
		if h.left > 0.0:
			continue
		_burst(h.pos, Color("f87171"), 24, h.radius * 3.0)
		sfx.play("boom")
		if player.distance_to(h.pos) < h.radius + stats.radius * 0.5:
			_hurt(h.damage)
		hazards.remove_at(i)

func _update_exit(delta: float) -> void:
	if not exit_called or hp <= 0.0:
		return
	if player.distance_to(exit_pos) < 240.0:
		exit_hold += delta
		if exit_hold >= Config.EXTRACT_HOLD:
			_finish(true)

# --- Director de hordas ---

func _spawn(type: int, pos: Vector2, elite: bool = false) -> void:
	if enemies.size() >= int(diff.cap):
		return
	var def: Dictionary = Config.ENEMIES[type]
	var mult := 3.5 if elite else 1.0
	enemies.append({"type": type, "pos": pos.clamp(Vector2.ZERO, Vector2.ONE * Config.WORLD_SIZE),
		"hp": def.hp * diff.hp * mult, "elite": elite, "radius": def.radius * (1.6 if elite else 1.0),
		"wait": 0.4, "flank": randf_range(-1.0, 1.0), "dash": randf_range(1.0, 3.0)})

func _random_type() -> int:
	var pick := int(diff.types.pick_random())
	# Los primeros segundos solo corredores y atacantes a distancia.
	if elapsed < 15.0 and (pick == 1 or pick == 4):
		return 0
	return pick

func _update_horde(delta: float) -> void:
	ring_left -= delta
	if ring_left <= 0.0:
		# Cerco: anillo con una sola salida.
		ring_left = 40.0
		var gap := randf() * TAU
		for i in 24:
			var angle := TAU * i / 24.0
			if absf(angle_difference(angle, gap)) > 0.6:
				_spawn(0, player + Vector2.from_angle(angle) * 520.0)
		_spawn(_random_type(), player + Vector2.from_angle(gap + PI) * 600.0, true)
	spawn_left -= delta
	if spawn_left > 0.0:
		return
	var pressure := 1.5 if exit_called else 1.0
	spawn_left = maxf(0.45, 1.2 - elapsed * 0.006) / (diff.spawn * pressure)
	for i in 3 + int(elapsed / 25.0):
		var pos := player + Vector2.from_angle(randf() * TAU) * randf_range(1100.0, 1300.0)
		pos = pos.clamp(Vector2.ZERO, Vector2.ONE * Config.WORLD_SIZE)
		if pos.distance_to(player) > 350.0:
			_spawn(_random_type(), pos)

func _update_enemies(delta: float) -> void:
	grid.clear()
	for e in enemies:
		var key := Vector2i(e.pos / CELL)
		if not grid.has(key):
			grid[key] = []
		grid[key].append(e)
	for i in range(enemies.size() - 1, -1, -1):
		var e := enemies[i]
		var def: Dictionary = Config.ENEMIES[e.type]
		var to_player: Vector2 = player - e.pos
		var dist := to_player.length()
		var dir := to_player.normalized()
		# Lejos, intentan cortar el paso y entrar por los lados.
		var target := player
		if dist > 140.0:
			target += velocity * 0.6 + dir.orthogonal() * e.flank * minf(dist * 0.5, 220.0)
		var step: Vector2 = (target - e.pos).normalized()
		var speed: float = def.speed * diff.speed
		if e.type == 2:
			if dist < 180.0:
				step = -dir
			elif dist < def.range:
				step = dir.orthogonal() * signf(e.flank)
		if e.type == 3:
			e.dash -= delta
			if e.dash < 0.0 and dist < 260.0:
				speed *= 2.6
				step = dir
				if e.dash < -0.35:
					e.dash = 2.5
		var push := Vector2.ZERO
		for other in grid.get(Vector2i(e.pos / CELL), []):
			if not is_same(other, e):
				var away: Vector2 = e.pos - other.pos
				if away.length() < e.radius + other.radius:
					push += away.normalized()
		e.pos += (step + push * 0.6).limit_length(1.0) * speed * delta
		e.wait -= delta
		if e.type == 4:
			if dist <= def.range:
				hazards.append({"pos": e.pos, "radius": 110.0, "left": 0.65, "damage": def.damage * diff.damage, "hostile": true})
				enemies.remove_at(i)
		elif e.wait <= 0.0:
			if e.type == 2 and dist <= def.range + 60.0:
				e.wait = def.cooldown
				_enemy_shot(e.pos, (player + velocity * 0.35 - e.pos).normalized(), def.damage * diff.damage)
				if e.elite:
					_enemy_shot(e.pos, dir.rotated(0.25), def.damage * diff.damage)
					_enemy_shot(e.pos, dir.rotated(-0.25), def.damage * diff.damage)
			elif e.type != 2 and dist <= e.radius + stats.radius + 6.0:
				e.wait = def.cooldown
				_hurt(def.damage * diff.damage * (1.5 if e.elite else 1.0))

func _enemy_shot(pos: Vector2, dir: Vector2, damage: float) -> void:
	shots.append({"pos": pos, "vel": dir * 300.0, "life": 1.8, "hostile": true, "damage": damage})

func _update_boss(delta: float) -> void:
	if not boss_spawned and diff.boss > 0 and elapsed >= Config.BOSS_TIME:
		boss_spawned = true
		sfx.play("alarm")
		boss = {"pos": (player + Vector2(560, 0)).clamp(Vector2.ZERO, Vector2.ONE * Config.WORLD_SIZE),
			"hp": Config.BOSS.hp * diff.hp * diff.boss, "wait": 2.0, "attack": 0, "charge": Vector2.ZERO, "windup": 0.0, "dash": 0.0, "bite": 0.0}
	if boss.is_empty():
		return
	var enraged: bool = boss.hp < Config.BOSS.hp * diff.hp * diff.boss * 0.5
	var damage: float = Config.BOSS.damage * diff.damage
	var dir: Vector2 = (player - boss.pos).normalized()
	boss.bite -= delta
	if boss.windup > 0.0:
		boss.windup -= delta
		if boss.windup <= 0.0:
			boss.dash = 0.7
	elif boss.dash > 0.0:
		boss.dash -= delta
		boss.pos += boss.charge * 720.0 * delta
		if boss.dash <= 0.0:
			boss.wait = 2.2  # queda expuesto
	else:
		boss.wait -= delta
		if boss.wait > 1.0 or boss.attack % 3 != 0:
			boss.pos += dir * Config.BOSS.speed * diff.speed * delta
		if boss.wait <= 0.0:
			boss.wait = 1.8 if enraged else 2.8
			boss.attack += 1
			match boss.attack % 3:
				0:
					boss.charge = dir
					boss.windup = 0.8
				1:
					var count := 20 if enraged else 12
					for i in count:
						_enemy_shot(boss.pos, Vector2.from_angle(TAU * i / count), damage * 0.6)
				2:
					for i in (6 if enraged else 3):
						var offset := Vector2.ZERO if i == 0 else Vector2.from_angle(randf() * TAU) * randf_range(90.0, 220.0)
						hazards.append({"pos": player + offset, "radius": 85.0, "left": 0.9, "damage": damage, "hostile": true})
					if enraged:
						for i in 6:
							_spawn(0, boss.pos + Vector2.from_angle(TAU * i / 6.0) * 90.0)
	boss.pos = boss.pos.clamp(Vector2.ZERO, Vector2.ONE * Config.WORLD_SIZE)
	if boss.bite <= 0.0 and player.distance_to(boss.pos) < Config.BOSS.radius + stats.radius:
		boss.bite = 1.0
		_hurt(damage)

func _show_panel(title: String, options: Array, cards: bool = false) -> void:
	hurt_overlay.color.a = 0.0
	_clear_panel()
	controls.reset()
	var label := Label.new()
	label.text = title
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 28)
	panel.add_child(label)
	var holder: BoxContainer = panel
	if cards:
		holder = HBoxContainer.new()
		holder.add_theme_constant_override("separation", 18)
		panel.add_child(holder)
	for option in options:
		var button := Kit.button(option[0], option[1], Kit.GOLD, false, 220.0 if cards else 80.0)
		button.custom_minimum_size.x = 340.0 if cards else 640.0
		if cards:
			button.clip_text = false
			button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		holder.add_child(button)
	panel.visible = true
	menu_bg.visible = not playing

func _clear_panel() -> void:
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()

func _close_panel() -> void:
	_clear_panel()
	panel.visible = false
	menu_bg.visible = false
	controls.reset()

# --- Dibujo ---

func _draw_ground() -> void:
	if not playing:
		return
	var view_size := get_viewport_rect().size / Config.ZOOM
	Art.ground(ground, decor, Rect2(player - view_size * 0.5, view_size))
	for s in splats:
		var age: float = elapsed - s.born
		if age < 8.0:
			ground.draw_circle(s.pos, s.radius, Color(0.45, 0.05, 0.12, 0.55 * (1.0 - age / 8.0)))

func _draw() -> void:
	if not playing:
		return
	ground.queue_redraw()
	var view_size := get_viewport_rect().size / Config.ZOOM
	var view := Rect2(player - view_size * 0.5, view_size)
	if exit_called:
		Art.glow(self, exit_pos, 300.0, Color("22c55e"))
		draw_arc(exit_pos, 240.0, -PI / 2.0, -PI / 2.0 + TAU * exit_hold / Config.EXTRACT_HOLD, 64, Color.GREEN, 10.0)
		draw_line(player + (exit_pos - player).limit_length(70.0), player + (exit_pos - player).limit_length(130.0), Color.GREEN, 5.0)
	for h in hazards:
		draw_circle(h.pos, h.radius, Color(1, 0.2, 0.2, 0.16))
		draw_arc(h.pos, h.radius, 0.0, TAU, 40, Color("ef4444"), 3.0)
	for s in strikes:
		draw_arc(s.pos, s.radius, 0.0, TAU, 40, Color(s.color, 0.8), 4.0)
	if controls.aiming_support:
		var mark: Vector2 = player + controls.support_offset
		var reach: float = 360.0 if int(save.support) == 1 else float(support.radius)
		var ready_color := Color(str(support.color)) if charge >= int(support.charge) else Color(0.6, 0.6, 0.6)
		draw_line(player, mark, Color(ready_color, 0.4), 3.0)
		draw_circle(mark, reach, Color(ready_color, 0.15))
		draw_arc(mark, reach, 0.0, TAU, 48, ready_color, 4.0)
	for e in enemies:
		if view.grow(60.0).has_point(e.pos):
			Art.enemy(self, e.pos, e.radius, e.type, Color(str(Config.ENEMIES[e.type].color)), (player - e.pos).angle(), elapsed + e.flank * 5.0, e.elite)
	if not boss.is_empty():
		Art.glow(self, boss.pos, 150.0, Color("ef4444"))
		Art.enemy(self, boss.pos, Config.BOSS.radius, 1, Color("ef4444"), (player - boss.pos).angle(), elapsed * 0.6, true)
		var ratio: float = boss.hp / (Config.BOSS.hp * diff.hp * diff.boss)
		draw_rect(Rect2(boss.pos + Vector2(-80, -96), Vector2(160.0 * ratio, 10)), Color("ef4444"))
		if boss.windup > 0.0:
			draw_line(boss.pos, boss.pos + boss.charge * 504.0, Color(1, 0.2, 0.2, 0.35), 110.0)
	for s in shots:
		if s.hostile:
			Art.glow(self, s.pos, 16.0, Color("f472b6"))
			draw_circle(s.pos, 6.0, Color("fbcfe8"))
		else:
			draw_line(s.pos - s.vel.normalized() * 60.0, s.pos, Color(s.color, 0.6), 18.0)
			Art.glow(self, s.pos, 30.0, s.color)
			draw_circle(s.pos, 11.0, Color.WHITE)
	for f in fx:
		var alpha: float = clampf(f.life / 0.18, 0.0, 1.0)
		if f.has("arc"):
			draw_arc(f.arc, f.width * (1.15 - 0.15 * alpha), f.angle - f.half, f.angle + f.half, 24, Color(f.color, alpha), 16.0)
		elif f.a == f.b:
			draw_arc(f.a, f.width * (1.3 - 0.3 * alpha), 0.0, TAU, 40, Color(f.color, alpha), 7.0)
		else:
			draw_line(f.a, f.b, Color(f.color, alpha * 0.4), f.width * 2.0)
			draw_line(f.a, f.b, Color(1, 1, 1, alpha), maxf(3.0, f.width * 0.4))
	for p in particles:
		draw_circle(p.pos, 1.5 + p.life * 8.0, Color(p.color, minf(1.0, p.life * 4.0)))
	Art.vehicle(self, player, heading, facing, Color(str(weapon.color)), flash, str(ride.locomotion), elapsed, 1.5)
	Art.pet(self, drone_pos, 0, 1.3, elapsed)
