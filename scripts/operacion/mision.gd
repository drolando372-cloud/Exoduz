# Misión 1, Blindado Uno: qué toca hacer, quién habla y cuándo se detiene para enseñar.
extends Node

var op: Node
var paso := ""
# La horda del Cerco no para hasta que cierras su grieta.
var cerco := false
# Las oleadas empiezan cuando ya sabes defenderte.
var oleadas := false
var ensena := true
var roto := 0.0
var _reloj := 0.0
var _hecho := {}
var _grupo := -1

func _p(clave: String) -> Vector2:
	return op.mundo._v(op.mundo.datos.pasos[clave])

func _puesto() -> Vector2:
	return op.mundo._v(op.mundo.datos.puesto)

func empezar(desde_puesto: bool) -> void:
	ensena = int(op.principal.datos.tutorial) == 1 and not desde_puesto
	if desde_puesto:
		oleadas = true
		_hecho["contacto"] = true
		_entrar("salida_puesto")
	else:
		_entrar("rampa")

func _una(clave: String) -> bool:
	if _hecho.has(clave):
		return false
	_hecho[clave] = true
	return true

func _dice(mensaje: String, quien: String = "kern") -> void:
	op.tablero.radio(mensaje, quien)
	op.sonido("radio")

func _leccion(foco: String, orden: String) -> void:
	if ensena:
		op.leccion.mostrar(foco, orden)

func objetivo() -> String:
	match paso:
		"rampa":
			return "SAL DE LA BASE"
		"autopista", "contacto":
			return "SIGUE LAS LUCES ROJAS"
		"silencio":
			return "SUELTA LA PALANCA Y ESCUCHA" if _hecho.has("callar") else "SIGUE LAS LUCES ROJAS"
		"gasolinera":
			return "LIMPIA LA GASOLINERA"
		"bloqueo":
			return "ROMPE EL BLOQUEO"
		"deposito":
			return "RODEA EL PUENTE CAÍDO"
		"campamento":
			return "CIERRA LA GRIETA DEL CAMPAMENTO"
		"recta":
			return "DERRIBA AL COLOSO" if _hecho.has("coloso") else "SIGUE LAS LUCES ROJAS"
		"taller":
			return "REPARA EN EL TALLER"
		"puesto":
			return "LLEGA AL PUESTO DE CONTROL"
		"salida_puesto":
			return "ENTRA EN EL CERCO"
		"cerco":
			return "ROMPE EL CERCO · %d %%" % int(roto * 100.0)
	return ""

func meta() -> Vector2:
	match paso:
		"rampa":
			return _p("salida")
		"autopista", "contacto":
			return _p("contacto")
		"silencio":
			return _p("silencio")
		"gasolinera", "bloqueo", "deposito", "recta":
			return _p(paso)
		"campamento":
			return op.mundo._v(op.mundo.datos.grietas[0])
		"taller":
			return op.mundo._v(op.mundo.datos.estacion) + Vector2(60, 130)
		"puesto":
			return _puesto() + Vector2(-60, 165)
		"salida_puesto":
			return _p("cerco")
	return op.mundo._v(op.mundo.datos.grietas[1])

func _entrar(nuevo: String) -> void:
	paso = nuevo
	_reloj = 0.0
	match nuevo:
		"rampa":
			_dice("Soy la doctora Kern. Si ese monumento anda, sáquelo de ahí.")
			_leccion("mover", "EMPUJA LA PALANCA PARA CONDUCIR")
		"autopista":
			_dice("Siga las luces rojas. Quien las puso sabía el camino.")
		"gasolinera":
			op.tablero.anunciar("TE ESPERAN DORMIDOS")
		"deposito":
			_dice("El puente cayó sobre la vía. Rodéelo por el depósito.")
		"campamento":
			oleadas = true
			_dice("Hay luz al sur, en el campamento. No es de los nuestros.")
		"recta":
			_dice("Cerrada. Dos kilómetros de recta. No se detenga.")
		"taller":
			_dice("Una cruz ámbar: ahí pueden repararlo. Hace ruido.")
		"puesto":
			_dice("Ya casi. El puesto está al final de la recta.")
		"salida_puesto":
			_dice("Al otro lado del puesto termina la zona. Algo tapa la salida.")

# Suelta unos pocos Huecos en un lugar.
func _soltar(donde: Vector2, cuantos: int, como: int) -> int:
	var g: int = op.marea.nueva_manada(como, op.tanque.position, 0.9)
	for i in cuantos:
		op.marea.nacer(donde + Vector2.from_angle(randf() * TAU) * randf() * (20.0 + cuantos * 5.0), op.manadas.VIDA, g)
	return g

