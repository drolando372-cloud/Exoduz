# Operación en el Corredor: ritmo, combate y botín.
extends Node2D

const Mundo := preload("res://scripts/operacion/mundo.gd")
const Leccion := preload("res://scripts/interfaz/leccion.gd")
const Marea := preload("res://scripts/operacion/marea.gd")
const Tanque := preload("res://scripts/operacion/tanque.gd")
const Colosos := preload("res://scripts/operacion/colosos.gd")
const Particulas := preload("res://scripts/operacion/particulas.gd")
const Atmosfera := preload("res://scripts/operacion/atmosfera.gd")
const Rendimiento := preload("res://scripts/nucleo/rendimiento.gd")
const Manadas := preload("res://scripts/operacion/manadas.gd")
const Mandos := preload("res://scripts/interfaz/mandos.gd")
const Tablero := preload("res://scripts/interfaz/tablero.gd")
const Mapa := preload("res://scripts/interfaz/mapa.gd")
const Guia := preload("res://scripts/operacion/guia.gd")
const Brillos := preload("res://scripts/operacion/brillos.gd")
# Cámara alta: caben tres vehículos y los edificios enteros. Se aleja más con la horda.
const ZOOM_CERCA := 0.50
const ZOOM_LEJOS := 0.42
# Las escenas guiadas sí se acercan a lo que cuentan.
const ZOOM_ESCENA := 0.75
const LATON := Color(0.80, 0.62, 0.30)
const MIRA_MINIMA := 170.0
const LUZ_FUEGO := Color(1.0, 0.60, 0.30, 0.85)
const RECARGA_ARTILLERIA := 38.0
const FUEGO := Color(1.0, 0.6, 0.25, 0.9)

var principal: Node
var mundo: Node2D
var marea: MultiMeshInstance2D
var tanque: Node2D
var colosos: Node2D
var manadas: Node
var atmosfera: Node
var humo: Node2D
var fuego: Node2D
var restos: Node2D
var rendimiento: Node
var mandos: Control
var tablero: Control
var mapa: Control
var guia: RefCounted
# Momento en que se encendió la luz del puesto; negativo si sigue a oscuras.
var encendido := -1.0
var _abrir := 0.0
var mision: Node
var leccion: Control
# La barrera agrietada que cierra la autopista.
var bloqueo := {}
var muertes := {"rastrero": 0, "coloso": 0}
# Daño recibido por cada lado del casco: frente, derecha, atrás e izquierda.
var lados := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _corazon := 0.0
var _blanco := false
var _enojo := 0.0
var _golpe_visto := 0.0
var _lista_desde := 9.0
var panel: PanelContainer
var herida: ColorRect
var avisos: Node2D
var capa_avisos: CanvasLayer
var _savia: Node2D
var ojo := Vector2.ZERO
var temblor := Vector2.ZERO
var zoom := ZOOM_CERCA
# Cuánto se agrandan miras y letreros para medir lo mismo en pantalla con la cámara lejos.
var trazo := 1.0
var vista := Rect2()
var incendios: Array[Dictionary] = []
# Del tanque al punto donde caerá el proyectil.
var punteria := Vector2(420.0, 0.0)
# Blanco que FUEGO eligió para este disparo; no cambia hasta que sale el proyectil.
var fijado := Vector2.INF
var espera_tiro := 0.0
var especiales: Array[Dictionary] = []
var sin_apuntar := 9.0
var espesor := 1.0
var ojos: Array[Dictionary] = []
var ondas: Array[Dictionary] = []

# Avanza el guion: solo suena mientras el juego corre, así las pausas no lo adelantan.
signal cuadro(delta: float)
# Escena guiada: el tanque espera y nadie te hiere.
var escena := false
var camara := Vector2.INF
var alumbrado := {}
# Cuánto se acerca la cámara en una escena.
var acerca := 1.08
var _alumbra := 0.0
# Lo que ya aprendiste a usar.
var permite := {"canon": true, "artilleria": true, "motor": true}
# Un punto que el guion quiere que mires.
var marca := Vector2.INF
var motor_parado := false
var tiempo := 0.0
var ruido := 0.0
# Ruidos con lugar: es lo que oyen las criaturas con cabeza. {p, fuerza, t, n}
var ruidos: Array[Dictionary] = []
var _cuenta_ruidos := 0
var _ronroneo := 0.0
# El motor lo apagó el jugador, no el guion: al mover la palanca vuelve a arrancar.
var _a_oscuras := false
var _arranca := 0.0
# Con decimales: en una misión repetida la chatarra rinde menos.
var botin := {"chatarra": 0.0, "aleacion": 0}
var rinde := 1.0
var asegurado := {"chatarra": 0, "aleacion": 0}
var proyectiles: Array[Dictionary] = []
var obuses: Array[Dictionary] = []
var ametralla := 0.0
var mordida := 0.0
var avisos_dados := {}
var ultima_huella := Vector2.ZERO
var explosion := Vector3.ZERO
var artilleria := RECARGA_ARTILLERIA
var sacudida := 0.0
var golpe_camara := Vector2.ZERO
var chasquido := 3.0
var terminado := false
var pico_marea := 0
var cuadros := 0
var suma_delta := 0.0
# El peor cuadro ya jugando y cuándo pasó. El motor recorta delta a unos 150 ms, así que
# se mide con el reloj, y el primer segundo no cuenta: arrastra la carga de la misión.
var peor_ms := 0.0
var peor_en := 0.0
var _reloj_cuadro := 0
var logica := 0.0
var luces_ms := 0.0
# Lo que tarda el teléfono en preparar el cuadro y cuántas órdenes de dibujo recibe.
var medidos: Array[Viewport] = []
var proceso_ms := 0.0
var envio_ms := 0.0
var ordenes := 0.0
var dano_total := 0.0
var invulnerable := false

func _ready() -> void:
	atmosfera = Atmosfera.new()
	atmosfera.op = self
	add_child(atmosfera)
	var lienzo: SubViewport = atmosfera.escena
	mundo = Mundo.new(principal.mision)
	lienzo.add_child(mundo)
	for o: Dictionary in mundo.objetos:
		if o.tipo in ["grieta", "estacion"]:
			if o.tipo == "grieta":
				o["clave"] = especiales.size()
			especiales.append(o)
		elif o.tipo == "bloque_roto":
			bloqueo = o
	mundo.mojar(atmosfera.luz.get_texture())
	marea = Marea.new()
	lienzo.add_child(marea)
	lienzo.add_child(marea.cuerpos)
	lienzo.move_child(marea.cuerpos, marea.get_index())
	lienzo.add_child(marea.sombras)
	lienzo.move_child(marea.sombras, marea.get_index())
	restos = _particulas(lienzo, false, 0.6)
	lienzo.move_child(restos, marea.cuerpos.get_index())
	colosos = Colosos.new()
	colosos.op = self
	lienzo.add_child(colosos)
	var brillos := Brillos.new()
	brillos.op = self
	lienzo.add_child(brillos)
	guia = Guia.new()
	guia.preparar(mundo)
	tree_exiting.connect(guia.soltar)
	tanque = Tanque.new()
	var elegido: String = principal.datos.vehiculo
	tanque.preparar(Piezas.montar(Datos.vehiculo(elegido), Guardado.piezas(principal.datos, elegido)))
	mundo.vecino = Datos.vehiculo("m4a3e8" if elegido == "t34_85m" else "t34_85m")
	rinde = Misiones.RINDE_REPETIDA if Misiones.superada(principal.datos, principal.mision) else 1.0
	tanque.position = mundo.inicio
	lienzo.add_child(tanque)
	mundo.techos = Node2D.new()
	mundo.techos.draw.connect(mundo.dibujar_techos)
	lienzo.add_child(mundo.techos)
	humo = _particulas(lienzo, false, 1.0)
	fuego = _particulas(lienzo, true, 1.0)
	# El mismo fuego también se dibuja en la imagen de luz: por eso alumbra.
	atmosfera.luz.add_child(fuego.gemela())
	var mirada: ViewportTexture = atmosfera.vision.get_texture()
	(marea.material as ShaderMaterial).set_shader_parameter("vision", mirada)
	(marea.sombras.material as ShaderMaterial).set_shader_parameter("vision", mirada)
	(colosos.material as ShaderMaterial).set_shader_parameter("vision", mirada)
	ojo = tanque.position
	_medir_vista()
	atmosfera.preparar()
	_capas()
	manadas = Manadas.new()
	manadas.op = self
	add_child(manadas)
	rendimiento = Rendimiento.new()
	rendimiento.op = self
	rendimiento.activo = not OS.get_cmdline_user_args().has("--prueba") or OS.get_cmdline_user_args().has("--medir")
	add_child(rendimiento)
	medidos = [get_tree().root, atmosfera.mezcla, atmosfera.escena, atmosfera.luz, atmosfera.vision]
	for marco in medidos:
		RenderingServer.viewport_set_measure_render_time(marco.get_viewport_rid(), true)
	principal.sonido.elegir_motor(tanque.v.motor, float(tanque.v.get("motor_tono", 1.0)))
	principal.sonido.musica(0.0)
	mision = (load("res://scripts/operacion/%s.gd" % principal.mision) as GDScript).new()
	mision.op = self
	mandos.permite = permite
	add_child(mision)
	if principal.desde_puesto:
		tanque.position = mundo._v(mundo.datos.pasos.desde_puesto)
		ojo = tanque.position
		encendido = 0.0
		tiempo = 9.0
	mision.empezar(principal.desde_puesto)

