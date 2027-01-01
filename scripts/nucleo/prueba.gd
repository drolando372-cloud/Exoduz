# Piloto automático para comprobar el juego sin manos: godot -- --prueba
# --escala fotografía lugares fijos para comparar cámara y tamaños; con --claro, sin oscuridad.
# --luces fotografía los cinco vehículos en varios giros, para ver dónde caen sus lámparas.
# --tono mide el color del haz disparando, herido, junto a lámparas y explosiones: nunca debe virar a rojo.
# --onda graba cuadro a cuadro cómo revienta una grieta.
# --rapido solo dibuja las capturas: una misión entera en un par de minutos.
# --guardado comprueba que las partidas viejas se conviertan bien.
# --pueblo va por el pueblo a la ida de la misión 2.
# --escuadra repite la misión con el BRDM-1 al lado, le da órdenes y cambia de vehículo.
# --tres, con la anterior, suma la artillería.
# --columna mide cómo te siguen: sin horda, con vueltas, frenazos y edificios de por medio.
# --escena recorre la escena sin niebla (--mision=prueba_tarde o prueba_noche) momento a momento.
# --efectos revienta cosas sobre cada suelo y hiere a un Coloso, foto a foto.
# --saltar toca dos veces cada diálogo ya oído; pide una partida que ya haya jugado la misión.
# --vistazo repasa los menús; --mision=nombre juega esa misión de principio a fin.
extends Node

var principal: Node
var _t := 0.0
var _foto := 0
var _proxima := 0.0
# Segundos de juego antes de dar la prueba por terminada; --limite=N los cambia.
var _limite := 600.0
var _ancla := Vector2.ZERO
var _reloj := 0.0
var _rodeo := 0.0
var _antes := ""
var _dicho := ""
var _vuelta := 1.0
# Aliados: cuadros andando, cuadros en reversa y la reversa más larga.
var _reversa := [0, 0, 0.0]
var _seguida := {}
var _vecinos: Variant = null
var _retratos := 0
var _posa := 0.0

func _dato(clave: String, por: String) -> String:
	for dato in OS.get_cmdline_user_args():
		if dato.begins_with("--%s=" % clave):
			return dato.trim_prefix("--%s=" % clave)
	return por

func _hay(cual: String) -> bool:
	return OS.get_cmdline_user_args().has(cual)

func _ready() -> void:
	process_priority = -10
	DirAccess.make_dir_recursive_absolute("res://pruebas")
	_guion()

func _guion() -> void:
	set_process(false)
	await get_tree().create_timer(1.0).timeout
	var datos: Dictionary = principal.datos
	datos.calidad = int(_dato("calidad", "1"))
	datos.vehiculo = Datos.VEHICULOS[int(_dato("vehiculo", "0"))]
	Engine.max_fps = 0
	if _hay("--guardado"):
		_partidas()
		get_tree().quit()
		return
	if _hay("--vistazo"):
		await _interfaz()
		get_tree().quit()
		return
	var piezas := int(_dato("piezas", "0"))
	var cuatro := [piezas & 3, (piezas >> 2) & 3, (piezas >> 4) & 3, (piezas >> 6) & 3]
	datos.garaje[datos.vehiculo] = cuatro
	if _dato("mision", "") == "mision_2" and not _hay("--escuadra"):
		datos.avance = Misiones.lugar("mision_2")
		Guardado.agregar(datos, "brdm1")
	if _hay("--escuadra"):
		datos.avance = Misiones.lugar(_dato("mision", "prologo")) + 1
		var lleva := ["brdm1", "t34_85m"] if datos.vehiculo == "brdm1" else ["brdm1"]
		for id: String in lleva + (["m7", "m4a3e8"] if _hay("--tres") else []):
			Guardado.agregar(datos, id)
	datos.tutorial = 0 if _hay("--escala") or _hay("--luces") or _hay("--tono") or _hay("--onda") else 1
	_limite = float(_dato("limite", "600"))
	# --etapa=N retoma desde ese punto de control del guion.
	var etapa := int(_dato("etapa", "0"))
	if etapa > 0:
		principal.datos.puestos[_dato("mision", "prologo")] = {"etapa": etapa, "v": 12, "ruiz": 4, "doctor": true, "salvados": 37, "tina": true, "tanque": Datos.VEHICULOS[int(_dato("vehiculo", "0"))]}
	# --lab=horda:3,tanques:2 pone el laboratorio: cada número es el lugar en su lista.
	for par: String in _dato("lab", "").split(",", false):
		Misiones.lab[par.get_slice(":", 0)] = int(par.get_slice(":", 1))
	await principal.desplegar(_dato("mision", "prologo"), _hay("--puesto") or etapa > 0)
	principal.actual.invulnerable = _hay("--recorrido")
	if _hay("--luces"):
		await _luces(principal.actual)
		get_tree().quit()
		return
	if _hay("--tono"):
		await _tono(principal.actual)
		get_tree().quit()
		return
	if _hay("--onda"):
		await _onda(principal.actual)
		get_tree().quit()
		return
	for sitio: String in _dato("sitios", "").split(",", false):
		var q := Vector2(float(sitio.get_slice(":", 0)), float(sitio.get_slice(":", 1)))
		print("SITIO ", q, " ajusta ", (op_actual().mundo.ajustar(q, 52.0) - q).round(), " ", _estorbos(op_actual(), q, 52.0))
	if _dato("fotos", "") != "":
		await _lugares(op_actual())
		get_tree().quit()
		return
	if _hay("--hoyo"):
		await _hoyo(principal.actual)
		get_tree().quit()
		return
	if _hay("--escala"):
		await _medir_escala(principal.actual)
		get_tree().quit()
		return
	if _hay("--efectos"):
		await _efectos(principal.actual)
		get_tree().quit()
		return
	if _hay("--columna"):
		await _columna(principal.actual)
		get_tree().quit()
		return
	if _hay("--escena"):
		await _escena(principal.actual)
		get_tree().quit()
		return
	if _hay("--rapido"):
		RenderingServer.render_loop_enabled = false
	set_process(true)

