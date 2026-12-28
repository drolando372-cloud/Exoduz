# Prólogo: salir de la base aprendiendo una sola cosa cada vez.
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
	# Su guardia no sale hasta que Kern termina de explicarla.
	_grieta = op.especiales.filter(func(o: Dictionary) -> bool: return o.tipo == "grieta")[0]
	_grieta["guardia"] = true
	destino = _p("salida")
	_guion()

func _guion() -> void:
	op.escena = true
	await espera(1.4)
	await habla("¿Me escucha? Soy la doctora Elena Kern. Le hablo desde fuera de la zona, por una línea de antenas viejas.")
	await habla("Usted es del taller de la base, no un soldado. Pero ese tanque es lo único que todavía arranca ahí dentro.")
	await habla("Desde ahora, por radio, usted es Blindado Uno. Vamos a sacarlo de ahí.")
	op.escena = false
	orden = "SAL DE LA BASE"
	await leccion("mover", "EMPUJA LA PALANCA PARA CONDUCIR\nEl tanque va hacia donde la empujas")
	await hasta_x(1660.0)

	# Los instrumentos.
	op.escena = true
	await habla("Bien. Pare un momento y mire sus instrumentos.")
	await leccion("mapa", "ESTE ES TU MAPA\nTú eres la flecha blanca. La línea ámbar es el camino.\nTócalo cuando quieras para verlo entero.")
	await leccion("vida", "ESTE ES TU TANQUE\nAquí ves cuánto le queda. El costado que se pone rojo\nes por donde te están golpeando.")
	await leccion("botin", "LO QUE RECOGES\nArriba, chatarra. Abajo, aleación.\nCon ellas mejoras el tanque en el taller.")
	await leccion("orden", "LO QUE TOCA HACER\nSi te pierdes, léelo aquí y sigue la flecha ámbar.")
	op.escena = false
	orden = "SIGUE LAS HUELLAS"
	destino = _p("hueco")
	dice("¿Ve esas huellas de orugas? Son de la columna que entró el primer día. Por donde entraron se puede salir.")

	# El primer Rastrero.
	var donde := _p("hueco")
	var uno := soltar(donde, 1, op.marea.VAGA, 0.0)
	op.marea.meta[uno] = donde
	op.marea.brio[uno] = 0.0
	await hasta_x(donde.x - 640.0)
	await mirar(donde, Color(0.60, 0.62, 0.58, 0.10), 300.0, 2.4)
	await habla("Quieto. Ahí delante, junto al farol.")
	await habla("Parece una persona. No lo es.")
	await habla("Lo llamamos Rastrero. No tiene ojos, pero ya oyó su motor. Mírelo de frente y apunte.")
	await volver()
	orden = "APUNTA AL RASTRERO"
	await leccion("apuntar", "ARRASTRA HASTA APUNTARLE\nGira la torreta hacia el círculo.\nCuando lo tengas delante, la ametralladora dispara sola.", func() -> Vector2: return op.marea.centro[uno] if op.marea.vivos[uno] > 0 else Vector2.INF)
	op.marea.modo[uno] = op.marea.ATACA
	op.marea.brio[uno] = 0.6
	await hasta(caidos(uno), 25.0)
	await espera(0.8)
	if op.muertes.rastrero > 0:
		await leccion("bajas", "LO QUE HAS DERRIBADO\nCada criatura aparece aquí la primera vez que la matas")
	dice("Vienen más. Usted apunte; la ametralladora hace el resto.")
	orden = "AGUANTA"
	await espera(1.6)
	var varios := soltar(op.tanque.position + Vector2(760.0, -60.0), 9, op.marea.ATACA)
	await espera(3.0)
	var otros := soltar(op.tanque.position + Vector2(640.0, 330.0), 7, op.marea.ATACA)
	await hasta(func() -> bool: return op.marea.vivos[varios] + op.marea.vivos[otros] <= 0, 25.0)
	dice("Eso es. Siga las huellas.")
	orden = "SIGUE LAS HUELLAS"
	destino = _p("columna")

	# La columna destruida y el silencio.
	await hasta_x(4450.0)
	await mirar(Vector2(4660.0, 1650.0), Color(0.56, 0.60, 0.58, 0.26), 1500.0, 0.66)
	await habla("Esta era la columna. Lo mejor que tenía el ejército, y no duró una mañana.")
	await volver()
	# Aquí se aprende el motor: lo apaga quien juega y ve para qué sirve.
	dice("Pare aquí y apague el motor. Necesito que los oiga.")
	op.permite.motor = true
	orden = "APAGA EL MOTOR"
	await leccion("apagar", "TOCA MOTOR PARA APAGAR EL TANQUE\nSe apagan el motor y las luces: no te oyen, pero ves poco.\nNo puedes avanzar; sí girar la torreta y disparar.")
	await hasta(func() -> bool: return op.motor_parado)
	await espera(1.2)
	op.escena = true
	op.mandos.soltar()
	var norte := Vector2(op.tanque.position.x + 260.0, 760.0)
	var ronda := soltar(norte, 60, op.marea.VAGA, 210.0)
	op.marea.meta[ronda] = norte
	op.marea.brio[ronda] = 0.5
	op.marea.alertar(ronda, 0.2, 0.9)
	await espera(1.8)
	op.sonido("chasquidos", 2.0)
	await mirar(norte, Color(0.34, 0.50, 0.26, 0.40), 620.0)
	await habla("Mire al norte, entre la Neblina. Cada luz verde es uno de ellos, escuchando.")
	await habla("No ven. Lo buscan por el ruido: el motor, los disparos, todo los llama.")
	op.marea.alertar(ronda, 0.4, 1.4)
	await habla("Cuando lo oyen, usted oirá crecer un murmullo. Si crece, baje la marcha o prepárese.")
	op.marea.meta[ronda] = norte + Vector2(500.0, -900.0)
	op.marea.brio[ronda] = 1.7
	await habla("Con el motor apagado no lo encuentran. Se van.")
	await volver()
	orden = "ENCIENDE EL MOTOR"
	await leccion("encender", "TOCA OTRA VEZ PARA ENCENDERLO\nLa palanca no lo arranca. Tarda un segundo y hace ruido.")
	await hasta(func() -> bool: return not op.motor_parado)
	dice("Siga despacio. Delante hay una gasolinera.")
	dice("Recuerde ese botón. Apáguelo cuando necesite que lo pierdan.")
	orden = "LLEGA A LA GASOLINERA"
	destino = _p("gasolinera")
	await espera(4.0)
	op.marea.olvidar(ronda)

	# El cañón.
	var techo := _p("techo")
	await hasta_x(5250.0)
	var dormidos := soltar(techo, 46, op.marea.DUERME, 150.0)
	await hasta(func() -> bool: return op.tanque.position.distance_to(techo) < 720.0 or op.tanque.position.x > techo.x + 700.0)
	# Si ya los despertaste, no tiene sentido decir que duermen.
	if op.marea.vivos[dormidos] > 0 and op.marea.modo[dormidos] == op.marea.DUERME:
		await mirar(techo)
		await habla("Ahí tiene un grupo entero. Duermen amontonados bajo el techo.")
		await habla("Para esto es el cañón. Un buen disparo y no se levanta ninguno.")
		await volver()
	op.permite.canon = true
	op.apuntar_a(techo)
	orden = "DISPARA A LOS DORMIDOS"
	await leccion("fuego", "TOCA FUEGO PARA DISPARAR EL CAÑÓN\nEl proyectil cae donde está la mira")
	await espera(1.0)
	op.manadas.detectar(dormidos)
	await hasta(caidos(dormidos), 25.0)
	dice("Limpio. La chatarra se recoge sola; en el taller la convertirá en algo útil.")
	orden = "SIGUE LAS HUELLAS"
	destino = _p("bloqueo") + Vector2(-440.0, 0.0)

	# El muro, desde lejos.
	await hasta_x(7080.0)
	if op.bloqueo.vivo:
		await mirar(op.bloqueo.p)
		await habla("Cerraron la autopista con bloques de hormigón. El del centro está agrietado.")
		await habla("No hace falta acercarse. Dispárele desde aquí.")
		await volver()
		op.apuntar_a(op.bloqueo.p)
		op.marca = op.bloqueo.p
		orden = "ROMPE EL BLOQUE AGRIETADO"
		destino = op.bloqueo.p
		await hasta(func() -> bool: return not op.bloqueo.vivo)
		op.marca = Vector2.INF
		await espera(0.8)
		dice("Paso abierto.")
	orden = "CRUZA EL BLOQUEO"
	destino = _p("grieta")

	# La primera grieta.
	await hasta_x(7800.0)
	var grieta := _grieta
	if grieta.vivo:
		await mirar(grieta.p, Color(0.40, 0.62, 0.30, 0.16), 620.0, 1.35)
		await habla("Deténgase y mire bien. Eso que late es una grieta.")
		await habla("Es una herida en el suelo. Por ahí salen todos ellos, envueltos en Neblina.")
		await habla("Viven de su latido. Si la cierra, caen todos los que salieron de ella.")
		await volver()
		await habla("Tengo unos cañones viejos fuera de la zona. Usted marca el sitio y ellos disparan.")
		op.permite.artilleria = true
		orden = "CIERRA LA GRIETA"
		destino = grieta.p
		await leccion("artilleria", "MANTÉN SALVA Y ARRASTRA\nSuelta cuando el círculo esté encima de la grieta", func() -> Vector2: return grieta.p if grieta.vivo else Vector2.INF)
		op.manadas.sordas = false
		grieta.erase("guardia")
		dice("Va en camino. Remátela con el cañón y no deje que lo rodeen.")
		await hasta(sellada(1))
	await espera(3.0)
	await habla("¿Lo vio? Cayeron todos a la vez.")
	orden = "ENTRA EN EL TALLER"
	destino = _p("taller")
	dice("Entonces hay una salida. Ese círculo rojo es un taller de campaña: entre, ahí podrá respirar.")
	await hasta_cerca(_p("taller"), 250.0)
	op.escena = true
	op.mandos.soltar()
	op.apagar_motor(true)
	await habla("Llegó. Revise el tanque con calma. Lo que viene después es peor.")
	op.ganar()