func _particulas(escena: Node, aditivo: bool, parte: float) -> MultiMeshInstance2D:
	var nodo := Particulas.new()
	nodo.aditivo = aditivo
	nodo.capacidad = int(Calidad.v("particulas") * parte)
	escena.add_child(nodo)
	return nodo

func _capas() -> void:
	# Marcas de puntería: siempre por encima de la niebla.
	capa_avisos = CanvasLayer.new()
	capa_avisos.layer = 2
	add_child(capa_avisos)
	var mirada: ViewportTexture = atmosfera.vision.get_texture()
	(marea.ascuas.material as ShaderMaterial).set_shader_parameter("vision", mirada)
	capa_avisos.add_child(marea.ascuas)
	var savia := Node2D.new()
	var lumbre := ShaderMaterial.new()
	lumbre.shader = load("res://scripts/operacion/savia.gdshader")
	savia.material = lumbre
	savia.draw.connect(colosos.savia.bind(savia))
	capa_avisos.add_child(savia)
	_savia = savia
	avisos = Node2D.new()
	avisos.draw.connect(_dibujar_avisos)
	capa_avisos.add_child(avisos)
	var capa := CanvasLayer.new()
	capa.layer = 3
	add_child(capa)
	herida = ColorRect.new()
	herida.mouse_filter = Control.MOUSE_FILTER_IGNORE
	herida.color = Color(0.20, 0.02, 0.015, 0.0)
	var borde := ShaderMaterial.new()
	borde.shader = load("res://scripts/operacion/herida.gdshader")
	herida.material = borde
	capa.add_child(herida)
	herida.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tablero = Tablero.new()
	tablero.op = self
	capa.add_child(tablero)
	mandos = Mandos.new()
	mandos.al_soltar = principal.datos.disparo == 1
	capa.add_child(mandos)
	leccion = Leccion.new()
	leccion.op = self
	capa.add_child(leccion)
	mapa = Mapa.new()
	mapa.op = self
	capa.add_child(mapa)
	mandos.mapa.connect(_ver_mapa)
	mandos.pausa.connect(_pausar)
	mandos.artilleria.connect(_pedir_artilleria)
	mandos.motor.connect(_llave)
	panel = PanelContainer.new()
	panel.visible = false
	panel.add_theme_stylebox_override("panel", Estilo.caja(Color(0.04, 0.05, 0.05, 0.94), Color(Estilo.GRIS, 0.5)))
	capa.add_child(panel)

func sonido(nombre: String, volumen: float = 0.0, tono: float = 1.0) -> void:
	principal.sonido.tocar(nombre, volumen, tono)

func en_pantalla(p: Vector2) -> Vector2:
	return (p - ojo - temblor) * zoom + get_viewport_rect().size * 0.5

func detenido() -> bool:
	return panel.visible or mapa.abierto or leccion.activa

func _ver_mapa() -> void:
	if terminado or panel.visible or leccion.activa:
		return
	mapa.abierto = not mapa.abierto
	mandos.viendo_mapa = mapa.abierto
	tablero.visible = not mapa.abierto
	mandos.soltar()
	principal.sonido.motor(-1.0)
	sonido("recarga", -8.0)

# --- Objetivos ---

func objetivo() -> String:
	return mision.orden

func meta() -> Vector2:
	return mision.destino

# Marcas del mapa: [icono, lugar, color, nombre].
func hitos() -> Array:
	var lista := []
	for o in especiales:
		if o.tipo == "grieta" and o.has("dormida"):
			continue
		if o.tipo == "grieta":
			lista.append(["grieta" if o.vivo else "sellada", o.p, Estilo.VENENO if o.vivo else Estilo.GRIS, "Grieta" if o.vivo else "Sellada"])
		elif o.tipo == "estacion":
			lista.append(["estacion", o.p, Estilo.ROJO if o.reserva > 0.0 else Estilo.GRIS, "Taller" if o.reserva > 0.0 else "Agotado"])
	if mundo.puesto != Vector2.INF:
		lista.append(["puesto", mundo.puesto, Estilo.SODIO if encendido >= 0.0 else Estilo.HUESO, "Puesto"])
	return lista

func grietas(grupo: int) -> Array[Dictionary]:
	var vivas: Array[Dictionary] = []
	for o in especiales:
		if o.tipo == "grieta" and o.vivo and (grupo == 0 or o.grupo == grupo):
			vivas.append(o)
	return vivas

# La luz del puesto titubea y prende cuando lo aseguras.
func energia_puesto() -> float:
	var hace := tiempo - encendido
	if encendido < 0.0 or hace < 0.3 or (hace > 0.45 and hace < 0.7):
		return 0.0
	return minf(1.0, 0.35 + hace * 0.5)

func _guardar_botin(parte: float) -> void:
	for clave: String in botin:
		asegurado[clave] += int(botin[clave] * parte)
		botin[clave] = 0

func _recoger(chatarra: int) -> void:
	botin.chatarra += chatarra * rinde

func asegurar() -> void:
	encendido = tiempo
	_abrir = 2.6
	sonido("arranque")
	manadas.calmar()

# Punto de control: el botín queda a salvo y desde aquí se reintenta.
func _puesto() -> void:
	_guardar_botin(1.0)
	principal.datos.puestos[principal.mision] = true
	Guardado.guardar(principal.datos)
	tanque.integridad = tanque.maxima
	_parchar(2.0)
	artilleria = RECARGA_ARTILLERIA
	tablero.anunciar("PUESTO ASEGURADO")
	mision.tras_puesto()

func ganar() -> void:
	_guardar_botin(1.0)
	var d: Dictionary = principal.datos
	var ficha := Misiones.ficha(principal.mision)
	var primera := not Misiones.superada(d, principal.mision)
	var extra: Array = ficha.premio if primera else ficha.repetir
	asegurado.chatarra += int(extra[0])
	asegurado.aleacion += int(extra[1])
	d.puestos.erase(principal.mision)
	if primera:
		d.avance = Misiones.lugar(principal.mision) + 1
		if ficha.has("entrega") and not Guardado.tiene(d, ficha.entrega):
			Guardado.agregar(d, ficha.entrega)
			d.estrena = ficha.entrega
	if principal.mision == "prologo":
		d.tutorial = 0
	_terminar(ficha.final[0], ficha.final[1 if primera else 2], true)

# --- Lo que pide el guion ---

func apagar_motor(parar: bool) -> void:
	motor_parado = parar
	_a_oscuras = false
	_arranca = 0.0
	sonido("apagado" if parar else "arranque", -2.0)
	if parar:
		principal.sonido.motor(-1.0)
		ruido = 0.0

# El botón del motor. Arrancar cuesta un segundo y se oye.
func _llave() -> void:
	if escena or terminado or not permite.motor or _arranca > 0.0:
		return
	if motor_parado:
		_arranca = 0.9
		sonido("arranque", -2.0)
		sonar(tanque.position, 40.0)
	else:
		var queda := ruido
		apagar_motor(true)
		# Lo que ya sonó tarda en apagarse: callarse no borra un cañonazo.
		ruido = queda
		_a_oscuras = true

func _arrancar(delta: float) -> void:
	if not _a_oscuras:
		return
	if _arranca <= 0.0:
		if mandos.mover != Vector2.ZERO:
			_llave()
		return
	_arranca -= delta
	if _arranca <= 0.0:
		motor_parado = false
		_a_oscuras = false

# Algo sonó en un sitio concreto. Se recuerda tres segundos, y como mucho 16 a la vez.
func sonar(p: Vector2, fuerza: float) -> void:
	_cuenta_ruidos += 1
	ruidos.append({"p": p, "fuerza": fuerza, "t": 3.0, "n": _cuenta_ruidos})
	if ruidos.size() > 16:
		ruidos.pop_front()

func _apagar_ruidos(delta: float) -> void:
	for i in range(ruidos.size() - 1, -1, -1):
		ruidos[i].t -= delta
		if ruidos[i].t <= 0.0:
			ruidos.remove_at(i)

func apuntar_a(p: Vector2) -> void:
	punteria = (p - tanque.position).limit_length(float(tanque.v.alcance))
	sin_apuntar = 0.0

# El suelo cede poco a poco: tiembla, salta el asfalto y la boca crece.
func abrir_grieta(o: Dictionary, dura: float) -> void:
	o.erase("dormida")
	o.vivo = true
	o["guardia"] = true
	var va := 0.0
	while va < 1.0:
		va = minf(1.0, va + await cuadro / dura)
		o.abre = maxf(0.02, ease(va, -2.2))
		sacudida = maxf(sacudida, 5.0 + 9.0 * sin(va * PI))
		var r: float = float(o.t.x) * 0.5 * float(o.abre)
		for i in tantas(3.0):
			var a := Vector2.from_angle(randf() * TAU)
			restos.soltar(o.p + a * r, a * randf_range(120.0, 460.0), randf_range(5.0, 15.0), 0.0, randf_range(8.0, 26.0), Color(0.16, 0.16, 0.16), restos.TERRON)
			humo.soltar(o.p + a * r, a * randf_range(30.0, 140.0), 50.0, 60.0, randf_range(1.2, 2.6), Color(0.30, 0.31, 0.29, 0.40))
	mundo.marcar("crater", o.p, float(o.t.x) * 1.1)

# --- Bucle ---

func _notification(que: int) -> void:
	# Volver de otra aplicación no es un tirón.
	if que == NOTIFICATION_APPLICATION_RESUMED:
		_reloj_cuadro = Time.get_ticks_usec()