# Una grieta abierta en la arena: cómo dobla el espacio y si un vehículo consigue meterse.
func _hoyo(op: Node) -> void:
	await _espera(1.0)
	op.invulnerable = true
	var o: Dictionary = op.especiales.filter(func(q: Dictionary) -> bool: return q.tipo == "grieta")[0]
	op.mundo.trasladar(o, op.tanque.position + Vector2(620, 40), 0.0)
	op.abrir_grieta(o, 1.5)
	await _espera(2.2)
	for i in 3:
		await _capturar("hoyo_%d" % i)
		await _espera(0.35)
	var menos := INF
	for vuelta in 60:
		op.mandos.mover = op.tanque.position.direction_to(o.p)
		await _espera(0.1)
		menos = minf(menos, op.tanque.position.distance_to(o.p))
	await _capturar("hoyo_borde")
	print("HOYO lo más cerca ", int(menos), " de un agujero de ", int(op.negras.agujeros[0].z), " con un casco de ", int(op.tanque.radio))

# Qué tiene pegado un vehículo: sirve para saber por qué no avanza.
func _estorbos(op: Node, p: Vector2, radio: float) -> String:
	var lista := []
	for o: Dictionary in op.mundo.cercanos(p, 360.0):
		if o.vivo and o.solido and op.mundo.toca(o, p, radio + 45.0):
			lista.append("%s %s m=%s g=%.2f" % [o.tipo, o.p.round(), o.m, o.g])
	for u: Node2D in op.escuadra + op.parados + op.unidades.lista:
		if u.position.distance_to(p) < radio + u.radio + 30.0 and u.position != p:
			lista.append("%s a %s" % [u.name, (u.position - p).round()])
	return "roca %d · " % op.mundo.roca(p) + ", ".join(lista)

# Los mismos sitios siempre: el tanque quieto junto a edificios.
func _medir_escala(op: Node) -> void:
	op.invulnerable = true
	op.mision.set_process(false)
	var sitios := []
	if principal.mision == "mision_2":
		sitios = [["cruce", Vector2(3600, 7100), -PI / 2.0], ["atasco", Vector2(13000, 8010), 0.0], ["pueblo", Vector2(6500, 4300), 0.0], ["plaza", Vector2(7900, 4330), PI / 2.0], ["aserradero", Vector2(11500, 6560), 0.0], ["granja", Vector2(6000, 12450), 0.0], ["peaje", Vector2(17650, 8330), 0.0], ["garitas", Vector2(18330, 8165), PI], ["servicio", Vector2(19900, 7500), -PI / 2.0]]
	if Misiones.mapa(principal.mision) == "irwin":
		sitios = [["museo", Vector2(53504, 34048), -1.57], ["museo_dentro", Vector2(53504, 33126), 0], ["nora", Vector2(55296, 33024), 1.57], ["muro_oeste", Vector2(51328, 34432), 3.1], ["desfile", Vector2(55296, 35840), 0], ["avenida", Vector2(52736, 25600), -1.57], ["avenida_norte", Vector2(52608, 20224), 1.57], ["barracones", Vector2(49920, 25600), 0], ["parque", Vector2(47232, 24320), 0], ["garajes", Vector2(44313, 23936), -1.57], ["hospital", Vector2(47360, 20480), 0], ["hangar", Vector2(50432, 20480), -1.57], ["campo_tiro", Vector2(54528, 11264), 3.14], ["linea", Vector2(54528, 10291), -1.57], ["blancos", Vector2(52736, 6656), -1.57], ["acampada", Vector2(58368, 6144), 0], ["deposito_este", Vector2(41523, 33484), 3.14], ["deposito_dentro", Vector2(40320, 33075), 3.14], ["deposito_patio", Vector2(38400, 31616), -1.57], ["cauce", Vector2(39552, 28160), -1.57], ["cauce_norte", Vector2(38144, 23040), -1.57], ["cruce", Vector2(37376, 17664), 3.14], ["puente", Vector2(32128, 16768), 3.14], ["loma", Vector2(30848, 19584), -1.57], ["canon", Vector2(29184, 12032), -1.57], ["tunel", Vector2(24576, 8832), 3.14], ["ciudad_tunel", Vector2(20480, 12800), 1.57], ["ciudad_plaza", Vector2(17280, 17664), 1.57], ["ciudad_calle", Vector2(14336, 16384), 3.14], ["ciudad_sur", Vector2(16640, 21760), 1.57], ["autos", Vector2(21324, 14592), -1.57], ["lago", Vector2(20480, 28928), 0], ["lago_norte", Vector2(25600, 30720), 0], ["salida", Vector2(23040, 38400), 1.57], ["paso_oeste", Vector2(8192, 16640), 3.14], ["goldstone", Vector2(6400, 8832), -1.57], ["goldstone_antena", Vector2(7680, 5120), 0], ["goldstone_norte", Vector2(4096, 5120), 0]]
		if _dato("zonas", "") != "":
			sitios = sitios.filter(func(s: Array) -> bool: return s[0] in _dato("zonas", "").split(","))
	for sitio: Array in sitios:
		_llevar(op, sitio[1], sitio[2])
		if _hay("--claro"):
			op.alumbrado = {"p": sitio[1], "r": 2600.0, "c": Color(0.95, 0.97, 1.0, 0.75)}
		op.escena = false
		# Mientras la vista se asienta no hace falta dibujar (pide --fixed-fps).
		RenderingServer.render_loop_enabled = false
		await _espera(4.0)
		RenderingServer.render_loop_enabled = true
		# El guion de la misión pudo mover la cámara a otra parte.
		op.camara = Vector2.INF
		op.escena = false
		op.zoom = op.ZOOM_CERCA
		_llevar(op, sitio[1], sitio[2])
		if _dato("lejos", "") != "":
			# Para armar un lugar: se ve entero, desde muy alto.
			op.camara = sitio[1]
			op.acerca = float(_dato("lejos", "0.3")) / op.ZOOM_ESCENA
			op.ojo = sitio[1]
			await _espera(3.0)
		await _espera(0.5)
		await _capturar(sitio[0])
		print("ESCALA %s zoom=%.2f ordenes=%d proceso=%.1f ms" % [sitio[0], op.zoom, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])

