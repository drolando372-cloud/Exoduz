# Equipo de servicio de la bahía: el soldador sale si falta integridad y el cargador si falta munición.
# Son ambiente: sin vida, sin choque y sin armas, y nunca salen de la plataforma.
extends Node2D

const HOJA := preload("res://arte/fijos/equipo_servicio.png")
const CELDA := Vector2(128, 256)
# Alto de la celda entera: la figura ocupa poco más de la mitad, unos 46 px.
const ALTO := 82.0
const PASO := 62.0

var op: Node
var bahia := {}
# Fila 0, soldador; fila 1, cargador. `k`: 0 en la caseta, 1 en su puesto de trabajo.
var _gente: Array[Dictionary] = []
var _reloj := 0.0

func preparar(estacion: Dictionary) -> void:
	bahia = estacion
	z_index = 3
	for i in 2:
		var casa: Vector2 = (bahia.p as Vector2) + Vector2(-178.0, -150.0 + 300.0 * i)
		_gente.append({"casa": casa, "p": casa, "g": 0.0, "va": casa, "trabaja": false, "alfa": 0.0})

func _paciente() -> Node2D:
	for t: Node2D in op.en_pie:
		if op.en_campana(bahia, t.position) and absf(t.marcha) <= op.CAMPANA_QUIETO and (t.integridad < t.maxima or t.municion >= 0 and t.municion < t.municion_max):
			return t
	return null

func avanzar(delta: float) -> void:
	_reloj += delta
	if not op.vista.grow(300.0).has_point(bahia.p) and _gente.all(func(g: Dictionary) -> bool: return float(g.alfa) <= 0.0):
		return
	var t := _paciente()
	for i in 2:
		var g := _gente[i]
		var toca: bool = t != null and (t.integridad < t.maxima if i == 0 else t.municion >= 0 and t.municion < t.municion_max)
		g.va = g.casa
		if toca:
			# El soldador trabaja al costado; el cargador, en la popa.
			var c: Vector2 = t.casco()
			var sitio: Vector2 = Vector2(c.x * 0.15, -c.y - 30.0) if i == 0 else Vector2(-c.x - 32.0, 8.0)
			g.va = ((t.position + sitio.rotated(t.rumbo)) as Vector2).clamp((bahia.p as Vector2) - Vector2.ONE * (op.CAMPANA_LADO * 0.5 - 12.0), (bahia.p as Vector2) + Vector2.ONE * (op.CAMPANA_LADO * 0.5 - 12.0))
		var falta: Vector2 = (g.va as Vector2) - g.p
		g.trabaja = toca and falta.length() < 4.0
		if g.trabaja:
			g.g = (t.position - g.p).angle()
			if i == 0 and randf() < delta * 16.0:
				var punta: Vector2 = (g.p as Vector2) + Vector2.from_angle(g.g) * 24.0
				op.atmosfera.destello(punta, 130.0, Color(0.80, 0.90, 1.0, 0.7), 0.06, 0.0)
				for k in op.tantas(4):
					op.fuego.soltar(punta, Vector2.from_angle(randf() * TAU) * randf_range(60, 220), 2.4, 0.0, 0.24, Color(1.0, 0.92, 0.76), op.fuego.CHISPA)
		elif falta.length() > 1.0:
			g.g = falta.angle()
			g.p += falta.limit_length(PASO * delta * (1.0 if toca else 1.25))
		var fuera: bool = (g.p as Vector2).distance_to(g.casa) > 3.0 or toca
		g.alfa = move_toward(float(g.alfa), 1.0 if fuera else 0.0, delta * 2.5)
	queue_redraw()

func _draw() -> void:
	for i in 2:
		var g := _gente[i]
		if float(g.alfa) <= 0.0:
			continue
		var anda: bool = (g.p as Vector2).distance_to(g.va) > 4.0
		var cuadro := 3 if g.trabaja and (i == 0 or fposmod(_reloj, 2.2) < 1.2) else 1 + int(_reloj * 5.0) % 2 if anda else 0
		var t := Vector2(ALTO * 0.5, ALTO)
		for sombra: bool in [true, false]:
			draw_set_transform((g.p as Vector2) + (Vector2(4, 6) if sombra else Vector2.ZERO), float(g.g) - PI * 0.5, Vector2.ONE)
			draw_texture_rect_region(HOJA, Rect2(-t * 0.5, t), Rect2(Vector2(cuadro, i) * CELDA, CELDA), Color(0, 0, 0, 0.4 * float(g.alfa)) if sombra else Color(1.25, 1.22, 1.15, g.alfa))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