func _process(delta: float) -> void:
	var ahora := Time.get_ticks_usec()
	var real := (ahora - _reloj_cuadro) / 1000.0
	_reloj_cuadro = ahora
	if terminado or detenido():
		return
	cuadros += 1
	suma_delta += delta
	if suma_delta > 1.0 and real > peor_ms:
		peor_ms = real
		peor_en = tiempo
	proceso_ms += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	ordenes += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	envio_ms += RenderingServer.get_frame_setup_time_cpu()
	for marco: Viewport in medidos:
		envio_ms += RenderingServer.viewport_get_measured_render_time_cpu(marco.get_viewport_rid())
	delta = minf(delta, 0.05)
	tiempo += delta
	for grupo: Node in [humo, fuego, restos]:
		grupo.reloj(tiempo)
	_apuntar(delta)
	_arrancar(delta)
	_apagar_ruidos(delta)
	_mover_tanque(delta)
	manadas.avanzar(delta)
	_estaciones(delta)
	_guiar(delta)
	_medir_vista()
	var antes := Time.get_ticks_usec()
	mundo.rutas.avanzar(tanque.position, atmosfera)
	if not colosos.lista.is_empty():
		mundo.rutas_anchas.avanzar(tanque.position, atmosfera)
	marea.avanzar(delta, tanque.position, 172.0, tanque.mira(), float(tanque.v.vision), vista, mundo.rutas)
	logica += (Time.get_ticks_usec() - antes) / 1000.0
	_polvareda()
	pico_marea = maxi(pico_marea, marea.cantidad)
	_contacto(delta)
	colosos.avanzar(delta)
	_armas(delta)
	_recoger_caidos()
	if _abrir > 0.0:
		_abrir -= delta
		if _abrir <= 0.0:
			_puesto()
	mision.avanzar(delta)
	cuadro.emit(delta)
	if terminado:
		return
	_ambientar(delta)
	mundo.vista = vista
	mundo.ojo = ojo
	mundo.quien = tanque.position if camara == Vector2.INF else camara
	mundo.dibujar(tiempo)
	avisos.queue_redraw()
	_savia.queue_redraw()
	(marea.ascuas.material as ShaderMaterial).set_shader_parameter("tiempo", tiempo)
	(marea.ascuas.material as ShaderMaterial).set_shader_parameter("bocas", manadas.neblina)
	(marea.ascuas.material as ShaderMaterial).set_shader_parameter("tanque", tanque.position)
	if tanque.integridad <= 0.0:
		explotar(tanque.position, 200.0, 0.0, false)
		_guardar_botin(0.5)
		_terminar("VEHÍCULO DESTRUIDO", "Perdió la mitad de lo que no había puesto a salvo.", false)

func _guiar(delta: float) -> void:
	guia.avanzar(delta, tanque.position, meta())
	# La grieta se oye latir antes de verla.
	_corazon += delta
	if _corazon > 0.1:
		_corazon = 0.0
		for g in grietas(0):
			var lejos: float = tanque.position.distance_to(g.p)
			if lejos < 1500.0 and fposmod(tiempo + g.p.x * 0.01, 1.7) < 0.1:
				sonido("latido", lerpf(-1.0, -22.0, lejos / 1500.0))

func _medir_vista() -> void:
	var medida := get_viewport_rect().size / zoom
	vista = Rect2(ojo - medida * 0.5, medida)

# Reparte la cantidad de partículas según la calidad.
func tantas(cuantas: float) -> int:
	var exacta := cuantas * Calidad.efectos()
	return int(exacta) + (1 if randf() < exacta - floorf(exacta) else 0)

# La palanca decide dirección y distancia: el proyectil cae donde está la mira.
func _apuntar(delta: float) -> void:
	var maximo := float(tanque.v.alcance)
	var lejos := punteria.length()
	sin_apuntar += delta
	if mandos.apuntando and mandos.apuntar != Vector2.ZERO:
		sin_apuntar = 0.0
		lejos = lerpf(lejos, lerpf(MIRA_MINIMA, maximo, mandos.apuntar.length()), 1.0 - exp(-14.0 * delta))
		punteria = mandos.apuntar.normalized() * lejos
	elif mandos.tiro > 0.0 and sin_apuntar > 1.6:
		# FUEGO sin apuntar elige un blanco una sola vez por disparo. Antes lo cambiaba en
		# cada cuadro y con la horda encima la torreta no llegaba a alinearse nunca.
		if fijado == Vector2.INF:
			fijado = _elegir_blanco(maximo)
		if fijado != Vector2.INF:
			punteria = (fijado - tanque.position).limit_length(maximo)
			if punteria.length() < MIRA_MINIMA:
				punteria = (punteria if punteria.length() > 1.0 else tanque.mira()).normalized() * MIRA_MINIMA
	elif sin_apuntar > 3.0 and mandos.mover != Vector2.ZERO:
		var rumbo: float = rotate_toward(punteria.angle(), tanque.rumbo, 2.0 * delta)
		punteria = Vector2.from_angle(rumbo) * lerpf(lejos, 420.0, minf(1.0, 2.0 * delta))

func _elegir_blanco(maximo: float) -> Vector2:
	var mira: Vector2 = tanque.mira()
	for c: Dictionary in colosos.lista:
		if tanque.position.distance_to(c.p) < maximo and atmosfera.ve(c.p):
			return c.p
	var monton: Vector2 = marea.sector(tanque.position, minf(maximo, 520.0), mira)
	if monton != Vector2.INF and atmosfera.alumbra(monton) > 0:
		return monton
	for g in grietas(0):
		if tanque.position.distance_to(g.p) < maximo:
			return g.p
	return tanque.position + mira * punteria.length()

func _mover_tanque(delta: float) -> void:
	var antes: Vector2 = tanque.position
	var deseo: Vector2 = tanque.conducir(delta, Vector2.ZERO if escena or motor_parado else mandos.mover, punteria)
	var tope: float = tanque.radio
	if absf(tanque.marcha) > 60.0:
		for o: Dictionary in mundo.cercanos(deseo, 260.0):
			# Autos, sacos o árboles no detienen a un tanque: los aplasta.
			if o.vivo and o.solido and mundo.es(o, "a") and mundo.toca(o, deseo, tope + 4.0):
				romper(o)
				tanque.marcha *= 0.72
				tanque.impulso *= 0.8
	tanque.position = mundo.ajustar(deseo, tope)
	if tanque.position.distance_to(deseo) > 0.4:
		# Solo se pierde lo que empuja contra la pared: de refilón, el casco resbala.
		var pared: Vector2 = (tanque.position - deseo).normalized()
		var choque: float = maxf(0.0, -tanque.impulso.dot(pared))
		tanque.impulso += pared * choque
		var frontal: float = absf(tanque.frente().dot(pared))
		if choque > 95.0:
			sacudida = maxf(sacudida, 7.0)
			sonido("golpe")
		tanque.marcha *= exp(-1.1 * frontal * frontal * frontal * delta)
	var esfuerzo: float = absf(tanque.marcha) / float(tanque.v.velocidad)
	if not motor_parado:
		principal.sonido.motor(tanque.revoluciones())
	# El motor marca un mínimo; lo que suena por encima se va apagando.
	var fondo: float = 0.0 if motor_parado else (8.0 + 26.0 * clampf(esfuerzo, 0.0, 1.0)) * float(tanque.v.get("ruido", 1.0))
	ruido = clampf(ruido + (fondo - ruido) * (0.22 if ruido > fondo else 0.9) * delta, 0.0, 100.0)
	_ronroneo -= delta
	if fondo > 0.0 and _ronroneo <= 0.0:
		_ronroneo = 0.5
		sonar(tanque.position, fondo)
	if esfuerzo > 0.25 and randf() < delta * 14.0:
		var atras: Vector2 = tanque.position - tanque.frente() * 78.0
		humo.soltar(atras + Vector2(randf_range(-22, 22), randf_range(-22, 22)), -tanque.frente() * 30.0, 14.0, 34.0, 1.1, Color(0.16, 0.16, 0.16, 0.4))
	if esfuerzo > 0.3:
		_salpicar(delta, esfuerzo)
	if tanque.position.distance_to(ultima_huella) > 27.0:
		ultima_huella = tanque.position
		mundo.pisar(tanque.position, tanque.rumbo)

# Las orugas levantan barro en el campo y agua sucia en el asfalto.
func _salpicar(delta: float, esfuerzo: float) -> void:
	var asfalto: bool = mundo.en_asfalto(tanque.position)
	for i in tantas(delta * (26.0 if asfalto else 60.0) * esfuerzo):
		var lado := -1.0 if randf() < 0.5 else 1.0
		var cola: Vector2 = tanque.position - tanque.frente() * signf(tanque.marcha) * randf_range(30.0, 74.0) + tanque.frente().orthogonal() * lado * 40.0
		var salta: Vector2 = (-tanque.frente() * signf(tanque.marcha) + tanque.frente().orthogonal() * lado * randf_range(0.1, 0.9)).normalized() * randf_range(60.0, 260.0) * esfuerzo
		if asfalto:
			humo.soltar(cola, salta * 0.5, 5.0, 26.0, 0.45, Color(0.60, 0.64, 0.66, 0.20))
		else:
			restos.soltar(cola, salta, randf_range(2.0, 5.5), 0.0, randf_range(0.8, 4.0), Color(0.25, 0.20, 0.15), restos.TERRON)
			if i % 3 == 0:
				humo.soltar(cola, salta * 0.3, 10.0, 30.0, 0.8, Color(0.30, 0.26, 0.21, 0.30))