# La misma explosión sobre tierra, asfalto y hormigón, un incendio, disparos y un Coloso herido.
func _efectos(op: Node) -> void:
	await _espera(1.0)
	op.invulnerable = true
	op.mision.set_process(false)
	op.manadas.sordas = true
	var centro := Vector2(9000, 1860)
	if _hay("--claro"):
		op.alumbrado = {"p": centro, "r": 2600.0, "c": Color(0.95, 0.97, 1.0, 0.75)}
	_llevar(op, centro, 0.0)
	RenderingServer.render_loop_enabled = false
	await _espera(4.0)
	RenderingServer.render_loop_enabled = true
	op.camara = Vector2.INF
	op.escena = false
	var antes := Time.get_ticks_usec()
	for i in 6:
		op.explotar(centro + Vector2([300.0, 320.0, 420.0, 360.0, 760.0, 700.0][i], [-520.0, -170.0, 200.0, 420.0, -60.0, 480.0][i]), 155.0 if i % 2 == 0 else 175.0, 0.0, true, {}, centro)
	print("EFECTOS seis explosiones: %d us" % (Time.get_ticks_usec() - antes))
	for i in 6:
		await _capturar("estalla_%d" % i)
		await _espera([0.08, 0.10, 0.20, 0.40, 3.5, 0.1][i])
	op.incendiar(centro + Vector2(300, 60), 105.0, 5.0)
	op.colosos.nacer(centro + Vector2(330, -170), 900.0)
	await _espera(1.0)
	for i in 4:
		var c: Vector2 = op.colosos.lista[0].p
		op.colosos.golpear(c, c, 80.0, 150.0, 3, centro + Vector2(0.0, -200.0 + i * 130.0))
	op.impactos.fogonazo(op.tanque.boca(), op.tanque.torre, 48.0)
	await _espera(0.05)
	await _capturar("arde")
	await _espera(5.0)
	await _capturar("quemado")

# Lo que alumbran los faros se ve cálido, no rojo: el verde y el azul no bajan de cierta parte
# del rojo. Sobre arena clara, que ya es cálida, con y sin otra luz encima.
func _tono(op: Node) -> void:
	op.invulnerable = true
	op.mision.set_process(false)
	op.manadas.sordas = true
	op.mision.goteo = 0
	var peor := [9.0, 9.0]
	for sitio: Array in [["cuartel", Vector2(37050, 20400), 1.57], ["campo", Vector2(34900, 11400), PI], ["avenida", Vector2(25600, 16100), PI]]:
		for caso: String in ["quieto", "alumbrado", "canon", "explosion", "herido"]:
			_llevar(op, sitio[1], sitio[2])
			op.escena = false
			op.camara = Vector2.INF
			op.alumbrado = {"p": sitio[1], "r": 1600.0, "c": Color(0.95, 0.97, 1.0, 0.75)} if caso == "alumbrado" else {}
			op.tanque.integridad = op.tanque.maxima * (0.2 if caso == "herido" else 1.0)
			RenderingServer.render_loop_enabled = false
			await _espera(1.6)
			RenderingServer.render_loop_enabled = true
			var d := Vector2.from_angle(sitio[2])
			var p: Vector2 = op.tanque.position
			var suma := Vector3.ZERO
			# Se mide un rato de combate, no un cuadro suelto.
			for i in 6:
				if caso == "canon" and i % 3 == 0:
					op.atmosfera.destello(op.tanque.boca() + d * 60.0, 1050.0, Color(op.LUZ_BOCA, 0.70), 0.20, 0.9)
				if caso == "explosion" and i == 0:
					op.explotar(p + d * 420.0, 150.0, 0.0, true)
				await RenderingServer.frame_post_draw
				var imagen := get_viewport().get_texture().get_image()
				var aqui: Vector2 = Vector2(imagen.get_size()) * 0.5 + (p + d * 190.0 - op.ojo) * op.zoom * imagen.get_height() / get_viewport().get_visible_rect().size.y
				for k in 81:
					var c := imagen.get_pixelv(Vector2i(aqui) + Vector2i(k % 9 - 4, k / 9 - 4) * 5)
					suma += Vector3(c.r, c.g, c.b)
			var verde := suma.y / suma.x
			var azul := suma.z / suma.x
			peor = [minf(peor[0], verde), minf(peor[1], azul)]
			print("TONO %s %s: rojo %.3f verde %.2f azul %.2f" % [sitio[0], caso, suma.x / 486.0, verde, azul])
			await _capturar("%s_%s" % [sitio[0], caso])
	print("RESULTADO tono %s" % ("bien" if peor[0] >= 0.80 and peor[1] >= 0.58 else "FALLA"))

