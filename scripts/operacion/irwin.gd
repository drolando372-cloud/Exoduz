# Misión 1, Fort Irwin: del taller a las antenas por el campo muerto o por el cauce, y El Cerco en medio.
extends "res://scripts/operacion/mision_1.gd"

const RUTAS := {"norte": ["n1", "coloso_norte"], "sur": ["s1", "coloso_sur", "s2", "s3"]}
const NOMBRES := {"norte": "CRUZA EL CAMPO DE MANIOBRAS", "sur": "SIGUE EL CAUCE"}
# Lo recorrido, para que la horda crezca aunque aquí se avance hacia el oeste.
var _llevas := 0.05

func empezar(desde_puesto: bool) -> void:
	guardia = [150, 90]
	dureza = 0.6
	for o: Dictionary in op.especiales:
		if o.has("dormida"):
			_boca = o
	_medir_cerco()
	for o: Dictionary in op.mundo.objetos:
		if o.tipo == "bloque_roto":
			op.cerrar(o)
	if OS.get_cmdline_user_args().has("--recorrido"):
		_recorrer()
	elif desde_puesto:
		_ciudad()
	else:
		_guion()

func trecho() -> float:
	return _llevas

func _guion() -> void:
	op.escena = true
	await espera(1.0)
	await habla("Aquí Control. El ejercicio se suspende. ¿Quién mueve ese tanque?", "control")
	await habla("Alguien que sí arranca, coronel.", "nora")
	op.escena = false
	await ensenar_ordenes()
	orden = "SAL DEL CUARTEL"
	# Dos salidas: la flecha señala el norte hasta que tomas la otra.
	destino = _p("sur" if OS.get_cmdline_user_args().has("--sur") else "norte")
	await espera(5.0)
	dice("A quien me oiga: apaguen los motores. Estoy en las antenas de Goldstone. Sé qué fue ese ruido.")
	dice("Blindado Uno, ignore esa transmisión. La salida está al sur.", "control")
	dice("¿Y por qué no quiere que la oigamos?", "wilk")
	orden = "BUSCA LAS ANTENAS: NORTE O SUR"
	await hasta(func() -> bool: return op.tanque.position.y < 16700.0 or op.tanque.position.y > 23900.0 or op.tanque.position.distance_to(_p("sur")) < 420.0)
	var cual := "norte" if op.tanque.position.y < 20000.0 else "sur"
	oleadas = true
	emboscada = 0.6
	orden = NOMBRES[cual]
	for clave: String in RUTAS[cual]:
		destino = _p(clave)
		if clave.begins_with("coloso"):
			await _coloso(destino)
			orden = NOMBRES[cual]
		else:
			await hasta(func() -> bool: return op.tanque.position.distance_to(destino) < 700.0 or op.tanque.position.distance_to(op.mundo.puesto) < 1500.0)
		_llevas += 0.12
	orden = "LLEGA A LA CIUDAD FALSA"
	destino = op.mundo.puesto
	await hasta_cerca(destino, 340.0)
	oleadas = false
	op.asegurar()

func _coloso(donde: Vector2) -> void:
	await hasta(func() -> bool: return op.tanque.position.distance_to(donde) < 1150.0 or op.tanque.position.distance_to(op.mundo.puesto) < 1500.0)
	if op.tanque.position.distance_to(donde) > 1200.0:
		return
	oleadas = false
	emboscada = 0.0
	op.manadas.calmar()
	var detras: Vector2 = donde + (donde - op.tanque.position).normalized() * 260.0
	var suyos := soltar(detras, 60, op.marea.VAGA)
	op.marea.meta[suyos] = detras
	op.colosos.nacer(donde, 900.0, suyos)
	op.colosos.lista[-1].g = (op.tanque.position - donde).angle()
	op.manadas.sordas = true
	await mirar(donde, Color(0.44, 0.52, 0.40, 0.30), 620.0, 1.5)
	op.sonido("rugido", 1.0, 0.75)
	await habla("Los demás lo siguen. Ese es el que manda.", "acosta")
	await habla("Entonces péguele al que manda. Por el costado.", "nora")
	await volver()
	op.manadas.sordas = false
	op.manadas.detectar(suyos)
	_hecho["coloso"] = true
	con_colosos = true
	orden = "DERRIBA AL COLOSO"
	await hasta(func() -> bool: return op.colosos.lista.is_empty())
	oleadas = true
	emboscada = 0.6
	op.manadas.reloj = 14.0

func tras_puesto() -> void:
	_ciudad()

func _ciudad() -> void:
	oleadas = false
	# Antes del Cerco, silencio: a la pelea grande se llega entero.
	emboscada = 0.0
	_hecho["coloso"] = true
	con_colosos = true
	_llevas = 0.6
	dureza = 0.75
	orden = "CRUZA LA CIUDAD FALSA"
	destino = _p("avenida")
	await hasta(func() -> bool: return op.tanque.position.x < 28200.0)
	dice("Casas sin nadie, tiendas pintadas. Aquí ensayamos la guerra ayer.", "mori")
	await hasta(func() -> bool: return op.tanque.position.x < 24000.0)
	op.sacudida = 5.0
	op.sonido("desgarro", -14.0, 0.7)
	op.tablero.cambiar_tema()
	dice("Eso no es el motor.", "wilk")
	await hasta(func() -> bool: return op.tanque.position.x < 23100.0)

	# La avenida se abre delante de ti, pero no antes de que termine el aviso.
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
	await habla("¡Está debajo de ustedes! ¡No dejen que se abra del todo!")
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
	await espera(4.5)
	op.marea.apagar(op.tanque.position, 9000.0, -1)
	op.colosos.apagar(op.tanque.position, 9000.0, -1, true)
	# La onda tumba también los bloques de la salida del oeste.
	for o: Dictionary in op.mundo.objetos:
		if o.tipo == "bloque_roto" and o.vivo:
			op._derribar(o)
	goteo = 9
	orden = "LLEGA A LAS ANTENAS"
	destino = _p("antenas")
	await hasta_cerca(destino, 900.0)
	dice("Yo ayudé a construir la máquina que hizo ese ruido. Creí que nadie iba a contestar.")
	await hasta_cerca(destino, 330.0)
	orden = ""
	await mirar(Vector2(14150.0, 10150.0), Color(0.62, 0.66, 0.60, 0.30), 420.0, 1.5)
	await espera(1.6)
	await habla("Doctora, ¿es una invasión?", "mori")
	# El plato de 70 metros, entero. La cámara va a su lado: encima, el techo se volvería transparente.
	op.acerca = 0.5
	op.camara = Vector2(13050.0, 8100.0)
	op.alumbrado = {"p": Vector2(12000.0, 8100.0), "c": Color(0.62, 0.66, 0.68, 0.6), "r": 2600.0}
	await espera(1.0)
	await habla("No. Es una respuesta.")
	op.ganar()

# Solo para las pruebas: todas las zonas, de punta a punta.
func _recorrer() -> void:
	for o: Dictionary in op.mundo.objetos:
		if o.tipo == "bloque_roto" and o.vivo:
			op._derribar(o)
	for clave: String in ["norte", "n1", "n2", "desde_puesto", "s3", "s2", "s1", "sur", "s1", "s2", "s3", "desde_puesto", "avenida", "oeste", "antenas"]:
		orden = "LLEGA: " + clave.to_upper()
		destino = _p(clave)
		await hasta_cerca(destino, 420.0)
	print("RESULTADO recorrido a los %d s" % int(op.tiempo))
	get_tree().quit()
