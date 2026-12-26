# Prueba de rendimiento: 500, 1.000, 2.500 y 5.000 criaturas.
extends Node2D

const Swarm := preload("res://scripts/swarm.gd")
const LEVELS := [500, 1000, 2500, 5000]
const WARMUP := 2.0
const MEASURE := 8.0

var game: Node
var swarm: MultiMeshInstance2D
var info: Label
var ui: CanvasLayer
var level := 0
var time := 0.0
var clock := 0.0
var frames := 0
var total := 0.0
var worst := 0.0
var sim := 0.0
var seen := 0
var target := Vector2.ONE * Config.WORLD_SIZE * 0.5
var report := "Simulados | en pantalla | FPS medio | peor cuadro | lógica"

func _ready() -> void:
	swarm = Swarm.new()
	add_child(swarm)
	ui = CanvasLayer.new()
	add_child(ui)
	info = Kit.label("", 26)
	info.position = Vector2(40, 30)
	ui.add_child(info)
	var back := Kit.button("SALIR", _exit)
	back.position = Vector2(40, 600)
	back.custom_minimum_size = Vector2(220, 80)
	ui.add_child(back)
	game.camera.zoom = Vector2.ONE * 0.6
	_begin()

func _exit() -> void:
	game.camera.zoom = Vector2.ONE * Config.ZOOM
	game._menu()
	queue_free()

func _begin() -> void:
	swarm.clear()
	for i in LEVELS[level]:
		_spawn()
	time = 0.0
	frames = 0
	total = 0.0
	worst = 0.0
	sim = 0.0
	seen = 0

func _spawn() -> void:
	swarm.add(target + Vector2.from_angle(randf() * TAU) * randf_range(150.0, 1100.0), 20.0)

func _process(delta: float) -> void:
	if level >= LEVELS.size():
		return
	time += delta
	clock += delta
	target = Vector2.ONE * Config.WORLD_SIZE * 0.5 + Vector2.from_angle(clock * 0.4) * 300.0
	game.camera.position = target
	var size: Vector2 = get_viewport_rect().size / game.camera.zoom
	var before := Time.get_ticks_usec()
	swarm.advance(minf(delta, 0.05), target, 1.0, Rect2(target - size * 0.5, size))
	# Carga de combate: 40 disparos revisando la cuadrícula.
	for i in 40:
		var dir := Vector2.from_angle(TAU * i / 40.0 + clock)
		var at := target + dir * fmod(clock * 700.0 + i * 37.0, 460.0)
		swarm.hit(at, at + dir * 12.0, 12.0, 25.0, 2)
	var cost := (Time.get_ticks_usec() - before) / 1000.0
	while swarm.count < LEVELS[level]:
		_spawn()
	if time > WARMUP:
		frames += 1
		total += delta
		worst = maxf(worst, delta)
		sim += cost
		seen += swarm.visible_count
	info.text = "%s\nProbando %d…  %d FPS" % [report, LEVELS[level], Engine.get_frames_per_second()]
	queue_redraw()
	if time > WARMUP + MEASURE and frames > 0:
		report += "\n%d | %d | %.0f | %.0f ms | %.1f ms" % [LEVELS[level], seen / frames, frames / total, worst * 1000.0, sim / frames]
		level += 1
		if level < LEVELS.size():
			_begin()
		else:
			var file := FileAccess.open("user://benchmark.txt", FileAccess.WRITE)
			if file != null:
				file.store_string(report)
			info.text = report + "\nTERMINADO. Toma una captura."

func _draw() -> void:
	draw_rect(Rect2(-1500, -1500, Config.WORLD_SIZE + 3000, Config.WORLD_SIZE + 3000), Color("0b0f17"))
	draw_circle(target, 18.0, Color.WHITE)
