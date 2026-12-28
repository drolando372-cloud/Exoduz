# Prólogo en Fort Irwin: del museo al taller de la base, aprendiendo una sola cosa cada vez.
extends "res://scripts/operacion/mision.gd"

var _grieta := {}

func empezar(_desde_puesto: bool) -> void:
	ensena = int(op.principal.datos.tutorial) == 1
	guardia = [60, 40]
	dureza = 0.35
	piso = 0.3
	op.permite.canon = false
	op.permite.artilleria = false
	op.permite.motor = false
	op.manadas.sordas = true
	# Hasta el primer combate solo se adivinan: siluetas que cruzan al fondo.
	goteo = 3
	# Su guardia no sale hasta que Nora termina de explicar la SALVA.
	_grieta = op.especiales.filter(func(o: Dictionary) -> bool: return o.tipo == "grieta")[0]
	_grieta["guardia"] = true
	destino = _p("fila")
	_guion()

func trecho() -> float:
	return 0.05

func _guion() -> void:
	op.escena = true
	op.sonido("arranque")
	await espera(1.4)
	await habla("¡Arrancó! No me lo creo.", "wilk")
	await habla("Yo sí. Llevo veinte años diciéndolo.", "nora")
	op.escena = false
	orden = "SAL DEL MUSEO"
	await leccion("mover", "EMPUJA LA PALANCA PARA CONDUCIR\nEl tanque va hacia donde la empujas")
	await hasta(func() -> bool: return op.tanque.position.distance_to(op.mundo.inicio) > 620.0)

	# Los instrumentos.
	op.escena = true
	await habla("Mire sus instrumentos, hijo. Son pocos y no mienten.", "nora")
	await leccion("mapa", "ESTE ES TU MAPA\nTú eres la flecha negra. La línea roja es el camino.\nTócalo cuando quieras para verlo entero.")
	await leccion("vida", "ESTE ES TU TANQUE\nAquí ves cuánto le queda. El costado que se pone rojo\nes por donde te están golpeando.")
	await leccion("botin", "LO QUE RECOGES\nArriba, chatarra. Abajo, aleación.\nCon ellas mejoras el tanque en el taller.")
	await leccion("orden", "LO QUE TOCA HACER\nSi te pierdes, léelo aquí y sigue la flecha ámbar.")
	op.escena = false
	orden = "SIGUE EL CAMINO A LA BASE"
	await hasta_cerca(_p("fila"), 420.0)
	dice("Mira eso. Los mejores tanques del mundo, y parecen de juguete.", "acosta")
	destino = _p("farol")

	# El primer Rastrero.
	goteo = 0
	var donde := _p("farol")
	# Más lejos se perdería en la niebla antes de que llegaras.
	await hasta(func() -> bool: return op.tanque.position.distance_to(donde) < 1900.0)
	var uno := soltar(donde, 1, op.marea.VAGA, 0.0)
	op.marea.meta[uno] = donde
	op.marea.brio[uno] = 0.0
	await hasta_cerca(donde, 760.0)
	await mirar(donde, Color(0.60, 0.62, 0.58, 0.20), 300.0, 2.4)
	await habla("Hay un soldado ahí.", "mori")
	await habla("Eso no es un soldado.", "acosta")
	await volver()
	orden = "APÚNTALE"
	await leccion("apuntar", "ARRASTRA HASTA APUNTARLE\nGira la torreta hacia el círculo.\nCuando lo tengas delante, la ametralladora dispara sola.", func() -> Vector2: return op.marea.centro[uno] if op.marea.vivos[uno] > 0 else Vector2.INF)
	op.marea.modo[uno] = op.marea.ATACA
	op.marea.brio[uno] = 0.6
	await hasta(caidos(uno), 25.0)
	await espera(0.8)
	await habla("Se arrastra como un perro. Un rastrero.", "acosta")
	await habla("Rastrero. Lo anoto.", "mori")
	if op.muertes.rastrero > 0:
		await leccion("bajas", "LO QUE HAS DERRIBADO\nCada criatura que derribes se suma a su contador")
	orden = "AGUANTA"
	var varios := soltar(op.tanque.position + Vector2(-60.0, -760.0), 9, op.marea.ATACA)
	await espera(3.0)
	var otros := soltar(op.tanque.position + Vector2(-330.0, -640.0), 7, op.marea.ATACA)
	await hasta(func() -> bool: return op.marea.vivos[varios] + op.marea.vivos[otros] <= 0, 25.0)
	orden = "ENTRA EN LA BASE"
	goteo = 5
	destino = _p("silencio")

	# La horda cruza la base: aquí se aprende el motor.
	await hasta_cerca(destino, 260.0)
	goteo = 0
	op.mandos.soltar()
	# Cruza por la calle de delante, de derecha a izquierda.
	var cruce := _p("ronda")
	var ronda := soltar(cruce + Vector2(1150.0, 0.0), 60, op.marea.VAGA, 130.0)
	op.marea.meta[ronda] = cruce + Vector2(800.0, 0.0)
	op.marea.brio[ronda] = 0.5
	op.sonido("chasquidos", 2.0)
	await habla("Apaga el motor. Apágalo ya. Van hacia el ruido.", "mori")
	op.permite.motor = true
	orden = "APAGA EL MOTOR"
	await leccion("apagar", "TOCA MOTOR PARA APAGAR EL TANQUE\nSe apagan el motor y las luces: no te oyen, pero ves poco.\nNo puedes avanzar; sí girar la torreta y disparar.")
	await hasta(func() -> bool: return op.motor_parado)
	# La manada pasa por delante del tanque, y la cámara va con ella: los dos siempre a la vista.
	await mirar((op.tanque.position + cruce) * 0.5, Color(0.44, 0.52, 0.40, 0.40), 900.0, 1.0)
	op.marea.alertar(ronda, 0.4, 1.4)
	op.marea.meta[ronda] = cruce + Vector2(-1500.0, 0.0)
	op.marea.brio[ronda] = 4.0
	await hasta(func() -> bool: return op.marea.vivos[ronda] <= 0 or op.marea.centro[ronda].x < cruce.x - 250.0, 9.0)
	await habla("No nos vieron.", "wilk")
	await habla("No tienen con qué.", "mori")
	await volver()
	orden = "ENCIENDE EL MOTOR"
	await leccion("encender", "TOCA OTRA VEZ PARA ENCENDERLO\nLa palanca no lo arranca: solo este botón.")
	await hasta(func() -> bool: return not op.motor_parado and op._arranca <= 0.0)
	op.marea.olvidar(ronda)
	goteo = 5

	# El búnker: la puerta se abre a empujones, y dentro está lo que falta para el cañón.
	orden = "LLEGA AL BÚNKER"
	destino = _p("puerta")
	await hasta_cerca(destino, 900.0)
	dice("Lo de esos blindados es fogueo. La munición de verdad está en ese búnker.", "nora")
	await hasta_cerca(destino, 260.0)
	orden = "ATRAVIESA LA PUERTA Y CARGA"
	destino = _p("bunker")
	await hasta(func() -> bool: return op.tanque.position.distance_to(destino) < 150.0)
	op.sonido("recarga")
	op.permite.canon = true
	op.tablero.anunciar("CAÑÓN CARGADO")

	# El cañón.
	var techo := _p("dormidos")
	var dormidos := soltar(techo, 46, op.marea.DUERME, 150.0)
	orden = "SAL DEL BÚNKER"
	destino = techo
	await hasta(func() -> bool: return op.tanque.position.y < 20400.0 and op.tanque.position.distance_to(techo) < 1150.0)
	if op.marea.vivos[dormidos] > 0 and op.marea.modo[dormidos] == op.marea.DUERME:
		await mirar(techo)
		await habla("Con el cañón no hace falta puntería. Hace falta valor.", "nora")
		await volver()
	op.apuntar_a(techo)
	orden = "DISPARA A LOS DORMIDOS"
	await hasta(func() -> bool: return op.tanque.position.distance_to(techo) < 620.0 or op.marea.vivos[dormidos] <= 0)
	await leccion("fuego", "TOCA FUEGO PARA DISPARAR EL CAÑÓN\nEl proyectil cae donde está la mira")
	await espera(1.0)
	op.manadas.detectar(dormidos)
	await hasta(caidos(dormidos), 25.0)

	# La primera grieta.
	orden = "SIGUE HACIA EL PATIO"
	destino = _p("grieta")
	await hasta_cerca(_grieta.p, 1050.0)
	if _grieta.vivo:
		await mirar(_grieta.p, Color(0.40, 0.62, 0.30, 0.16), 620.0, 1.35)
		await habla("El suelo está latiendo.", "acosta")
		await habla("Tengo los obuses de las ceremonias. Dígame dónde.", "nora")
		await volver()
		op.permite.artilleria = true
		orden = "CIERRA LA GRIETA"
		await leccion("artilleria", "MANTÉN SALVA Y ARRASTRA\nSuelta cuando el círculo esté encima de la grieta", func() -> Vector2: return _grieta.p if _grieta.vivo else Vector2.INF)
		op.manadas.sordas = false
		_grieta.erase("guardia")
		await hasta(sellada(1))
	await espera(3.0)
	await habla("Cayeron todos. Cerraste eso y cayeron todos.", "mori")
	orden = "ENTRA EN EL TALLER"
	destino = _p("taller")
	await hasta_cerca(destino, 250.0)
	op.escena = true
	op.mandos.soltar()
	op.apagar_motor(true)
	await espera(1.2)
	op.ganar()