func _avisar(clave: String, mensaje: String) -> void:
	if not avisos_dados.has(clave):
		avisos_dados[clave] = true
		tablero.radio(mensaje)

# Talleres de campaña: reparan hasta agotar su reserva, pero hacen ruido.
func _estaciones(delta: float) -> void:
	for o: Dictionary in especiales:
		if o.tipo != "estacion":
			continue
		var lejos: float = tanque.position.distance_to(o.p)
		if lejos < Brillos.CURA and o.reserva > 0.0 and tanque.integridad < tanque.maxima:
			var parte := minf(o.reserva, delta * 0.09)
			o.reserva -= parte
			tanque.integridad = minf(tanque.maxima, tanque.integridad + tanque.maxima * parte)
			_parchar(parte)
			ruido = minf(100.0, ruido + 26.0 * delta)
			sonido("taller", -8.0)
			if randf() < delta * 16.0:
				var punto: Vector2 = tanque.position + Vector2(randf_range(-60, 60), randf_range(-35, 35))
				atmosfera.destello(punto, 260.0, Color(1.0, 0.90, 0.72, 0.8), 0.09, 0.0)
				for i in tantas(5):
					fuego.soltar(punto, Vector2.from_angle(randf() * TAU) * randf_range(120, 420), 4.0, 0.0, 0.35, Color(1.0, 0.92, 0.76), fuego.CHISPA)

# --- Marea ---

func _contacto(delta: float) -> void:
	var rapidez := absf(tanque.marcha)
	if rapidez > 60.0:
		var morro: Vector2 = tanque.position + tanque.frente() * signf(tanque.marcha) * 34.0
		var aplasta: Vector2i = marea.golpear(morro, morro, 54.0, float(tanque.v.embestida), 30)
		if aplasta.y > 0:
			# Atropellar frena: meterse de lleno en la marea sigue siendo peligroso.
			tanque.marcha *= pow(0.9945, aplasta.y)
			sacudida = maxf(sacudida, 2.5)
			sonido("golpe", -8.0)
	mordida -= delta
	if mordida <= 0.0:
		var encima: Vector2i = marea.golpear(tanque.position, tanque.position, 74.0, 0.0, 12)
		if encima.x > 0:
			mordida = 0.4
			# Zarpazos: tajos verdes sobre el casco.
			for i in tantas(3):
				var a := Vector2.from_angle(randf() * TAU)
				fuego.trazo(tanque.position + a * 66.0 + a.orthogonal() * 26.0, tanque.position + a * 58.0 - a.orthogonal() * 26.0, 8.0, 0.16, Color(0.48, 1.0, 0.14, 0.85))
			herir(0.74 * encima.x, marea.cercana(tanque.position, 110.0))

# Reparar también borra las grietas de la silueta.
func _parchar(parte: float) -> void:
	for i in 4:
		lados[i] = maxf(0.0, lados[i] - parte * 0.7)

# `seco`: un golpe de criatura grande, que ninguna misión suaviza.
func herir(dano: float, desde: Vector2 = Vector2.INF, seco: bool = false) -> void:
	if escena:
		return
	var real: float = dano * (1.0 - float(tanque.v.blindaje)) * (1.0 if seco else mision.dureza)
	dano_total += real
	var lado := randi() % 4
	if desde != Vector2.INF:
		lado = posmod(roundi(((desde - tanque.position).angle() - tanque.rumbo) / (PI / 2.0)), 4)
	lados[lado] = minf(1.0, lados[lado] + real / tanque.maxima * 1.6)
	tablero.golpe(lado, real)
	if not invulnerable:
		tanque.integridad = maxf(tanque.maxima * mision.piso, tanque.integridad - real)
	_golpe_visto = maxf(_golpe_visto, 0.62 if dano > 20.0 else 0.24)
	if dano > 20.0:
		sacudida = maxf(sacudida, 14.0)
		sonido("golpe", 3.0, 0.7)
	else:
		sonido("golpe", -10.0, 1.4)

# Donde cae la zarpa de un Coloso el suelo salta y, de cerca, se nota en el casco.
func pisoton(donde: Vector2, giro: float, fuerza: float) -> void:
	mundo.hundir(donde, giro)
	var cerca := clampf(1.0 - donde.distance_to(tanque.position) / 900.0, 0.0, 1.0)
	sacudida = maxf(sacudida, 3.2 * cerca * fuerza)
	if cerca > 0.0:
		sonido("golpe", lerpf(-24.0, -11.0, cerca), 0.5)
	if not vista.has_point(donde):
		return
	for i in tantas(5.0 * fuerza):
		var a := Vector2.from_angle(randf() * TAU)
		restos.soltar(donde + a * 14.0, a * randf_range(50.0, 170.0) * fuerza, randf_range(2.0, 5.0), 0.0, randf_range(2.0, 8.0), Color(0.22, 0.19, 0.15), restos.TERRON)
	humo.soltar(donde, Vector2.ZERO, 20.0, 60.0 * fuerza, 0.7, Color(0.32, 0.30, 0.26, 0.28))

# La horda levanta polvo en la tierra y agua en el asfalto, solo donde se ve.
func _polvareda() -> void:
	for p: Vector2 in marea.pisadas:
		if tantas(0.55) == 0:
			continue
		if mundo.en_asfalto(p):
			humo.soltar(p, Vector2.ZERO, 5.0, 26.0, 0.35, Color(0.60, 0.66, 0.68, 0.16))
		else:
			humo.soltar(p, Vector2.ZERO, 7.0, 24.0, 0.55, Color(0.30, 0.26, 0.21, 0.24))
	marea.pisadas.clear()

func empujar(fuerza: Vector2) -> void:
	tanque.position = mundo.ajustar(tanque.position + fuerza, tanque.radio)

func _recoger_caidos() -> void:
	var sangre := 0
	for c in marea.caidos:
		muertes.rastrero += 1
		if muertes.rastrero % 20 == 0:
			_recoger(1)
		var p := Vector2(c.x, c.y)
		var lejos: Vector2 = p - tanque.position
		var empuje := lejos.normalized() * randf_range(4.0, 22.0)
		if explosion.z > 0.0 and p.distance_to(Vector2(explosion.x, explosion.y)) < explosion.z:
			# La onda los lanza por los aires.
			empuje = (p - Vector2(explosion.x, explosion.y)).normalized() * randf_range(55.0, 120.0)
		if not _tragado(p):
			marea.dejar_cuerpo(c, empuje)
		if sangre < 10:
			sangre += 1
			humo.soltar(p, lejos.normalized() * 90.0, 8.0, 40.0, 0.4, Color(0.035, 0.045, 0.025, 0.62))
			for i in tantas(1.5):
				restos.soltar(p, (empuje.normalized() + Vector2.from_angle(randf() * TAU) * 0.7) * randf_range(120.0, 420.0), randf_range(2.0, 5.0), 0.0, randf_range(3.0, 9.0), Color(0.05, 0.06, 0.035), restos.TERRON)
	if sangre > 0:
		sonido("muerte", -9.0)
	marea.caidos.clear()
	explosion = Vector3.ZERO

# Lo que muere sobre una grieta viva se hunde en ella: así nunca queda enterrada.
func _tragado(p: Vector2) -> bool:
	for o in especiales:
		if o.tipo == "grieta" and o.vivo and p.distance_squared_to(o.p) < 52000.0:
			return true
	return false

func cayo_coloso(donde: Vector2, manada: int) -> void:
	manadas.descabezar(manada)
	muertes.coloso += 1
	_recoger(20)
	sonido("rugido", 0.0, 0.7)
	sacudida = maxf(sacudida, 10.0)
	mundo.marcar("crater", donde, 170.0)
	for i in 10:
		humo.soltar(donde, Vector2.from_angle(randf() * TAU) * 180.0, 24.0, 60.0, 0.9, Color(0.04, 0.05, 0.03, 0.72))

# --- Armas ---

func _armas(delta: float) -> void:
	var v: Dictionary = tanque.v
	mandos.reversa = tanque.reversa
	mandos.apagado = motor_parado
	mandos.arranque = 1.0 - _arranca / 0.9 if _arranca > 0.0 else 1.0
	mandos.recarga = 1.0 - tanque.recarga / float(v.recarga)
	mandos.tiro = 0.0 if escena or not permite.canon else maxf(0.2 if mandos.fuego else 0.0, mandos.tiro - delta)
	if mandos.tiro <= 0.0:
		espera_tiro = 0.0
		fijado = Vector2.INF
	elif tanque.recarga <= 0.0:
		# El botón siempre responde: cuanto más espera la torreta, menos precisión exige.
		espera_tiro += delta
		if tanque.alineada(punteria, 0.09 + espera_tiro * 1.2):
			mandos.tiro = 0.0
			espera_tiro = 0.0
			fijado = Vector2.INF
			_canon()
	if not escena:
		_ametrallar(delta)
	for i in range(proyectiles.size() - 1, -1, -1):
		var p := proyectiles[i]
		var antes: Vector2 = p.p
		p.p += p.d * 2100.0 * delta
		p.r -= 2100.0 * delta
		var fin: bool = p.r <= 0.0 or not mundo.dentro(p.p)
		marea.golpear(antes, p.p, 22.0, float(v.dano), 60)
		for c: Dictionary in colosos.lista:
			if Geometry2D.get_closest_point_to_segment(c.p, antes, p.p).distance_to(c.p) < 78.0:
				fin = true
		for g in especiales:
			if g.tipo == "grieta" and g.vivo:
				var punto := Geometry2D.get_closest_point_to_segment(g.p, antes, p.p)
				if punto.distance_to(g.p) < 130.0:
					fin = true
					p.p = punto
		# Muros, bloques, camiones y edificios lo detienen vengas del ángulo que vengas.
		if not v.has("curvo"):
			var golpe: Array = mundo.choque(antes, p.p, 6.0)
			if not golpe.is_empty():
				fin = true
				p.p = antes.lerp(p.p, golpe[0])
				p["en"] = golpe[1]
		humo.soltar(p.p, Vector2.ZERO, 7.0, 16.0, 0.35, Color(0.6, 0.6, 0.58, 0.3))
		fuego.trazo(antes, p.p, 26.0, 0.07, Color(1.0, 0.72, 0.38, 0.9))
		atmosfera.apartar(p.p, 90.0)
		if fin:
			explotar(p.p, float(v.radio), float(v.dano), true, p.get("en", {}), p.sale)
			proyectiles.remove_at(i)
	artilleria = minf(RECARGA_ARTILLERIA, artilleria + delta)
	mandos.carga = artilleria / RECARGA_ARTILLERIA
	for i in range(obuses.size() - 1, -1, -1):
		obuses[i].t -= delta
		if obuses[i].t <= 0.0:
			explotar(obuses[i].p, 175.0, 260.0, true)
			obuses.remove_at(i)