# La escena sin niebla, momento a momento: choques, horda encima, aviones y la muerte propia.
func _escena(op: Node) -> void:
	# --tanque=m26 la repite con otro vehículo.
	for dato in OS.get_cmdline_user_args():
		if dato.begins_with("--tanque=") and Misiones.ajuste("tanque") != dato.get_slice("=", 1):
			Misiones.lab["tanque"] = Misiones.LAB[0][2].find(dato.get_slice("=", 1))
			await principal.desplegar(principal.mision)
			await _espera(3.0)
			op = principal.actual
	RenderingServer.render_loop_enabled = false
	op.invulnerable = true
	var m: Callable = op.mision.m
	await _espera(1.5)
	# --solo=via,carril,armas recorre solo eso.
	var solo := ""
	for dato in OS.get_cmdline_user_args():
		if dato.begins_with("--solo="):
			solo = dato
	for tramo: Array in [["via", m.call(1953, 455), 0.0, 24], ["taller", m.call(2047, 459), -PI / 2.0, 10], ["carril", m.call(2068, 456), -PI / 2.0, 20], ["agua", m.call(2162, 452), -PI / 2.0, 9]]:
		if solo != "" and not solo.contains(tramo[0]):
			continue
		_llevar(op, tramo[1], tramo[2])
		op.camara = Vector2.INF
		op.mandos.mover = Vector2.from_angle(tramo[2])
		for i in tramo[3]:
			op.mandos.fuego = tramo[0] == "carril" and i % 6 == 3
			await _espera(0.32)
			if i > 1:
				await _capturar("%s_%d" % [tramo[0], i])
	op.mandos.mover = Vector2.ZERO
	# Cada arma contra el mismo suelo vacío, detrás de la línea.
	_llevar(op, m.call(2008, 470), PI / 2.0)
	op.camara = m.call(2008, 477)
	for arma: String in ["brdm1", "m4a3e8", "m26", "abrams", "m7"]:
		if solo != "" and not solo.contains("armas"):
			break
		op.explotar(m.call(2008, 480), op.ALCANCES[arma][0] * 25.6, 0.0, true, {}, m.call(2008, 470), 3, false, op.ALCANCES[arma][1] * 25.6)
		for i in 4:
			await _espera([0.06, 0.14, 0.35, 0.7][i])
			await _capturar("arma_%s_%d" % [arma, i])
		await _espera(3.5)
	op.camara = Vector2.INF
	if solo.contains("coloso"):
		# El salto cuadro a cuadro, con gente encima y alrededor; después cambia la hora.
		_llevar(op, m.call(2098, 414), -PI / 2.0)
		op.colosos.lista.clear()
		for i in 60:
			op.marea.nacer(op.tanque.position + Vector2.from_angle(randf() * TAU) * randf_range(120, 420), op.manadas.VIDA, op.mision.manada_suelta())
		await _espera(2.5)
		op.colosos.nacer(op.tanque.position + Vector2(-330, -160), 900.0)
		op.colosos.lista[-1].descansa = 0.0
		op.colosos._cerebro.saber(op.colosos.lista[-1], op.tanque.position, 1.0)
		op.colosos.lista[-1].presa = op.tanque
		op.colosos._encender(op.colosos.lista[-1], "anuncia", op.colosos.SE_ENCOGE, 0.16)
		for i in 28:
			await _espera(0.12)
			await _capturar("coloso_%02d" % i)
		print("PASO agarre=%.2f vida=%d" % [op.colosos.lista[-1].get("agarre", -1.0), op.tanque.integridad])
	if solo.contains("hora"):
		op.mision.cambiar_hora()
		for i in 18:
			await _espera(0.9)
			await _capturar("hora_%02d" % i)
	if solo != "" and not solo.contains("resto"):
		get_tree().quit()
		return
	_llevar(op, m.call(2080, 404), -PI / 2.0)
	await _espera(28.0)
	for i in 5:
		await _capturar("quieto_%d_enc%d" % [i, op.trepadores.cuantos(op.tanque)])
		print("PASO encima=%d lastre=%.2f vida=%d horda=%d" % [op.trepadores.cuantos(op.tanque), op.tanque.lastre, op.tanque.integridad, op.marea.cantidad])
		await _espera(3.0)
	op.aviacion.pasada(op.mision._donde_mas(), true)
	for i in 10:
		await _espera(0.7)
		await _capturar("helis_%d" % i)
	op.aviacion.bombardeo(op.tanque.position + Vector2(0, -420), true)
	for i in 12:
		await _espera(0.35)
		await _capturar("avion_%02d" % i)
	op.mandos.fuego = true
	await _espera(0.1)
	await _capturar("canon")
	op.mandos.fuego = false
	op._menu_pausa()
	await _capturar("pausa")
	op._cerrar_panel()
	op.mision.cambiar_hora()
	op.invulnerable = false
	op._caer(op.tanque)
	for i in 16:
		await _capturar("muerte_%02d" % i)
		await _espera(0.16 if i < 10 else 1.0)

func _onda(op: Node) -> void:
	op.invulnerable = true
	op.mision.set_process(false)
	op.mision.goteo = 0
	op.manadas.sordas = true
	var boca: Dictionary = op.grietas(0)[0]
	boca["guardia"] = true
	_llevar(op, boca.p + Vector2(760.0, 260.0), PI)
	RenderingServer.render_loop_enabled = false
	await _espera(4.0)
	op.mision.soltar(boca.p + Vector2(430.0, -260.0), 40, op.marea.VAGA, 160.0)
	RenderingServer.render_loop_enabled = true
	op.escena = false
	op.camara = boca.p + Vector2(420.0, 130.0)
	op.acerca = 0.72
	await _espera(0.6)
	var toma := 0
	while toma < 110:
		if toma == 14:
			boca.vida = 0.0
			op.romper(boca)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("pruebas/onda_%03d.jpg" % toma, 0.9)
		toma += 1

func _luces(op: Node) -> void:
	op.invulnerable = true
	op.mision.set_process(false)
	op.manadas.sordas = true
	var centro := Vector2(9000.0, 1800.0)
	var fila: Array[Node2D] = [op.tanque]
	for datos in Datos.vehiculos().slice(1):
		var otro: Node2D = op.Tanque.new()
		otro.preparar(datos)
		op.tanque.get_parent().add_child(otro)
		op.atmosfera.mirar_por(otro)
		fila.append(otro)
	RenderingServer.render_loop_enabled = false
	for giro: float in [0.0, 0.8, 2.4, 4.2]:
		for i in 8:
			op.escena = false
			op.camara = centro + Vector2(0.0, 120.0)
			op.zoom = 1.0
			for k in fila.size():
				fila[k].position = centro + Vector2(-560.0 + 280.0 * k, 0.0)
				fila[k].rumbo = giro
				fila[k].torre = giro + 1.0
				fila[k].reversa = giro > 4.0
				fila[k].queue_redraw()
			await _espera(0.25)
			RenderingServer.render_loop_enabled = i >= 6
		await _capturar("giro_%d" % roundi(rad_to_deg(giro)))
		RenderingServer.render_loop_enabled = false

