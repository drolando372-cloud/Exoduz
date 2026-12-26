# Piloto automático para comprobar el juego sin manos: godot -- --prueba
extends Node

var principal: Node
var _t := 0.0
var _foto := 0
var _proxima := 0.0
var _limite := 420.0
var _visto_asedio := false

func _ready() -> void:
	process_priority = -10
	DirAccess.make_dir_recursive_absolute("res://pruebas")
	_guion()

func _guion() -> void:
	await get_tree().create_timer(1.0).timeout
	await _capturar("menu")
	principal.actual._elegir()
	await get_tree().create_timer(0.5).timeout
	await _capturar("eleccion")
	principal.desplegar()
	principal.actual.invulnerable = OS.get_cmdline_user_args().has("--recorrido")

func _capturar(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://pruebas/%02d_%s.jpg" % [_foto, nombre], 0.85)
	_foto += 1

func _process(delta: float) -> void:
	_t += delta
	var op: Node = principal.actual
	if op == null or not op.has_method("resumen") or op.tablero == null:
		return
	if op.terminado:
		set_process(false)
		print("RESULTADO ", op.fase, " x=", int(op.tanque.position.x), " ", op.resumen().replace("\n", " · "))
		await _capturar("final")
		get_tree().quit()
		return
	if op.panel.visible:
		await _capturar("puesto")
		if op.panel.visible and not op.terminado:
			op._cerrar_panel()
		return
	var t: Node2D = op.tanque
	var meta: Vector2 = op.meta() - t.position
	var mando := Vector2.ZERO
	var freno := 520.0 if op.fase == 0 else 200.0
	if meta.length() > freno:
		mando = meta.normalized()
		# Zigzag suave para no quedarse trabado con los restos.
		if op.quieto > 2.5:
			mando = Vector2.from_angle(_t * 1.1)
	else:
		mando = meta.orthogonal().normalized() * 0.8
	op.mandos.mover = mando
	var blanco: Vector2 = op.marea.cercana(t.position + t.mira() * 260.0, 420.0)
	if op.fase == 0 and meta.length() < 900.0:
		blanco = op.meta()
	elif not op.colosos.lista.is_empty():
		blanco = op.colosos.lista[0].p
	op.mandos.apuntar = (blanco - t.position).normalized() if blanco != Vector2.INF else mando
	if op.artilleria >= 38.0 and op.marea.cantidad > 500 and blanco != Vector2.INF:
		op._pedir_artilleria((blanco - t.position).limit_length(700.0) + t.mira() * 200.0)
	if op.tiempo > _proxima:
		_proxima += 12.0
		print("t=%d fase=%d x=%d vida=%d dano=%d marea=%d bajas=%d ruido=%d colosos=%d" % [int(op.tiempo), op.fase, int(t.position.x), int(t.integridad), int(op.dano_total), op.marea.cantidad, op.bajas, int(op.ruido), op.colosos.lista.size()])
		_capturar("t%03d" % int(op.tiempo))
	if _t > _limite:
		print("LIMITE x=", int(t.position.x), " ", op.resumen())
		get_tree().quit()