# Va unida al cañón: dispara sola a lo que tenga delante la torreta.
func _ametrallar(delta: float) -> void:
	var v: Dictionary = tanque.v
	if tanque.recarga_mg > 0.0:
		tanque.recarga_mg -= delta
		if tanque.recarga_mg <= 0.0:
			tanque.cinta = int(v.mg_cinta)
		return
	ametralla -= delta
	if ametralla > 0.0:
		return
	ametralla = 1.0 / float(v.mg_cadencia)
	var d: Vector2 = tanque.mira()
	var desde: Vector2 = tanque.anillo() + d * 44.0 + d.orthogonal() * 7.0
	# Con el motor apagado calla hasta que los tiene encima: si no, te delataría.
	var alcance := minf(float(v.mg_alcance), 260.0) if motor_parado else float(v.mg_alcance)
	var blanco: Vector2 = marea.cercana(desde + d * alcance * 0.35, alcance * 0.35)
	if blanco == Vector2.INF or absf(d.angle_to(blanco - desde)) > (0.42 if desde.distance_to(blanco) > 150.0 else 0.95) or not atmosfera.ve(blanco):
		blanco = Vector2.INF
		for c: Dictionary in colosos.lista:
			if desde.distance_to(c.p) < alcance and absf(d.angle_to(c.p - desde)) < 0.35 and atmosfera.ve(c.p):
				blanco = c.p
	if blanco == Vector2.INF:
		return
	var tiro := (blanco - desde).normalized().rotated(randf_range(-0.03, 0.03))
	var hasta := desde + tiro * minf(alcance, desde.distance_to(blanco) + 130.0)
	marea.golpear(desde, hasta, 13.0, float(v.mg_dano), 3)
	colosos.golpear(desde, hasta, 4.0, float(v.mg_dano), 1, desde)
	fuego.trazo(desde.lerp(hasta, 0.15), hasta, 11.0, 0.07, Color(1.0, 0.8, 0.45, 0.95))
	fuego.soltar(desde, Vector2.ZERO, 20.0, 0.0, 0.05, FUEGO)
	atmosfera.destello(desde + d * 30.0, 330.0, Color(LUZ_FUEGO, 0.42), 0.06, 0.0)
	if randf() < Calidad.efectos():
		restos.soltar(desde - d * 26.0, (d.orthogonal() * randf_range(0.7, 1.3) - d * 0.4) * randf_range(170.0, 330.0), 4.6, 0.0, 22.0, LATON, restos.CASQUILLO)
	if randf() < 0.4 * Calidad.efectos():
		fuego.soltar(hasta, -tiro.rotated(randf_range(-1.0, 1.0)) * randf_range(120.0, 340.0), 3.0, 0.0, 0.22, Color(1.0, 0.8, 0.5), fuego.CHISPA)
	sonido("ametralladora", -9.0)
	ruido = minf(100.0, ruido + 0.42)
	if randf() < 0.12:
		sonar(tanque.position, 34.0)
	tanque.cinta -= 1
	if tanque.cinta <= 0:
		tanque.recarga_mg = float(v.mg_recarga)
		sonido("cinta", -3.0)

func _canon() -> void:
	var v: Dictionary = tanque.v
	var d: Vector2 = tanque.mira()
	var boca: Vector2 = tanque.boca()
	var disparo := {"p": boca, "sale": tanque.position, "d": d, "r": maxf(30.0, punteria.length() - tanque.position.distance_to(boca))}
	if not v.has("curvo") and not mundo.choque(tanque.anillo(), boca, 4.0).is_empty():
		# Con el cañón pegado a un muro, el proyectil sale ya dentro de él.
		disparo.p = tanque.anillo()
	proyectiles.append(disparo)
	# Rebufo: a quemarropa el disparo también barre lo que está pegado al casco.
	marea.golpear(tanque.anillo(), boca + d * 90.0, 44.0, float(v.dano), 60)
	tanque.disparado()
	var fuerza := float(v.retroceso)
	sacudida = maxf(sacudida, fuerza * 0.7)
	golpe_camara = -d * fuerza * 2.4
	ruido = minf(100.0, ruido + 15.0)
	sonar(tanque.position, 60.0)
	sonido(v.sonido, 3.0 if float(v.recarga) > 0.6 else -5.0, float(v.get("sonido_tono", 1.0)))
	atmosfera.destello(boca + d * 60.0, 1050.0, Color(LUZ_FUEGO, 0.70), 0.20, 0.9)
	atmosfera.apartar(boca + d * 80.0, 230.0)
	fuego.soltar(boca + d * 20.0, Vector2.ZERO, 30.0, 420.0, 0.14, Color(1.0, 0.75, 0.5, 0.14), fuego.ONDA)
	for i in tantas(9):
		fuego.soltar(boca, d.rotated(randf_range(-0.35, 0.35)) * randf_range(400.0, 1100.0), randf_range(3.0, 5.0), 0.0, randf_range(0.15, 0.4), Color(1.0, 0.78, 0.45), fuego.CHISPA)
	restos.soltar(tanque.anillo() - d * 34.0, (-d + d.orthogonal() * randf_range(-0.5, 0.5)) * 240.0, 11.0, 0.0, 40.0, LATON, restos.CASQUILLO)
	for i in 7:
		fuego.soltar(boca + d * i * 9.0, d * 120.0, 34.0 - i * 3.0, 60.0, 0.12, FUEGO)
		humo.soltar(boca + d * i * 8.0, d * randf_range(60.0, 260.0) + d.orthogonal() * randf_range(-50.0, 50.0), 16.0, 70.0, 0.9, Color(0.55, 0.54, 0.5, 0.35))
	Input.vibrate_handheld(35)

func explotar(donde: Vector2, radio: float, dano: float, propia: bool, directo: Dictionary = {}, desde: Vector2 = Vector2.INF) -> void:
	explosion = Vector3(donde.x, donde.y, radio + 10.0)
	marea.golpear(donde, donde, radio, dano, 4000)
	if dano > 0.0:
		colosos.golpear(donde, donde, radio * 0.55, dano, int(tanque.v.penetracion), desde)
		# Suena donde cae: sirve para llamarles la atención lejos de ti.
		sonar(donde, 30.0 if desde != Vector2.INF else 60.0)
	mundo.marcar("crater", donde, radio * 0.95)
	atmosfera.destello(donde, minf(radio * 5.2, 1200.0), LUZ_FUEGO, 0.42)
	atmosfera.apartar(donde, radio * 1.9)
	var cerca := clampf(1.0 - donde.distance_to(tanque.position) / 1400.0, 0.1, 1.0)
	sacudida = maxf(sacudida, radio * 0.09 * cerca)
	sonido("explosion", lerpf(-14.0, 0.0, cerca), 150.0 / maxf(radio, 60.0) * 0.5 + 0.5)
	fuego.soltar(donde, Vector2.ZERO, radio * 0.95, radio * 1.2, 0.10, Color(1.0, 0.66, 0.34, 0.6), fuego.BRILLO)
	fuego.soltar(donde, Vector2.ZERO, radio * 0.6, radio * 6.5, 0.20, Color(1.0, 0.72, 0.48, 0.10), fuego.ONDA)
	for i in 8:
		var a := Vector2.from_angle(randf() * TAU)
		var calor := randf()
		fuego.soltar(donde + a * radio * randf_range(0.1, 0.4), a * radio * randf_range(1.0, 2.6), radio * randf_range(0.24, 0.42), radio * 0.7, randf_range(0.16, 0.46), Color(1.0, lerpf(0.30, 0.66, calor), lerpf(0.05, 0.22, calor), 0.5))
	for i in tantas(12):
		var a := Vector2.from_angle(randf() * TAU)
		humo.soltar(donde + a * radio * 0.35, a * radio * randf_range(0.7, 1.6), radio * 0.34, radio * 0.42, randf_range(1.0, 2.8), Color(0.16, 0.15, 0.14, 0.62))
	for i in tantas(16):
		var a := Vector2.from_angle(randf() * TAU)
		fuego.soltar(donde, a * radio * randf_range(3.0, 8.0), randf_range(3.0, 6.0), 0.0, randf_range(0.2, 0.6), Color(1.0, 0.76, 0.42), fuego.CHISPA)
		if i % 2 == 0:
			restos.soltar(donde, a * radio * randf_range(3.0, 7.5), randf_range(3.0, 8.0), 0.0, randf_range(4.0, 14.0), Color(0.30, 0.27, 0.23), restos.TERRON)
	for i in tantas(5):
		fuego.soltar(donde, Vector2.from_angle(randf() * TAU) * radio * randf_range(0.6, 1.8), 5.0, -1.5, randf_range(0.9, 2.2), Color(1.0, 0.55, 0.22, 0.9), fuego.BRILLO)
	for o: Dictionary in mundo.cercanos(donde, radio + 320.0):
		if o.vivo and dano > 0.0 and o.vida < INF and (is_same(o, directo) or mundo.toca(o, donde, radio * 0.6 if o.tipo != "grieta" else 60.0)):
			# El Cerco no pierde más de un tercio de golpe: antes tiene que ceder.
			o.vida = maxf(float(o.get("suelo", -INF)), o.vida - dano)
			if o.vida <= 0.0:
				# Se encadena un instante después, no todo a la vez.
				get_tree().create_timer(randf_range(0.05, 0.22)).timeout.connect(romper.bind(o))
	if not propia and donde.distance_to(tanque.position) < radio + 30.0 and dano > 0.0:
		herir(48.0)