# Cada aliado: qué parte del tiempo va en reversa, cuánto se retrasa y cuántas veces choca.
func _columna(op: Node) -> void:
	await _espera(1.0)
	op.invulnerable = true
	op.mision.queue_free()
	op.mision = load("res://scripts/operacion/mision.gd").new()
	op.mision.op = op
	op.escena = false
	op.camara = Vector2.INF
	op.manadas.sordas = true
	for nido: Dictionary in op.mundo.nidos:
		nido.hecho = true
	for g: Dictionary in op.grietas(0):
		g["guardia"] = true
	RenderingServer.render_loop_enabled = false
	# [lugar, cuánto se detiene al llegar]: ir, volver por donde vino, zigzag y el depósito.
	var ruta := [[1800, 1800, 0.0], [2700, 1800, 3.0], [1500, 1850, 0.0], [2300, 1650, 0.0], [2300, 1950, 0.0], [3100, 1700, 2.0], [3640, 960, 0.0], [4260, 850, 0.0], [4800, 1150, 3.0], [4260, 850, 0.0], [3640, 960, 0.0], [2600, 1800, 4.0], [3640, 960, 0.0], [4900, 1200, 0.0], [5600, 1800, 2.0]]
	var cuenta := {}
	for t: Node2D in op.aliados():
		cuenta[t] = {"n": 0, "mueve": 0, "atras": 0, "seguido": 0.0, "peor": 0.0, "lejos": 0.0, "tarde": 0, "choques": 0, "golpes": 0, "sale": [], "espera": -1.0, "marcha": 0.0, "con": []}
	var quieto := true
	for paso: Array in ruta:
		var meta := Vector2(paso[0], paso[1])
		op.mision.destino = meta
		var queda: float = paso[2]
		var tope := 40.0
		while tope > 0.0 and (queda > 0.0 or op.tanque.position.distance_to(meta) > 110.0):
			var delta: float = await op.cuadro
			tope -= delta
			var yo: Node2D = op.tanque
			var llego := yo.position.distance_to(meta) <= 110.0
			queda -= delta if llego else 0.0
			var guia: Array = op.guia.punto(170.0)
			op.mandos.mover = Vector2.ZERO if llego else ((guia[0] if not guia.is_empty() else meta) - yo.position).normalized()
			var arranca: bool = quieto and absf(yo.marcha) > 60.0
			quieto = absf(yo.marcha) < (60.0 if quieto else 20.0)
			for t: Node2D in cuenta:
				var c: Dictionary = cuenta[t]
				var lejos := t.position.distance_to(yo.position)
				c.n += 1
				c.lejos += lejos
				c.tarde += 1 if lejos > (760.0 if t.v.has("curvo") else 520.0) else 0
				if arranca:
					c.espera = 0.0
				if c.espera >= 0.0:
					c.espera += delta
					if absf(t.marcha) > 40.0:
						c.sale.append(snappedf(c.espera, 0.1))
						c.espera = -1.0
				if absf(t.marcha) > 25.0:
					c.mueve += 1
				c.seguido = c.seguido + delta if t.marcha < -25.0 else 0.0
				c.atras += 1 if t.marcha < -25.0 else 0
				c.peor = maxf(c.peor, c.seguido)
				# Frenar junto a algo firme, o llevárselo por delante, es un choque.
				if absf(c.marcha) > 70.0 and absf(c.marcha) - absf(t.marcha) > 0.16 * absf(c.marcha):
					for o: Dictionary in op.mundo.cercanos(t.position, 260.0):
						if o.solido and op.mundo.toca(o, t.position, t.radio + 6.0):
							c.choques += 1
							c.con.append(o.tipo)
							break
				if lejos < yo.radio + t.radio + 8.0:
					c.golpes += 1
				c.marcha = t.marcha
		if tope <= 0.0:
			print("COLUMNA no llegó a ", meta, " desde ", op.tanque.position.round())
	for t: Node2D in cuenta:
		var c: Dictionary = cuenta[t]
		print("COLUMNA %s: reversa %d%% de lo que anda, seguida %.1f s · distancia media %d · lejos %d%% · choques %d %s · pegado a ti %d cuadros · sale tras %s" % [t.v.nombre, 100 * c.atras / maxi(1, c.mueve), c.peor, c.lejos / c.n, 100 * c.tarde / c.n, c.choques, c.con, c.golpes, c.sale])
	# A oscuras, con una manada tranquila al lado: nadie se mueve ni abre fuego.
	op.mandos.mover = Vector2.ZERO
	await _espera(3.0)
	op.apagar_motor(true)
	await _espera(2.0)
	var sitios := {}
	for t: Node2D in cuenta:
		sitios[t] = t.position
		op.mision.soltar(t.position + Vector2(0.0, 300.0), 12, op.marea.DUERME, 30.0)
	var tiros := 0
	for i in 96:
		await op.cuadro
		for t: Node2D in cuenta:
			tiros += 1 if t.escolta.dispara else 0
	for t: Node2D in cuenta:
		print("COLUMNA apagado, %s: se movió %d · dispara %d cuadros de la escuadra" % [t.v.nombre, sitios[t].distance_to(t.position), tiros])
	print("COLUMNA fin a los %d s" % int(op.tiempo))

# Una partida vieja tiene que llegar entera a la versión actual, y la actual volver igual del archivo.
func _partidas() -> void:
	var vieja := {"version": 3, "chatarra": 812, "aleacion": 31, "xp": 940, "vehiculo": 1, "avance": 2, "control": 1, "regalo": 1, "tengo": 18, "piezas_1": 1 + (2 << 4), "piezas_4": 1 << 2, "luz": 1}
	var d := Guardado.convertir(vieja)
	var vuelta := Guardado.convertir(JSON.parse_string(JSON.stringify(d)))
	var jugada := Guardado.convertir({"version": 3, "vehiculo": 2, "avance": 1, "tengo": 4})
	var antigua := Guardado.convertir({"version": 2, "chatarra": 500, "sonido": 0})
	var pasos := {
		"vehiculo y piezas": d.vehiculo == "m4a3e8" and d.garaje.m4a3e8 == [1, 0, 2, 0] and d.garaje.m7 == [0, 1, 0, 0],
		"recursos": d.chatarra == 812 and d.aleacion == 31 and d.xp == 940 and d.brillo == 70,
		"puesto": d.puestos.has("mision_1"),
		"ligero para quien superó la misión 1": d.garaje.has("brdm1") and d.estrena == "brdm1",
		"ida y vuelta": vuelta == d,
		"sin regalos de más": jugada.garaje.keys() == ["brdm1"] and jugada.estrena == "",
		"anterior a la 0.5.2": antigua.chatarra == 0 and antigua.vol_general == 0,
		"sigue la misión 1": Misiones.siguiente(jugada).id == "mision_1"}
	for paso: String in pasos:
		print("GUARDADO %s: %s" % [paso, "bien" if pasos[paso] else "FALLA"])

