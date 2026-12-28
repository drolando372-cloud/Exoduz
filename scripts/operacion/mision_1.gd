# Misión 1, Blindado Uno: del taller al puesto de control, y el Cerco que tapa la salida.
extends "res://scripts/operacion/mision.gd"

# El Cerco se conoce con un solo tanque, quizá sin mejoras: esa vez tiene menos vida.
const CERCO_PRIMERA_VEZ := 0.6

var _fase := 3
var _boca := {}

func empezar(desde_puesto: bool) -> void:
	guardia = [150, 90]
	dureza = 0.6
	for o: Dictionary in op.especiales:
		if o.has("dormida"):
			_boca = o
	_medir_cerco()
	if desde_puesto:
		con_colosos = true
		_hecho["coloso"] = true
		destino = _p("cerco")
		_salida()
	else:
		destino = _p("deposito")
		_guion()

func _medir_cerco() -> void:
	if not Misiones.superada(op.principal.datos, op.principal.mision):
		_boca.total = float(_boca.total) * CERCO_PRIMERA_VEZ
		_boca.vida = _boca.total

func jefe() -> Dictionary:
	if cerco and _boca.vivo:
		return {"nombre": "EL CERCO", "parte": float(_boca.vida) / float(_boca.total), "cortes": [1.0 / 3.0, 2.0 / 3.0]}
	return super()

func _guion() -> void:
	op.escena = true
	await espera(1.2)
	await habla("Bien montado. Con esa pieza ya tiene una oportunidad, Blindado Uno.")
	await habla("El plan es sencillo: siga la autopista hasta el puesto de control. Detrás está la salida de la zona.")
	op.escena = false
	await ensenar_ordenes()
	orden = "SIGUE LAS HUELLAS"
	await hasta_x(3100.0)
	orden = "RODEA EL PUENTE CAÍDO"
	dice("El puente cayó sobre la vía. La columna dio la vuelta por el depósito. Haga lo mismo.")
	await hasta(func() -> bool: return op.tanque.position.x > 3560.0 and op.tanque.position.y < 1320.0 or op.tanque.position.x > 4500.0)
	op.tablero.cambiar_tema()
	if op.tanque.position.x < 4500.0:
		dice("Duermen entre los contenedores. Pase despacio, o haga que el disparo valga la pena.")
	await hasta_x(5050.0)
	oleadas = true
	orden = "CIERRA LA GRIETA DEL CAMPAMENTO"
	destino = op.mundo._v(op.mundo.datos.grietas[0])
	if not sellada(1).call():
		dice("El ejército acampó al sur de la vía y aguantó cuatro días. Ahora hay una grieta entre las carpas.")
		dice("Mientras siga abierta no dejarán de salir. Ciérrela.")
	await hasta(sellada(1))
	op.tablero.cambiar_tema()
	oleadas = false
	op.manadas.calmar()
	orden = "VUELVE A LA AUTOPISTA"
	destino = _p("recta")
	await espera(3.0)
	dice("Cerrada. Vuelva a la vía. Queda una recta larga hasta el puesto.")
	emboscada = 0.6

	# El Coloso.
	await hasta_x(9280.0)
	emboscada = 0.0
	var donde := _p("coloso")
	var detras := donde + Vector2(300.0, 60.0)
	var suyos := soltar(detras, 60, op.marea.VAGA)
	op.marea.meta[suyos] = detras
	op.marea.raiz[suyos] = int(_boca.clave)
	op.colosos.nacer(donde, 900.0, suyos)
	op.colosos.lista[-1].g = PI
	op.manadas.sordas = true
	await mirar(donde, Color(0.44, 0.52, 0.40, 0.30), 620.0, 1.5)
	op.sonido("rugido", 1.0, 0.75)
	await habla("No se mueva. Ese no es un Rastrero.")
	await habla("Es un Coloso, el pastor de la manada. Los demás van donde él va.")
	await habla("Cuando se encienda entero, embiste en línea recta. Apártese y dispárele por el costado.")
	await volver()
	op.manadas.sordas = false
	op.manadas.detectar(suyos)
	_hecho["coloso"] = true
	con_colosos = true
	orden = "DERRIBA AL COLOSO"
	destino = donde
	await hasta(func() -> bool: return op.colosos.lista.is_empty())
	dice("Cayó. Sin él, los demás se quedan un momento sin saber qué hacer.")
	oleadas = true
	op.manadas.reloj = 14.0
	emboscada = 0.6
	orden = "LLEGA AL PUESTO DE CONTROL"
	destino = op.mundo.puesto + Vector2(-60.0, 165.0)
	await hasta(func() -> bool: return op.tanque.position.distance_to(op.mundo.puesto) < 340.0)
	oleadas = false
	op.asegurar()
	op.tablero.cambiar_tema()
	dice("Aquí Control. ¿Quién autorizó ese tanque?", "control")