func romper(o: Dictionary) -> void:
	if not o.vivo or terminado:
		return
	if mundo.corta_paso(o):
		guia.abrir(o)
	mundo.derribar(o)
	mapa.roto(o)
	atmosfera.cambio(o.p)
	match o.tipo:
		"cisterna":
			explotar(o.p, 340.0, 320.0, false)
			incendiar(o.p, 105.0, 26.0)
			ruido = 100.0
		"barriles":
			explotar(o.p, 165.0, 190.0, false)
			incendiar(o.p, 48.0, 12.0)
		"cabina", "bloque_roto":
			sacudida = maxf(sacudida, 9.0)
			sonido("golpe", 3.0, 0.55)
			_desplomar(o.p, 26)
		"auto", "auto_quemado", "sacos", "copa_0", "copa_1", "copa_2", "copa_3", "camion", "barrera", "baranda", "valla", "carpa", "t_carpa", "t_generador", "t_cajas", "t_camas":
			sonido("golpe", -1.0, 0.85)
			sacudida = maxf(sacudida, 5.0)
			ruido = minf(100.0, ruido + 8.0)
			_desplomar(o.p, 9)
		"ambulancia":
			_recoger(25)
			sonido("golpe", 2.0, 0.8)
			sacudida = maxf(sacudida, 8.0)
		"contenedor":
			_recoger(35)
			incendiar(o.p, 55.0, 9.0)
			sonido("golpe", 2.0, 0.6)
		"grieta":
			explotar(o.p, 460.0, 400.0, true)
			# Sin su grieta, lo que salió de ella se desploma.
			ondas.append({"p": o.p, "r": 60.0, "tope": 2600.0, "clave": o.clave})
			atmosfera.destello(o.p, 1300.0, Color(0.42, 1.0, 0.10, 0.85), 1.3)
			sonido("rugido", 0.0, 0.5)
			_recoger(150)
			botin.aleacion += 18
			# Premio por ir a la fuente: la calma da tiempo a parchear el casco.
			tanque.integridad = minf(tanque.maxima, tanque.integridad + tanque.maxima * 0.2)
			_parchar(0.2)
			manadas.calmar()

# Cascotes y polvo de algo que se viene abajo.
func _desplomar(donde: Vector2, cuantos: int) -> void:
	for i in tantas(cuantos):
		var a := Vector2.from_angle(randf() * TAU)
		restos.soltar(donde + a * randf_range(0.0, 60.0), a * randf_range(90.0, 420.0), randf_range(3.0, 9.0), 0.0, randf_range(6.0, 18.0), Color(0.40, 0.38, 0.34), restos.TERRON)
		if i % 2 == 0:
			humo.soltar(donde + a * randf_range(0.0, 90.0), a * randf_range(20.0, 120.0), 34.0, 46.0, randf_range(0.9, 2.2), Color(0.42, 0.40, 0.37, 0.42))

# Un Coloso embistiendo revienta lo que puede; devuelve verdadero si choca con algo firme.
func arrollar(donde: Vector2, radio: float) -> bool:
	for o: Dictionary in mundo.cercanos(donde, radio + 260.0):
		if o.vivo and o.solido and mundo.toca(o, donde, radio * 0.7):
			if o.vida == INF:
				sacudida = maxf(sacudida, 12.0)
				sonido("golpe", 3.0, 0.5)
				_desplomar(donde, 10)
				return true
			romper(o)
	return false

func _pedir_artilleria(desvio: Vector2) -> void:
	if artilleria < RECARGA_ARTILLERIA or panel.visible or terminado or escena or not permite.artilleria:
		return
	artilleria = 0.0
	var centro: Vector2 = tanque.position + desvio
	for i in 9:
		var donde := centro + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * 270.0
		obuses.append({"p": donde, "t": 1.4 + i * 0.24})
	ruido = minf(100.0, ruido + 20.0)
	if not tablero.hablando():
		tablero.radio("Los cañones lo oyen. Agache la cabeza.")

# --- Ambiente ---

func _ambientar(delta: float) -> void:
	sacudida = maxf(0.0, sacudida - 42.0 * delta)
	golpe_camara = golpe_camara.lerp(Vector2.ZERO, minf(1.0, 11.0 * delta))
	var baja: float = 0.40 * (0.6 + 0.4 * sin(tiempo * 5.0)) if tanque.integridad < tanque.maxima * 0.3 else 0.0
	_golpe_visto = maxf(baja, _golpe_visto - delta * 0.7)
	herida.color.a = lerpf(herida.color.a, _golpe_visto, 1.0 - exp(-9.0 * delta))
	_encuadrar(delta)
	_arder(delta)
	_ondear(delta)
	for i in range(ojos.size() - 1, -1, -1):
		ojos[i].t -= delta
		if ojos[i].t <= 0.0:
			ojos.remove_at(i)
	_musicar(delta)
	# La niebla se cierra justo antes de cada oleada.
	var densa := 0.95
	if manadas.ritmo == manadas.Ritmo.AVISO:
		densa = 1.40
	elif mision.cerco:
		densa = 0.85
	if camara != Vector2.INF and acerca > 1.7:
		# De cerca la bruma se aparta para que se vea a quién te presentan.
		densa = 0.30
		espesor = move_toward(espesor, densa, delta * 0.8)
	espesor = move_toward(espesor, densa, delta * 0.16)
	chasquido -= delta
	if chasquido <= 0.0:
		chasquido = randf_range(2.0, 5.0)
		_oir()
	var antes := Time.get_ticks_usec()
	atmosfera.avanzar(delta)
	luces_ms += (Time.get_ticks_usec() - antes) / 1000.0

# La música sube con lo que se te viene encima; el murmullo, con lo que te oye.
func _musicar(delta: float) -> void:
	var tension := clampf(marea.activas() / 260.0, 0.0, 1.0)
	if motor_parado and (escena or marea.activas() == 0):
		principal.sonido.musica(0.0)
		principal.sonido.acecho(0.75, delta)
		return
	if mision.cerco or not colosos.lista.is_empty():
		tension = 1.0
	elif manadas.ritmo == manadas.Ritmo.AVISO:
		tension = maxf(tension, 0.45)
	principal.sonido.musica(tension)
	principal.sonido.acecho(manadas.acecho(), delta)

func _encuadrar(delta: float) -> void:
	# La cámara se abre según lo que se te viene encima.
	var amenaza := clampf(marea.activas() / 550.0, 0.0, 1.0)
	if manadas.ritmo == manadas.Ritmo.AVISO:
		amenaza = maxf(amenaza, 0.5)
	if mision.cerco or not colosos.lista.is_empty():
		amenaza = maxf(amenaza, 0.85)
	var deseado: float = lerpf(ZOOM_CERCA, ZOOM_LEJOS, amenaza) if camara == Vector2.INF else ZOOM_ESCENA * acerca
	zoom = lerpf(zoom, deseado, 1.0 - exp((-0.9 if camara == Vector2.INF and not escena else -2.4) * delta))
	# Mira hacia donde apuntas para que siempre se vea el impacto.
	var delante: Vector2 = punteria * (0.36 if sin_apuntar < 2.5 else 0.24)
	if camara != Vector2.INF:
		ojo = ojo.lerp(camara, 1.0 - exp(-2.6 * delta))
	else:
		ojo = ojo.lerp(_encajar(tanque.position + delante), 1.0 - exp(-3.2 * delta))
	trazo = maxf(1.0, 0.70 / zoom)
	_alumbra -= delta
	if not alumbrado.is_empty() and _alumbra <= 0.0:
		# Una claridad sin dueño: deja ver lo que se está contando.
		_alumbra = 0.22
		atmosfera.destello(alumbrado.p, alumbrado.r, alumbrado.c, 0.66, 0.99)
	temblor = golpe_camara + Vector2(randf_range(-sacudida, sacudida), randf_range(-sacudida, sacudida))
	atmosfera.encuadrar(ojo + temblor, zoom)
	capa_avisos.transform = Transform2D(0.0, Vector2.ONE * zoom, 0.0, get_viewport_rect().size * 0.5 - (ojo + temblor) * zoom)