# Portada, elección, introducción, taller, árbol y misiones.
func _interfaz() -> void:
	var datos: Dictionary = principal.datos
	await _capturar("portada")
	datos.empezada = 1
	datos.paginas = {}
	for id: String in Libreta.PIEZAS:
		if id != "ruiz_1":
			datos.paginas[id] = 1
	principal.menu()
	await _espera(0.3)
	await _capturar("portada_empezada")
	principal.actual._laboratorio()
	await _espera(0.3)
	await _capturar("laboratorio")
	principal.actual._leer()
	await _espera(0.3)
	datos.oidos["cerco"] = 1
	datos.oidos["ruiz"] = 1
	for i in 6:
		var c: Papel = principal.actual._abierta
		c.hoja = i
		c.queue_redraw()
		await _espera(0.2)
		await _capturar("libreta_%d" % i)
	principal.actual._volver()
	principal.actual._opciones()
	await _espera(0.3)
	await _capturar("opciones")
	Botones.abrir(principal, Callable())
	await _espera(0.3)
	await _capturar("botones")
	(principal.get_child(-1) as Botones)._cerrar()
	datos.empezada = 1
	datos.avance = 1
	Guardado.agregar(datos, "t34_85m")
	datos.chatarra = 430
	datos.aleacion = 10
	datos.xp = 330
	principal.hangar()
	await _espera(0.6)
	await _capturar("taller_primera")
	principal.actual._senalar(0, 1)
	await _espera(0.4)
	await _capturar("taller_senala")
	principal.actual._comprar(0, 1)
	await _espera(0.4)
	await _capturar("taller_montada")
	principal.actual._ir("arbol")
	await _espera(0.4)
	await _capturar("arbol_antes")
	principal.actual._ir("misiones")
	await _espera(0.4)
	await _capturar("misiones")
	datos.avance = 2
	Guardado.agregar(datos, "brdm1")
	datos.estrena = "brdm1"
	datos.xp = 900
	datos.chatarra = 1300
	principal.hangar()
	await _espera(0.5)
	await _capturar("taller_estrena")
	for pais: String in ["Rusia", "China", "Latinoamérica"]:
		principal.actual._ir("arbol")
		principal.actual._izar(pais)
		await _espera(0.3)
		await _capturar("arbol_" + pais.left(2))
	principal.actual._izar("Estados Unidos")
	await _espera(0.4)
	await _capturar("arbol_compra")
	for id: String in ["m7", "m26"]:
		principal.actual._abrir(id)
		await _espera(0.4)
		await _capturar("taller_ajeno_" + id)
	principal.actual._levantar("m26")
	principal.actual._lado(true)
	datos.chatarra = 2000
	var ropa := ["ameba_1941", "invierno_1944", "merdc_1975", "tres_tonos", "digital_china", "brasil_dos", "alba", "selva_colombia"]
	for id: String in ["m8", "m18", "kv2", "isu122s", "gongchen", "is2", "su100", "cascavel"]:
		Guardado.agregar(datos, id)
		datos.garaje[id] = [2, 2, 2, 2]
		principal.actual._abrir(id)
		principal.actual._probar_pintura(ropa.pop_back())
		if id == "kv2":
			principal.actual._pintar(400)
		await _espera(0.6)
		await _capturar("pintado_" + id)
	print("CAMUFLAJES ", datos.pintas, " ", datos.camuflajes, " chatarra ", datos.chatarra)
	principal.actual._lado(false)
	await _espera(0.5)
	await _capturar("taller_m26")
	principal.actual._ir("misiones")
	await _espera(0.4)
	await _capturar("misiones_dos")
	principal.actual._ir("arbol")
	await _espera(0.4)
	await _capturar("arbol_despues")
	for gana: bool in [true, false]:
		var parte: Papel = preload("res://scripts/interfaz/parte.gd").new()
		parte.principal = principal
		parte.victoria = gana
		principal.mision = "mision_1" if gana else "prologo"
		parte.titulo = "TODAVÍA" if gana else "LA DOTACIÓN NO RESPONDE"
		parte.frase = "La doctora Kern está con ustedes y la escuadra ya tiene tres tanques."
		parte.pago = [640, 6, 412]
		parte.filas = [["retrato_nora", "Civiles a salvo", "43 de 43"], ["i_rastrero", "Rastreadores", "3712"], ["i_coloso", "Caudillos", "4"], ["libreta/dibujo", "Balizas de la libreta", "2 de 5"]]
		parte.letra_chica = "Calidad Alta · Tiempo 38:12 · Rastreadores 3712 · Caudillos 4\nMarea máxima 1300 · FPS medio 52 · peor cuadro 61 ms (a los 12:04) · lógica 4.1 ms · visión 0.4 ms\nProceso 9.1 ms · envío 3.2 ms · órdenes 412"
		datos.estrena = "m8" if gana else ""
		principal.add_child(parte)
		await _espera(0.3)
		await _capturar("parte_%d" % int(gana))
		parte.queue_free()
	principal.desplegar("prologo")
	await _espera(0.05)
	await _capturar("carga")
	await _espera(3.0)
	principal.menu()
	await _espera(0.4)
	await _capturar("portada_2")
	print("RESULTADO menús")