func avanzar(delta: float) -> void:
	_reloj += delta
	var tanque: Vector2 = op.tanque.position
	match paso:
		"rampa":
			if tanque.x > 1560.0:
				_entrar("autopista")
		"autopista":
			if tanque.x > 2260.0:
				_entrar("contacto")
				_grupo = _soltar(Vector2(tanque.x + 640.0, op.mundo.centro - 60.0), 1, op.marea.ATACA)
				_dice("Parece una persona. No lo es.")
		"contacto":
			if _reloj > 0.9 and _una("apuntar"):
				_leccion("apuntar", "ARRASTRA AQUÍ PARA APUNTAR\nLa ametralladora dispara sola")
			if _hecho.has("apuntar") and op.marea.vivos[_grupo] <= 0 and _una("otros"):
				_reloj = 1.0
				_grupo = _soltar(Vector2(tanque.x + 760.0, op.mundo.centro + 40.0), 6, op.marea.ATACA)
			elif _hecho.has("otros") and _reloj > 2.0 and (op.marea.vivos[_grupo] <= 0 or _reloj > 16.0):
				_entrar("silencio")
		"silencio":
			if tanque.x > 3500.0 and _una("callar"):
				_reloj = 0.0
				_dice("Apague todo un momento. ¿Ve esas luces verdes? Lo están oyendo.")
				_soltar(Vector2(tanque.x + 420.0, op.mundo.limite.x + 260.0), 46, op.marea.VAGA)
			if _hecho.has("callar"):
				_reloj = _reloj if op.mandos.mover == Vector2.ZERO and absf(op.tanque.marcha) < 20.0 else minf(_reloj, 1.0)
				if _reloj > 3.4 or tanque.x > 4300.0:
					_entrar("gasolinera")
		"gasolinera":
			var techo := Vector2(4960, 830)
			if tanque.distance_to(techo) < 760.0 and _una("dormidos"):
				_dice("Están dormidos. Un disparo los despierta, así que haga que cuente.")
				op.punteria = (techo - tanque).limit_length(float(op.tanque.v.alcance))
				op.sin_apuntar = 0.0
				_leccion("fuego", "TOCA FUEGO\nEl proyectil cae donde está la mira")
			if tanque.x > 5650.0 or (_hecho.has("dormidos") and _reloj > 4.0 and op.marea.cercana(techo, 420.0) == Vector2.INF):
				_entrar("bloqueo")
		"bloqueo":
			if tanque.x > 5500.0 and _una("muro"):
				_dice("Esa barrera no aguanta otro golpe.")
			if op.bloqueo.is_empty() or not op.bloqueo.vivo:
				_entrar("deposito")
		"deposito":
			if tanque.x > 6900.0 and _una("callados"):
				_dice("Duermen entre los contenedores. Despacio, o que valga el disparo.")
			if tanque.x > 8150.0:
				_entrar("campamento")
		"campamento":
			var lejos := tanque.distance_to(meta())
			if lejos < 1250.0 and _una("grieta"):
				_dice("Eso es una grieta. Ciérrela y caerá todo lo que salió de ella.")
				if op.artilleria >= op.RECARGA_ARTILLERIA:
					_leccion("artilleria", "MANTÉN Y ARRASTRA\nLa salva cae donde sueltas")
			if op.grietas(1).is_empty():
				_entrar("recta")
		"recta":
			if tanque.x > 11900.0 and _una("coloso"):
				_reloj = 0.0
				op.manadas.calmar()
				_grupo = _soltar(Vector2(tanque.x + 1050.0, op.mundo.limite.x + 200.0), 70, op.marea.ATACA)
				op.marea.raiz[_grupo] = int(op.grietas(2)[0].clave)
				op.colosos.nacer(Vector2(tanque.x + 1000.0, op.mundo.centro - 120.0), 900.0, _grupo)
				op.sonido("rugido", 2.0, 0.8)
				op.tablero.anunciar("UN COLOSO")
				_dice("Ese es grande. Cuando se encienda entero, apártese: embiste recto.")
			if (_hecho.has("coloso") and _reloj > 2.0 and op.colosos.lista.is_empty()) or tanque.x > 13700.0:
				_entrar("taller")
		"taller":
			if tanque.distance_to(meta()) < 300.0 and _una("en_taller"):
				_reloj = 0.0
			if tanque.x > 15400.0 or (_hecho.has("en_taller") and (_reloj > 9.0 or op.tanque.integridad > op.tanque.maxima * 0.97) and _reloj > 2.0):
				_entrar("puesto")
		"puesto":
			if tanque.distance_to(_puesto()) < 330.0:
				paso = "asegurado"
				op.asegurar()
				_dice("Aquí Control. ¿Quién autorizó ese tanque?", "control")
		"salida_puesto":
			if tanque.x > 16680.0:
				_entrar("cerco")
				cerco = true
				_dice("Eso… no estaba ahí ayer.", "control")
				op.tablero.anunciar("PODER %d DE 140" % Piezas.poder(op.tanque.v.piezas))
				op.sonido("aullido", 2.0, 0.8)
		"cerco":
			var viva: Array = op.grietas(2)
			if viva.is_empty():
				paso = "final"
				cerco = false
				oleadas = false
				roto = 1.0
				_reloj = 0.0
				op.marea.apagar(op.tanque.position, 9000.0, -1)
			else:
				roto = clampf(1.0 - float(viva[0].vida) / float(viva[0].total), 0.0, 1.0)
		"final":
			if _reloj > 4.0:
				op.ganar()

# Tras asegurar el puesto y decidir seguir.
func seguir() -> void:
	_entrar("salida_puesto")