# La vista no se sale del mapa: más allá del bosque no hay nada que enseñar.
func _encajar(p: Vector2) -> Vector2:
	var medio := get_viewport_rect().size * 0.5 / zoom
	var marco: Rect2 = mundo.zona.grow_individual(300.0, 120.0, 300.0, 120.0)
	for eje in 2:
		var a := marco.position[eje] + medio[eje]
		var b := marco.end[eje] - medio[eje]
		p[eje] = clampf(p[eje], a, b) if a < b else marco.get_center()[eje]
	return p

# La horda se oye antes de verse: una manada escondida asoma un instante.
func _oir() -> void:
	var ocultas: Array[int] = []
	for g in marea.MANADAS:
		var lejos: float = tanque.position.distance_to(marea.centro[g])
		if marea.vivos[g] > 12 and marea.modo[g] != marea.DUERME and lejos > 420.0 and lejos < 1500.0 and not atmosfera.ve(marea.centro[g]):
			ocultas.append(g)
	if ocultas.is_empty():
		return
	var donde: Vector2 = marea.centro[ocultas.pick_random()]
	sonido("chasquidos", lerpf(-7.0, -18.0, tanque.position.distance_to(donde) / 1500.0), randf_range(0.7, 1.2))
	atmosfera.destello(donde, 400.0, Color(0.30, 0.80, 0.08, 0.20), 0.8, 0.3)
	atmosfera.contacto(donde, 130)

# Una manada te acaba de descubrir: chillan y les brillan los ojos entre la niebla.
func descubierto(g: int) -> void:
	var donde: Vector2 = marea.centro[g]
	var lejos := tanque.position.distance_to(donde)
	sonido("chillido", lerpf(-1.0, -15.0, clampf(lejos / 1500.0, 0.0, 1.0)), randf_range(0.82, 1.15))
	var lista: PackedVector2Array = marea.miembros(g, 44)
	for i in range(0, lista.size(), 2):
		var hacia := (tanque.position - lista[i]).normalized()
		ojos.append({"p": lista[i] + hacia * 24.0, "d": hacia.orthogonal() * 4.2, "t": randf_range(0.9, 1.5)})
	atmosfera.contacto(donde, 255)

func _ondear(delta: float) -> void:
	for i in range(ondas.size() - 1, -1, -1):
		var o := ondas[i]
		o.r += 1100.0 * delta
		marea.apagar(o.p, o.r, o.clave)
		colosos.apagar(o.p, o.r, o.clave)
		if o.r >= o.tope:
			ondas.remove_at(i)

func incendiar(donde: Vector2, radio: float, dura: float) -> void:
	if incendios.size() >= int(Calidad.v("incendios")):
		incendios.pop_front()
	incendios.append({"p": donde, "r": radio, "t": dura, "dura": dura, "quema": 0.0})

func _arder(delta: float) -> void:
	for i in range(incendios.size() - 1, -1, -1):
		var f := incendios[i]
		f.t -= delta
		if f.t <= 0.0:
			incendios.remove_at(i)
			continue
		var fuerza: float = clampf(f.t / (f.dura * 0.4), 0.25, 1.0)
		var r: float = f.r * fuerza
		f.quema -= delta
		if f.quema <= 0.0:
			f.quema = randf_range(0.10, 0.16)
			# El parpadeo sale de encadenar destellos cortos de distinta fuerza.
			atmosfera.destello(f.p + Vector2.from_angle(randf() * TAU) * r * 0.15, 300.0 + r * 5.0, Color(1.0, 0.52, 0.22, randf_range(0.34, 0.52) * fuerza), 0.26, 0.8)
			marea.golpear(f.p, f.p, r * 0.9, 6.0, 24)
		if not vista.grow(200.0).has_point(f.p):
			continue
		for n in tantas(delta * 26.0):
			var a: Vector2 = f.p + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * r * 0.7
			fuego.soltar(a, Vector2(randf_range(-20, 20), -randf_range(20, 70)), r * randf_range(0.30, 0.52), -r * 0.22, randf_range(0.4, 0.9), Color(1.0, randf_range(0.38, 0.62), 0.14, 0.36), [fuego.HUMO, fuego.HUMO_DENSO, fuego.LLAMA].pick_random())
		for n in tantas(delta * 7.0):
			humo.soltar(f.p + Vector2(randf_range(-r, r), randf_range(-r, r)) * 0.4, Vector2(randf_range(10, 60), -90), r * 0.35, r * 0.40, randf_range(1.8, 3.2), Color(0.10, 0.095, 0.09, 0.42))
		for n in tantas(delta * 9.0):
			fuego.soltar(f.p, Vector2(randf_range(-120, 160), -randf_range(60, 260)), randf_range(2.5, 4.5), -1.0, randf_range(0.8, 2.0), Color(1.0, 0.6, 0.25), fuego.BRILLO)

func _dibujar_avisos() -> void:
	colosos.ojos(avisos)
	if marca != Vector2.INF:
		# Cuatro esquinas que se cierran sobre lo que hay que romper.
		var late := 0.5 + 0.5 * sin(tiempo * 5.0)
		var r := 74.0 + 10.0 * late
		for i in 4:
			var e := Vector2(1, 1).rotated(i * PI / 2.0).sign() * r
			_raya(marca + e, marca + e - Vector2(e.x * 0.42, 0.0), Color(Estilo.SODIO, 0.7 + 0.3 * late), 5.0)
			_raya(marca + e, marca + e - Vector2(0.0, e.y * 0.42), Color(Estilo.SODIO, 0.7 + 0.3 * late), 5.0)
	for o in obuses:
		# El aro se cierra: cuando llega al centro, cae.
		var falta: float = clampf(o.t / 1.6, 0.0, 1.0)
		Trazo.arco(avisos, o.p, 16.0 + 90.0 * falta, 0.0, TAU, Color(Estilo.SODIO, 0.65 - 0.4 * falta), 3.5 * trazo)
		avisos.draw_line(o.p - Vector2(9, 0), o.p + Vector2(9, 0), Color(Estilo.SODIO, 0.6), 3.0 * trazo)
		avisos.draw_line(o.p - Vector2(0, 9), o.p + Vector2(0, 9), Color(Estilo.SODIO, 0.6), 3.0 * trazo)
	for o in ondas:
		var gasto: float = 1.0 - o.r / o.tope
		Trazo.arco(avisos, o.p, o.r, 0.0, TAU, Color(Estilo.VENENO, 0.42 * gasto), 14.0)
		Trazo.arco(avisos, o.p, o.r * 0.94, 0.0, TAU, Color(Estilo.VENENO_HONDO, 0.34 * gasto), 34.0)
	for o in ojos:
		var alfa := minf(1.0, o.t * 2.6) * (0.75 + 0.25 * sin(o.t * 30.0 + o.p.x))
		for lado: float in [-1.0, 1.0]:
			Trazo.disco(avisos, o.p + o.d * lado, 7.0 * trazo, Color(Estilo.VENENO, 0.30 * alfa))
			Trazo.disco(avisos, o.p + o.d * lado, 2.3 * trazo, Color(0.86, 1.0, 0.62, alfa))
	_dibujar_frente()
	_dibujar_mira()
	if mandos.marcando:
		_mira_artilleria(tanque.position + mandos.marca)

func _raya(a: Vector2, b: Vector2, color: Color, ancho: float = 5.0) -> void:
	# Filo oscuro debajo: se lee igual sobre barro, luz o sangre.
	avisos.draw_line(a, b, Color(0.02, 0.03, 0.03, color.a * 0.7), (ancho + 5.0) * trazo)
	avisos.draw_line(a, b, color, ancho * trazo)

func _arco(p: Vector2, r: float, a: float, b: float, color: Color, ancho: float = 5.0) -> void:
	var pasos := maxi(4, int(absf(b - a) * 9.0))
	Trazo.arco(avisos, p, r, a, b, Color(0.02, 0.03, 0.03, color.a * 0.7), (ancho + 5.0) * trazo)
	Trazo.arco(avisos, p, r, a, b, color, ancho * trazo)

# Zona de la salva: aro partido, puntas que giran hacia dentro y la distancia.
func _mira_artilleria(donde: Vector2) -> void:
	var valida: bool = mandos.marca.length() > 90.0
	var color := Color(Estilo.SODIO, 1.0 if valida else 0.45)
	Trazo.disco(avisos, donde, 300.0, Color(Estilo.SODIO, 0.09))
	for i in 12:
		_arco(donde, 300.0, i * TAU / 12.0 + 0.06, (i + 1) * TAU / 12.0 - 0.06, color, 4.0)
	for i in 4:
		var d := Vector2.from_angle(tiempo * 0.7 + i * PI / 2.0)
		var p := donde + d * (268.0 + 10.0 * sin(tiempo * 6.0))
		Trazo.lamina(avisos, PackedVector2Array([p - d * 34.0, p + d.orthogonal() * 16.0, p - d.orthogonal() * 16.0]), color)
	for i in 4:
		var d := Vector2.from_angle(i * PI / 2.0)
		_raya(donde + d * 20.0, donde + d * 58.0, color)
	Trazo.disco(avisos, donde, 6.0 * trazo, color)
	Trazo.guiones(avisos, tanque.position, donde, Color(Estilo.SODIO, 0.35), 3.0 * trazo, 18.0)
	_letrero(donde + Vector2(0, 345), "SUELTA PARA PEDIR" if valida else "ARRASTRA AL OBJETIVO", color)