func _espera(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout

func _llevar(op: Node, donde: Vector2, mira: float) -> void:
	op.tanque.position = donde
	op.tanque.rumbo = mira
	op.tanque.torre = mira
	op.ojo = donde
	op.punteria = Vector2.from_angle(mira) * 420.0
	_soltar(op)
	op.mandos.mover = Vector2.ZERO

func _soltar(op: Node) -> void:
	op.mandos.apuntando = false
	op.mandos.fuego = false
	op.mandos.apuntar = Vector2.ZERO

# Apunta a un lugar relativo al tanque y dispara.
func _tirar(op: Node, hacia: Vector2) -> void:
	var maximo := float(op.tanque.v.alcance)
	op.mandos.apuntando = true
	op.mandos.fuego = true
	op.mandos.apuntar = hacia.normalized() * clampf((hacia.length() - op.MIRA_MINIMA) / (maximo - op.MIRA_MINIMA), 0.05, 1.0)

func _toque(dedo: int, donde: Vector2, baja: bool) -> void:
	var toque := InputEventScreenTouch.new()
	toque.index = dedo
	toque.position = donde
	toque.pressed = baja
	Input.parse_input_event(toque)

func _mover_dedo(dedo: int, donde: Vector2) -> void:
	var arrastre := InputEventScreenDrag.new()
	arrastre.index = dedo
	arrastre.position = donde
	Input.parse_input_event(arrastre)

func _dedo(donde: Vector2) -> void:
	for baja: bool in [true, false]:
		var toque := InputEventScreenTouch.new()
		toque.index = 3
		toque.position = donde
		toque.pressed = baja
		Input.parse_input_event(toque)

# Dos fotos a la vez comparten el dibujo: solo la última en terminar lo apaga.
var _tomando := 0

func op_actual() -> Node:
	return principal.actual

# --fotos=1930:860,2046:440 pone la cámara sobre esos metros del plano, uno tras otro.
func _lugares(op: Node) -> void:
	await _espera(2.0)
	op.escena = true
	for par: String in _dato("fotos", "").split(","):
		var p := par.split(":")
		op.camara = Vector2(float(p[0]), float(p[1])) * 25.6
		op.ojo = op.camara
		if _dato("lejos", "") != "":
			op.acerca = float(_dato("lejos", "1"))
			op.zoom = op.ZOOM_ESCENA * op.acerca
		if _hay("--de_dia"):
			op.atmosfera.noche = 0.0
			op.atmosfera.hora = 0.0
		await _espera(0.8)
		await _capturar("m%s_%s" % [p[0], p[1]])
	if _hay("--mapa"):
		op.escena = false
		op._ver_mapa()
		for z: float in [1.0, 2.0]:
			op.mapa._zoom_mapa = z
			await _espera(0.5)
			await _capturar("mapa_%d" % int(z))

func _capturar(nombre: String) -> void:
	_tomando += 1
	if _hay("--rapido"):
		# Solo se dibuja lo que se fotografía; la partida corre igual (pide --fixed-fps).
		RenderingServer.render_loop_enabled = true
		for i in 4:
			await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://pruebas/%02d_%s.jpg" % [_foto, nombre], 0.85)
	_foto += 1
	_tomando -= 1
	if _hay("--rapido") and _tomando == 0:
		RenderingServer.render_loop_enabled = false

var _calma := 0.0
var _vacio := [0.0, 0, Vector2.ZERO]

func _process(delta: float) -> void:
	_t += delta
	var op: Node = principal.actual
	if op == null or not op.has_method("resumen") or op.mision == null:
		return
	var m: Node = op.mision
	if op.terminado:
		set_process(false)
		if op.escuadra.size() > 1:
			print("ESCUADRA ", _parte(op))
			print("ESCUADRA reversa de los aliados: %d%% de lo que andan, seguida %.1f s" % [100 * _reversa[1] / maxi(1, _reversa[0]), _reversa[2]])
		print("RESULTADO avance=", principal.datos.avance, " chatarra=", principal.datos.chatarra, " x=", int(op.tanque.position.x), " vida=", int(op.tanque.integridad), " dano=", int(op.dano_total), " ", op.resumen().replace("\n", " · "))
		print("RESULTADO ", op.mision.parte().strip_edges())
		print("RESULTADO sin ver criaturas: %.1f s como mucho, a los %d s en %s" % _vacio)
		await _capturar("final")
		get_tree().quit()
		return
	for a: Node2D in op.aliados():
		_reversa[0] += 1 if absf(a.marcha) > 25.0 else 0
		_reversa[1] += 1 if a.marcha < -25.0 else 0
		_seguida[a] = _seguida.get(a, 0.0) + delta if a.marcha < -25.0 else 0.0
		_reversa[2] = maxf(_reversa[2], _seguida[a])
	var t: Node2D = op.tanque
	if op.eleccion != null:
		_mirada += delta
		if _mirada > 1.0:
			_mirada = -1e9
			_elegir(op)
		return
	if op.panel.visible:
		# Una pregunta del guion: se lee y se contesta la primera.
		_mirada += delta
		if _mirada > 1.0:
			_mirada = -1e9
			await _capturar("pregunta")
			_mirada = 0.0
			for hijo: Node in op.panel.find_children("*", "Button", true, false):
				if hijo is Button:
					hijo.pressed.emit()
					break
		return
	if op.leccion.activa:
		_calma = op.tiempo
		_ensenar(op)
		return
	# Cuánto se pasa sin ver a nadie, fuera de escenas y lecciones.
	if op.escena:
		_calma = op.tiempo
	var solo: float = op.tiempo - maxf(op.atmosfera.visto, _calma)
	if solo > _vacio[0]:
		_vacio = [solo, int(op.tiempo), t.position.round()]
	var ahora: String = m.orden
	# En la misión 2, --pueblo va por las casas a recoger gente en vez de por la autopista.
	if _hay("--pueblo") and ahora == "LLEGA AL PEAJE":
		if _vecinos == null:
			_vecinos = m._gente.lista.map(func(u: Dictionary) -> Vector2: return u.p)
			_vecinos.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
		while not _vecinos.is_empty() and t.position.distance_to(_vecinos[0]) < 150.0:
			_vecinos.pop_front()
		m.destino = _vecinos[0] if not _vecinos.is_empty() else m._p("barrera")
	# La cuenta atrás cambia cada segundo: es la misma orden.
	if ahora.get_slice(" ·", 0) != _antes.get_slice(" ·", 0):
		_antes = ahora
		print("PASO %s a los %d s" % [ahora, int(op.tiempo)])
	var dicho: String = op.tablero._radio.text
	if dicho != _dicho and op.tablero._radio.visible_ratio >= 1.0:
		_dicho = dicho
		_capturar("dice")
	if _hay("--saltar") and op.tablero._oido and op.tablero._resto > 0.35:
		for i in 2:
			_dedo(op.tablero._placa.get_global_rect().get_center())
	if m.get("_gente") != null and _retratos < 6 and op.tiempo > _posa:
		for u: Dictionary in m._gente.lista:
			if u.estado in [1, 2, 5] and u.p.distance_to(t.position) < 260.0:
				_retratos += 1
				_posa = op.tiempo + 0.8
				_capturar("gente")
				break
	if op.tiempo > _proxima:
		_proxima = op.tiempo + float(_dato("cada", "12"))
		var jefe: Dictionary = m.jefe()
		print("t=%d %s x=%d vida=%d dano=%d marea=%d bajas=%d ruido=%d colosos=%d activas=%d jefe=%d" % [int(op.tiempo), ahora, int(t.position.x), int(t.integridad), int(op.dano_total), op.marea.cantidad, op.muertes.rastrero, int(op.ruido), op.colosos.lista.size(), op.marea.activas(), int(float(jefe.get("parte", -0.01)) * 100.0)])
		_capturar("t%03d" % int(op.tiempo))
		if op.escuadra.size() > 1:
			print("  escuadra ", _parte(op))
			_turnar(op)
	if _t > _limite:
		print("LIMITE x=", int(t.position.x), " ", op.resumen())
		get_tree().quit()
	if ahora.begins_with("APAGA") and not op.motor_parado or ahora.begins_with("ENCIENDE") and op.motor_parado:
		op._llave()
	if op.escena:
		_soltar(op)
		op.mandos.mover = Vector2.ZERO
		return
	var meta: Vector2 = op.meta() - t.position
	var fijo: Vector2 = op.marca
	var freno := 60.0
	if ahora.begins_with("CIERR"):
		fijo = op.meta()
		freno = 540.0
	elif op.derribado() != null:
		meta = op.derribado().position - t.position
		freno = 150.0
	elif ahora.begins_with("DERRIB") and not op.colosos.lista.is_empty():
		meta = op.colosos.lista[0].p - t.position
		freno = 430.0
	elif ahora.begins_with("ABRA UNA") or ahora.begins_with("ROMPE"):
		freno = 400.0
		if ahora.begins_with("ABRA UNA"):
			fijo = op.meta()
	elif ahora.begins_with("DISPAR"):
		fijo = op.meta()
		freno = 99999.0
	elif ahora.begins_with("ESCOLT") and op.meta().distance_to(t.position) < 5000.0:
		freno = 330.0
	elif ahora.begins_with("DEFIEND") or ahora.begins_with("LIMPI") or ahora.begins_with("PROTEJA") or ahora.begins_with("MANTENGA"):
		freno = 260.0
	elif ahora.begins_with("AGUANT") or ahora.begins_with("MARQUE") or ahora.begins_with("APUNTA") or op.meta() == Vector2.ZERO:
		freno = 99999.0
	if ahora.begins_with("NO TOQUES"):
		_soltar(op)
		op.mandos.mover = Vector2.ZERO
		return
	var mando := Vector2.ZERO
	if meta.length() > freno:
		var guia: Array = op.guia.punto(170.0) if op.derribado() == null else []
		mando = ((guia[0] as Vector2) - t.position).normalized() if not guia.is_empty() else meta.normalized()
		_reloj += delta
		_rodeo -= delta
		if _reloj > 2.0:
			_reloj = 0.0
			if t.position.distance_to(_ancla) < 40.0:
				_rodeo = 1.4
				_vuelta = -_vuelta
				print("TRABADO en ", t.position.round(), " ", ahora, " guía ", op.guia.punto(170.0))
				print("  estorba ", _estorbos(op, t.position, t.radio))
			_ancla = t.position
		if _rodeo > 0.0:
			mando = mando.rotated(1.9 * _vuelta)
	elif ahora.begins_with("CIERR") or ahora.begins_with("DERRIB"):
		# Da vueltas alrededor sin quedarse quieto.
		mando = meta.orthogonal().normalized() * 0.9 * _vuelta
		_reloj += delta
		if _reloj > 2.0:
			_reloj = 0.0
			if t.position.distance_to(_ancla) < 60.0:
				_vuelta = -_vuelta
			_ancla = t.position
	op.mandos.mover = mando
	var blanco: Vector2 = op.marea.cercana(t.position + t.mira() * 260.0, 420.0)
	if fijo != Vector2.INF and fijo.distance_to(t.position) < 680.0 and (blanco == Vector2.INF or blanco.distance_to(t.position) > 170.0):
		blanco = fijo
	elif not op.colosos.lista.is_empty() and op.colosos.lista[0].p.distance_to(t.position) < 640.0:
		blanco = op.colosos.lista[0].p
	if ahora.begins_with("ABRA UNA") and fmod(op.tiempo, 12.0) > 7.0:
		blanco = op.meta()
	if blanco != Vector2.INF:
		_tirar(op, blanco - t.position)
	else:
		_soltar(op)
	if op.artilleria >= 38.0 and (op.marea.activas() > 260 or m.cerco) and blanco != Vector2.INF:
		op._pedir_artilleria((fijo if fijo != Vector2.INF else blanco) - t.position)

# Cada tanto prueba otra cosa: cambiar de vehículo y que uno caiga.
var _toca := 0

func _turnar(op: Node) -> void:
	_toca += 1
	match _toca % 7:
		5: op.cambiar(op.escuadra.size() - 2)
		6 when _hay("--caidas"): (op.tanque if _toca > 7 else op.aliados()[0]).integridad = 0.0

func _parte(op: Node) -> String:
	var lineas := []
	for t: Node2D in op.escuadra:
		lineas.append("%s%s vida=%d a %d%s" % ["* " if t == op.tanque else "", t.v.nombre, int(t.integridad), int(t.position.distance_to(op.tanque.position)), " CAÍDO" if t.caido else ""])
	return " | ".join(lineas)

# En el museo se lleva el vehículo que pidió la prueba.
func _elegir(op: Node) -> void:
	await _capturar("eleccion")
	if op.eleccion._fichas.has(Datos.VEHICULOS[int(_dato("vehiculo", "0"))]):
		op.eleccion._marcar(Datos.VEHICULOS[int(_dato("vehiculo", "0"))])
	_mirada = 0.0
	op.eleccion.confirmar()

# Mira la lección un momento y hace lo que pide.
var _mirada := 0.0
var _vista := ""

func _ensenar(op: Node) -> void:
	var cual: String = op.leccion._foco
	if cual != _vista:
		_vista = cual
		_mirada = 0.0
	_mirada += get_process_delta_time()
	if _mirada > 0.7 and _mirada < 1.7:
		_mirada = 2.0
		_capturar("leccion_" + cual)
	if _mirada < 2.4:
		return
	match cual:
		"mover":
			op.mandos.mover = Vector2.RIGHT
		"apuntar":
			_tirar(op, op.leccion._objetivo() - op.tanque.position)
			op.mandos.fuego = false
		"fuego":
			op.mandos.tiro = 0.5
		"artilleria":
			if op.artilleria >= op.RECARGA_ARTILLERIA:
				# Primero una salva mal tirada: la lección no debe darla por buena.
				op._pedir_artilleria(Vector2(-700.0, 0.0))
				print("LECCION salva lejos: ", "FALLA" if op.artilleria < op.RECARGA_ARTILLERIA else "bien")
				op._pedir_artilleria(op.leccion._objetivo() - op.tanque.position)
		"apagar", "encender":
			op._llave()
		_:
			op.leccion.cerrar()