func tras_puesto() -> void:
	dice("Se autorizaron solos, coronel Voss. Son los mecánicos de la base.")
	dice("Entiendo. La salida está a dos kilómetros. Continúe.", "control")
	_salida()

# Del puesto a la salida. Si caes, vuelves a empezar desde aquí.
func _salida() -> void:
	oleadas = false
	dureza = 0.75
	orden = "SAL DE LA ZONA"
	# Antes del Cerco, silencio: a la pelea grande se llega entero.
	emboscada = 0.0
	destino = _p("cerco")
	await hasta_x(13300.0)
	dice("Aquí se amontonaron los que huían. Ninguno pasó.")
	await hasta_x(14050.0)
	op.sacudida = 5.0
	op.sonido("desgarro", -14.0, 0.7)
	dice("¿Siente eso? Está temblando el suelo.")
	# No es otro tema: el temblor es el aviso de lo que viene.
	await hasta(func() -> bool: return op.tanque.position.x > 14640.0)

	# La autopista se abre delante de ti, pero no antes de que termine el aviso.
	op.escena = true
	op.mandos.soltar()
	op.acerca = 0.9
	op.camara = _boca.p
	op.alumbrado = {"p": _boca.p, "c": Color(0.60, 0.62, 0.52, 0.45), "r": 700.0}
	op.sacudida = 5.0
	await hasta(func() -> bool: return not op.tablero.hablando(), 5.0)
	op.sonido("desgarro", 3.0)
	await op.abrir_grieta(_boca, 3.6)
	op.alumbrado = {}
	op.sonido("aullido", 2.0, 0.8)
	op.tablero.anunciar("EL CERCO")
	await habla("Eso… no estaba ahí ayer.", "control")
	await habla("¡Se abrió la autopista entera! Ciérrela o no sale nadie de aquí.")
	op.camara = Vector2.INF
	await espera(0.7)
	op.escena = false
	cerco = true
	dureza = 0.7
	_boca["suelo"] = float(_boca.total) * 2.0 / 3.0
	orden = "CIERRA EL CERCO"
	destino = _boca.p
	await hasta(sellada(2))
	op.tablero.cambiar_tema()
	cerco = false
	con_colosos = false
	orden = ""
	# La onda los va tumbando según pasa; lo que quede fuera cae al final.
	await espera(4.5)
	op.marea.apagar(op.tanque.position, 9000.0, -1)
	op.colosos.apagar(op.tanque.position, 9000.0, -1, true)
	await habla("Se cerró. No puedo creerlo, se cerró.")
	await habla("La salida está libre, Blindado Uno. Sáquelos de ahí.")
	op.ganar()

# El Cerco se resiste por tercios: en cada uno se encoge, da un respiro y vuelve con más.
var _aguanta := 0.0

func avanzar(delta: float) -> void:
	if not cerco or not _boca.vivo:
		return
	var total := float(_boca.total)
	if _aguanta > 0.0:
		_aguanta -= delta
		if _aguanta <= 0.0:
			_fase -= 1
			_boca["suelo"] = total * (_fase - 1) / 3.0 if _fase > 1 else -INF
		return
	if _fase <= 1 or float(_boca.vida) > float(_boca.suelo) + 1.0:
		return
	_aguanta = 5.0
	op.sacudida = 16.0
	op.sonido("rugido", 3.0, 0.55)
	op.atmosfera.destello(_boca.p, 1100.0, Color(0.42, 1.0, 0.10, 0.55), 1.1)
	op.ondas.append({"p": _boca.p, "r": 60.0, "tope": 900.0, "clave": -99})
	op.estallido.soltar_onda(_boca.p, 900.0, 0.0)
	for g in op.marea.MANADAS:
		if op.marea.vivos[g] > 0:
			op.marea.alertar(g, 1.2, 2.6)
	op.manadas._goteo = 5.0
	op.aliviar(0.2)
	op.colosos.nacer(_boca.p + Vector2(-60.0, 250.0), 700.0)
	dice("¡Le duele! Se está encogiendo. No pare." if _fase == 3 else "Ya casi. Un esfuerzo más, Blindado Uno.")