func _letrero(p: Vector2, letra: String, color: Color) -> void:
	var fuente := ThemeDB.fallback_font
	avisos.draw_set_transform(p, 0.0, Vector2.ONE * trazo)
	avisos.draw_string_outline(fuente, Vector2(-200, 0), letra, HORIZONTAL_ALIGNMENT_CENTER, 400, 26, 8, Color(0.02, 0.03, 0.03, color.a * 0.8))
	avisos.draw_string(fuente, Vector2(-200, 0), letra, HORIZONTAL_ALIGNMENT_CENTER, 400, 26, color)
	avisos.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Galón delante del casco: hacia dónde avanzas, aunque la torreta mire a otro lado.
func _dibujar_frente() -> void:
	var reversa: bool = tanque.reversa and tanque.marcha < -4.0
	var d: Vector2 = tanque.frente() * (-1.0 if reversa else 1.0)
	var lado := d.orthogonal()
	var rapidez := clampf(absf(tanque.marcha) / float(tanque.v.velocidad), 0.0, 1.0)
	var color := Color("c9705a") if reversa else Estilo.HUESO
	for i in 1 + int(rapidez * 2.4):
		var punta: Vector2 = tanque.position + d * (112.0 + i * 15.0 * trazo)
		Trazo.quebrada(avisos, PackedVector2Array([punta - (d * 13.0 - lado * 19.0) * trazo, punta, punta - (d * 13.0 + lado * 19.0) * trazo]), Color(color, 0.80 - i * 0.24), 5.0 * trazo)

# Retícula de visor militar. Los soportes marcan hasta dónde llega la explosión, el
# rombo es adonde apunta el cañón de verdad y todo encaja cuando está alineado.
func _dibujar_mira() -> void:
	if escena:
		return
	var activa: bool = sin_apuntar < 3.0 or mandos.fuego
	var alfa := 1.0 if activa else 0.38
	var donde: Vector2 = tanque.position + punteria
	var lejos := punteria.length()
	var real: Vector2 = tanque.position + tanque.mira() * lejos
	var lista: bool = tanque.recarga <= 0.0
	var alineada: bool = tanque.alineada(punteria, 0.09)
	if cuadros % 5 == 0:
		_blanco = marea.cercana(donde, float(tanque.v.radio) * 0.6) != Vector2.INF
	_enojo = move_toward(_enojo, 1.0 if _blanco and activa else 0.0, get_process_delta_time() * 5.0)
	var color := Color(Estilo.HUESO.lerp(Color("bf6a55"), _enojo), alfa)
	var tenue := Color(color, alfa * 0.8)
	var radio := float(tanque.v.radio) * 0.62
	if activa:
		Trazo.guiones(avisos, tanque.boca() + tanque.mira() * 14.0, real - tanque.mira() * 30.0, Color(1, 1, 1, 0.22), 2.5 * trazo, 16.0)
	# Soportes de la explosión; al terminar la recarga dan un golpe hacia fuera.
	_lista_desde = _lista_desde + get_process_delta_time() if lista else 0.0
	var golpe := 12.0 * maxf(0.0, 1.0 - _lista_desde * 5.0) if lista else 0.0
	for i in 4:
		var medio := i * PI / 2.0 + PI / 4.0
		_arco(donde, radio + golpe, medio - 0.27, medio + 0.27, tenue)
	if not lista:
		var parte: float = 1.0 - tanque.recarga / float(tanque.v.recarga)
		for i in 20:
			if i / 20.0 < parte:
				Trazo.arco(avisos, donde, radio + 13.0 * trazo, -PI / 2.0 + i * TAU / 20.0 + 0.04, -PI / 2.0 + (i + 1) * TAU / 20.0 - 0.04, Color(Estilo.SODIO, alfa), 6.0 * trazo)
	if tanque.v.nacion == "Rusia":
		# Visor soviético: galón central y marcas de deriva a los lados.
		_raya(donde + Vector2(-24, 28) * trazo, donde, color, 6.0)
		_raya(donde + Vector2(24, 28) * trazo, donde, color, 6.0)
		for lado: float in [-1.0, 1.0]:
			for i in 3:
				var x := lado * (40.0 + i * 17.0)
				_raya(donde + Vector2(x, 0) * trazo, donde + Vector2(x, 20.0 if i == 1 else 11.0) * trazo, tenue, 4.0)
	else:
		# Visor estadounidense: cruz abierta con escala de caída.
		for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP]:
			_raya(donde + d * 18.0 * trazo, donde + d * 54.0 * trazo, color, 5.0)
		_raya(donde + Vector2(0, 18) * trazo, donde + Vector2(0, 74) * trazo, color, 5.0)
		for i in 3:
			var y := 32.0 + i * 18.0
			_raya(donde + Vector2(-15.0 + i * 4.0, y) * trazo, donde + Vector2(15.0 - i * 4.0, y) * trazo, tenue, 4.0)
		Trazo.disco(avisos, donde, 5.0 * trazo, color)
	var k := 12.0 * trazo
	if not alineada:
		var rombo := PackedVector2Array([real + Vector2(0, -k), real + Vector2(k, 0), real + Vector2(0, k), real + Vector2(-k, 0), real + Vector2(0, -k)])
		Trazo.quebrada(avisos, rombo, Color(0.02, 0.03, 0.03, alfa * 0.7), 9.5 * trazo)
		Trazo.quebrada(avisos, rombo, Color(Estilo.SODIO, alfa), 4.6 * trazo)
	elif lista and activa:
		Trazo.disco(avisos, donde, 7.0 * trazo, Color(Estilo.SODIO, alfa))
	if activa:
		_letrero(donde + Vector2(0, radio + 40.0 * trazo), "%d m" % roundi(lejos / 25.0), tenue)

# --- Paneles ---

func _pausar() -> void:
	if terminado or panel.visible:
		return
	if mapa.abierto:
		_ver_mapa()
	principal.sonido.motor(-1.0)
	_menu_pausa()

func _menu_pausa() -> void:
	_mostrar("PAUSA", "Los ajustes cambian al instante. Abandonar cuenta como perder el vehículo.", [["CONTINUAR", _cerrar_panel, true], ["Abandonar la operación", _abandonar, false]],
		Ajustes.rejilla(principal, 323.0, _reajustar))

func _reajustar() -> void:
	mandos.al_soltar = principal.datos.disparo == 1
	mundo.mojar(atmosfera.luz.get_texture())
	atmosfera.reajustar()
	_encuadrar(0.0)
	atmosfera.avanzar(0.0)
	_menu_pausa()

func _abandonar() -> void:
	tanque.integridad = 0.0
	_cerrar_panel()

func _cerrar_panel() -> void:
	panel.visible = false
	mandos.soltar()

func _mostrar(titulo: String, texto: String, opciones: Array, extra: Control = null) -> void:
	mandos.soltar()
	for hijo in panel.get_children():
		panel.remove_child(hijo)
		hijo.queue_free()
	var columna := VBoxContainer.new()
	columna.custom_minimum_size.x = 660
	columna.add_theme_constant_override("separation", 14)
	panel.add_child(columna)
	columna.add_child(Estilo.texto(titulo, 40, Estilo.SODIO))
	var cuerpo := Estilo.texto(texto, 23)
	cuerpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cuerpo.custom_minimum_size.x = 660
	columna.add_child(cuerpo)
	if extra != null:
		columna.add_child(extra)
	for opcion: Array in opciones:
		columna.add_child(Estilo.boton(opcion[0], opcion[1], opcion[2]))
	panel.visible = true
	panel.reset_size()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH

func resumen() -> String:
	return "Calidad %s%s · Tiempo %d:%02d · Abatidos %d · Colosos %d\nMarea máxima %d · FPS medio %d · peor cuadro %d ms (a los %d:%02d) · lógica %.1f ms · visión %.1f ms\nProceso %.1f ms · envío %.1f ms · órdenes %d" % [Calidad.NIVELES[Calidad.nivel].nombre, " −%d" % Calidad.recorte if Calidad.recorte > 0 else "", int(tiempo) / 60, int(tiempo) % 60, muertes.rastrero, muertes.coloso, pico_marea, roundi(cuadros / maxf(suma_delta, 0.01)), roundi(peor_ms), int(peor_en) / 60, int(peor_en) % 60, logica / maxi(cuadros, 1), luces_ms / maxi(cuadros, 1), proceso_ms / maxi(cuadros, 1), envio_ms / maxi(cuadros, 1), int(ordenes / maxi(cuadros, 1))]

func _terminar(titulo: String, texto: String, victoria: bool) -> void:
	terminado = true
	mandos.soltar()
	principal.sonido.motor(-1.0)
	principal.sonido.musica(0.0)
	principal.sonido.acecho(0.0, 1.0)
	# Lo que aprende la tripulación.
	var xp: int = int(muertes.rastrero / 20.0) + muertes.coloso * 15 + (300 if victoria else 0)
	var d: Dictionary = principal.datos
	d.chatarra += asegurado.chatarra
	d.aleacion += asegurado.aleacion
	d.xp += xp
	d.bajas += muertes.rastrero
	d.operaciones += 1
	if victoria:
		d.completadas += 1
	Guardado.guardar(d)
	var opciones := [["IR AL TALLER", principal.hangar, true]]
	if not victoria:
		if d.puestos.has(principal.mision):
			opciones = [["REINTENTAR DESDE EL PUESTO", principal.desplegar.bind(principal.mision, true), true], ["Ir al taller a mejorar", principal.hangar, false]]
		else:
			opciones.append(["Repetir", principal.desplegar.bind(principal.mision, false), false])
	_mostrar(titulo, "%s\n\nObtiene %d de chatarra, %d de aleación y %d de experiencia.\n\n%s" % [texto, asegurado.chatarra, asegurado.aleacion, xp, resumen()], opciones)
