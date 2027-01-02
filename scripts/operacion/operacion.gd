# Operación en el Corredor: ritmo, combate y botín.
extends Node2D

const Mundo := preload("res://scripts/operacion/mundo.gd")
const Leccion := preload("res://scripts/interfaz/leccion.gd")
const Marea := preload("res://scripts/operacion/marea.gd")
const Tanque := preload("res://scripts/operacion/tanque.gd")
const Colosos := preload("res://scripts/operacion/colosos.gd")
const Estallido := preload("res://scripts/operacion/estallido.gd")
const Particulas := preload("res://scripts/operacion/particulas.gd")
const Impactos := preload("res://scripts/operacion/impactos.gd")
const Atmosfera := preload("res://scripts/operacion/atmosfera.gd")
const Rendimiento := preload("res://scripts/nucleo/rendimiento.gd")
const Manadas := preload("res://scripts/operacion/manadas.gd")
const Voces := preload("res://scripts/operacion/voces.gd")
const Mandos := preload("res://scripts/interfaz/mandos_kit.gd")
const Tablero := preload("res://scripts/interfaz/tablero.gd")
const Mapa := preload("res://scripts/interfaz/mapa.gd")
const Guia := preload("res://scripts/operacion/guia.gd")
const Brillos := preload("res://scripts/operacion/brillos.gd")
const Unidades := preload("res://scripts/operacion/unidades.gd")
const Hallazgos := preload("res://scripts/operacion/hallazgos.gd")
const Eleccion := preload("res://scripts/interfaz/eleccion.gd")
const Escolta := preload("res://scripts/operacion/escolta.gd")
const Alturas := preload("res://scripts/operacion/alturas.gd")
const ImpactosReales := preload("res://scripts/operacion/impactos_reales.gd")
const Hogueras := preload("res://scripts/operacion/hogueras.gd")
const Parte := preload("res://scripts/interfaz/parte.gd")
const LaHorda := preload("res://scripts/operacion/horda/horda.gd")
const Navega := preload("res://scripts/operacion/navega.gd")
const Defensa := preload("res://scripts/operacion/defensa.gd")
const Ugv := preload("res://scripts/operacion/ugv.gd")
const Trepadores := preload("res://scripts/operacion/trepadores.gd")
const Aviacion := preload("res://scripts/operacion/aviacion.gd")
const Choques := preload("res://scripts/operacion/choques.gd")
const GrietasNegras := preload("res://scripts/operacion/grietas_negras.gd")
const Pantalla := preload("res://scripts/operacion/pantalla.gd")
# Cámara alta: caben tres vehículos y los edificios enteros. Se aleja más con la horda.
const ZOOM_CERCA := 0.57
const ZOOM_LEJOS := 0.48
# Las escenas guiadas sí se acercan a lo que cuentan.
const ZOOM_ESCENA := 0.75
const LATON := Color(0.80, 0.62, 0.30)
const MIRA_MINIMA := 170.0
# Casi blancas: tiñen el haz de los faros en cada disparo, y más rojas lo volvían rojo.
const LUZ_FUEGO := Color(1.0, 0.82, 0.58, 0.85)
const LUZ_BOCA := Color(1.0, 0.90, 0.72)
const RECARGA_UAV := 38.0
const RECARGA_CAZA := 52.0
const RECARGA_UGV := 57.0
const RECARGA_MQ9 := 62.0
const RECARGA_CBU105 := 81.0
const RECARGA_FAB3000 := 128.0
const RECARGA_GERAN3 := 48.0
const RECARGA_ARTILLERIA := 67.0
const RECARGA_FAB500 := 86.0
const RECARGA_A10 := 90.0
const RECARGA_HIPERSONICO := 105.0
const RECARGA_NUKE := 171.0
const DURACION_ENGANCHE := 3.0
const ALCANCE_CABLE := 240.0
# De gancho a gancho: 3.6 m de cable.
const LARGO_CABLE := 92.0
const FUEGO := Color(1.0, 0.6, 0.25, 0.9)
# Un vehículo caído vuelve a andar si te quedas a su lado estos segundos.
const AUXILIO := 4.0
const JUNTO := 210.0
const LEJISIMOS := Vector2(1e6, 1e6)

var principal: Node
var mundo: Node2D
var marea: MultiMeshInstance2D
# El que conduces tú. Los demás de la escuadra llevan su propia escolta.
var tanque: Node2D
var escuadra: Array[Node2D] = []
# Vehículos del mapa que nadie conduce todavía. Estorban, pero no pelean.
var parados: Array[Node2D] = []
# Los que todavía pueden pelear: son los que la horda ve, oye y persigue.
var en_pie: Array[Node2D] = []
# Sus sitios, para los sombreados; los que faltan quedan lejísimos.
var lugares := PackedVector2Array([LEJISIMOS, LEJISIMOS, LEJISIMOS, LEJISIMOS])
# Cuándo disparaste el cañón por última vez: hasta entonces los aliados no abren fuego.
var ultimo_tiro := -99.0
var colosos: Node2D
var unidades: Node
# Todo lo que la horda persigue: la escuadra primero y detrás las unidades.
var perseguidos: Array[Node2D] = []
var hallazgos: Node2D
# Abierta mientras se escoge el tanque del museo.
var eleccion: Control
# Calles con toda la luz encendida: la Horda no las aguanta. Lugar y radio.
var refugios: Array[Vector3] = []
var _ahuyenta := 0.0
var _lamina: TextureRect
var _capa: CanvasLayer
var voces: RefCounted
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
# Las que tumbaron los de la línea, sin contar las suyas ni las del apoyo.
var bajas_aliadas := 0
# Zumbido eléctrico del UGV más cercano, de 0 a 1.
var zumba_ugv := 0.0
var _corazon := 0.0
var _blanco := false
var _enojo := 0.0
var _golpe_visto := 0.0
var _final := 0.0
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
# Para las batallas grandes el guion abre más la vista: menos de 1 es más lejos.
var amplia := 1.0
var vista := Rect2()
var incendios: Array[Dictionary] = []
# Del vehículo que llevas al punto donde caerá su proyectil.
var punteria: Vector2:
	get: return tanque.punteria
	set(p): tanque.punteria = p
# Blanco que FUEGO eligió para este disparo; no cambia hasta que sale el proyectil.
var fijado := Vector2.INF
var espera_tiro := 0.0
var especiales: Array[Dictionary] = []
var sin_apuntar := 9.0
var espesor := 1.0
var ojos: Array[Dictionary] = []
var ondas: Array[Dictionary] = []
# Lo que recorre por segundo la onda de una grieta.
const ONDA := 1100.0
var estallido: Node
var impactos: MultiMeshInstance2D
var _charcos: Node2D
# Misiones a cielo abierto, sin niebla: se ve todo y la horda carga en tropel.
var abierto := false
var hogueras: Node2D
var trepadores: Node2D
var horda: Node2D
var navega := Navega.new()
var alturas: Node2D
var aviacion: Node2D
var choques: Node2D
var negras: Node2D
# El polvo que levantan las patas y las orugas va por debajo de los vehículos.
var polvo: MultiMeshInstance2D
# A qué paso corre el tiempo: al morir se frena.
var ritmo := 1.0
# Un golpe enorme congela la partida unos cuadros.
var frenazo := 0.0
# Explosión de cada arma en metros: hasta dónde hiere y hasta dónde llega el polvo.
const ALCANCES := {"gongchen": [1.8, 2.2], "cascavel": [2.9, 3.4], "m18": [2.8, 3.3], "su100": [3.4, 4.0], "isu122s": [3.7, 4.4], "is2": [3.9, 4.6], "kv2": [5.4, 6.6], "m8": [1.2, 1.5], "tipo58": [3.1, 3.6], "brdm1": [0.9, 1.1], "m4a3e8": [2.7, 3.2], "t34_85m": [3.1, 3.6], "m26": [3.4, 4.0], "abrams": [4.2, 5.0], "m7": [5.2, 6.4], "aliado": [3.8, 4.8]}
const DISPAROS := {"gongchen": ["tiro_76", 1.18], "cascavel": ["tiro_76", 0.94], "m18": ["tiro_76", 1.0], "su100": ["tiro_120", 1.12], "isu122s": ["tiro_120", 0.92], "is2": ["tiro_120", 0.94], "kv2": ["tiro_105", 0.84], "m8": ["tiro_30", 0.86], "tipo58": ["tiro_76", 0.98], "brdm1": ["tiro_30", 1.0], "m4a3e8": ["tiro_76", 1.06], "t34_85m": ["tiro_76", 0.96], "m26": ["tiro_76", 0.86], "abrams": ["tiro_120", 1.0], "m7": ["tiro_105", 1.0]}
var _cupulas_giro := {}
var _huellas := PackedVector2Array()
var _cuaja := 0.0
var _cupula := {}
var _estampida := 0.0

# Avanza el guion: solo suena mientras el juego corre, así las pausas no lo adelantan.
signal cuadro(delta: float)
# Escena guiada: el tanque espera y nadie te hiere.
var escena := false
var camara := Vector2.INF
var alumbrado := {}
var bengalas: Array[Dictionary] = []
# Ventanas con luz: {p, k (cuánto alumbra)}.
var ventanas: Array[Dictionary] = []
# Cuánto se acerca la cámara en una escena.
var acerca := 1.08
# Cuánto se apura la cámara al ir de un sitio a otro.
var suave := 1.0
var pantalla: Control
var _salto: Button
var _alumbra := 0.0
# Lo que ya aprendiste a usar.
var permite := {
	"canon": true, "uav": true, "caza": true, "ugv": true, "mq9": true, "cbu105": true,
	"geran3": true, "artilleria": true, "a10": true, "fab3000": true,
	"fab500": true, "hipersonico": true, "nuke": false
}
# Un punto que el guion quiere que mires.
var marca := Vector2.INF
var motor_parado := false
var tiempo := 0.0
# Lo que se te oye a ti. Para toda la escuadra, `bulla()`.
var ruido: float:
	get: return tanque.ruido
	set(r): tanque.ruido = r
# Ruidos con lugar: es lo que oyen las criaturas con cabeza. {p, fuerza, t, n}
var ruidos: Array[Dictionary] = []
var _cuenta_ruidos := 0
# El motor se apaga para toda la escuadra: callarse a medias no sirve.
# Lo que falta para que prenda. Solo arranca con el botón: la palanca no lo despierta.
var _arranca := 0.0
const ARRANQUE := 0.9
# Con decimales: en una misión repetida la chatarra rinde menos.
var botin := {"chatarra": 0.0, "aleacion": 0}
var rinde := 1.0
var asegurado := {"chatarra": 0, "aleacion": 0}
var proyectiles: Array[Dictionary] = []
var _salvas: Array[Dictionary] = []
var obuses: Array[Dictionary] = []
var mun_canon: String = "APFSDS"
var mun_mg: String = "FMJ"
var avisos_dados := {}
var explosion := Vector3.ZERO
var uav_cd := RECARGA_UAV
var caza_cd := RECARGA_CAZA
var ugv_cd := RECARGA_UGV
var mq9_cd := RECARGA_MQ9
var cbu105_cd := RECARGA_CBU105
var fab3000_cd := RECARGA_FAB3000
var geran3 := RECARGA_GERAN3
var artilleria := RECARGA_ARTILLERIA
var a10 := RECARGA_A10
var fab500_cd := RECARGA_FAB500
var hipersonico_cd := RECARGA_HIPERSONICO
var nuke_cd := RECARGA_NUKE
var recarga_uav := RECARGA_UAV
var recarga_caza := RECARGA_CAZA
var recarga_ugv := RECARGA_UGV
var recarga_mq9 := RECARGA_MQ9
var recarga_cbu105 := RECARGA_CBU105
var recarga_fab3000 := RECARGA_FAB3000
var recarga_geran3 := RECARGA_GERAN3
var recarga_artilleria := RECARGA_ARTILLERIA
var recarga_a10 := RECARGA_A10
var recarga_fab500 := RECARGA_FAB500
var recarga_hipersonico := RECARGA_HIPERSONICO
var recarga_nuke := RECARGA_NUKE
var _eventos_gem1: Array[Dictionary] = []
var _ks_listo := {
	"uav": true, "caza": true, "ugv": true, "mq9": true, "cbu105": true, "fab3000": true, "geran3": true,
	"artilleria": true, "a10": true, "fab500": true, "hipersonico": true, "nuke": true
}
var _remolcado: Node2D = null
var _enganchando_blanco: Node2D = null
var _enganchando_t := 0.0
var _enganchando_paso := 0
var _cable: Line2D
var telemetria: Telemetria
# La mira del pack y la línea de tiro: la línea se degrada hacia el blanco y la mira suma luz.
var _reticula: Sprite2D
var _linea_tiro: Line2D
var _mg_blanco := false
# Cuánto y hacia qué lado se comba el cable cuando va flojo.
var _comba := 0.0
var _aviso_remolque := 0.0
var _aviso_freno_taller := 0.0
var _abandonada := false
var sacudida := 0.0
var golpe_camara := Vector2.ZERO
var chasquido := 3.0
var terminado := false
var horda_en_escena := false
var pico_marea := 0
var cuadros := 0
var suma_delta := 0.0
# El peor cuadro ya jugando y cuándo pasó. El motor recorta delta a unos 150 ms, así que
# se mide con el reloj, y el primer segundo no cuenta: arrastra la carga de la misión.
var peor_ms := 0.0
var peor_en := 0.0
# Qué estaba pasando en ese cuadro, para saber de dónde viene el tirón.
var peor_por := ""
var ajustando := 0
var _grito := 0.0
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
	abierto = Misiones.ficha(principal.mision).get("abierto", false)
	atmosfera.abierto = abierto
	atmosfera.noche = float(Misiones.ficha(principal.mision).get("hora", 0.0))
	atmosfera.hora = atmosfera.noche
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
	estallido = Estallido.new()
	estallido.op = self
	restos = _particulas(lienzo, false, 0.6)
	add_child(estallido)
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
	var elegidos := Misiones.escuadra(principal.datos, principal.mision)
	for i in elegidos.size():
		var t := Tanque.new()
		t.preparar(Piezas.montar(Datos.vehiculo(elegidos[i]), Guardado.piezas(principal.datos, elegidos[i])).merged({"pinta": Camuflajes.cual(principal.datos, elegidos[i])}, true))
		escuadra.append(t)
	tanque = escuadra[0]
	mundo.vecino = Datos.vehiculo("m4a3e8" if elegidos[0] == "t34_85m" else "t34_85m")
	rinde = Misiones.RINDE_REPETIDA if Misiones.superada(principal.datos, principal.mision) else 1.0
	_formar(mundo.inicio)
	for t in escuadra:
		lienzo.add_child(t)
		if escuadra.size() > 1:
			t.escolta = Escolta.new(self, t)
			tree_exiting.connect(t.escolta.soltar)
	_repartir()
	unidades = Unidades.new()
	unidades.op = self
	unidades.preparar(lienzo)
	add_child(unidades)
	hallazgos = Hallazgos.new()
	hallazgos.op = self
	lienzo.add_child(hallazgos)
	lienzo.move_child(hallazgos, mundo.get_index() + 1)
	mundo.techos = Node2D.new()
	mundo.techos.draw.connect(mundo.dibujar_techos)
	lienzo.add_child(mundo.techos)
	impactos = ImpactosReales.new() if abierto else Impactos.new()
	impactos.op = self
	impactos.capacidad = 160 if not abierto else int(260 + 240 * minf(1.5, Calidad.efectos()))
	lienzo.add_child(impactos)
	_charcos = Node2D.new()
	_charcos.draw.connect(impactos.charcos.bind(_charcos))
	lienzo.add_child(_charcos)
	lienzo.move_child(_charcos, mundo.get_index() + 1)
	humo = _particulas(lienzo, false, 1.0)
	fuego = _particulas(lienzo, true, 1.0)
	if abierto:
		_abrir_cielo(lienzo)
	# El mismo fuego también se dibuja en la imagen de luz: por eso alumbra.
	atmosfera.luz.add_child(fuego.gemela())
	var mirada: ViewportTexture = atmosfera.vision.get_texture()
	(marea.material as ShaderMaterial).set_shader_parameter("vision", mirada)
	(marea.sombras.material as ShaderMaterial).set_shader_parameter("vision", mirada)
	(colosos.material as ShaderMaterial).set_shader_parameter("vision", mirada)
	if abierto:
		var todo := _todo_a_la_vista()
		for pintura: Material in [marea.material, marea.sombras.material, colosos.material]:
			(pintura as ShaderMaterial).set_shader_parameter("vision", todo)
			(pintura as ShaderMaterial).set_shader_parameter("oculta", 0.0)
	ojo = tanque.position
	_medir_vista()
	atmosfera.preparar()
	_capas()
	voces = Voces.new(self)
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
	principal.sonido.musica_estado("calma")
	var guion_nombre := Misiones.guion(principal.mision)
	var guion_res := load("res://scripts/operacion/%s.gd" % guion_nombre) as GDScript
	if guion_res != null:
		mision = guion_res.new()
	if mision == null:
		push_error("No se pudo cargar el guion de misión: %s" % guion_nombre)
		mision = (load("res://scripts/operacion/mision.gd") as GDScript).new()
	mision.op = self
	mandos.permite = permite
	if pantalla != null:
		pantalla._tapa = 0.0
		pantalla._tapa_va = 0.0
		pantalla._tapa_dura = 0.01
	add_child(mision)
	if not ojo.is_finite():
		ojo = tanque.position
	_encuadrar(0.0)
	atmosfera.avanzar(0.0)
	_premiar_hojas()
	mision.call_deferred("empezar", false)
	if Libreta.completa(principal.datos, Libreta.PUEBLO):
		_llama_tina()

# Lo que solo existe a cielo abierto, cada cosa en su altura.
func _abrir_cielo(lienzo: Node) -> void:
	polvo = ImpactosReales.new()
	polvo.op = self
	polvo.capacidad = int(160 + 220 * minf(1.5, Calidad.efectos()))
	lienzo.add_child(polvo)
	lienzo.move_child(polvo, marea.get_index() + 1)
	negras = GrietasNegras.new()
	negras.op = self
	lienzo.add_child(negras)
	lienzo.move_child(negras, mundo.get_index() + 1)
	choques = Choques.new()
	choques.op = self
	lienzo.add_child(choques)
	lienzo.move_child(choques, negras.get_index() + 1)
	trepadores = Trepadores.new()
	trepadores.op = self
	lienzo.add_child(trepadores)
	lienzo.move_child(trepadores, mundo.techos.get_index())
	hogueras = Hogueras.new()
	hogueras.op = self
	lienzo.add_child(hogueras)
	var sombras := Node2D.new()
	lienzo.add_child(sombras)
	alturas = Alturas.new()
	alturas.op = self
	alturas.preparar(lienzo)
	aviacion = Aviacion.new()
	aviacion.op = self
	lienzo.add_child(aviacion)
	aviacion.preparar(sombras)
	horda = LaHorda.new()
	horda.op = self
	lienzo.add_child(horda)
	horda.preparar(lienzo)
	var motas := preload("res://scripts/operacion/aire.gd").new()
	motas.op = self
	lienzo.add_child(motas)
	marea.tropel = true

func _avanzar_cielo(delta: float) -> void:
	polvo.reloj(tiempo)
	choques.avanzar(delta)
	hogueras.avanzar(delta)
	unidades.por_apoyo = true
	aviacion.avanzar(delta)
	unidades.por_apoyo = false
	horda.avanzar(delta)
	for k: int in marea.trepan:
		if k < marea.cantidad and marea.vida[k] > 0.0 and marea.presa[k] < perseguidos.size():
			var t: Node2D = perseguidos[marea.presa[k]]
			if is_instance_valid(t) and trepadores.subir(t, marea.pos[k], marea.talla[k]):
				marea.vida[k] = 0.0
	trepadores.avanzar(delta)
	# El suelo tiembla antes de que lleguen.
	var cerca := 0.0
	for g in marea.MANADAS:
		if marea.vivos[g] > 0:
			cerca += marea.vivos[g] * clampf(1.0 - tanque.position.distance_to(marea.centro[g]) / 2300.0, 0.0, 1.0)
	_estampida = clampf(cerca / 420.0, 0.0, 1.0)
	principal.sonido.lazo("b_estampida", _estampida, delta, lerpf(0.88, 1.05, _estampida))
	principal.sonido.lazo("b_garganta", 0.0, delta)
	if _estampida > 0.5 and not tanque.caido:
		sacudida = maxf(sacudida, 0.9 * _estampida)

# Una explosión: de cerca, seca y enorme; de lejos, el retumbo, que además tarda en llegar.
func retumba(p: Vector2, volumen: float = 0.0, tono: float = 1.0) -> void:
	var lejos: float = p.distance_to(tanque.position)
	var tarda := lejos / 25.6 / 343.0
	if tarda > 0.03:
		await get_tree().create_timer(tarda).timeout
	# El golpe seco se pierde con la distancia; el trueno grave llega a todo el valle.
	if lejos < 2600.0:
		sonido("estalla_cerca", volumen + lerpf(1.0, -12.0, lejos / 2600.0), tono)
	if lejos > 500.0:
		sonido("estalla_lejos", volumen + lerpf(1.0, -6.0, clampf(lejos / 6000.0, 0.0, 1.0)), tono)

# Desgaste continuo: los que llevas encima arrancan piezas sin parar.
func roer(dano: float) -> void:
	if escena or invulnerable or tanque.caido:
		return
	tanque.integridad = maxf(tanque.maxima * mision.piso, tanque.integridad - dano * (1.0 - float(tanque.v.blindaje)) * mision.dureza)

# Tú delante, los demás a los lados y la artillería detrás.
func _formar(donde: Vector2) -> void:
	for i in escuadra.size():
		var sitio := Vector2.ZERO
		if i > 0:
			sitio = Vector2(-300.0, 0.0) if escuadra[i].v.has("curvo") else Vector2(-430.0, 0.0) if i == 3 else Vector2(-150.0, 170.0 if i == 1 else -170.0)
		var mira: float = mundo.datos.get("rumbo", 0.0)
		escuadra[i].position = mundo.ajustar(donde + sitio.rotated(mira), escuadra[i].radio)
		escuadra[i].rumbo = mira
		escuadra[i].torre = mira
		escuadra[i].giro_torre = 0.0
		escuadra[i].punteria = Vector2.from_angle(mira) * 420.0
	_contar()

func _contar() -> void:
	en_pie.clear()
	for i in escuadra.size():
		lugares[i] = LEJISIMOS if escuadra[i].caido else escuadra[i].position
		if not escuadra[i].caido:
			en_pie.append(escuadra[i])
	if en_pie.is_empty():
		en_pie.append(tanque)

# Los que no llevas tú, en el orden de sus botones.
func aliados() -> Array[Node2D]:
	var otros: Array[Node2D] = []
	var yo := escuadra.find(tanque)
	for i in range(1, escuadra.size()):
		otros.append(escuadra[(yo + i) % escuadra.size()])
	return otros

# Deja un vehículo quieto y a oscuras, hasta que alguien lo ponga en marcha.
func aparcar(id: String, donde: Vector2, rumbo: float) -> Node2D:
	var t := Tanque.new()
	t.preparar(Piezas.montar(Datos.vehiculo(id), Guardado.piezas(principal.datos, id)).merged({"pinta": Camuflajes.cual(principal.datos, id)}, true))
	t.position = donde
	t.rumbo = rumbo
	t.torre = rumbo
	t.faros = false
	t.corriente = 0.0
	t.caido = true
	tanque.add_sibling(t)
	parados.append(t)
	return t

# Se une a mitad de misión: desde ahora ve, alumbra y pelea con los demás.
func sumar(t: Node2D) -> void:
	parados.erase(t)
	t.caido = false
	t.faros = true
	escuadra.append(t)
	for uno in escuadra:
		if uno.escolta == null:
			uno.escolta = Escolta.new(self, uno)
			tree_exiting.connect(uno.escolta.soltar)
	atmosfera.mirar_por(t)
	_contar()
	_repartir()

# Con dos a tu lado, cada uno se queda en el costado que ya tenía.
func _repartir() -> void:
	var lados := aliados().filter(func(t: Node2D) -> bool: return not t.v.has("curvo"))
	if lados.size() < 2:
		return
	lados.sort_custom(func(a: Node2D, b: Node2D) -> bool: return tanque.to_local(a.position).rotated(-tanque.rumbo).y < tanque.to_local(b.position).rotated(-tanque.rumbo).y)
	lados[0].escolta.al_costado(-1.0)
	lados[-1].escolta.al_costado(1.0)
	for i in range(1, lados.size() - 1):
		lados[i].escolta.a_la_cola()

# El vehículo en pie más próximo a un sitio.
func presa(p: Vector2) -> Node2D:
	var mejor := en_pie[0]
	for i in range(1, en_pie.size()):
		if p.distance_squared_to(en_pie[i].position) < p.distance_squared_to(mejor.position):
			mejor = en_pie[i]
	return mejor

# Lo mismo, contando a las unidades que pelean a tu lado.
func acosado(p: Vector2) -> Node2D:
	var mejor := presa(p)
	for u in unidades.blancos:
		if is_instance_valid(u) and p.distance_squared_to(u.position) < p.distance_squared_to(mejor.position):
			mejor = u
	return mejor

# Distancia de un sitio a la escuadra.
func distancia(p: Vector2) -> float:
	return p.distance_to(presa(p).position)

# Lo que se oye al más ruidoso de todos.
func bulla() -> float:
	var alto := 0.0
	for t in en_pie:
		alto = maxf(alto, t.ruido)
	return alto

# Repara a toda la escuadra: 0,2 es la quinta parte de cada uno.
func aliviar(parte: float) -> void:
	for t in en_pie:
		t.integridad = minf(t.maxima, t.integridad + t.maxima * parte)
		_parchar(t, parte)

# Los sonidos de un aliado llegan más flojos cuanto más lejos anda.
func _apagado(t: Node2D) -> float:
	return 0.0 if t == tanque else lerpf(-5.0, -22.0, clampf(t.position.distance_to(tanque.position) / 1400.0, 0.0, 1.0))

func _particulas(escena: Node, aditivo: bool, parte: float) -> MultiMeshInstance2D:
	var nodo := Particulas.new()
	nodo.aditivo = aditivo
	nodo.capacidad = int(Calidad.v("particulas") * parte)
	escena.add_child(nodo)
	return nodo

func _todo_a_la_vista() -> Texture2D:
	var blanca := Image.create(4, 4, false, Image.FORMAT_RGB8)
	blanca.fill(Color.WHITE)
	return ImageTexture.create_from_image(blanca)

func _capas() -> void:
	# Marcas de puntería: siempre por encima de la niebla.
	capa_avisos = CanvasLayer.new()
	capa_avisos.layer = 2
	add_child(capa_avisos)
	var mirada: ViewportTexture = atmosfera.vision.get_texture()
	(marea.ascuas.material as ShaderMaterial).set_shader_parameter("vision", _todo_a_la_vista() if abierto else mirada)
	capa_avisos.add_child(marea.ascuas)
	var savia := Node2D.new()
	var lumbre := ShaderMaterial.new()
	lumbre.shader = load("res://scripts/operacion/savia.gdshader")
	savia.material = lumbre
	savia.draw.connect(colosos.savia.bind(savia))
	capa_avisos.add_child(savia)
	_savia = savia
	telemetria = Telemetria.new()
	telemetria.preparar(self)
	add_child(telemetria)
	avisos = Node2D.new()
	avisos.draw.connect(_dibujar_avisos)
	capa_avisos.add_child(avisos)
	_linea_tiro = Line2D.new()
	_linea_tiro.texture = _trama_punteada()
	_linea_tiro.texture_mode = Line2D.LINE_TEXTURE_TILE
	_linea_tiro.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var va := Gradient.new()
	va.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.16)])
	va.offsets = PackedFloat32Array([0.0, 0.12, 1.0])
	_linea_tiro.gradient = va
	avisos.add_child(_linea_tiro)
	_reticula = Sprite2D.new()
	_reticula.texture = preload("res://arte/ui/miras_tacticas_pack_2x2.jpg")
	_reticula.region_enabled = true
	_reticula.region_filter_clip_enabled = true
	var suma := CanvasItemMaterial.new()
	suma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_reticula.material = suma
	avisos.add_child(_reticula)
	# BUG-21: cable de acero trenzado, a ras de los cascos y con la luz del terreno.
	_cable = Line2D.new()
	_cable.width = 8.5
	_cable.texture = preload("res://arte/fijos/cable_remolque.png")
	_cable.texture_mode = Line2D.LINE_TEXTURE_TILE
	_cable.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_cable.joint_mode = Line2D.LINE_JOINT_ROUND
	_cable.visible = false
	_cable.z_index = 2
	mundo.get_parent().add_child(_cable)
	var capa := CanvasLayer.new()
	capa.layer = 3
	add_child(capa)
	_capa = capa
	herida = ColorRect.new()
	herida.mouse_filter = Control.MOUSE_FILTER_IGNORE
	herida.color = Color(0.20, 0.02, 0.015, 0.0)
	var borde := ShaderMaterial.new()
	borde.shader = load("res://scripts/operacion/herida.gdshader")
	herida.material = borde
	capa.add_child(herida)
	herida.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pantalla = Pantalla.new()
	pantalla.op = self
	capa.add_child(pantalla)
	var tapa: Control = pantalla.tapa()
	capa.add_child(tapa)
	tapa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tablero = Tablero.new()
	tablero.op = self
	capa.add_child(tablero)
	mandos = Mandos.new()
	mandos.al_soltar = principal.datos.disparo == 1
	mandos.puestos = principal.datos.botones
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
	mandos.a10.connect(_pedir_a10)
	mandos.geran3.connect(_pedir_geran3)
	mandos.nuke.connect(_pedir_nuke)
	mandos.cable.connect(_alternar_cable)
	mandos.cambiar_mun.connect(_ciclar_mun_canon)
	mandos.cambiar_mg.connect(_ciclar_mun_mg)
	mandos.cambiar.connect(cambiar)
	if tanque != null and tanque.v.has("sin_mg"):
		mandos.etiqueta_mg = "—"
	_salto = Estilo.boton("SALTAR", func() -> void:
		tablero.salta_todo = true
		_salto.visible = false, false)
	_salto.visible = false
	capa.add_child(_salto)
	_salto.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_salto.offset_left = -190.0
	_salto.offset_right = -36.0
	_salto.offset_top = 18.0
	_salto.offset_bottom = 66.0
	panel = PanelContainer.new()
	panel.visible = false
	panel.add_theme_stylebox_override("panel", Papel.hoja_suelta())
	capa.add_child(panel)

func sonido(nombre: String, volumen: float = 0.0, tono: float = 1.0) -> void:
	principal.sonido.tocar(nombre, volumen, tono)

func en_pantalla(p: Vector2) -> Vector2:
	return (p - ojo - temblor) * zoom + get_viewport_rect().size * 0.5

func detenido() -> bool:
	# BUG-25: a plena luz el combate sigue con el mapa abierto y los puntos se mueven de verdad.
	return panel.visible or mapa.abierto and not abierto or eleccion != null or (leccion.activa and not leccion.libre())

func _ver_mapa() -> void:
	if terminado or panel.visible or leccion.activa:
		return
	mapa.abierto = not mapa.abierto
	if mapa.abierto:
		mapa.centrar()
	mandos.viendo_mapa = mapa.abierto
	tablero.visible = not mapa.abierto
	mandos.soltar()
	principal.sonido.motor(-1.0)
	sonido("recarga", -8.0)

# --- Objetivos ---

func objetivo() -> String:
	return mision.orden if mision != null else ""

func meta() -> Vector2:
	# BUG-19: con un vehículo a remolque, la flecha lleva a la bahía de reparación, no al frente.
	if _remolcado != null and is_instance_valid(_remolcado):
		var bahia: Vector2 = _bahia_cercana()
		if bahia != Vector2.INF:
			return bahia
	return mision.destino if mision != null else Vector2.ZERO

func _bahia_cercana() -> Vector2:
	var mejor := Vector2.INF
	for o: Dictionary in especiales:
		if o.tipo == "estacion" and not o.has("oculto") and float(o.reserva) > 0.0 and (mejor == Vector2.INF or tanque.position.distance_to(o.p) < tanque.position.distance_to(mejor)):
			mejor = o.p
	return mejor

# Ganchos: el trasero de quien tira y el delantero de quien va a remolque.
func _gancho_atras(t: Node2D) -> Vector2:
	return t.position - (t.frente() as Vector2) * (float(t.casco().x) * 0.97)

func _gancho_delante(t: Node2D) -> Vector2:
	return t.position + Vector2.from_angle(float(t.rumbo)) * (float(t.casco().x) * 0.97)

# Marcas del mapa: [icono, lugar, color, nombre].
func hitos() -> Array:
	var lista := []
	for o in especiales:
		if o.tipo == "grieta" and o.has("dormida"):
			continue
		if o.tipo == "grieta":
			lista.append(["grieta" if o.vivo else "sellada", o.p, Estilo.VENENO if o.vivo else Estilo.GRIS, "Grieta" if o.vivo else "Sellada"])
		elif o.tipo == "estacion":
			lista.append(["estacion", o.p, Estilo.ROJO if o.reserva > 0.0 else Estilo.GRIS, ("Reparación" if o.has("campana") else "Taller") if o.reserva > 0.0 else "Agotado"])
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

# Se desactivaron los puntos de guardado intermedios: si sale de la misión, empieza de cero.
func guardar_punto(_dato: Variant) -> void:
	pass

# Cambia el vehículo que llevas por otro, en otro sitio.
func relevar(id: String, donde: Vector2, rumbo: float) -> void:
	var deja := tanque
	var t := Tanque.new()
	t.preparar(Piezas.montar(Datos.vehiculo(id), Guardado.piezas(principal.datos, id)).merged({"pinta": Camuflajes.cual(principal.datos, id)}, true))
	t.position = donde
	t.rumbo = rumbo
	t.torre = rumbo
	deja.add_sibling(t)
	escuadra[escuadra.find(deja)] = t
	tanque = t
	atmosfera.olvidar(deja)
	atmosfera.mirar_por(t)
	deja.queue_free()
	fijado = Vector2.INF
	punteria = Vector2.from_angle(rumbo) * 420.0
	principal.sonido.elegir_motor(t.v.motor, float(t.v.get("motor_tono", 1.0)))
	perseguidos.clear()
	_contar()

# Quien quiera sacar un tanque del museo.
func elegir_tanque() -> String:
	eleccion = Eleccion.new()
	_capa.add_child(eleccion)
	mandos.soltar()
	var cual: String = await eleccion.elegido
	eleccion.queue_free()
	eleccion = null
	return cual

# Escena contada con la cámara: fuera mandos y mapa, quedan la voz y el botón de saltar.
func cine(si: bool) -> void:
	escena = si
	mandos.visible = not si
	mapa.visible = not si
	tablero.solo_voz = si
	tablero.salta_todo = false
	if not si and pantalla != null:
		pantalla._tapa = 0.0
		pantalla._tapa_va = 0.0
		pantalla._tapa_dura = 0.01
	mandos.soltar()
	_salto.visible = si

# Una pregunta corta: el juego espera la respuesta. Cada opción es [rótulo, lo que devuelve].
func preguntar(titulo: String, texto: String, opciones: Array) -> int:
	var dio := [-1]
	var botones := []
	for i in opciones.size():
		botones.append([opciones[i], func() -> void: dio[0] = i, i == 0])
	principal.sonido.motor(-1.0)
	_mostrar(titulo, texto, botones)
	while dio[0] < 0:
		await get_tree().process_frame
	_cerrar_panel()
	return dio[0]

# Una ilustración a pantalla completa: solo queda quien habla.
func ilustrar(cual: String) -> void:
	escena = true
	mandos.visible = false
	mapa.visible = false
	tablero.solo_voz = true
	if _lamina == null:
		_lamina = TextureRect.new()
		_lamina.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_lamina.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_lamina.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_capa.add_child(_lamina)
		_capa.move_child(_lamina, 0)
		_lamina.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lamina.texture = load("res://arte/%s.jpg" % cual)
	_lamina.modulate = Color(0, 0, 0)
	_lamina.scale = Vector2.ONE
	var entra := create_tween()
	entra.tween_property(_lamina, "modulate", Color.WHITE, 0.9)

func quitar_ilustracion() -> void:
	if _lamina != null:
		_lamina.queue_free()
		_lamina = null
	mandos.visible = true
	mapa.visible = true
	tablero.solo_voz = false
	escena = false

# Cuando lo que había que cuidar se pierde.
func perder(titulo: String, texto: String) -> void:
	if terminado:
		return
	_guardar_botin(0.5)
	_terminar(titulo, texto, false)

# Respiro de misión: repara y recarga, sin guardar punto de reanudación.
func _puesto() -> void:
	for t in escuadra:
		t.caido = false
	_contar()
	aliviar(2.0)
	artilleria = recarga_artilleria
	a10 = recarga_a10
	mision.tras_puesto()

func ganar() -> void:
	_guardar_botin(1.0)
	var d: Dictionary = principal.datos
	var ficha := Misiones.ficha(principal.mision)
	var primera := not Misiones.superada(d, principal.mision)
	var extra: Array = ficha.premio if primera else ficha.repetir
	asegurado.chatarra += int(extra[0] * mision.premio)
	asegurado.aleacion += int(extra[1])
	d.puestos.erase(principal.mision)
	if primera:
		d.avance = Misiones.lugar(principal.mision) + 1
		var nuevo := Misiones.premia(d, principal.mision)
		if nuevo != "":
			Guardado.agregar(d, nuevo)
			d.estrena = nuevo
	if principal.mision == "prologo":
		d.tutorial = 0
	_terminar(ficha.final[0], ficha.final[1 if primera else 2] + mision.parte(), true)

# --- Lo que pide el guion ---

func apagar_motor(parar: bool) -> void:
	if parar and not motor_parado:
		principal.sonido.apagar_motor()
	elif not parar and motor_parado:
		principal.sonido.arrancar_motor()
	motor_parado = parar
	_arranca = 0.0
	if parar:
		ruido = 0.0

# El botón del motor. Arrancar cuesta un segundo y se oye.
func _llave() -> void:
	if escena or terminado or not bool(permite.get("motor", false)) or _arranca > 0.0:
		return
	if motor_parado:
		_arranca = ARRANQUE
		sonido("arranque", -3.0)
		sonar(tanque.position, 40.0)
	else:
		var queda := ruido
		apagar_motor(true)
		# Lo que ya sonó tarda en apagarse: callarse no borra un cañonazo.
		ruido = queda

func _arrancar(delta: float) -> void:
	mandos.modulate.a = move_toward(mandos.modulate.a, 0.0 if escena else 1.0, delta * 3.0)
	mandos.insiste = motor_parado and not escena and _arranca <= 0.0 and mandos.mover != Vector2.ZERO
	if mandos.insiste and not tablero.hablando():
		_avisar("apagado", "El motor está apagado. Toque ENCENDER y espere a que prenda.")
	if _arranca <= 0.0:
		return
	_arranca -= delta
	if _arranca <= 0.0:
		motor_parado = false
		principal.sonido.arrancar_motor(false)

# Algo sonó en un sitio concreto. Se recuerda tres segundos, y como mucho 24 a la vez.
func sonar(p: Vector2, fuerza: float) -> void:
	_cuenta_ruidos += 1
	ruidos.append({"p": p, "fuerza": fuerza, "t": 3.0, "n": _cuenta_ruidos})
	if ruidos.size() > 24:
		ruidos.pop_front()

func _apagar_ruidos(delta: float) -> void:
	for i in range(ruidos.size() - 1, -1, -1):
		ruidos[i].t -= delta
		if ruidos[i].t <= 0.0:
			ruidos.remove_at(i)

func apuntar_a(p: Vector2) -> void:
	punteria = (p - tanque.position).limit_length(float(tanque.v.alcance))
	sin_apuntar = 0.0

# La grieta nace diminuta, se expande hasta su tamaño final y detona una onda expansiva sónica.
func abrir_grieta(o: Dictionary, dura: float) -> void:
	o.erase("dormida")
	o.erase("sello")
	o.vivo = true
	o["guardia"] = true
	o.abre = 0.04
	sonido("desgarro", 1.5, 0.85)
	var va := 0.0
	var boom_hecho := false
	while va < 1.0:
		va = minf(1.0, va + await cuadro / maxf(0.25, dura))
		var e := ease(va, -2.1)
		o.abre = maxf(0.04, e)
		sacudida = maxf(sacudida, 3.5 + 10.0 * sin(va * PI))
		var r: float = float(o.t.x) * 0.45 * float(o.abre)
		if not boom_hecho and va >= 0.78:
			boom_hecho = true
			var tope := clampf(float(o.t.x) * 4.2, 1300.0, 2600.0)
			if estallido != null:
				estallido.soltar_onda(o.p, tope, 0.0)
			sonido("estalla_cerca", 4.5, 0.52)
			sonido("estalla_lejos", 3.5, 0.56)
			sonido("explosion", 3.0, 0.48)
			sacudida = maxf(sacudida, 20.0)
			Calidad.vibrar(200)
		for i in tantas(3.0):
			var a := Vector2.from_angle(randf() * TAU)
			humo.soltar(o.p + a * r * randf_range(1.1, 2.0), a * randf_range(80.0, 220.0) if boom_hecho else (a.orthogonal() * 0.7 - a) * randf_range(90.0, 210.0), 22.0, 18.0, randf_range(0.5, 0.95), Color(0.42, 0.40, 0.36, 0.28))
	o.abre = 1.0

# --- Bucle ---

func _notification(que: int) -> void:
	# Volver de otra aplicación no es un tirón.
	if que == NOTIFICATION_APPLICATION_RESUMED:
		_reloj_cuadro = Time.get_ticks_usec()

func _process(delta: float) -> void:
	var ahora := Time.get_ticks_usec()
	var real := (ahora - _reloj_cuadro) / 1000.0
	_reloj_cuadro = ahora
	if mapa.abierto and not abierto and not terminado and not panel.visible:
		_recargar_apoyos(minf(delta, 0.05))
	if terminado or detenido():
		return
	cuadros += 1
	suma_delta += delta
	if suma_delta > 1.0 and real > peor_ms:
		peor_ms = real
		peor_en = tiempo
		peor_por = ", ajuste" if ajustando > 0 else ", estallido" if estallido.ocupado() else ""
	ajustando -= 1
	proceso_ms += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	ordenes += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	envio_ms += RenderingServer.get_frame_setup_time_cpu()
	for marco: Viewport in medidos:
		envio_ms += RenderingServer.viewport_get_measured_render_time_cpu(marco.get_viewport_rid())
	frenazo -= delta
	delta = minf(delta, 0.05) * (ritmo if frenazo <= 0.0 else 0.04)
	tiempo += delta
	for grupo: Node in [humo, fuego, restos, impactos]:
		grupo.reloj(tiempo)
	_apuntar(delta)
	_arrancar(delta)
	_apagar_ruidos(delta)
	voces.avanzar(delta)
	_mover(tanque, delta, Vector2.ZERO if escena or motor_parado or leccion.activa else mandos.mover)
	_actualizar_remolque(delta)
	for t in escuadra:
		if t != tanque:
			t.escolta.avanzar(delta)
			_mover(t, delta, t.escolta.mando)
	_contar()
	zumba_ugv = 0.0
	unidades.avanzar(delta)
	principal.sonido.lazo("b_ugv", zumba_ugv * 0.6, delta)
	perseguidos.assign(en_pie + unidades.blancos)
	manadas.avanzar(delta)
	_estaciones(delta)
	_guiar(delta)
	_medir_vista()
	var antes := Time.get_ticks_usec()
	mundo.rutas.avanzar(perseguidos, atmosfera)
	if not colosos.lista.is_empty():
		mundo.rutas_anchas.avanzar(perseguidos, atmosfera)
	marea.acechan = not mision.cerco and not abierto
	marea.avanzar(delta, perseguidos, 172.0, vista, mundo.rutas, en_pie.size(), escena and not horda_en_escena)
	logica += (Time.get_ticks_usec() - antes) / 1000.0
	_grito -= delta
	if not escena and marea.acometidas > 24 and _grito <= 0.0:
		_grito = 7.0
		sonido("aullido", -7.0, randf_range(1.15, 1.35))
	marea.acometidas = int(marea.acometidas * 0.8)
	if abierto:
		_avanzar_cielo(delta)
	_polvareda()
	pico_marea = maxi(pico_marea, marea.cantidad)
	if not escena:
		for t in en_pie:
			if abierto:
				_contacto_real(t, delta)
			else:
				_contacto(t, delta)
	colosos.avanzar(delta)
	_armas(delta)
	_recoger_caidos()
	if _abrir > 0.0:
		_abrir -= delta
		if _abrir <= 0.0:
			_puesto()
	hallazgos.avanzar()
	_ahuyentar(delta)
	if _lamina != null:
		_lamina.pivot_offset = _lamina.size * 0.5
		_lamina.scale += Vector2.ONE * delta * 0.006
	mision.avanzar(delta)
	cuadro.emit(delta)
	if terminado:
		return
	_ambientar(delta)
	mundo.vista = vista
	mundo.ojo = ojo
	mundo.quien = tanque.position if camara == Vector2.INF else camara
	mundo.dibujar(tiempo)
	_tender_linea()
	avisos.queue_redraw()
	_savia.queue_redraw()
	(marea.ascuas.material as ShaderMaterial).set_shader_parameter("tiempo", tiempo)
	(marea.ascuas.material as ShaderMaterial).set_shader_parameter("bocas", manadas.neblina)
	(marea.ascuas.material as ShaderMaterial).set_shader_parameter("vehiculos", lugares)
	_auxiliar(delta)
	for t in escuadra:
		if t.integridad <= 0.0 and not t.caido:
			_caer(t)
	if tanque.caido and abierto:
		return
	if tanque.caido:
		# Se ve cómo estalla antes de contar lo perdido.
		_final += delta
		if _final < 2.6:
			return
		_guardar_botin(0.5)
		_terminar("VEHÍCULO DESTRUIDO" if escuadra.size() == 1 else "ESCUADRA DESTRUIDA", "Perdió la mitad de lo que no había puesto a salvo.", false)

# De lejos la luz los llama; una calle entera encendida les duele.
func _ahuyentar(delta: float) -> void:
	_ahuyenta -= delta
	if _ahuyenta > 0.0 or refugios.is_empty():
		return
	_ahuyenta = 0.3
	var cerca := refugios[0]
	for r in refugios:
		if tanque.position.distance_squared_to(Vector2(r.x, r.y)) < tanque.position.distance_squared_to(Vector2(cerca.x, cerca.y)):
			cerca = r
	marea.espantar(Vector2(cerca.x, cerca.y), cerca.z * 0.8, cerca.z)

# --- Escuadra ---

func _caer(t: Node2D) -> void:
	if abierto and not escuadra.any(func(otro: Node2D) -> bool: return otro != t and not otro.caido):
		_morir(t)
		return
	t.caido = true
	t.integridad = 0.0
	t.auxilio = 0.0
	t.marcha = 0.0
	t.impulso = Vector2.ZERO
	t.faros = false
	unidades.estallar(t.position, t.v.get("clase", "medio") if not t.v.has("curvo") else "artilleria", t)
	unidades.lanzar(t.v.torreta, t.position, 190.0, t.torre)
	sonido("muere_tanque", 2.5, 1.04)
	atmosfera.destello(t.position, 520.0, Color(1.0, 0.65, 0.28, 0.85), 0.22, 0.6)
	sacudida = maxf(sacudida, 18.0)
	_contar()
	if en_pie[0].caido:
		return
	if t == tanque:
		_conducir(presa(t.position))
	tablero.anunciar("%s FUERA DE COMBATE" % str(t.v.nombre).to_upper())
	tablero.radio("El %s está inmovilizado y ardiendo. Engánchelo con el cable y llévelo al taller para repararlo." % t.v.nombre)

# Tu propia muerte: se te prende la munición, hay un instante en que ya lo sabes, y revienta.
# Después no pasa nada: el casco arde, los oídos pitan y ellos siguen de largo.
func _morir(t: Node2D) -> void:
	t.caido = true
	t.integridad = 0.0
	t.marcha = 0.0
	t.impulso = Vector2.ZERO
	mandos.soltar()
	escena = true
	principal.sonido.motor(-1.0)
	principal.sonido.musica(0.0)
	principal.sonido.musica_estado("calma")
	sonido("muere_tanque", 4.0)
	_golpe_visto = 1.0
	Calidad.vibrar(1300)
	ritmo = 0.55
	var va := 0.0
	while va < 1.3:
		var delta: float = await cuadro
		var real := delta / maxf(ritmo, 0.05)
		va += real
		ritmo = lerpf(0.55, 0.22, va / 1.3)
		sacudida = maxf(sacudida, 4.0 + 14.0 * va)
		var alto: float = va / 1.3
		var p: Vector2 = t.anillo() + Vector2(randf_range(-16, 16), randf_range(-12, 12))
		# Chorros de fuego por las escotillas, cada vez más largos.
		impactos.lamina(impactos.LENGUA, p + Vector2(0, -60.0 * alto - 26.0), 46.0 + 70.0 * alto, 30.0, 0.16, Color.WHITE, 0.0, -PI / 2.0 + randf_range(-0.22, 0.22))
		impactos.chispa(p, 40.0 * alto + 14.0)
		atmosfera.destello(t.position, 500.0 + 500.0 * alto, Color(1.0, 0.70, 0.36, 0.7), 0.1, 0.5)
		if terminado:
			return
	t.deshecho = true
	t.faros = false
	t.queue_redraw()
	atmosfera.ciega = 1.0
	ritmo = 0.16
	var clase_t: String = str(t.v.get("clase", "medio"))
	unidades.estallar(t.position, clase_t, t)
	unidades.lanzar(t.v.torreta, t.position, 230.0, t.torre)
	trepadores.barrer(t, Vector2.INF, 1.0)
	var pf_t: Array = unidades.FUEGO_CLASE.get(clase_t, unidades.FUEGO_CLASE.medio)
	hogueras.prender(t.position, float(pf_t[0]), float(pf_t[1]))
	sacudida = 60.0
	Calidad.vibrar(700)
	sonido("pitido", -4.0)
	mandos.visible = false
	va = 0.0
	while va < 7.2:
		var delta: float = await cuadro
		va += delta / maxf(ritmo, 0.05)
		ritmo = lerpf(0.16, 1.0, smoothstep(0.7, 2.8, va))
		amplia = lerpf(amplia, 0.62, 0.004)
		if va < 2.5 and randf() < 0.12:
			impactos.estallar(t.position + Vector2.from_angle(randf() * TAU) * 40.0, 60.0)
		if terminado:
			return
	ritmo = 1.0
	_terminar("SU TANQUE FUE DESTRUIDO", mision.parte(), false)

# Un aliado caído NO se repara solo: es obligatorio engancharlo con el cable y llevarlo a un taller.
func _auxiliar(delta: float) -> void:
	_aviso_remolque = maxf(0.0, _aviso_remolque - delta)
	for t in escuadra:
		if not t.caido or t.deshecho:
			continue
		if _remolcado != t:
			if randf() < delta * 14.0:
				var pf: Vector2 = t.position + Vector2(randf_range(-26, 26), randf_range(-16, 16))
				fuego.soltar(pf, Vector2(randf_range(-18, 18), randf_range(-65, -28)), randf_range(16.0, 26.0), -8.0, randf_range(0.32, 0.58), Color(1.0, 0.58, 0.22, 0.88), fuego.BRILLO)
			if randf() < delta * 8.0:
				var pc: Vector2 = t.position + Vector2(randf_range(-22, 22), randf_range(-14, 14))
				fuego.soltar(pc, Vector2(randf_range(-35, 35), randf_range(-120, -60)), 3.2, 0.0, randf_range(0.35, 0.7), Color(1.0, 0.78, 0.36, 0.95), fuego.CHISPA)
				atmosfera.destello(t.position, 240.0, Color(1.0, 0.52, 0.20, 0.55), 0.14, 0.0)
			if randf() < delta * 9.0:
				humo.soltar(t.position + Vector2(randf_range(-30, 30), randf_range(-20, 20)), Vector2(randf_range(10, 50), -80), 26.0, 44.0, randf_range(1.4, 2.6), Color(0.09, 0.085, 0.08, 0.55))
		elif randf() < delta * 4.0:
			humo.soltar(t.position + Vector2(randf_range(-22, 22), randf_range(-14, 14)), Vector2(randf_range(10, 40), -55), 18.0, 32.0, randf_range(0.9, 1.5), Color(0.24, 0.22, 0.20, 0.35))
		var taller := _taller_en(t.position)
		var detenido_en_zona: bool = absf(tanque.marcha) < 28.0
		var remolcado_en_taller: bool = _remolcado == t and not taller.is_empty() and detenido_en_zona
		if remolcado_en_taller:
			t.auxilio = clampf(t.auxilio + (delta / AUXILIO) * 2.6, 0.0, 1.0)
			taller.reserva = maxf(0.0, float(taller.reserva) - delta * 0.05)
			sonido("taller", -8.0)
			if randf() < delta * 18.0:
				var p_chispa: Vector2 = t.position + Vector2(randf_range(-52, 52), randf_range(-34, 34))
				atmosfera.destello(p_chispa, 260.0, Color(1.0, 0.90, 0.72, 0.8), 0.09, 0.0)
				for i in tantas(4):
					fuego.soltar(p_chispa, Vector2.from_angle(randf() * TAU) * randf_range(120, 400), 4.0, 0.0, 0.34, Color(1.0, 0.92, 0.76), fuego.CHISPA)
		else:
			t.auxilio = clampf(t.auxilio - delta / AUXILIO, 0.0, 1.0)
			if _remolcado == null and _enganchando_blanco == null and t != tanque and distancia(t.position) < JUNTO and _aviso_remolque <= 0.0:
				_aviso_remolque = 4.0
				tablero.anunciar("ENGANCHE EL CABLE Y LLEVE A REPARACIÓN")
		if t.auxilio >= 1.0 and remolcado_en_taller:
			t.caido = false
			t.faros = true
			t.auxilio = 0.0
			t.integridad = t.maxima * 0.65
			_parchar(t, 0.65)
			if _remolcado == t:
				_remolcado = null
			_contar()
			sonido("arranque", -2.0)
			tablero.anunciar("%s REPARADO EN CAMPAÑA" % str(t.v.nombre).to_upper())

func _taller_en(p: Vector2) -> Dictionary:
	for o: Dictionary in especiales:
		if o.tipo == "estacion" and not o.has("oculto") and float(o.reserva) > 0.0 and (en_campana(o, p) if o.has("campana") else p.distance_to(o.p) < Brillos.CURA):
			return o
	return {}

func _en_taller(p: Vector2) -> bool:
	return not _taller_en(p).is_empty()

func _alternar_cable() -> void:
	if escena or terminado or detenido() or tanque.caido:
		return
	if _remolcado != null:
		_remolcado = null
		sonido("recarga", -8.0, 0.72)
		tablero.anunciar("CABLE SOLTADO")
		return
	if _enganchando_blanco != null:
		_enganchando_blanco = null
		_enganchando_t = 0.0
		sonido("recarga", -9.0, 0.65)
		tablero.anunciar("ENGANCHE CANCELADO")
		return
	var mejor: Node2D = null
	var d_mejor := ALCANCE_CABLE
	for t in escuadra:
		if t == tanque or not t.caido or t.deshecho:
			continue
		var d: float = tanque.position.distance_to(t.position)
		if d < d_mejor:
			d_mejor = d
			mejor = t
	if mejor != null:
		# BUG-15: Inicia secuencia de enganche de 3 segundos (3, 2, 1) con barra de progreso.
		_enganchando_blanco = mejor
		_enganchando_t = DURACION_ENGANCHE
		_enganchando_paso = 3
		sonido("recarga", -5.0, 0.85)
		tablero.anunciar("ENGANCHANDO... 3")

func _actualizar_remolque(delta: float) -> void:
	if _remolcado != null and (not is_instance_valid(_remolcado) or not _remolcado.caido or _remolcado.deshecho or _remolcado == tanque):
		_remolcado = null
	if _enganchando_blanco != null:
		if not is_instance_valid(_enganchando_blanco) or not _enganchando_blanco.caido or _enganchando_blanco.deshecho or tanque.position.distance_to(_enganchando_blanco.position) > ALCANCE_CABLE * 1.18:
			_enganchando_blanco = null
			_enganchando_t = 0.0
			tablero.anunciar("ENGANCHE INTERRUMPIDO")
		else:
			_enganchando_t = maxf(0.0, _enganchando_t - delta)
			var seg_rest: int = maxi(1, ceili(_enganchando_t))
			if _enganchando_t > 0.0 and seg_rest < _enganchando_paso:
				_enganchando_paso = seg_rest
				sonido("recarga", -6.0, 0.88 + (3 - seg_rest) * 0.08)
				tablero.anunciar("ENGANCHANDO... %d" % seg_rest)
			elif _enganchando_t <= 0.0:
				_remolcado = _enganchando_blanco
				_enganchando_blanco = null
				sonido("recarga", -2.5, 0.62)
				var medio_e: Vector2 = (tanque.position + _remolcado.position) * 0.5
				for i in tantas(7):
					fuego.soltar(medio_e, Vector2.from_angle(randf() * TAU) * randf_range(90, 260), 3.4, 0.0, 0.28, Color(1.0, 0.88, 0.62), fuego.CHISPA)
				tablero.anunciar("REMOLCANDO %s" % str(_remolcado.v.nombre).to_upper())
	var cerca_caido := false
	for t in escuadra:
		if t != tanque and t.caido and not t.deshecho and tanque.position.distance_to(t.position) < ALCANCE_CABLE:
			cerca_caido = true
			break
	mandos.hay_remolque = cerca_caido or _enganchando_blanco != null
	mandos.remolcando = _remolcado != null or _enganchando_blanco != null
	_cable.visible = _remolcado != null and is_instance_valid(_remolcado)
	if _remolcado == null:
		return
	var tope_vel: float = float(tanque.v.velocidad) * 0.64
	if absf(tanque.marcha) > tope_vel:
		tanque.marcha = lerpf(tanque.marcha, signf(tanque.marcha) * tope_vel, minf(1.0, delta * 8.0))
	var gancho: Vector2 = _gancho_atras(tanque)
	var medio_r: float = float(_remolcado.casco().x) * 0.97
	var vector: Vector2 = _remolcado.position - gancho
	var dist: float = vector.length()
	var tope: float = LARGO_CABLE + medio_r
	if dist > tope:
		var dir: Vector2 = vector / maxf(dist, 0.001)
		var mov: Vector2 = gancho + dir * tope - _remolcado.position
		_remolcado.position = mundo.ajustar(_remolcado.position + mov.limit_length(maxf(absf(tanque.marcha), 140.0) * delta * 1.45), _remolcado.radio)
		_remolcado.rumbo = lerp_angle(_remolcado.rumbo, (-dir).angle(), minf(1.0, delta * 3.8))
		_remolcado.queue_redraw()
		if absf(tanque.marcha) > 30.0 and randf() < delta * 12.0:
			humo.soltar(_remolcado.position, -dir * 40.0 + Vector2(0, -18), 16.0, 42.0, 1.1, Color(0.55, 0.48, 0.40, 0.32))
	_tender_cable(delta)
	if dist > tope + 320.0:
		_remolcado = null
		_cable.visible = false
		sonido("golpe", -6.0, 1.35)
		tablero.anunciar("CABLE ROTO")

# Flojo, el sobrante cae hacia un lado en una curva leve; tirante, queda recto y vibra un poco.
func _tender_cable(delta: float) -> void:
	var a: Vector2 = _gancho_atras(tanque)
	var b: Vector2 = _gancho_delante(_remolcado)
	var d: float = a.distance_to(b)
	var flojo: float = sqrt(maxf(0.0, LARGO_CABLE * LARGO_CABLE - d * d)) * 0.52
	var lado: float = 1.0 if (b - a).cross(_remolcado.frente()) >= 0.0 else -1.0
	_comba = lerpf(_comba, flojo * lado, 1.0 - exp(-7.0 * delta))
	var tira: float = clampf(1.0 - absf(_comba) / 14.0, 0.0, 1.0) * clampf(absf(tanque.marcha) / 60.0, 0.0, 1.0)
	var n: Vector2 = (b - a).orthogonal().normalized()
	var puntos := PackedVector2Array()
	for i in 13:
		var u: float = i / 12.0
		puntos.append(a.lerp(b, u) + n * (_comba * 4.0 * u * (1.0 - u) + 0.9 * tira * sin(u * PI) * sin(tiempo * 46.0)))
	_cable.points = puntos

func _conducir(t: Node2D) -> void:
	if _remolcado == t:
		_remolcado = null
	var deja := tanque
	tanque = t
	tanque.prisa = 1.0
	tanque.de_frente = false
	mandos.soltar()
	fijado = Vector2.INF
	espera_tiro = 0.0
	sin_apuntar = 0.0
	principal.sonido.elegir_motor(t.v.motor, float(t.v.get("motor_tono", 1.0)))
	_repartir()

# Pasas al vehículo de ese botón, si puede andar; el que dejas te sigue.
func cambiar(cual: int = 0) -> void:
	var otros := aliados()
	if escena or terminado or detenido() or cual >= otros.size() or otros[cual].caido:
		return
	_conducir(otros[cual])
	mandos.etiqueta_mg = "—" if tanque.v.has("sin_mg") else mun_mg
	sonido("recarga", -4.0)
	tablero.anunciar(str(tanque.v.nombre).to_upper())

# Alguien a quien ir a levantar, o nada.
func derribado() -> Node2D:
	for t in escuadra:
		if t.caido:
			return t
	return null

func _guiar(delta: float) -> void:
	# En la escena de prueba no hay a dónde perderse.
	if abierto and Misiones.ficha(principal.mision).has("prueba"):
		return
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
		if tanque.position.distance_to(c.p) < maximo and atmosfera.ve(c.p) and c.fase != "encima":
			return c.p
	var monton: Vector2 = marea.sector(tanque.position, minf(maximo, 520.0), mira)
	if monton != Vector2.INF and atmosfera.alumbra(monton, tanque) > 0:
		return monton
	for g in grietas(0):
		if tanque.position.distance_to(g.p) < maximo:
			return g.p
	return tanque.position + mira * punteria.length()

func _mover(t: Node2D, delta: float, mando: Vector2) -> void:
	if t.caido:
		t.queue_redraw()
		return
	var mio := t == tanque
	var deseo: Vector2 = _separar(t, t.conducir(delta, mando, t.punteria))
	if not mundo.ruinas.is_empty() and absf(t.marcha) > 40.0 and mundo.en_ruina(t.position):
		# Entre cascotes se avanza a tirones: un MBT pasa, uno de ruedas casi no.
		var lento: float = float(t.v.velocidad) * freno_ruina("pesado" if _es_pesado(t) else "")
		t.marcha = move_toward(t.marcha, clampf(t.marcha, -lento, lento), 700.0 * delta)
		t.impulso = t.impulso.limit_length(maxf(lento, absf(t.marcha)))
		if randf() < delta * 9.0:
			humo.soltar(t.position - t.frente() * 70.0 + Vector2(randf_range(-30, 30), randf_range(-30, 30)), -t.frente() * 24.0, 20.0, 62.0, 1.3, Color(0.50, 0.47, 0.42, 0.36))
	if abierto and absf(t.marcha) > 40.0:
		var lento_p: float = float(t.v.velocidad) * hollar(t.position, absf(t.marcha), _es_pesado(t), delta)
		t.marcha = move_toward(t.marcha, clampf(t.marcha, -lento_p, lento_p), 500.0 * delta)
	var tope: float = t.radio
	var ceden: Array[Dictionary] = []
	if absf(t.marcha) > (6.0 if abierto else 60.0):
		for o: Dictionary in mundo.cercanos(deseo, 260.0):
			# Autos, sacos o árboles no detienen a un blindado: los aplasta.
			if o.vivo and o.solido and mundo.aplasta(o, _es_pesado(t)) and mundo.toca(o, deseo, tope + 4.0):
				if abierto and choques.tocar(t, o, delta):
					# Mientras lo empuja no lo frena como una pared.
					ceden.append(o)
					continue
				if absf(t.marcha) <= 60.0:
					continue
				romper(o)
				t.marcha *= 0.72
				t.impulso *= 0.8
	for o in ceden:
		o.solido = false
	t.position = mundo.ajustar(unidades.separar(deseo, t.radio), tope)
	for o in ceden:
		o.solido = o.vivo
	if t.position.distance_to(deseo) > 0.4:
		# Solo se pierde lo que empuja contra la pared: de refilón, el casco resbala.
		var pared: Vector2 = (t.position - deseo).normalized()
		var choque: float = maxf(0.0, -t.impulso.dot(pared))
		t.impulso += pared * choque
		var frontal: float = absf(t.frente().dot(pared))
		if choque > 95.0 and mio:
			sacudida = maxf(sacudida, 7.0)
			sonido("golpe")
		t.marcha *= exp(-1.1 * frontal * frontal * frontal * delta)
	var esfuerzo: float = absf(t.marcha) / float(t.v.velocidad)
	if not motor_parado and mio:
		principal.sonido.motor(t.revoluciones())
		principal.sonido.mecanica_vehiculo(absf(t.marcha) / maxf(1.0, float(t.v.velocidad)), absf(t.giro_torre))
	# El motor marca un mínimo; lo que suena por encima se va apagando.
	var fondo: float = 0.0 if motor_parado else (8.0 + 26.0 * clampf(esfuerzo, 0.0, 1.0)) * float(t.v.get("ruido", 1.0))
	t.ruido = clampf(t.ruido + (fondo - t.ruido) * (0.22 if t.ruido > fondo else 0.9) * delta, 0.0, 100.0)
	t.ronroneo -= delta
	if fondo > 0.0 and t.ronroneo <= 0.0:
		t.ronroneo = 0.5
		sonar(t.position, fondo)
	if esfuerzo > 0.25 and randf() < delta * 14.0:
		var atras: Vector2 = t.position - t.frente() * 78.0
		humo.soltar(atras + Vector2(randf_range(-22, 22), randf_range(-22, 22)), -t.frente() * 30.0, 14.0, 34.0, 1.1, Color(0.16, 0.16, 0.16, 0.4))
	if esfuerzo > 0.3:
		_salpicar(t, delta, esfuerzo)
	if t.position.distance_to(t.ultima_huella) > 27.0:
		t.ultima_huella = t.position
		mundo.pisar(t.position, t.rumbo)

func _es_pesado(t: Node2D) -> bool:
	return str(t.v.get("clase", "")) == "pesado" or str(t.v.get("arma_tipo", "")) == "ingeniero"

# Un blindado cruza una plaza por encima: la va aplastando (sana, dañada, ruina) y pierde algo de marcha.
# Devuelve la parte de la velocidad que le queda.
const PARQUE_PESO := 85.0
func hollar(p: Vector2, rapidez: float, pesado: bool, delta: float) -> float:
	if mundo.parques.is_empty():
		return 1.0
	var o: Dictionary = mundo.parque_en(p)
	if o.is_empty():
		return 1.0
	if mundo.es(o, "via"):
		# Puente dañado: -20 %. Peaje en escombros: -30 %.
		if mundo.es(o, "puente"):
			return 0.8 if bool(o.vivo) and int(o.get("fase", 0)) > 0 else 1.0
		return 1.0 if bool(o.vivo) else 0.7
	if bool(o.vivo):
		danar_estructura(o, PARQUE_PESO * (1.0 if pesado else 0.5) * clampf(rapidez / 160.0, 0.0, 1.5) * delta, p)
		if randf() < delta * 2.5:
			sonar_cerca_aplasta(p)
	if randf() < delta * 7.0 and vista.has_point(p):
		humo.soltar(p + Vector2(randf_range(-40, 40), randf_range(-40, 40)), Vector2.from_angle(randf() * TAU) * 26.0, 14.0, 42.0, 0.9, Color(0.36, 0.35, 0.27, 0.28))
	return 0.94 if int(o.get("fase", 0)) == 0 and bool(o.vivo) else 0.84

func sonar_cerca_aplasta(p: Vector2) -> void:
	principal.sonido.sonar_apoyo_pos("valla_aplasta", p, tanque.position, -10.0, randf_range(0.8, 1.1))

func freno_ruina(clase: String) -> float:
	return 0.50 if clase == "pesado" else 0.28

# Lo que llega al casco de quien se cubre en un parapeto: un 55 % menos. La tierra se lleva el resto.
const PARAPETO := 0.45
func tras_parapeto(p: Vector2, desde: Vector2) -> float:
	var o: Dictionary = mundo.parapeto(p, desde)
	if o.is_empty():
		return 1.0
	var q: Vector2 = (o.p as Vector2).lerp(p, 0.1)
	for i in tantas(5):
		humo.soltar(q + Vector2(randf_range(-50, 50), randf_range(-50, 50)), (desde - p).normalized() * randf_range(20, 80), 16.0, 50.0, randf_range(0.6, 1.2), Color(0.47, 0.40, 0.30, 0.46))
		restos.soltar(q, Vector2.from_angle(randf() * TAU) * randf_range(60, 240), randf_range(2, 5), 0.0, randf_range(4, 10), Color(0.34, 0.28, 0.20), restos.TERRON)
	return PARAPETO

# Dos vehículos no se pisan: el aliado se aparta y tú empujas al que estorba.
func _separar(t: Node2D, deseo: Vector2) -> Vector2:
	for o in escuadra + parados + unidades.lista:
		if o == t or o in unidades.lista and (o.ficha.has("gente") or o.ficha.has("vuela") or o.caido):
			continue
		var hueco: Vector2 = deseo - o.position
		var falta: float = t.radio + o.radio + 6.0 - hueco.length()
		if falta <= 0.0:
			continue
		var d: Vector2 = hueco.normalized() if hueco.length() > 1.0 else t.frente().orthogonal()
		if t == tanque and not o.caido:
			o.position = mundo.ajustar(o.position - d * falta, o.radio)
			falta = maxf(0.0, t.radio + o.radio - deseo.distance_to(o.position))
		deseo += d * falta
	return deseo

# Las orugas levantan barro en el campo y agua sucia en el asfalto.
func _salpicar(t: Node2D, delta: float, esfuerzo: float) -> void:
	var asfalto: bool = mundo.en_asfalto(t.position)
	if abierto:
		# Las orugas levantan una cola de arena que se queda flotando.
		var tinta: Color = impactos.POLVOS["asfalto" if asfalto else "tierra"]
		for i in tantas(delta * (9.0 if asfalto else 26.0) * esfuerzo):
			var lado := -1.0 if randf() < 0.5 else 1.0
			var cola: Vector2 = t.position - t.frente() * signf(t.marcha) * randf_range(20.0, 92.0) + t.frente().orthogonal() * lado * randf_range(30.0, 48.0)
			polvo._humo(cola, randf_range(10.0, 18.0), randf_range(46.0, 88.0), randf_range(1.4, 2.8), Color(tinta, 0.46), 0.0, -t.frente() * signf(t.marcha) * randf_range(20.0, 90.0) + t.frente().orthogonal() * lado * 30.0)
		return
	for i in tantas(delta * (26.0 if asfalto else 60.0) * esfuerzo):
		var lado := -1.0 if randf() < 0.5 else 1.0
		var cola: Vector2 = t.position - t.frente() * signf(t.marcha) * randf_range(30.0, 74.0) + t.frente().orthogonal() * lado * 40.0
		var salta: Vector2 = (-t.frente() * signf(t.marcha) + t.frente().orthogonal() * lado * randf_range(0.1, 0.9)).normalized() * randf_range(60.0, 260.0) * esfuerzo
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

# Zona de Reparación al aire libre: entrar y detenerse en la plataforma repara el vehículo.
func _estaciones(delta: float) -> void:
	_aviso_freno_taller = maxf(0.0, _aviso_freno_taller - delta)
	for o: Dictionary in especiales:
		if o.tipo != "estacion" or o.has("oculto"):
			continue
		if o.has("campana"):
			_campana(o, delta)
			continue
		for t in en_pie:
			if o.has("campana") or t.position.distance_to(o.p) >= Brillos.CURA or o.reserva <= 0.0 or t.integridad >= t.maxima:
				continue
			if absf(t.marcha) >= 28.0:
				if t == tanque and _aviso_freno_taller <= 0.0:
					_aviso_freno_taller = 3.2
					tablero.anunciar("DETÉNGASE EN PLATAFORMA PARA REPARAR")
				continue
			var parte := minf(o.reserva, delta * 0.11)
			o.reserva -= parte
			t.integridad = minf(t.maxima, t.integridad + t.maxima * parte)
			_parchar(t, parte)
			t.ruido = minf(100.0, t.ruido + 22.0 * delta)
			sonido("taller", -8.0)
			if randf() < delta * 16.0:
				var punto: Vector2 = t.position + Vector2(randf_range(-60, 60), randf_range(-35, 35))
				atmosfera.destello(punto, 260.0, Color(1.0, 0.90, 0.72, 0.8), 0.09, 0.0)
				for i in tantas(5):
					fuego.soltar(punto, Vector2.from_angle(randf() * TAU) * randf_range(120, 420), 4.0, 0.0, 0.35, Color(1.0, 0.92, 0.76), fuego.CHISPA)

# Zona de Reparación de Campaña: plataforma de 16 × 16 m. Con un vehículo aliado detenido encima,
# +65 HP/s y munición cada 1.5 s (OBS-04).
const CAMPANA_LADO := 18.5 * 25.6
const CAMPANA_HP := 35.0
const CAMPANA_TANDA := 2.2
const CAMPANA_QUIETO := 0.1 * 25.6

func en_campana(o: Dictionary, p: Vector2) -> bool:
	var q: Vector2 = (p - (o.p as Vector2)).rotated(-float(o.g)).abs()
	return maxf(q.x, q.y) <= CAMPANA_LADO * 0.5

func _campana(o: Dictionary, delta: float) -> void:
	o["tanda"] = float(o.get("tanda", 0.0)) - delta
	o["ruge"] = float(o.get("ruge", 0.0)) - delta
	var toca_tanda: bool = float(o.tanda) <= 0.0
	if toca_tanda:
		o.tanda = CAMPANA_TANDA
	var trabaja := false
	for t: Node2D in en_pie:
		if not en_campana(o, t.position):
			continue
		var falta_hp: bool = t.integridad < t.maxima
		var falta_mun: bool = t.municion >= 0 and t.municion < t.municion_max
		if not falta_hp and not falta_mun:
			continue
		if absf(t.marcha) > CAMPANA_QUIETO:
			if t == tanque and absf(t.marcha) < 90.0 and _aviso_freno_taller <= 0.0:
				_aviso_freno_taller = 3.2
				tablero.anunciar("DETÉNGASE EN PLATAFORMA PARA REPARAR")
			continue
		trabaja = true
		if falta_hp:
			t.integridad = minf(t.maxima, t.integridad + CAMPANA_HP * delta)
			_parchar(t, CAMPANA_HP * delta / maxf(1.0, float(t.maxima)))
		if falta_mun and toca_tanda:
			t.municion = mini(t.municion_max, t.municion + _tanda_municion(t))
			principal.sonido.sonar_apoyo_pos("municion_obus", o.p as Vector2, tanque.position, -5.0, randf_range(0.97, 1.03))
		_chispas_taller(t.position, delta)
	for u: Node2D in unidades.lista:
		if is_instance_valid(u) and u.bando == "aliado" and not u.caido and u.agoniza < 0.0 and u.vida < u.maxima and absf(u.marcha) <= CAMPANA_QUIETO and en_campana(o, u.position):
			trabaja = true
			u.vida = minf(u.maxima, u.vida + CAMPANA_HP * delta)
			_chispas_taller(u.position, delta)
	if trabaja and float(o.ruge) <= 0.0:
		o.ruge = 2.9
		principal.sonido.sonar_apoyo_pos("taller_campana", o.p as Vector2, tanque.position, -9.0)

func _chispas_taller(p: Vector2, delta: float) -> void:
	if randf() < delta * 7.0:
		var punto: Vector2 = p + Vector2(randf_range(-60, 60), randf_range(-35, 35))
		atmosfera.destello(punto, 200.0, Color(1.0, 0.90, 0.72, 0.6), 0.08, 0.0)
		for i in tantas(4):
			fuego.soltar(punto, Vector2.from_angle(randf() * TAU) * randf_range(100, 320), 3.0, 0.0, 0.28, Color(1.0, 0.92, 0.76), fuego.CHISPA)

# --- Munición limitada (OBS-04) ---

# Dotación ampliada (BUG-30): MBT 48 proyectiles, IFV 300 ráfagas, cazacarros 16 ATGM o 40
# proyectiles, y 8 salvas de artillería y MLRS (6 si cada salva suelta más de cuatro cohetes).
func dotar(t: Node2D) -> void:
	var arma: String = str(t.v.get("arma_tipo", "canon"))
	var clase: String = str(t.v.get("clase", "medio"))
	if arma == "atgm":
		t.municion_max = 16
	elif arma == "autocanon":
		t.municion_max = 300
	elif arma == "mlrs" or clase == "artilleria" and arma != "ingeniero":
		t.municion_max = 6 if int(t.v.get("salva", 1)) > 4 else 8
	elif clase == "cazacarros" or clase == "ligero":
		t.municion_max = 40
	else:
		t.municion_max = 48
	t.municion = t.municion_max

# Un proyectil (o misil, o salva) por tanda. Del cañón automático se repone una caja de seis ráfagas:
# de una en una, sus 300 tardarían once minutos.
func _tanda_municion(t: Node2D) -> int:
	return 6 if str(t.v.get("arma_tipo", "canon")) == "autocanon" else 1

var municion_limitada := false
var _aviso_municion := 0.0

# --- Marea ---

func _contacto(t: Node2D, delta: float) -> void:
	var rapidez := absf(t.marcha)
	if rapidez > 60.0:
		var morro: Vector2 = t.position + t.frente() * signf(t.marcha) * 34.0
		var aplasta: Vector2i = marea.golpear(morro, morro, 54.0, float(t.v.embestida), 30, t == tanque)
		if aplasta.y > 0:
			# Atropellar frena: meterse de lleno en la marea sigue siendo peligroso.
			t.marcha *= pow(0.9945, aplasta.y)
			if t == tanque:
				sacudida = maxf(sacudida, 2.5)
			sonido("golpe", -8.0 + _apagado(t))
	t.mordida -= delta
	if t.mordida <= 0.0:
		var encima: Vector2i = marea.golpear(t.position, t.position, 74.0, 0.0, 12)
		if encima.x > 0:
			t.mordida = 0.4
			# Zarpazos: tajos verdes sobre el casco.
			for i in tantas(3):
				var a := Vector2.from_angle(randf() * TAU)
				fuego.trazo(t.position + a * 66.0 + a.orthogonal() * 26.0, t.position + a * 58.0 - a.orthogonal() * 26.0, 8.0, 0.16, Color(0.48, 1.0, 0.14, 0.85))
			herir(0.62 * encima.x, marea.cercana(t.position, 110.0), false, t)

# A cielo abierto: el casco es sólido. Empujan por un costado concreto y se ve por cuál.
func _contacto_real(t: Node2D, delta: float) -> void:
	var rapidez := absf(t.marcha)
	var sentido := signf(t.marcha)
	var medio: Vector2 = t.casco()
	if rapidez > 45.0:
		var morro: Vector2 = t.position + t.frente() * sentido * (medio.x + 10.0)
		var ancho: Vector2 = t.frente().orthogonal() * medio.y * 0.85
		var pisa: Vector2i = marea.golpear(morro - ancho, morro + ancho, 24.0, float(t.v.embestida), 30, t == tanque)
		if pisa.y > 0:
			# Se siente cada cuerpo, pero el tropel nunca detiene a un blindado: el tope está en `apreton`.
			t.apreton = minf(1.0, t.apreton + pisa.y * 0.09)
			if t == tanque:
				sacudida = maxf(sacudida, minf(7.0, 2.0 + pisa.y * 0.8))
				sonido("topetazo", -5.0, randf_range(0.85, 1.1))
	var yo := perseguidos.find(t)
	if yo < 0 or marea.roces.size() < yo * 4 + 4:
		return
	var total := 0
	for i in 4:
		total += marea.roces[yo * 4 + i]
	if total > 0:
		t.apreton = minf(1.0, t.apreton + (0.9 + 0.12 * minf(total, 16)) * delta)
	t.mordida -= delta
	if total <= 0 or t.mordida > 0.0:
		return
	t.mordida = 0.32
	for i in 4:
		var n: int = marea.roces[yo * 4 + i]
		if n == 0:
			continue
		var d: Vector2 = t.frente().rotated(i * PI / 2.0)
		var hasta: float = medio.x if i % 2 == 0 else medio.y
		var largo: float = medio.y if i % 2 == 0 else medio.x
		herir(0.42 * n, t.position + d * 200.0, false, t)
		for j in mini(3, 1 + n / 4):
			var p: Vector2 = t.position + d * hasta + d.orthogonal() * randf_range(-0.9, 0.9) * largo
			impactos.chispa(p, randf_range(9.0, 17.0))
		if t == tanque:
			empellon[i] = minf(1.0, empellon[i] + 0.30 + n * 0.06)
			golpe_camara += -d * minf(9.0, 1.6 + n * 0.6)
			sonido("topetazo" if randf() < 0.6 else "garras", lerpf(-12.0, -4.0, minf(1.0, n / 10.0)), randf_range(0.85, 1.2))

# Cuánto te están empujando por cada lado: frente, derecha, atrás, izquierda.
var empellon := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])

# Arcos rojos pegados al casco, en el costado por el que te entran.
func _dibujar_empellones() -> void:
	var quien: Vector2 = tanque.position
	for i in 4:
		empellon[i] = maxf(0.0, empellon[i] - get_process_delta_time() * 0.9)
		if empellon[i] < 0.03 or tanque.caido:
			continue
		var a: float = tanque.rumbo + i * PI / 2.0
		var fuerza: float = empellon[i]
		for j in 3:
			Trazo.arco(avisos, quien, (150.0 + j * 13.0), a - 0.52, a + 0.52, Color(0.92, 0.16, 0.08, fuerza * (0.75 - j * 0.22)), (9.0 - j * 2.0) * trazo)
	var n: int = trepadores.cuantos(tanque)
	if n > 0 and not tanque.caido:
		var preso: bool = n > trepadores.lleno(tanque) * 0.6
		_letrero(quien + Vector2(0, -172), str(n), Color(1.0, 0.45, 0.30, 0.90 + 0.10 * sin(tiempo * 9.0)) if preso else Color(Estilo.HUESO, 0.95))

# Defensa cercana de escotilla: SOLO dispara a un Coloso o a trepadores subidos a TU casco.
# Ya no dispara en 360° a enemigos cercanos del suelo (esa función es de la ametralladora coaxial).
func _barrer_casco(t: Node2D, delta: float) -> void:
	_cupula[t] = float(_cupula.get(t, 0.0)) - delta
	if _cupula[t] > 0.0:
		return
	if int(_cintas.get(t, CINTA)) <= 0:
		_cintas[t] = CINTA
		_cupula[t] = 2.0
		sonido("cinta", -1.0 + _apagado(t), 1.15)
		return
	var tira := _tirar_casco(t)
	if tira:
		_cintas[t] = int(_cintas.get(t, CINTA)) - 1

const CINTA := 30
var _cintas := {}

# Un disparo defensivo contra lo que está subido en el casco; false si el casco está limpio.
func _tirar_casco(t: Node2D) -> bool:
	var desde: Vector2 = t.anillo()
	var mira: float = _cupulas_giro.get(t, t.mira().angle())
	var elegido := {}
	var nota := INF
	if colosos.encima(t):
		_cupula[t] = _cadencia_cupula
		var c: Dictionary = colosos.jinete(t)
		var va: Vector2 = (c.p - desde).normalized() if c.p.distance_to(desde) > 4.0 else Vector2.from_angle(c.g)
		_cupulas_giro[t] = va.angle()
		colosos.soltar(c, 0.014, 22.0, t == tanque)
		var pega: Vector2 = desde + va * 52.0
		impactos.sangre(pega, va, 18.0)
		impactos.chispa(pega, 12.0)
		fuego.trazo(desde + va * 20.0, pega, 3.8, 0.042, Color(1.0, 0.86, 0.56, 0.92))
		impactos.lamina(impactos.LENGUA, desde + va * 34.0, 14.0, 7.0, 0.045, Color.WHITE, 0.0, va.angle())
		sonido("rafaga", -2.5 + _apagado(t), randf_range(0.95, 1.05))
		return true
	for c: Dictionary in trepadores.lista:
		if c.t != t or c.n < 0.25:
			continue
		var suya: float = c.v * 0.05 + absf(angle_difference(mira, (trepadores.lugar(c) - desde).angle()))
		if suya < nota:
			nota = suya
			elegido = c
	if elegido.is_empty():
		return false
	var hasta: Vector2 = trepadores.lugar(elegido)
	var d := (hasta - desde).normalized()
	_cupulas_giro[t] = d.angle()
	_cupula[t] = _cadencia_cupula
	elegido.v -= 14.0
	impactos.chispa(hasta, 12.0)
	impactos.sangre(hasta, d, 13.0)
	if elegido.v <= 0.0:
		trepadores.quitar(elegido, d * randf_range(60.0, 110.0), true, t == tanque)
	var boca := desde + d * 28.0
	fuego.trazo(boca, hasta + d * 10.0, 3.6, 0.045, Color(1.0, 0.86, 0.56, 0.92))
	impactos.lamina(impactos.LENGUA, boca + d * 12.0, 13.0, 6.0, 0.045, Color.WHITE, 0.0, d.angle())
	atmosfera.destello(boca, 260.0, Color(LUZ_BOCA, 0.36), 0.055, 0.0)
	sonido("rafaga", -3.0 + _apagado(t), randf_range(0.95, 1.05))
	if randf() < Calidad.efectos():
		restos.soltar(desde, d.orthogonal() * randf_range(120.0, 220.0), 4.0, 0.0, 12.0, LATON, restos.CASQUILLO)
	return true

# Reparar también borra las grietas de la silueta.
func _parchar(t: Node2D, parte: float) -> void:
	for i in 4:
		t.lados[i] = maxf(0.0, t.lados[i] - parte * 0.7)

# `seco`: un golpe de criatura grande, que ninguna misión suaviza. Sin `quien`, eres tú.
func herir(dano: float, desde: Vector2 = Vector2.INF, seco: bool = false, quien: Node2D = null) -> void:
	var t := tanque if quien == null else quien
	if t is Unidades.Unidad:
		t.herida(dano)
		return
	if escena or t.caido:
		return
	var real: float = dano * (1.0 - float(t.v.blindaje)) * (1.0 if seco else mision.dureza)
	if desde != Vector2.INF and desde.distance_to(t.position) > 200.0:
		real *= tras_parapeto(t.position, desde)
	var lado := randi() % 4
	if desde != Vector2.INF:
		lado = posmod(roundi(((desde - t.position).angle() - t.rumbo) / (PI / 2.0)), 4)
	t.lados[lado] = minf(1.0, t.lados[lado] + real / t.maxima * 1.6)
	if not invulnerable:
		t.integridad = maxf(t.maxima * mision.piso, t.integridad - real)
	if t.v.has("curvo") and t.integridad < t.maxima * 0.7:
		_avisar("cubre", "Van a por el %s. No deje que se le acerquen." % t.v.nombre)
	if t != tanque:
		t.escolta.herido()
		principal.sonido.sonar_impacto("canon" if dano > 20.0 else "mg", "metal", t.position, tanque.position, 0.0 if dano > 20.0 else -8.0)
		return
	dano_total += real
	tablero.golpe(lado, real)
	_golpe_visto = maxf(_golpe_visto, 0.62 if dano > 20.0 else 0.24)
	if dano > 20.0:
		sacudida = maxf(sacudida, 14.0)
		principal.sonido.sonar_casco(clampf(0.45 + real / t.maxima * 3.0, 0.45, 1.0))
	else:
		principal.sonido.sonar_casco(0.05 + dano * 0.008)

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
	if abierto:
		# Conteo por celda espacial O(N) para evitar tirones en Goldstone y oleadas grandes.
		_huellas.append_array(marea.pisadas)
		_cuaja -= get_process_delta_time()
		if _cuaja <= 0.0 and not _huellas.is_empty():
			_cuaja = 0.24
			var cubetas := {}
			for q: Vector2 in _huellas:
				var c := Vector2i(int(floor(q.x / 210.0)), int(floor(q.y / 170.0)))
				cubetas[c] = int(cubetas.get(c, 0)) + 1
			for i in mini(6, 2 + tantas(3.0)):
				var p: Vector2 = _huellas[randi() % _huellas.size()]
				var c := Vector2i(int(floor(p.x / 210.0)), int(floor(p.y / 170.0)))
				var junto: int = int(cubetas.get(c, 0)) + int(cubetas.get(c + Vector2i(1, 0), 0)) + int(cubetas.get(c + Vector2i(-1, 0), 0))
				var monton := smoothstep(16.0, 60.0, junto)
				if monton < 0.05:
					continue
				var firme: String = impactos.suelo(p)
				var tinta: Color = impactos.POLVOS[firme].lightened(0.12)
				polvo._humo(p + Vector2(randf_range(-60, 60), randf_range(-40, 40)), randf_range(60.0, 90.0), randf_range(120.0, 210.0), randf_range(3.0, 5.0), Color(tinta, lerpf(0.05, 0.20 if firme == "tierra" else 0.12, monton)), 0.0, Vector2(randf_range(-15, 35), randf_range(-25, 5)))
			_huellas.clear()
		marea.pisadas.clear()
		return
	for p: Vector2 in marea.pisadas:
		if tantas(0.55) == 0:
			continue
		if mundo.en_asfalto(p):
			humo.soltar(p, Vector2.ZERO, 5.0, 26.0, 0.35, Color(0.60, 0.66, 0.68, 0.16))
		else:
			humo.soltar(p, Vector2.ZERO, 7.0, 24.0, 0.55, Color(0.30, 0.26, 0.21, 0.24))
	marea.pisadas.clear()

func empujar(fuerza: Vector2, t: Node2D) -> void:
	t.position = mundo.ajustar(t.position + fuerza, t.radio)

func _recoger_caidos() -> void:
	var sangre := 0
	for i in marea.caidos.size():
		var c: Vector4 = marea.caidos[i]
		var es_propio: bool = i < marea.caidos_propio.size() and marea.caidos_propio[i]
		# Solo cuentan y dan chatarra automática las bajas hechas por el jugador.
		if es_propio:
			muertes.rastrero += 1
			if muertes.rastrero % 10 == 0:
				_recoger(1)
		var p := Vector2(c.x, c.y)
		var lejos: Vector2 = p - presa(p).position
		var empuje := lejos.normalized() * randf_range(4.0, 22.0)
		if explosion.z > 0.0 and p.distance_to(Vector2(explosion.x, explosion.y)) < explosion.z:
			# La onda los lanza por los aires.
			empuje = (p - Vector2(explosion.x, explosion.y)).normalized() * randf_range(55.0, 120.0)
			if abierto:
				empuje *= randf_range(1.0, 1.7)
		if not _tragado(p):
			marea.dejar_cuerpo(c, empuje)
		if sangre < 10:
			sangre += 1
			if abierto:
				impactos.sangre(p, empuje.normalized(), randf_range(14.0, 26.0))
				if sangre % 3 == 0:
					impactos.manchar(p, randf_range(40.0, 74.0), [5, 6, 7].pick_random())
				continue
			humo.soltar(p, lejos.normalized() * 90.0, 8.0, 40.0, 0.4, Color(0.035, 0.045, 0.025, 0.62))
			for j in tantas(1.5):
				restos.soltar(p, (empuje.normalized() + Vector2.from_angle(randf() * TAU) * 0.7) * randf_range(120.0, 420.0), randf_range(2.0, 5.0), 0.0, randf_range(3.0, 9.0), Color(0.05, 0.06, 0.035), restos.TERRON)
	if sangre > 0:
		sonido("muerte", -9.0)
	marea.caidos.clear()
	marea.caidos_propio.clear()
	explosion = Vector3.ZERO

# Lo que muere sobre una grieta viva se hunde en ella: así nunca queda enterrada.
func _tragado(p: Vector2) -> bool:
	for o in especiales:
		if o.tipo == "grieta" and o.vivo and p.distance_squared_to(o.p) < 52000.0:
			return true
	return false

func cayo_coloso(donde: Vector2, manada: int, propio: bool = false) -> void:
	manadas.descabezar(manada)
	if propio:
		muertes.coloso += 1
		_recoger(25)
	sonido("rugido", 3.0, 0.5)
	sacudida = maxf(sacudida, 14.0)
	impactos.manchar(donde, 250.0, 4)
	for i in 10:
		humo.soltar(donde, Vector2.from_angle(randf() * TAU) * 180.0, 24.0, 60.0, 0.9, Color(0.04, 0.05, 0.03, 0.72))

# --- Armas ---

func _armas(delta: float) -> void:
	var v: Dictionary = tanque.v
	var otros := []
	for t in aliados():
		otros.append({"id": str(t.v.id), "nombre": str(t.v.nombre).get_slice(" ", 0), "plano": Datos.plano(t.v), "vida": snappedf(t.integridad / t.maxima, 0.02), "caido": t.caido, "auxilio": snappedf(t.auxilio, 0.02)})
	mandos.aliados = otros
	if municion_limitada and tanque.municion < 0:
		dotar(tanque)
	mandos.cuenta = tanque.municion
	mandos.cuenta_max = tanque.municion_max
	mandos.cuenta_mg = ceili(float(tanque.cinta)) if not v.has("sin_mg") else -1
	mandos.recarga_mg = tanque.recarga_mg > 0.0
	mandos.arma = "mlrs" if str(v.get("clase", "")) == "artilleria" else str(v.get("arma_tipo", "canon"))
	mandos.reversa = tanque.reversa
	mandos.apagado = motor_parado
	mandos.arranque = 1.0 - _arranca / ARRANQUE if _arranca > 0.0 else 1.0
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
			_canon(tanque)
	if not escena:
		_ametrallar(tanque, delta)
		for t in en_pie:
			if t == tanque:
				continue
			if t.escolta.dispara and t.recarga <= 0.0 and t.escolta.a_punto():
				_canon(t)
			# A cielo abierto la ametralladora no espera al cañón.
			if t.escolta.dispara or abierto:
				_ametrallar(t, delta)
	for s_i in range(_salvas.size() - 1, -1, -1):
		var sv: Dictionary = _salvas[s_i]
		sv.t = float(sv.t) - delta
		if float(sv.t) <= 0.0:
			var tirador: Node2D = sv.get("nodo", null)
			if is_instance_valid(tirador) and not bool(tirador.get("caido")):
				var idx_s: int = int(sv.idx)
				if bool(sv.es_tanque):
					var b_s: Vector2 = tirador.boca()
					var d_s: Vector2 = tirador.mira()
					var r_s: float = maxf(60.0, (tirador.punteria as Vector2).length() - tirador.position.distance_to(b_s))
					_emitir_proyectil(tirador, sv.v as Dictionary, b_s, d_s, r_s, bool(sv.propio), str(sv.bando), str(sv.mun), str(sv.arma), idx_s)
				else:
					var b_u: Vector2 = tirador.position + (tirador.mira() as Vector2) * 110.0
					var hasta_u: Vector2 = sv.hasta as Vector2
					var d_u: Vector2 = (hasta_u - b_u).normalized()
					_emitir_proyectil(tirador, sv.v as Dictionary, b_u, d_u, maxf(60.0, b_u.distance_to(hasta_u)), false, str(sv.bando), str(sv.mun), str(sv.arma), idx_s)
			sv.restan = int(sv.restan) - 1
			sv.idx = int(sv.idx) + 1
			sv.t = float(sv.dt)
			if int(sv.restan) <= 0:
				_salvas.remove_at(s_i)
	for i in range(proyectiles.size() - 1, -1, -1):
		var p := proyectiles[i]
		var antes: Vector2 = p.p
		var suyo: Dictionary = p.v
		var arma_p: String = str(p.get("arma", "canon"))
		var tipo_mun: String = str(p.get("mun", "APFSDS"))
		var perf_m: Dictionary = Balistica.perfil_canon(tipo_mun)
		var vel_p: float = float(p.get("vel", 2100.0 * float(perf_m.vel)))
		if arma_p == "atgm":
			vel_p = minf(1240.0, vel_p + 760.0 * delta)
			p["vel"] = vel_p
			var objetivo_atgm: Vector2 = _blanco_atgm(p.p as Vector2, p.d as Vector2, str(p.get("bando", "aliado")))
			if objetivo_atgm != Vector2.INF:
				var ang_act: float = (p.d as Vector2).angle()
				var ang_obj: float = (objetivo_atgm - (p.p as Vector2)).angle()
				p.d = Vector2.from_angle(rotate_toward(ang_act, ang_obj, 3.4 * delta))
		elif arma_p == "mlrs":
			vel_p = minf(1420.0, vel_p + 580.0 * delta)
			p["vel"] = vel_p
		p.p += (p.d as Vector2) * vel_p * delta
		p.r -= vel_p * delta
		var fin: bool = p.r <= 0.0 or not mundo.dentro(p.p)
		var es_mio: bool = bool(p.get("propio", false))
		if not bool(perf_m.humo):
			marea.golpear(antes, p.p, 18.0 if arma_p == "autocanon" else 24.0, float(suyo.dano), 20 if arma_p == "autocanon" else 60, es_mio)
			if unidades.impactar_proyectil(p, p.p):
				fin = true
				p["impacto_directo"] = true
				if arma_p != "autocanon" and tipo_mun != "APFSDS":
					principal.sonido.sonar_impacto("canon", "metal", p.p as Vector2, tanque.position, 1.0)
			for c: Dictionary in colosos.lista:
				if c.fase == "encima" and c.p.distance_to(p.sale) < 150.0:
					continue
				if Geometry2D.get_closest_point_to_segment(c.p, antes, p.p).distance_to(c.p) < 78.0:
					fin = true
			for g in especiales:
				if g.tipo == "grieta" and g.vivo:
					var punto := Geometry2D.get_closest_point_to_segment(g.p, antes, p.p)
					if punto.distance_to(g.p) < 130.0:
						fin = true
						p.p = punto
		# Muros, bloques, camiones y edificios detienen tiro tenso; MLRS/ingeniero vuelan en parábola.
		if not bool(suyo.get("curvo", false)):
			var golpe: Array = mundo.choque(antes, p.p, 6.0)
			if not golpe.is_empty():
				fin = true
				p.p = antes.lerp(p.p, golpe[0])
				p["en"] = golpe[1]
			elif arma_p == "autocanon":
				var bajo: Array = mundo.choque_bajo(antes, p.p, p.sale as Vector2)
				if not bajo.is_empty():
					fin = true
					p.p = antes.lerp(p.p, float(bajo[0]))
					p["en"] = bajo[1]
		else:
			var golpe_c: Array = mundo.choque_curvo(antes, p.p, p.sale as Vector2, float(p.get("alc_total", 800.0)), 6.0)
			if not golpe_c.is_empty():
				fin = true
				p.p = antes.lerp(p.p, clampf(float(golpe_c[0]), 0.0, 1.0))
				p["en"] = golpe_c[1]
		if arma_p == "atgm":
			humo.soltar(p.p, -(p.d as Vector2) * 45.0, 10.0, 26.0, 0.72, Color(0.84, 0.84, 0.80, 0.46))
			fuego.trazo(antes, p.p, 14.0, 0.11, Color(1.0, 0.62, 0.20, 0.96))
			fuego.soltar(p.p, Vector2.ZERO, 12.0, 4.0, 0.08, Color(1.0, 0.92, 0.68, 0.95))
		elif arma_p == "mlrs":
			humo.soltar(p.p, -(p.d as Vector2) * 55.0, 14.0, 38.0, 0.95, Color(0.82, 0.80, 0.76, 0.52))
			fuego.trazo(antes, p.p, 18.0, 0.12, Color(1.0, 0.48, 0.14, 0.96))
			fuego.soltar(p.p, Vector2.ZERO, 15.0, 6.0, 0.09, Color(1.0, 0.84, 0.45, 0.95))
		elif arma_p == "autocanon":
			fuego.trazo(antes, p.p, 10.0, 0.05, Color(1.0, 0.88, 0.48, 0.94))
		else:
			humo.soltar(p.p, Vector2.ZERO, 7.0, 16.0, 0.35, Color(0.6, 0.6, 0.58, 0.3))
			fuego.trazo(antes, p.p, 24.0, 0.07, Color(perf_m.color as Color, 0.92))
		atmosfera.apartar(p.p, 90.0)
		if fin and not p.has("en") and not p.has("impacto_directo"):
			var bajo_p: Dictionary = mundo.bajo_en(p.p)
			if not bajo_p.is_empty():
				p["en"] = bajo_p
		if fin:
			if bool(perf_m.humo):
				unidades.soltar_humo(p.p, 220.0, 14.0)
				sonido("explosion", -8.0, 1.35)
			elif (arma_p == "canon" and tipo_mun == "APFSDS") or arma_p == "autocanon":
				# BUG-03B & BUG-08: Impacto cinético seco con peso visual real en 120/125 mm (sin explosión de MLRS).
				var en_obj: Dictionary = p.get("en", {})
				var sobre_metal: bool = bool(p.get("impacto_directo", false))
				var sobre_asfalto: bool = (not sobre_metal) and (not en_obj.is_empty())
				var sup_sfx: String = "metal" if sobre_metal else ("asfalto" if sobre_asfalto else "tierra")
				var es_canon: bool = arma_p == "canon"
				var cerca_s: float = clampf(1.0 - (p.p as Vector2).distance_to(tanque.position) / 1600.0, 0.0, 1.0)
				if es_canon:
					# Destello cinético breve + columna densa de polvo/tierra + chispas metálicas + kick corto de cámara.
					fuego.soltar(p.p, Vector2.ZERO, 28.0, 56.0, 0.08, Color(1.0, 0.90, 0.65, 0.85))
					atmosfera.destello(p.p, 380.0, Color(1.0, 0.88, 0.62, 0.55), 0.09, 0.45)
					impactos.chispa(p.p, 36.0 if sobre_metal else 24.0)
					impactos.bala(p.p, p.d as Vector2, 3.2)
					for ch_i in (11 if sobre_metal else 6):
						fuego.soltar(p.p, -(p.d as Vector2).rotated(randf_range(-1.3, 1.3)) * randf_range(180.0, 520.0), randf_range(2.8, 5.2), 0.0, randf_range(0.16, 0.34), Color(1.0, 0.86, 0.54), fuego.CHISPA)
					for pol_i in 7:
						var vel_pol: Vector2 = -(p.d as Vector2).rotated(randf_range(-0.9, 0.9)) * randf_range(35.0, 145.0) + Vector2(0.0, -randf_range(25.0, 85.0))
						humo.soltar(p.p + Vector2(randf_range(-16, 16), randf_range(-16, 16)), vel_pol, 20.0, 58.0, randf_range(0.65, 1.25), Color(0.56, 0.52, 0.46, 0.46))
					if es_mio or cerca_s > 0.35:
						sacudida = maxf(sacudida, 6.5 * maxf(0.45, cerca_s))
					principal.sonido.sonar_impacto("canon", sup_sfx, p.p as Vector2, tanque.position, 2.0)
					if not en_obj.is_empty():
						danar_estructura(en_obj, float(suyo.dano) * 0.45, p.p as Vector2, false)
				else:
					fuego.soltar(p.p, Vector2.ZERO, 24.0, 52.0, 0.07, Color(1.0, 0.90, 0.62, 0.85))
					atmosfera.destello(p.p, 220.0, Color(1.0, 0.88, 0.60, 0.45), 0.07, 0.4)
					impactos.chispa(p.p, 24.0)
					impactos.bala(p.p, p.d as Vector2, 2.3)
					for ch_a in 6:
						fuego.soltar(p.p, -(p.d as Vector2).rotated(randf_range(-1.2, 1.2)) * randf_range(160.0, 460.0), randf_range(2.4, 4.4), 0.0, randf_range(0.12, 0.28), Color(1.0, 0.84, 0.52), fuego.CHISPA)
					for pol_a in 4:
						humo.soltar(p.p + Vector2(randf_range(-12, 12), randf_range(-12, 12)), -(p.d as Vector2) * randf_range(20.0, 80.0), 16.0, 46.0, randf_range(0.45, 0.9), Color(0.58, 0.56, 0.52, 0.36))
					if es_mio or cerca_s > 0.35:
						sacudida = maxf(sacudida, 2.4)
					principal.sonido.sonar_impacto("autocanon" if sup_sfx == "metal" else "mg", sup_sfx, p.p as Vector2, tanque.position, 0.5)
					unidades.danar_area(p.p, float(suyo.radio) * 0.45, float(suyo.dano) * 0.35, str(p.get("bando", "aliado")))
					if not en_obj.is_empty():
						danar_estructura(en_obj, float(suyo.dano) * 0.18, p.p as Vector2, false)
			elif arma_p == "canon" and tipo_mun == "HEAT":
				# BUG-03: Impacto térmico/carga hueca localizado (fuego pequeño proporcional, no explosión de artillería).
				impactos.chispa(p.p, 28.0)
				fuego.soltar(p.p, Vector2.ZERO, 34.0, 70.0, 0.16, FUEGO)
				for ch_h in 8:
					fuego.soltar(p.p, -(p.d as Vector2).rotated(randf_range(-1.4, 1.4)) * randf_range(160.0, 480.0), randf_range(3.0, 5.0), 0.0, randf_range(0.18, 0.36), Color(1.0, 0.68, 0.28), fuego.CHISPA)
				var en_h: Dictionary = p.get("en", {})
				if abierto and (bool(p.get("impacto_directo", false)) or not en_h.is_empty()):
					hogueras.prender(p.p, 20.0, 14.0)
				if not en_h.is_empty():
					danar_estructura(en_h, float(suyo.dano) * 0.75, p.p as Vector2, false)
				var cerca_h: float = clampf(1.0 - (p.p as Vector2).distance_to(tanque.position) / 1600.0, 0.0, 1.0)
				sonido("estalla_cerca" if cerca_h > 0.4 else "estalla_lejos", lerpf(-10.0, -1.0, cerca_h), randf_range(1.10, 1.24))
				unidades.danar_area(p.p, float(suyo.radio) * 0.50, float(suyo.dano) * 0.45, str(p.get("bando", "aliado")))
			elif tipo_mun == "HE" or arma_p == "mlrs" or arma_p == "atgm" or arma_p == "ingeniero":
				# BUG-03: Explosión grande reservada para HE pesado, cohetes/MLRS, ATGM e ingenieros.
				var r_mult: float = float(perf_m.radio) if arma_p == "canon" else (1.35 if arma_p == "mlrs" else 1.0)
				if aviacion != null:
					if bool(suyo.get("termobarico", false)):
						aviacion.soltar_atlas_termobarica(p.p)
						if abierto:
							hogueras.prender(p.p, 38.0, 38.0)
					elif arma_p == "mlrs" or arma_p == "ingeniero":
						aviacion.soltar_atlas_artilleria(p.p)
				if abierto:
					var mide: Array = ALCANCES.get(suyo.get("id", "aliado"), ALCANCES.aliado)
					explotar(p.p, mide[0] * 25.6 * r_mult, float(suyo.dano) * float(perf_m.dano), true, p.get("en", {}), p.sale, int(suyo.penetracion), false, mide[1] * 25.6 * r_mult, es_mio)
					marea.golpear(p.p, p.p, mide[0] * 43.0 * r_mult, float(suyo.dano) * 0.30, 14, es_mio)
				else:
					explotar(p.p, float(suyo.radio) * r_mult, float(suyo.dano) * float(perf_m.dano), true, p.get("en", {}), p.sale, int(suyo.penetracion), false, 0.0, es_mio)
			proyectiles.remove_at(i)
	_recargar_apoyos(delta)
	_procesar_eventos_gem1(delta)
	_dar_parte(delta)
	for i in range(obuses.size() - 1, -1, -1):
		obuses[i].t -= delta
		if obuses[i].t <= 0.0:
			var imp_ob: Vector2 = obuses[i].p as Vector2
			# BUG-14: el obús desciende en ángulo; si hay un edificio alto delante, choca con él.
			var dir_ob: Vector2 = (obuses[i].get("d", Vector2.RIGHT) as Vector2)
			if dir_ob.length() < 0.1:
				dir_ob = Vector2.RIGHT
			dir_ob = dir_ob.normalized()
			var golpe_ob: Array = mundo.choque_curvo(imp_ob - dir_ob * 360.0, imp_ob, imp_ob - dir_ob * 1600.0, 1600.0, 8.0)
			if not golpe_ob.is_empty():
				imp_ob = (imp_ob - dir_ob * 360.0).lerp(imp_ob, clampf(float(golpe_ob[0]), 0.0, 1.0))
			if abierto:
				sacudida = maxf(sacudida, 8.0)
				if aviacion != null:
					aviacion.soltar_atlas_artilleria(imp_ob)
			principal.sonido.sonar_impacto("artilleria", "tierra", imp_ob, tanque.position, 2.5)
			unidades.por_apoyo = true
			explotar(imp_ob, 210.0, 450.0, true, {}, Vector2.INF, 4, true, 260.0, true)
			unidades.danar_area(imp_ob, 240.0, 450.0, "aliado")
			unidades.por_apoyo = false
			obuses.remove_at(i)

# Va unida al cañón: dispara sola a lo que tenga delante la torreta.
func _ametrallar(t: Node2D, delta: float) -> void:
	var v: Dictionary = t.v
	if v.has("sin_mg"):
		return
	if abierto:
		_barrer_casco(t, delta)
	if t.recarga_mg > 0.0:
		t.recarga_mg -= delta
		if t.recarga_mg <= 0.0:
			t.cinta = int(v.mg_cinta)
		return
	t.ametralla -= delta
	if t.ametralla > 0.0:
		return
	# Guarda lo que sobra del cuadro: si no, la cadencia salta de cuadro en cuadro.
	t.ametralla = maxf(t.ametralla, -delta) + 1.0 / float(v.mg_cadencia)
	var d: Vector2 = t.mira()
	var desde: Vector2 = t.anillo() + d * 44.0 + d.orthogonal() * 7.0
	# Con el motor apagado calla mientras no sepan dónde estás: si no, te delataría.
	if motor_parado and not manadas.te_tienen():
		return
	var alcance := minf(float(v.mg_alcance), 260.0) if motor_parado else float(v.mg_alcance)
	var blanco: Vector2 = Vector2.INF
	var dist_b: float = alcance
	for u_en: Node2D in unidades.lista:
		if is_instance_valid(u_en) and not u_en.caido and u_en.agoniza < 0.0 and u_en.bando == "enemigo":
			var d_e: float = desde.distance_to(u_en.position)
			if d_e < dist_b and absf(d.angle_to(u_en.position - desde)) < 0.45 and mundo.choque(desde, u_en.position, 6.0).is_empty() and mundo.choque_bajo(desde, u_en.position, t.position).is_empty():
				dist_b = d_e
				blanco = u_en.position
	if blanco == Vector2.INF:
		blanco = marea.cercana(desde + d * alcance * 0.35, alcance * 0.35)
		if blanco == Vector2.INF or absf(d.angle_to(blanco - desde)) > (0.42 if desde.distance_to(blanco) > 150.0 else 0.95) or not atmosfera.ve(blanco):
			blanco = Vector2.INF
			for c: Dictionary in colosos.lista:
				if desde.distance_to(c.p) < alcance and absf(d.angle_to(c.p - desde)) < 0.35 and atmosfera.ve(c.p):
					blanco = c.p
	if blanco == Vector2.INF:
		return
	var tiro := (blanco - desde).normalized().rotated(randf_range(-0.03, 0.03))
	var hasta := desde + tiro * minf(alcance, desde.distance_to(blanco) + 130.0)
	var tipo_mg_t: String = mun_mg if t == tanque else "FMJ"
	var perf_mg: Dictionary = Balistica.perfil_mg(tipo_mg_t)
	marea.golpear(desde, hasta, 18.0 if abierto else 13.0, float(v.mg_dano) * (1.6 if abierto else 1.0), 3, t == tanque)
	colosos.golpear(desde, hasta, 4.0, float(v.mg_dano), 1, desde, t == tanque)
	unidades.golpear_mg(desde, hasta, float(v.mg_dano), "aliado", tipo_mg_t)
	var tramo := randf_range(0.08, 0.34)
	var cola := desde.lerp(hasta, tramo)
	var punta := desde.lerp(hasta, minf(1.0, tramo + 0.42))
	fuego.trazo(cola, punta, 4.6 if abierto else 3.4, 0.045, perf_mg.color as Color)
	fuego.soltar(desde, Vector2.ZERO, 14.0, 0.0, 0.04, FUEGO)
	atmosfera.destello(desde + d * 30.0, 330.0, Color(LUZ_BOCA, 0.42), 0.06, 0.0)
	if randf() < Calidad.efectos():
		restos.soltar(desde - d * 26.0, (d.orthogonal() * randf_range(0.7, 1.3) - d * 0.4) * randf_range(170.0, 330.0), 4.6, 0.0, 22.0, LATON, restos.CASQUILLO)
	if randf() < 0.4 * Calidad.efectos():
		fuego.soltar(hasta, -tiro.rotated(randf_range(-1.0, 1.0)) * randf_range(120.0, 340.0), 3.0, 0.0, 0.22, Color(1.0, 0.8, 0.5), fuego.CHISPA)
	if abierto:
		impactos.lamina(impactos.LENGUA, desde + d * 20.0, 20.0, 8.0, 0.05, Color.WHITE, 0.0, d.angle())
		impactos.sangre(blanco, tiro, 13.0)
		if randf() < 0.7:
			# Lo que sigue de largo levanta la arena detrás de ellos.
			impactos.bala(hasta + tiro * randf_range(-20.0, 90.0), tiro, 1.25)
	sonido("coaxial" if abierto else "ametralladora", (-4.0 if abierto else -9.0) + _apagado(t))
	t.ruido = minf(100.0, t.ruido + 0.42)
	if randf() < 0.12:
		sonar(t.position, 34.0)
	t.cinta -= 1
	if t.cinta <= 0:
		t.recarga_mg = float(v.mg_recarga)
		sonido("cinta", -3.0 + _apagado(t))

func _blanco_atgm(pos: Vector2, dir: Vector2, bando_tirador: String) -> Vector2:
	var mejor: Vector2 = Vector2.INF
	var mejor_d: float = 540.0
	for u: Node2D in unidades.lista:
		if not is_instance_valid(u) or u.caido or u.agoniza >= 0.0 or u.bando == bando_tirador:
			continue
		var diff: Vector2 = u.position - pos
		var dist: float = diff.length()
		if dist > 40.0 and dist < mejor_d and dir.dot(diff / dist) > 0.55:
			mejor_d = dist
			mejor = u.position
	if bando_tirador == "enemigo" and is_instance_valid(tanque) and not tanque.caido:
		var diff_t: Vector2 = tanque.position - pos
		var dist_t: float = diff_t.length()
		if dist_t > 40.0 and dist_t < mejor_d and dir.dot(diff_t / dist_t) > 0.55:
			mejor = tanque.position
	return mejor

func lanzar_arma_ia(u: Node2D, v_ia: Dictionary, hasta: Vector2, bando_u: String, arma: String, salva_n: int, salva_dt: float) -> void:
	var boca: Vector2 = u.position + (u.mira() as Vector2) * 110.0
	var d_u: Vector2 = (hasta - boca).normalized()
	var mun_u: String = "HEAT" if arma == "atgm" else ("HE" if (arma == "mlrs" or arma == "ingeniero") else "APFSDS")
	_emitir_proyectil(u, v_ia, boca, d_u, maxf(60.0, boca.distance_to(hasta)), false, bando_u, mun_u, arma, 0)
	if salva_n > 1 and salva_dt > 0.0:
		_salvas.append({"nodo": u, "v": v_ia, "hasta": hasta, "es_tanque": false, "propio": false, "bando": bando_u, "mun": mun_u, "arma": arma, "restan": salva_n - 1, "idx": 1, "dt": salva_dt, "t": salva_dt})

func _emitir_proyectil(tirador: Node2D, v: Dictionary, boca: Vector2, d_base: Vector2, alcance: float, mio: bool, bando_t: String, mun_t: String, arma: String, idx_salva: int) -> void:
	if arma == "ingeniero":
		return
	var d: Vector2 = d_base
	var p_salida: Vector2 = boca
	if arma == "mlrs":
		var lat_m: Vector2 = d.orthogonal() * (float(idx_salva % 3 - 1) * 14.0)
		p_salida = boca + lat_m
		d = d.rotated(randf_range(-0.075, 0.075))
		alcance = maxf(120.0, alcance + randf_range(-110.0, 120.0))
	elif arma == "autocanon":
		d = d.rotated(randf_range(-0.025, 0.025))
	elif arma == "atgm" and idx_salva > 0:
		p_salida = boca + d.orthogonal() * 14.0
	var vel_ini: float = 2100.0 * float(Balistica.perfil_canon(mun_t).vel)
	if arma == "atgm":
		vel_ini = 620.0
	elif arma == "mlrs":
		vel_ini = 760.0
	elif arma == "autocanon":
		vel_ini = 2450.0
	elif arma == "ingeniero":
		vel_ini = 1150.0
	var disparo := {"p": p_salida, "sale": tirador.position, "v": v, "d": d, "r": maxf(45.0, alcance), "propio": mio, "bando": bando_t, "mun": mun_t, "arma": arma, "vel": vel_ini, "alc_total": maxf(45.0, alcance)}
	if not bool(v.get("curvo", false)) and tirador.has_method("anillo") and not mundo.choque(tirador.anillo(), p_salida, 4.0).is_empty():
		disparo.p = tirador.anillo()
	proyectiles.append(disparo)
	if mio and tirador == tanque:
		telemetria.disparo(mun_t)
	if not vista.grow(700.0).has_point(p_salida):
		return
	var cerca: float = clampf(1.0 - p_salida.distance_to(tanque.position) / 1600.0, 0.0, 1.0)
	if arma == "atgm":
		sonido("cohete", lerpf(-8.0, 2.5, cerca), randf_range(1.02, 1.14))
		atmosfera.destello(p_salida, 580.0, Color(1.0, 0.72, 0.34, 0.62), 0.14, 0.6)
		for k in 5:
			humo.soltar(p_salida - d * (18.0 + k * 8.0), -d * randf_range(90.0, 240.0) + d.orthogonal() * randf_range(-40.0, 40.0), 16.0, 56.0, 0.85, Color(0.84, 0.84, 0.80, 0.45))
	elif arma == "mlrs":
		if idx_salva == 0:
			principal.sonido.sonar_apoyo_pos("mlrs_salva", p_salida, tanque.position, 2.0, randf_range(0.95, 1.05), 0.0)
		sonido("cohete", lerpf(-6.0, 1.5, cerca), randf_range(0.82, 0.96))
		atmosfera.destello(p_salida, 780.0, Color(1.0, 0.62, 0.24, 0.72), 0.16, 0.8)
		for k in 6:
			humo.soltar(p_salida - d * (22.0 + k * 10.0), -d * randf_range(120.0, 280.0) + d.orthogonal() * randf_range(-60.0, 60.0), 20.0, 74.0, 1.1, Color(0.82, 0.80, 0.76, 0.52))
	elif arma == "autocanon":
		principal.sonido.sonar_vehiculo("autocanon_ifv", p_salida, tanque.position, 1.5, randf_range(0.94, 1.08))
		atmosfera.destello(p_salida + d * 24.0, 420.0, Color(LUZ_BOCA, 0.55), 0.07, 0.4)
		impactos.fogonazo(p_salida, d.angle(), 18.0)
	elif arma == "ingeniero":
		principal.sonido.sonar_vehiculo("canon_120", p_salida, tanque.position, 2.0, 0.78)
		atmosfera.destello(p_salida + d * 36.0, 760.0, Color(LUZ_BOCA, 0.65), 0.16, 0.7)
		impactos.fogonazo(p_salida, d.angle(), 36.0)
	else:
		var snd_n: String = str(v.get("sonido", "canon_120"))
		if snd_n == "canon_120" or snd_n == "autocanon_ifv":
			principal.sonido.sonar_vehiculo(snd_n, p_salida, tanque.position, 3.0 if mio else 0.5, float(v.get("sonido_tono", 1.0)) * randf_range(0.96, 1.04))
		else:
			sonido(snd_n, (3.0 if mio else lerpf(-10.0, -1.0, cerca)), float(v.get("sonido_tono", 1.0)) * randf_range(0.96, 1.04))
		atmosfera.destello(p_salida + d * 56.0, 1050.0, Color(LUZ_BOCA, 0.70), 0.20, 0.9)
		atmosfera.apartar(p_salida + d * 80.0, 230.0)
		fuego.soltar(p_salida + d * 20.0, Vector2.ZERO, 30.0, 420.0, 0.14, Color(1.0, 0.75, 0.5, 0.14), fuego.ONDA)
		for k in tantas(9):
			fuego.soltar(p_salida, d.rotated(randf_range(-0.35, 0.35)) * randf_range(400.0, 1100.0), randf_range(3.0, 5.0), 0.0, randf_range(0.15, 0.4), Color(1.0, 0.78, 0.45), fuego.CHISPA)
		impactos.fogonazo(p_salida, d.angle(), 26.0 + float(v.get("retroceso", 14.0)) * 1.3)
		for k in 7:
			fuego.soltar(p_salida + d * k * 9.0, d * 120.0, 34.0 - k * 3.0, 60.0, 0.12, FUEGO)
			humo.soltar(p_salida + d * k * 8.0, d * randf_range(60.0, 260.0) + d.orthogonal() * randf_range(-50.0, 50.0), 16.0, 70.0, 0.9, Color(0.55, 0.54, 0.5, 0.35))

func _canon(t: Node2D) -> void:
	var mio := t == tanque
	if municion_limitada and mio:
		if t.municion < 0:
			dotar(t)
		if t.municion == 0:
			t.recarga = 0.5
			if tiempo > _aviso_municion:
				_aviso_municion = tiempo + 3.0
				tablero.anunciar("SIN MUNICIÓN · VUELVA A LA ZONA DE REPARACIÓN")
				sonido("toque", -6.0, 0.7)
			return
		t.municion -= 1
	var v: Dictionary = t.v
	var d: Vector2 = t.mira()
	var boca: Vector2 = t.boca()
	var arma: String = str(v.get("arma_tipo", "canon"))
	var mun_uso: String = "HEAT" if arma == "atgm" else ("HE" if (arma == "mlrs" or arma == "ingeniero") else (mun_canon if mio else "APFSDS"))
	var alc_t: float = maxf(60.0, t.punteria.length() - t.position.distance_to(boca))
	_emitir_proyectil(t, v, boca, d, alc_t, mio, "aliado", mun_uso, arma, 0)
	var salva_n: int = int(v.get("salva", 1))
	var salva_dt: float = float(v.get("salva_dt", 0.0))
	if salva_n > 1 and salva_dt > 0.0:
		_salvas.append({"nodo": t, "v": v, "hasta": Vector2.ZERO, "es_tanque": true, "propio": mio, "bando": "aliado", "mun": mun_uso, "arma": arma, "restan": salva_n - 1, "idx": 1, "dt": salva_dt, "t": salva_dt})
	# Rebufo: a quemarropa el disparo también barre lo que está pegado al casco.
	if arma == "canon":
		marea.golpear(t.anillo(), boca + d * 90.0, 44.0, float(v.dano), 60, mio)
		restos.soltar(t.anillo() - d * 34.0, (-d + d.orthogonal() * randf_range(-0.5, 0.5)) * 240.0, 11.0, 0.0, 40.0, LATON, restos.CASQUILLO)
	t.disparado()
	var fuerza := float(v.retroceso)
	if mio:
		ultimo_tiro = tiempo
		sacudida = maxf(sacudida, fuerza * (0.35 if arma == "autocanon" else 0.7))
		golpe_camara = -d * fuerza * (1.0 if arma == "autocanon" else 2.4)
		Calidad.vibrar(30 if arma == "autocanon" else 55)
	t.ruido = minf(100.0, t.ruido + 15.0)
	sonar(t.position, 60.0)
	if abierto:
		trepadores.barrer(t, d, 0.9, 0.5, mio)
		colosos.sacudir(t, fuerza, mio)
		mundo.marcar("luz", boca + d * 60.0, 190.0, false, d.angle(), Rect2(), Color(0.10, 0.08, 0.06, 0.16))

# `visible`: hasta dónde llega el polvo, cuando no es lo mismo que el daño.
# El que llama ya hirió a las unidades con la cifra exacta de su ficha: aquí solo cuenta lo demás.
var solo_entorno := false

func explotar(donde: Vector2, radio: float, dano: float, propia: bool, directo: Dictionary = {}, desde: Vector2 = Vector2.INF, penetracion: int = 3, salva: bool = false, visible: float = 0.0, es_mio: bool = false) -> void:
	explosion = Vector3(donde.x, donde.y, radio + 10.0)
	# Lo que se ve reventar mata: el daño llega casi hasta donde llega la tierra.
	var mata := maxf(radio * 1.12, visible * 0.94) if abierto else radio
	marea.golpear(donde, donde, mata, dano, 4000, es_mio)
	if dano > 0.0:
		mision.estalla(donde, mata, dano)
		if not solo_entorno:
			unidades.danar_area(donde, mata, dano * 0.55, "aliado")
		if abierto:
			# Al borde la metralla hiere: el que no cae queda para la ametralladora.
			marea.golpear(donde, donde, mata * 1.45, minf(dano, 17.0), 4000, es_mio)
			trepadores.reventar(donde, mata * 0.8, es_mio)
		marea.espantar(donde, radio, radio * 1.9)
		colosos.golpear(donde, donde, radio * 0.55, dano, penetracion, desde, es_mio)
		# Suena donde cae: sirve para llamarles la atención lejos de ti.
		sonar(donde, 30.0 if desde != Vector2.INF else 60.0)
	if visible > 0.0:
		radio = visible
	impactos.estallar(donde, radio, desde)
	atmosfera.destello(donde, minf(radio * 5.2, 1200.0), LUZ_FUEGO, 0.42)
	# La bola de fuego sigue alumbrando un momento después del fogonazo.
	atmosfera.destello(donde, radio * 2.6, Color(LUZ_FUEGO, 0.55), 0.95, 0.5)
	atmosfera.apartar(donde, radio * 1.9)
	var cerca := clampf(1.0 - donde.distance_to(tanque.position) / 1400.0, 0.1, 1.0)
	sacudida = maxf(sacudida, radio * 0.19 * cerca)
	if cerca > 0.35 and dano > 0.0:
		Calidad.vibrar(int(clampf(radio * 0.75, 50.0, 260.0) * cerca))
	if abierto:
		retumba(donde, clampf(radio / 42.0 - 4.0, -4.0, 4.0), clampf(1.42 - radio / 330.0, 0.62, 1.45))
	else:
		sonido("explosion", lerpf(-14.0, 0.0, cerca), 150.0 / maxf(radio, 60.0) * 0.5 + 0.5)
	fuego.soltar(donde, Vector2.ZERO, radio * (0.5 if abierto else 0.95), radio * 1.2, 0.10, Color(1.0, 0.66, 0.34, 0.6), fuego.BRILLO)
	fuego.soltar(donde, Vector2.ZERO, radio * 0.6, radio * (4.0 if abierto else 6.5), 0.20, Color(1.0, 0.72, 0.48, 0.10), fuego.ONDA)
	for i in tantas(4):
		var a := Vector2.from_angle(randf() * TAU)
		humo.soltar(donde + a * radio * 0.35, a * radio * randf_range(0.7, 1.6), radio * 0.34, radio * 0.42, randf_range(1.0, 2.8), Color(0.33, 0.29, 0.24, 0.34) if abierto else Color(0.16, 0.15, 0.14, 0.45))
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
			# Una SALVA entera quita como mucho una décima parte a un jefe, el que tiene suelo.
			var quita := minf(dano, float(o.total) * 0.10 / 9.0) if salva and o.has("suelo") else dano
			danar_estructura(o, quita, donde)
	if propia or dano <= 0.0:
		return
	for t in en_pie.duplicate():
		if donde.distance_to(t.position) < radio + 30.0:
			herir(48.0, Vector2.INF, false, t)

# BUG-04: Daño progresivo de edificios por categoría (Sano -> Brechas -> En llamas -> Ruina habitable / Nivel 4 Arrasado).
func danar_estructura(o: Dictionary, dano: float, donde: Vector2, es_demolicion: bool = false) -> void:
	if not o.vivo or dano <= 0.0 or float(o.vida) == INF:
		return
	var clase_o: Dictionary = mundo.CLASES[o.tipo]
	# Un muro de concreto no aguanta a un cañón ni una carga HE: abre brecha al primer impacto.
	if clase_o.has("abre") and dano >= 90.0:
		dano = float(o.vida)
	var total_hp: float = maxf(1.0, float(o.get("total", o.vida)))
	o.vida = maxf(float(o.get("suelo", -INF)), float(o.vida) - dano)
	var ratio: float = clampf(float(o.vida) / total_hp, 0.0, 1.0)
	var fase_prev: int = int(o.get("fase", 0))
	if clase_o.has("danado"):
		# Edificios y Defensas v2.1: por debajo de la mitad, grietas y fuego bajo.
		if o.vida > 0.0 and ratio < 0.5 and fase_prev < 1:
			o["fase"] = 1
			o.arte = str(clase_o.danado)
			_desplomar(donde, 12)
			if not clase_o.has("parque") and not clase_o.has("via"):
				hogueras.prender(donde.lerp(o.p as Vector2, 0.45), 24.0, 60.0)
			principal.sonido.sonar_apoyo_pos("hormigon_quiebra", o.p as Vector2, tanque.position, 1.0, 0.82)
			mundo.queue_redraw()
	elif o.vida > 0.0 and total_hp >= 400.0:
		if ratio < 0.30 and fase_prev < 2:
			o["fase"] = 2
			_desplomar(donde, 10)
			if abierto:
				hogueras.prender(o.p as Vector2, clampf(Vector2(o.t).length() * 0.08, 18.0, 32.0), 22.0)
			sonido("golpe", 1.0, 0.65)
			mundo.queue_redraw()
		elif ratio < 0.65 and fase_prev < 1:
			o["fase"] = 1
			_desplomar(donde, 6)
			for p_b in 4:
				humo.soltar(donde + Vector2(randf_range(-20, 20), randf_range(-20, 20)), Vector2(randf_range(-30, 30), -randf_range(35, 85)), 18.0, 48.0, randf_range(0.8, 1.5), Color(0.46, 0.43, 0.38, 0.44))
			mundo.queue_redraw()
	if o.vida <= 0.0:
		if es_demolicion and not clase_o.has("via"):
			o["arrasado"] = true
		if abierto and choques.reventar(o, donde):
			return
		get_tree().create_timer(randf_range(0.05, 0.22)).timeout.connect(romper.bind(o))

# Un tapón que se puede romper, pero que nadie va a romper: la flecha y los aliados lo rodean.
func cerrar(o: Dictionary) -> void:
	if o.vivo and not o.has("cerrado"):
		o["cerrado"] = true
		guia.cerrar(o)

func _derribar(o: Dictionary) -> void:
	# Solo se borra del plano lo que se pintó en él: si no, se comería los muros de al lado.
	if mundo.frena(o):
		guia.abrir(o)
	mundo.derribar(o)
	if mundo.es(o, "via"):
		for b: Dictionary in mundo.hundir_via(o):
			if b.solido:
				guia.cerrar(b)
			else:
				guia.abrir(b)
	if abierto:
		navega.repasar(o)
	mapa.roto(o)
	atmosfera.cambio(o.p)

# La grieta ya reventó. Sin ella, lo que salió de su boca se desploma al pasar la onda.
func sellar(o: Dictionary) -> void:
	_derribar(o)
	atmosfera.despejar(o.p)
	# En Fort Irwin hay una docena: cada una deja menos.
	_recoger(40 if o.grupo > 10 else 150)
	botin.aleacion += 3 if o.grupo > 10 else 18
	manadas.calmar()
	# Premio por ir a la fuente: la calma da tiempo a parchear el casco.
	await mision.espera(2.5)
	if not terminado:
		aliviar(0.2)

func romper(o: Dictionary) -> void:
	if not o.vivo or terminado:
		return
	if o.tipo == "grieta":
		estallido.iniciar(o)
		return
	if o.tipo == "grieta_chica":
		o.vivo = false
		mundo.sellar_boca(o)
		_recoger(12)
		estallido.cerrar_boca(o.p)
		atmosfera.despejar(o.p, 700.0)
		return
	_derribar(o)
	var suena: String = str(mundo.CLASES[o.tipo].get("suena", ""))
	if suena != "":
		principal.sonido.sonar_apoyo_pos(suena, o.p as Vector2, tanque.position, 2.0, randf_range(0.94, 1.06))
	match o.tipo:
		"kit_valla":
			_desplomar(o.p, 3)
			impactos.chispa(o.p, 14.0)
			return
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
			impactos.desplomar(o.p, 150.0)
		"auto", "auto_quemado", "sacos", "copa_0", "copa_1", "copa_2", "copa_3", "camion", "barrera", "baranda", "valla", "carpa", "t_carpa", "t_generador", "t_cajas", "t_camas":
			sonido("golpe", -1.0, 0.85)
			sacudida = maxf(sacudida, 5.0)
			ruido = minf(100.0, ruido + 8.0)
			_desplomar(o.p, 9)
			impactos.desplomar(o.p, 80.0)
		"ambulancia":
			_recoger(25)
			sonido("golpe", 2.0, 0.8)
			sacudida = maxf(sacudida, 8.0)
		"fi_camion_cisterna":
			explotar(o.p, 340.0, 320.0, false)
			incendiar(o.p, 105.0, 26.0)
			ruido = 100.0
		"contenedor":
			_recoger(35)
			incendiar(o.p, 55.0, 9.0)
			sonido("golpe", 2.0, 0.6)
		_:
			if mundo.es(o, "planta"):
				# Cuanto más grande, más cae y más se oye.
				var mide: float = Vector2(o.t).length()
				sonido("golpe", lerpf(-5.0, 3.0, minf(1.0, mide / 400.0)), lerpf(1.1, 0.6, minf(1.0, mide / 400.0)))
				sacudida = maxf(sacudida, mide * 0.022)
				ruido = minf(100.0, ruido + mide * 0.03)
				_desplomar(o.p, int(mide * 0.06))
				if mide > 150.0:
					impactos.desplomar(o.p, mide * 0.4)
				if mundo.es(o, "tapa"):
					_recoger(8)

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
	lanzar_killstreak_mapa("artilleria", tanque.position + desvio, tanque.mira())

func _pedir_a10(desvio: Vector2) -> void:
	lanzar_killstreak_mapa("a10", tanque.position + desvio, desvio.normalized() if desvio.length() > 10.0 else Vector2.RIGHT)

func _pedir_geran3(desvio: Vector2) -> void:
	lanzar_killstreak_mapa("geran3", tanque.position + desvio, tanque.mira())

func _pedir_nuke(desvio: Vector2) -> void:
	lanzar_killstreak_mapa("nuke", tanque.position + desvio, tanque.mira())

# UX-05: el reloj de los apoyos. También corre con el minimapa abierto, aunque el combate espere.
func _recargar_apoyos(delta: float) -> void:
	artilleria = minf(recarga_artilleria, artilleria + delta)
	mandos.carga = artilleria / maxf(recarga_artilleria, 0.1)
	a10 = minf(recarga_a10, a10 + delta)
	mandos.carga_a10 = a10 / maxf(recarga_a10, 0.1)
	geran3 = minf(recarga_geran3, geran3 + delta)
	mandos.carga_geran = geran3 / maxf(recarga_geran3, 0.1)
	nuke_cd = minf(recarga_nuke, nuke_cd + delta)
	mandos.carga_nuke = nuke_cd / maxf(recarga_nuke, 0.1)
	uav_cd = minf(recarga_uav, uav_cd + delta)
	caza_cd = minf(recarga_caza, caza_cd + delta)
	ugv_cd = minf(recarga_ugv, ugv_cd + delta)
	mq9_cd = minf(recarga_mq9, mq9_cd + delta)
	cbu105_cd = minf(recarga_cbu105, cbu105_cd + delta)
	fab3000_cd = minf(recarga_fab3000, fab3000_cd + delta)
	fab500_cd = minf(recarga_fab500, fab500_cd + delta)
	hipersonico_cd = minf(recarga_hipersonico, hipersonico_cd + delta)
	_revisar_apoyos_listos()

const RECARGA_RAPIDA := 5.0

func activar_todos_apoyos(rapida: bool) -> void:
	for id_k: String in ["uav", "caza", "ugv", "mq9", "geran3", "artilleria", "cbu105", "fab500", "a10", "hipersonico", "fab3000", "nuke"]:
		permite[id_k] = true
	# UX-04: interruptor del laboratorio. Rápida = 5 s para todos; Normal = tiempo oficial de cada uno.
	recarga_uav = RECARGA_RAPIDA if rapida else RECARGA_UAV
	recarga_caza = RECARGA_RAPIDA if rapida else RECARGA_CAZA
	recarga_ugv = RECARGA_RAPIDA if rapida else RECARGA_UGV
	recarga_mq9 = RECARGA_RAPIDA if rapida else RECARGA_MQ9
	recarga_cbu105 = RECARGA_RAPIDA if rapida else RECARGA_CBU105
	recarga_fab3000 = RECARGA_RAPIDA if rapida else RECARGA_FAB3000
	recarga_geran3 = RECARGA_RAPIDA if rapida else RECARGA_GERAN3
	recarga_artilleria = RECARGA_RAPIDA if rapida else RECARGA_ARTILLERIA
	recarga_a10 = RECARGA_RAPIDA if rapida else RECARGA_A10
	recarga_fab500 = RECARGA_RAPIDA if rapida else RECARGA_FAB500
	recarga_hipersonico = RECARGA_RAPIDA if rapida else RECARGA_HIPERSONICO
	recarga_nuke = RECARGA_RAPIDA if rapida else RECARGA_NUKE
	if rapida:
		uav_cd = recarga_uav
		caza_cd = recarga_caza
		ugv_cd = recarga_ugv
		mq9_cd = recarga_mq9
		cbu105_cd = recarga_cbu105
		fab3000_cd = recarga_fab3000
		geran3 = recarga_geran3
		artilleria = recarga_artilleria
		a10 = recarga_a10
		fab500_cd = recarga_fab500
		hipersonico_cd = recarga_hipersonico
		nuke_cd = recarga_nuke

# Carga 0..1 de un apoyo (1 = listo).
func carga_apoyo(id_ks: String) -> float:
	var act: float = 0.0
	var rec: float = 1.0
	match id_ks:
		"uav":
			act = uav_cd; rec = recarga_uav
		"caza":
			act = caza_cd; rec = recarga_caza
		"ugv":
			act = ugv_cd; rec = recarga_ugv
		"mq9":
			act = mq9_cd; rec = recarga_mq9
		"cbu105":
			act = cbu105_cd; rec = recarga_cbu105
		"fab3000":
			act = fab3000_cd; rec = recarga_fab3000
		"geran3":
			act = geran3; rec = recarga_geran3
		"artilleria":
			act = artilleria; rec = recarga_artilleria
		"a10":
			act = a10; rec = recarga_a10
		"fab500":
			act = fab500_cd; rec = recarga_fab500
		"hipersonico":
			act = hipersonico_cd; rec = recarga_hipersonico
		"nuke":
			act = nuke_cd; rec = recarga_nuke
	return clampf(act / maxf(rec, 0.01), 0.0, 1.0)

# Segundos restantes de recarga (redondeado hacia arriba).
func resta_apoyo(id_ks: String) -> int:
	var f: float = carga_apoyo(id_ks)
	var rec: float = 1.0
	match id_ks:
		"uav": rec = recarga_uav
		"caza": rec = recarga_caza
		"ugv": rec = recarga_ugv
		"mq9": rec = recarga_mq9
		"cbu105": rec = recarga_cbu105
		"fab3000": rec = recarga_fab3000
		"geran3": rec = recarga_geran3
		"artilleria": rec = recarga_artilleria
		"a10": rec = recarga_a10
		"fab500": rec = recarga_fab500
		"hipersonico": rec = recarga_hipersonico
		"nuke": rec = recarga_nuke
	return ceili((1.0 - f) * rec)

func _revisar_apoyos_listos() -> void:
	var estados := [
		["uav", "UAV Reconocimiento", uav_cd >= recarga_uav],
		["caza", "CAP J-10C", caza_cd >= recarga_caza],
		["ugv", "UGV Escolta", ugv_cd >= recarga_ugv],
		["mq9", "UCAV MQ-9 Reaper", mq9_cd >= recarga_mq9],
		["cbu105", "CBU-105", cbu105_cd >= recarga_cbu105],
		["fab3000", "FAB-3000 UMPK", fab3000_cd >= recarga_fab3000],
		["geran3", "Salva Geran-3", geran3 >= recarga_geran3],
		["artilleria", "Artillería 155 mm", artilleria >= recarga_artilleria],
		["a10", "CAS A-10", a10 >= recarga_a10],
		["fab500", "Bomba Antibúnker", fab500_cd >= recarga_fab500],
		["hipersonico", "Misil Hipersónico", hipersonico_cd >= recarga_hipersonico],
		["nuke", "Nuclear Táctica", nuke_cd >= recarga_nuke]
	]
	for e: Array in estados:
		var id_e: String = str(e[0])
		var listo_ahora: bool = bool(e[2])
		var listo_antes: bool = bool(_ks_listo.get(id_e, true))
		_ks_listo[id_e] = listo_ahora
		if listo_ahora and not listo_antes and bool(permite.get(id_e, false)) and tablero != null:
			tablero.gem1("GEM-1: Apoyo táctico disponible, comandante. Marca coordenadas.", 3)
			principal.sonido.gem1_voz("servicio_listo")

func _programar_gem1_fases(nombre_apoyo: String, eta: float, dur_impactos: float, es_cas: bool, es_nuke: bool) -> void:
	# Fase 1: Despliegue y ETA (literal Sección 1.3).
	var familia := "nuke" if es_nuke else ("aereo" if es_cas else ("hiper" if nombre_apoyo == "Misil Hipersónico" else "pesado"))
	principal.sonido.gem1_voz(familia, eta - 3.3, es_nuke)
	if es_nuke:
		tablero.gem1("GEM-1: Autorización nuclear confirmada. Vector balístico en ruta. Impacto en %s segundos." % _segundos(eta), 1, 3.5)
	else:
		tablero.gem1("GEM-1: %s desplegado. Tiempo al objetivo: %s segundos." % [nombre_apoyo, _segundos(eta)], 2)
	# Fase 2: Cuenta regresiva. Con ETA corto (<= 3.1 s) se reparte en 0.75/1.50/2.25 s para que Fase 1 se lea.
	var corto: bool = eta <= 3.1
	var t3: float = 0.75 if corto else maxf(0.1, eta - 3.0)
	var t2: float = 1.50 if corto else maxf(0.2, eta - 2.0)
	var t1: float = 2.25 if corto else maxf(0.3, eta - 1.0)
	if es_cas:
		_eventos_gem1.append({"t": t3, "msg": "GEM-1: Aeronave en pasada final. Fuego en 3...", "prio": 1, "voz": "3"})
		_eventos_gem1.append({"t": t2, "msg": "GEM-1: Fuego en 2...", "prio": 1, "voz": "2"})
		_eventos_gem1.append({"t": t1, "msg": "GEM-1: Fuego en 1...", "prio": 1, "voz": "1"})
	else:
		_eventos_gem1.append({"t": t3, "msg": "GEM-1: Impactando en 3...", "prio": 1, "voz": "3"})
		_eventos_gem1.append({"t": t2, "msg": "GEM-1: Impactando en 2...", "prio": 1, "voz": "2"})
		_eventos_gem1.append({"t": t1, "msg": "GEM-1: Impactando en 1...", "prio": 1, "voz": "1"})
	# Fase 3: «Impacto confirmado · Bajas: N» cuando cae lo último de la salva.
	_eventos_gem1.append({"t": eta + dur_impactos + 0.25, "parte": true})

func _procesar_eventos_gem1(delta: float) -> void:
	for i in range(_eventos_gem1.size() - 1, -1, -1):
		var ev: Dictionary = _eventos_gem1[i]
		ev.t = float(ev.t) - delta
		if float(ev.t) <= 0.0:
			_eventos_gem1.remove_at(i)
			if tablero == null:
				continue
			if ev.has("parte"):
				parte_apoyo(0.1)
				continue
			tablero.gem1(str(ev.msg), int(ev.prio))
			principal.sonido.gem1_voz(str(ev.voz))

# Los avisos dicen el tiempo de la ficha, con su decimal.
func _segundos(eta: float) -> String:
	return ("%.1f" % eta).trim_suffix(".0")

# Bajas de los apoyos: todo lo que cae mientras un apoyo hace daño suma aquí. El parte se da junto:
# los impactos de una misma salva no repiten el aviso.
var bajas_apoyo := 0
var _bajas_dichas := 0
var _parte_en := -1.0
func parte_apoyo(espera: float = 0.45) -> void:
	_parte_en = maxf(_parte_en, espera)

func _dar_parte(delta: float) -> void:
	if _parte_en < 0.0:
		return
	_parte_en -= delta
	if _parte_en < 0.0:
		var n := bajas_apoyo - _bajas_dichas
		_bajas_dichas = bajas_apoyo
		tablero.parte_impacto(n)
		if n > 0:
			principal.sonido.gem1_voz("bajas_confirmadas")

const ARTILLERIA_ETA := 7.1
func lanzar_killstreak_mapa(id_ks: String, centro: Vector2, dir_ks: Vector2 = Vector2.RIGHT) -> void:
	if panel.visible or terminado or escena or not bool(permite.get(id_ks, false)):
		return
	match id_ks:
		"uav":
			if uav_cd < recarga_uav:
				return
			uav_cd = 0.0
			_ks_listo["uav"] = false
			aviacion.desplegar_uav(centro)
			tablero.gem1("GEM-1: UAV Reconocimiento activo en sector. Duración: 25 segundos.", 2)
			principal.sonido.gem1_voz("tactico_uav")
		"caza":
			if caza_cd < recarga_caza:
				return
			caza_cd = 0.0
			_ks_listo["caza"] = false
			aviacion.cazas.desplegar(centro)
			ruido = minf(100.0, ruido + 18.0)
			tablero.gem1("GEM-1: CAP J-10C desplegado. Tiempo al objetivo: %s segundos." % _segundos(Aviacion.Cazas.ETA), 2)
			principal.sonido.gem1_voz("caza_superioridad")
		"ugv":
			if ugv_cd < recarga_ugv:
				return
			ugv_cd = 0.0
			_ks_listo["ugv"] = false
			unidades.crear_ugv(mundo.ajustar(centro, 40.0))
			tablero.gem1("GEM-1: UGV Escolta desplegado. Tiempo al objetivo: %s segundos." % _segundos(Ugv.ETA), 2)
		"mq9":
			if mq9_cd < recarga_mq9:
				return
			mq9_cd = 0.0
			_ks_listo["mq9"] = false
			aviacion.desplegar_mq9(centro)
			ruido = minf(100.0, ruido + 14.0)
			tablero.gem1("GEM-1: UCAV MQ-9 Reaper activo en sector. Duración: %d segundos." % roundi(Aviacion.MQ9_DURA), 2)
			principal.sonido.gem1_voz("tactico_uav")
		"cbu105":
			if cbu105_cd < recarga_cbu105:
				return
			cbu105_cd = 0.0
			_ks_listo["cbu105"] = false
			aviacion.racimo_cbu105(centro, dir_ks)
			ruido = minf(100.0, ruido + 24.0)
			_programar_gem1_fases("CBU-105", Aviacion.CBU_ETA, 0.4, false, false)
		"fab3000":
			if fab3000_cd < recarga_fab3000:
				return
			fab3000_cd = 0.0
			_ks_listo["fab3000"] = false
			aviacion.bomba_fab3000(centro, dir_ks)
			ruido = 100.0
			_programar_gem1_fases("FAB-3000 UMPK", Aviacion.FAB3000_ETA, 0.5, false, false)
		"fab500":
			if fab500_cd < recarga_fab500:
				return
			fab500_cd = 0.0
			_ks_listo["fab500"] = false
			aviacion.bomba_antibunker(centro, dir_ks)
			ruido = minf(100.0, ruido + 26.0)
			_programar_gem1_fases("Bomba Antibúnker", Aviacion.FAB500_ETA, 0.5, false, false)
		"hipersonico":
			if hipersonico_cd < recarga_hipersonico:
				return
			hipersonico_cd = 0.0
			_ks_listo["hipersonico"] = false
			aviacion.misil_hipersonico(centro, dir_ks)
			ruido = minf(100.0, ruido + 30.0)
			_programar_gem1_fases("Misil Hipersónico", Aviacion.HIPERSONICO_ETA, 0.4, false, false)
		"artilleria":
			if artilleria < recarga_artilleria:
				return
			artilleria = 0.0
			_ks_listo["artilleria"] = false
			if aviacion != null:
				aviacion.marcar_humo_tactico(centro, 5.0)
			principal.sonido.sonar_apoyo_pos("artilleria_155_disparo", centro, tanque.position, 1.5, 1.0, 0.0)
			# Sección 2.2: 6 proyectiles 155 mm en elipse 38 m (972 px), ETA 7.1 s, cadencia 0.8 s, 450 HP.
			for i in 6:
				var donde := centro + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * 486.0
				obuses.append({"p": donde, "t": ARTILLERIA_ETA + i * 0.8, "d": dir_ks})
			ruido = minf(100.0, ruido + 20.0)
			_programar_gem1_fases("Artillería 155 mm", ARTILLERIA_ETA, 5.0 * 0.8, false, false)
		"geran3":
			if geran3 < recarga_geran3:
				return
			geran3 = 0.0
			_ks_listo["geran3"] = false
			aviacion.salva_geran3(centro)
			ruido = minf(100.0, ruido + 24.0)
			_programar_gem1_fases("Salva Geran-3", Aviacion.GERAN_ETA, 0.70, false, false)
		"a10":
			if a10 < recarga_a10:
				return
			a10 = 0.0
			_ks_listo["a10"] = false
			aviacion.pasada_a10(centro, dir_ks)
			ruido = minf(100.0, ruido + 28.0)
			_programar_gem1_fases("CAS A-10", Aviacion.A10_ETA, 0.90, true, false)
		"nuke":
			if nuke_cd < recarga_nuke:
				return
			nuke_cd = 0.0
			_ks_listo["nuke"] = false
			aviacion.ataque_nuclear_tactico(centro)
			ruido = 100.0
			_programar_gem1_fases("Nuclear Táctica", Aviacion.NUKE_ETA, 1.5, false, true)

# --- Ambiente ---

func _ambientar(delta: float) -> void:
	sacudida = maxf(0.0, sacudida - 42.0 * delta)
	golpe_camara = golpe_camara.lerp(Vector2.ZERO, minf(1.0, 11.0 * delta))
	var baja: float = 0.40 * (0.6 + 0.4 * sin(tiempo * 5.0)) if tanque.integridad < tanque.maxima * 0.3 else 0.0
	_golpe_visto = maxf(baja, _golpe_visto - delta * 0.7)
	herida.color.a = lerpf(herida.color.a, _golpe_visto, 1.0 - exp(-9.0 * delta))
	_encuadrar(delta)
	negras.avanzar()
	_arder(delta)
	_ondear(delta)
	estallido.avanzar(delta)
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
	if camara != Vector2.INF:
		# La bruma se aparta para que se vea a quién te presentan.
		densa = 0.30 if acerca > 1.7 else 0.45
		espesor = move_toward(espesor, densa, delta * 0.8)
	espesor = move_toward(espesor, densa, delta * 0.16)
	chasquido -= delta
	if chasquido <= 0.0 and not abierto:
		chasquido = randf_range(2.0, 5.0)
		_oir()
	var antes := Time.get_ticks_usec()
	atmosfera.avanzar(delta)
	luces_ms += (Time.get_ticks_usec() - antes) / 1000.0

# La música cambia por cuatro estados: calma, apertura de grieta, horda masiva y evacuación.
func _musicar(delta: float) -> void:
	var tension := clampf(marea.activas() / 240.0, 0.0, 1.0)
	if motor_parado and (escena or marea.activas() == 0):
		principal.sonido.musica(0.0)
		principal.sonido.musica_estado("calma")
		principal.sonido.acecho(0.75, delta)
		return
	var grieta_cerca := false
	for o: Dictionary in especiales:
		if o.tipo == "grieta" and o.vivo and distancia(o.p) < 2000.0:
			grieta_cerca = true
			break
	var orden_txt := objetivo().to_upper()
	var evacua := orden_txt.contains("SAQUE") or orden_txt.contains("DEFIENDA") or orden_txt.contains("ESCAPE") or orden_txt.contains("EVACU") or orden_txt.contains("LLEVE") or orden_txt.contains("CAMIONES")
	var estado := "calma"
	if escena:
		estado = "silencio"
		tension = 0.0
	elif mision.cerco:
		estado = "jefe"
		tension = 1.0
	elif evacua and marea.activas() > 35:
		estado = "evacuacion"
		tension = maxf(tension, 0.85)
	elif not colosos.lista.is_empty() or marea.activas() > 140:
		estado = "horda"
		tension = 1.0
	elif grieta_cerca or manadas.ritmo == manadas.Ritmo.AVISO:
		estado = "grieta"
		tension = maxf(tension, 0.50)
	elif marea.activas() > 35:
		estado = "combate"
		tension = maxf(tension, 0.65)
	principal.sonido.musica(tension)
	principal.sonido.musica_estado(estado)
	principal.sonido.acecho(manadas.acecho(), delta)

func _encuadrar(delta: float) -> void:
	# La cámara se abre según lo que se te viene encima.
	var amenaza := clampf(marea.activas() / 550.0, 0.0, 1.0)
	if manadas.ritmo == manadas.Ritmo.AVISO:
		amenaza = maxf(amenaza, 0.5)
	if mision.cerco or not colosos.lista.is_empty():
		amenaza = maxf(amenaza, 0.85)
	var deseado: float = lerpf(ZOOM_CERCA, ZOOM_LEJOS, amenaza) if camara == Vector2.INF else ZOOM_ESCENA * acerca
	if camara == Vector2.INF:
		deseado *= amplia
	# Look-ahead: al apuntar lejos la cámara se adelanta y se abre lo justo para que quepan a la vez
	# el vehículo y el punto de mira.
	var delante := Vector2.ZERO
	if camara == Vector2.INF:
		var apunta: bool = sin_apuntar < 2.5
		delante = punteria * (0.5 if apunta else 0.24)
		if apunta and abierto:
			var cabe := get_viewport_rect().size * 0.5 - Vector2(150, 90)
			var pide := minf(cabe.x / maxf(1.0, absf(punteria.x) * 0.5), cabe.y / maxf(1.0, absf(punteria.y) * 0.5))
			deseado = maxf(minf(deseado, pide), deseado * 0.68)
			# Lo que aun así no quepa se reparte hacia la mira, sin sacar el vehículo de cuadro.
			var tope := cabe / deseado
			delante = delante.clamp(-tope, tope)
	if not is_finite(zoom) or zoom <= 0.001:
		zoom = ZOOM_CERCA
	zoom = lerpf(zoom, deseado, 1.0 - exp((-0.9 if camara == Vector2.INF and not escena else -2.4) * suave * delta))
	if not is_finite(zoom) or zoom <= 0.001:
		zoom = ZOOM_CERCA
	# Mira hacia donde apuntas para que siempre se vea el impacto.
	if not ojo.is_finite():
		ojo = tanque.position
	if camara != Vector2.INF:
		ojo = ojo.lerp(camara, 1.0 - exp(-2.6 * suave * delta))
	else:
		ojo = ojo.lerp(_encajar(tanque.position + delante), 1.0 - exp(-3.2 * delta))
	trazo = maxf(1.0, 0.70 / zoom)
	_alumbra -= delta
	if not alumbrado.is_empty() and _alumbra <= 0.0:
		# Una claridad sin dueño: deja ver lo que se está contando.
		_alumbra = 0.22
		atmosfera.destello(alumbrado.p, alumbrado.r, alumbrado.c, 0.66, 0.99)
		if alumbrado.has("aparta"):
			# Lo que se presenta de verdad: la niebla se abre para enseñarlo.
			atmosfera.apartar(alumbrado.p, alumbrado.r * 0.9)
	_caen_bengalas(delta)
	temblor = (golpe_camara + Vector2(randf_range(-sacudida, sacudida), randf_range(-sacudida, sacudida))) * (float(principal.datos.sacudida) / 100.0)
	atmosfera.encuadrar(ojo + temblor, zoom)
	var vp := get_viewport_rect().size
	if vp.x > 1.0 and vp.y > 1.0:
		capa_avisos.transform = Transform2D(0.0, Vector2.ONE * zoom, 0.0, vp * 0.5 - (ojo + temblor) * zoom)

# Bengala de paracaídas: baja despacio y enseña lo que la niebla tapa.
func bengala(p: Vector2, dura: float = 11.0, radio: float = 1100.0) -> void:
	if abierto:
		sonido("sube_bengala", -7.0)
		bengalas.append({"p": p, "t": 0.0, "dura": dura, "r": radio, "luz": 0.0})
		return
	bengalas.append({"p": p, "t": 0.0, "dura": dura, "r": radio, "luz": 0.0})
	sonido("canon_m4", -16.0, 1.6)

func _caen_bengalas(delta: float) -> void:
	for i in range(bengalas.size() - 1, -1, -1):
		var b := bengalas[i]
		b.t += delta
		b.p += Vector2(14.0, 9.0) * delta
		b.luz -= delta
		var k := clampf(b.t * 1.6, 0.0, 1.0) * clampf((b.dura - b.t) / 2.2, 0.0, 1.0)
		if b.luz <= 0.0:
			b.luz = 0.1
			atmosfera.destello(b.p, b.r * (0.75 + 0.25 * k), Color(1.0, 0.88, 0.70, 0.52 * k * randf_range(0.82, 1.0)), 0.32, 0.99 * k)
			fuego.soltar(b.p, Vector2(0, -20), 16.0, -4.0, 0.22, Color(1.0, 0.95, 0.82, 0.9 * k), fuego.BRILLO)
			humo.soltar(b.p, Vector2(-18, -46), 10.0, 26.0, 1.8, Color(0.62, 0.60, 0.56, 0.22 * k))
		if b.t >= b.dura:
			bengalas.remove_at(i)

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
		var lejos: float = distancia(marea.centro[g])
		if marea.vivos[g] > 12 and marea.modo[g] != marea.DUERME and marea.modo[g] != marea.EMBOSCA and marea.papel[g] != marea.CIERRA and lejos > 420.0 and lejos < 1500.0 and not atmosfera.ve(marea.centro[g]):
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
		var hacia := (presa(lista[i]).position - lista[i]).normalized()
		ojos.append({"p": lista[i] + hacia * 24.0, "d": hacia.orthogonal() * 4.2, "t": randf_range(0.9, 1.5)})
	atmosfera.contacto(donde, 255)

func _ondear(delta: float) -> void:
	for i in range(ondas.size() - 1, -1, -1):
		var o := ondas[i]
		o.r += ONDA * delta
		marea.apagar(o.p, o.r, o.clave)
		colosos.apagar(o.p, o.r, o.clave, o.get("todos", false))
		if o.get("todos", false):
			marea.apagar(o.p, o.r, -1)
		if o.r >= o.tope:
			ondas.remove_at(i)

func incendiar(donde: Vector2, radio: float, dura: float) -> void:
	if abierto:
		hogueras.prender(donde, radio * 0.75, dura * 6.0)
		return
	if incendios.size() >= int(Calidad.v("incendios")):
		incendios.pop_front()
	incendios.append({"p": donde, "r": radio, "t": dura, "dura": dura, "quema": 0.0})

# Restos que llevan horas ardiendo: poca llama y una columna de humo. No hacen daño.
func _humear(delta: float) -> void:
	for f in mundo.fuegos:
		var p := Vector2(f.x, f.y)
		if not vista.grow(160.0).has_point(p):
			continue
		for n in tantas(delta * 13.0):
			fuego.soltar(p + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * f.z * 0.6, Vector2(randf_range(-14, 14), -randf_range(16, 54)), f.z * randf_range(0.30, 0.50), -f.z * 0.22, randf_range(0.4, 0.9), Color(1.0, randf_range(0.42, 0.62), 0.16, 0.34), [fuego.HUMO, fuego.LLAMA].pick_random())
		for n in tantas(delta * 3.5):
			humo.soltar(p, Vector2(randf_range(10, 50), -80), f.z * 0.4, f.z * 0.5, randf_range(1.8, 3.4), Color(0.10, 0.095, 0.09, 0.40))

func _arder(delta: float) -> void:
	_humear(delta)
	_charcos.queue_redraw()
	for i in range(incendios.size() - 1, -1, -1):
		var f := incendios[i]
		f.t -= delta
		if f.t <= 0.0:
			impactos.consumido(f)
			incendios.remove_at(i)
			continue
		var fuerza: float = clampf(f.t / (f.dura * 0.4), 0.25, 1.0)
		var r: float = f.r * fuerza
		f.quema -= delta
		if f.quema <= 0.0:
			f.quema = randf_range(0.10, 0.16)
			# El parpadeo sale de encadenar destellos cortos de distinta fuerza.
			atmosfera.destello(f.p + Vector2.from_angle(randf() * TAU) * r * 0.15, 300.0 + r * 5.0, Color(1.0, 0.72, 0.42, randf_range(0.30, 0.46) * fuerza), 0.26, 0.8)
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
	if tanque.caido and abierto:
		return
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
	for o in ojos:
		var alfa := 0.30 * minf(1.0, o.t * 2.6) * (0.75 + 0.25 * sin(o.t * 30.0 + o.p.x))
		for lado: float in [-1.0, 1.0]:
			Trazo.disco(avisos, o.p + o.d * lado, 7.0 * trazo, Color(Estilo.VENENO, 0.30 * alfa))
			Trazo.disco(avisos, o.p + o.d * lado, 2.3 * trazo, Color(0.86, 1.0, 0.62, alfa))
	hallazgos.brillar(avisos)
	_dibujar_ventanas()
	_dibujar_escuadra()
	_dibujar_frente()
	if not (abierto and tanque.caido):
		_dibujar_mira()
	if abierto:
		_dibujar_empellones()
	if mandos.marcando:
		_mira_artilleria(tanque.position + mandos.marca)
	if mandos.marcando_a10:
		_mira_a10(tanque.position + mandos.marca_a10)
	if mandos.marcando_geran:
		_mira_artilleria(tanque.position + mandos.marca_geran)
	if mandos.marcando_nuke:
		_mira_artilleria(tanque.position + mandos.marca_nuke)

# Una casa con gente se ve desde lejos: es lo único encendido en la calle.
func _dibujar_ventanas() -> void:
	for v in ventanas:
		if v.k <= 0.0 or not vista.grow(200.0).has_point(v.p):
			continue
		for i in 5:
			Trazo.disco(avisos, v.p, 34.0 + i * 30.0, Color(1.0, 0.70, 0.34, 0.055 * v.k))
		for lado: float in [-46.0, 0.0, 46.0]:
			# La luz cae de la ventana a la calle y se abre.
			var p: Vector2 = v.p + Vector2(lado, 0)
			var fuerte := Color(1.0, 0.86, 0.56, 0.85 * v.k)
			var nada := Color(1.0, 0.72, 0.36, 0.0)
			avisos.draw_polygon(PackedVector2Array([p + Vector2(-11, 0), p + Vector2(11, 0), p + Vector2(24 + lado * 0.3, 92), p + Vector2(-24 + lado * 0.3, 92)]), PackedColorArray([Color(fuerte, 0.6 * v.k), Color(fuerte, 0.6 * v.k), nada, nada]))
			avisos.draw_rect(Rect2(p + Vector2(-11, -7), Vector2(22, 8)), fuerte)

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

# Corredor de la pasada normal del A-10 (sin napalm): franja recta de 30 mm.
func _mira_a10(donde: Vector2) -> void:
	var valida: bool = mandos.marca_a10.length() > 90.0
	var color := Color("f0be73")
	color.a = 0.95 if valida else 0.45
	var mitad := Vector2(560.0, 0.0)
	var ancho := Vector2(0.0, 88.0)
	Trazo.lamina(avisos, PackedVector2Array([donde - mitad - ancho, donde + mitad - ancho, donde + mitad + ancho, donde - mitad + ancho]), Color(color, 0.10))
	_raya(donde - mitad - ancho, donde + mitad - ancho, color, 3.0)
	_raya(donde - mitad + ancho, donde + mitad + ancho, color, 3.0)
	Trazo.guiones(avisos, donde - mitad, donde + mitad, Color(color, 0.72), 3.0 * trazo, 26.0)
	for x: float in [-320.0, 0.0, 320.0]:
		var c := donde + Vector2(x, 0.0)
		_raya(c + Vector2(-22, -22), c, color, 3.0)
		_raya(c + Vector2(-22, 22), c, color, 3.0)
	Trazo.guiones(avisos, tanque.position, donde, Color(color, 0.35), 2.5 * trazo, 18.0)
	_letrero(donde + Vector2(0, 148), "SUELTA PARA PASADA A-10" if valida else "ARRASTRA AL OBJETIVO", color)

func _letrero(p: Vector2, letra: String, color: Color) -> void:
	var fuente := ThemeDB.fallback_font
	avisos.draw_set_transform(p, 0.0, Vector2.ONE * trazo)
	# Sin tope de ancho: con 400 px fijos los avisos largos salían recortados (BUG-19).
	var medio: float = fuente.get_string_size(letra, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x * 0.5
	avisos.draw_string_outline(fuente, Vector2(-medio, 0), letra, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 8, Color(0.02, 0.03, 0.03, color.a * 0.8))
	avisos.draw_string(fuente, Vector2(-medio, 0), letra, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, color)
	avisos.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Quién necesita ayuda y cómo va el arreglo.
func _dibujar_escuadra() -> void:
	if _remolcado != null and is_instance_valid(_remolcado):
		# Grilletes de acero en los dos ganchos.
		for g: Vector2 in [_gancho_atras(tanque), _gancho_delante(_remolcado)]:
			Trazo.disco(avisos, g, 5.5, Color(0.10, 0.10, 0.10))
			Trazo.arco(avisos, g, 4.4, 0.0, TAU, Color(0.52, 0.53, 0.52), 2.0)
	if _enganchando_blanco != null and is_instance_valid(_enganchando_blanco):
		var pb: Vector2 = _enganchando_blanco.position + Vector2(0.0, -150.0)
		var frac: float = clampf(1.0 - _enganchando_t / DURACION_ENGANCHE, 0.0, 1.0)
		var ancho: float = 220.0 * trazo
		var alto: float = 16.0 * trazo
		avisos.draw_rect(Rect2(pb - Vector2(ancho * 0.5, alto * 0.5), Vector2(ancho, alto)), Color(0.02, 0.03, 0.03, 0.8))
		avisos.draw_rect(Rect2(pb - Vector2(ancho * 0.5, alto * 0.5), Vector2(ancho * frac, alto)), Estilo.SODIO)
		_letrero(pb + Vector2(0.0, -26.0), "ENGANCHANDO... %d" % maxi(1, ceili(_enganchando_t)), Estilo.HUESO)
	for t in escuadra:
		if t.caido:
			Trazo.arco(avisos, t.position, 104.0, 0.0, TAU, Color(Estilo.ROJO, 0.45 + 0.25 * sin(tiempo * 4.0)), 4.0 * trazo)
			if t.auxilio > 0.0:
				_arco(t.position, 104.0, -PI / 2.0, -PI / 2.0 + TAU * t.auxilio, Estilo.SODIO, 7.0)
			var rotulo_caido := "ENGANCHE EL CABLE Y LLEVE A REPARACIÓN"
			if _remolcado == t:
				rotulo_caido = "EN TALLER · REPARANDO" if _en_taller(t.position) else "REMOLCADO · LLEVE AL TALLER"
			_letrero(t.position + Vector2(0, 150), rotulo_caido, Estilo.HUESO)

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
static var _trama: ImageTexture
# Tramo de 16 puntos: nueve de trazo y siete de hueco.
func _trama_punteada() -> ImageTexture:
	if _trama == null:
		var im := Image.create(16, 4, false, Image.FORMAT_RGBA8)
		im.fill(Color(1, 1, 1, 0))
		im.fill_rect(Rect2i(0, 0, 9, 4), Color.WHITE)
		_trama = ImageTexture.create_from_image(im)
	return _trama

# ¿Hay un enemigo vivo bajo la mira? Entonces la retícula pasa a rojo táctico.
func _hay_blanco(donde: Vector2) -> bool:
	if marea.cercana(donde, float(tanque.v.radio) * 0.6) != Vector2.INF:
		return true
	for u: Node2D in unidades.lista:
		if is_instance_valid(u) and u.bando == "enemigo" and not u.caido and u.agoniza < 0.0 and u.position.distance_to(donde) < u.radio + 34.0:
			return true
	return false

# Se ajusta fuera del dibujo: un Line2D cambiado mientras su padre se pinta no llega a la pantalla.
func _tender_linea() -> void:
	_linea_tiro.visible = not escena and (sin_apuntar < 3.0 or mandos.fuego) and not tanque.caido
	if not _linea_tiro.visible:
		return
	var desde: Vector2 = tanque.boca() + tanque.mira() * 14.0
	var hasta: Vector2 = tanque.position + tanque.mira() * (punteria.length() - 30.0 * trazo)
	_linea_tiro.width = 3.0 * trazo
	_linea_tiro.points = PackedVector2Array([desde, desde.lerp(hasta, 0.5), hasta])
	_linea_tiro.modulate = MIRA_TINTA.lerp(MIRA_ROJA, _enojo)

const MIRA_TINTA := Color("ece6d4")
const MIRA_ROJA := Color("e03e3e")

func _dibujar_mira() -> void:
	_reticula.visible = not escena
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
		_blanco = _hay_blanco(donde)
	_enojo = move_toward(_enojo, 1.0 if _blanco and activa else 0.0, get_process_delta_time() * 9.0)
	var cual := clampi(int(principal.datos.get("mira", 0)), 0, 3)
	_lista_desde = _lista_desde + get_process_delta_time() if lista else 0.0
	var golpe := 0.10 * maxf(0.0, 1.0 - _lista_desde * 5.0) if lista else 0.0
	_reticula.region_rect = Rect2(512 * (cual % 2), 512 * (cual / 2), 512, 512)
	_reticula.position = donde
	_reticula.scale = Vector2.ONE * 0.52 * trazo * (1.0 + golpe)
	_reticula.modulate = Color((MIRA_TINTA if cual != 1 else Color.WHITE).lerp(MIRA_ROJA, _enojo), alfa)
	if not lista:
		var parte: float = 1.0 - tanque.recarga / float(tanque.v.recarga)
		Trazo.arco(avisos, donde, 118.0 * trazo, -PI / 2.0, -PI / 2.0 + TAU * parte, Color("d99b38", alfa * 0.9), 3.0 * trazo)
	var k := 12.0 * trazo
	if not alineada:
		var rombo := PackedVector2Array([real + Vector2(0, -k), real + Vector2(k, 0), real + Vector2(0, k), real + Vector2(-k, 0), real + Vector2(0, -k)])
		Trazo.quebrada(avisos, rombo, Color(0.02, 0.03, 0.03, alfa * 0.5), 5.0 * trazo)
		Trazo.quebrada(avisos, rombo, Color(Estilo.SODIO, alfa), 2.2 * trazo)
	if activa:
		_letrero(donde + Vector2(0, 142.0 * trazo), "%d m" % roundi(lejos / 25.6), Color(MIRA_TINTA.lerp(MIRA_ROJA, _enojo), alfa * 0.8))

# --- Paneles ---

# Cada cuánto dispara la cúpula: la hoja del Rastreador la hace un 10 % más rápida.
var _cadencia_cupula := 0.22

func _premiar_hojas() -> void:
	_cadencia_cupula = 0.19 if Libreta.completa(principal.datos, Libreta.RASTREADOR) else 0.22
	for t in escuadra:
		t.emblema = Libreta.completa(principal.datos, Libreta.RUIZ)

# Tina, desde el refugio, si su hoja está completa.
func _llama_tina() -> void:
	tablero.radio(["Hola, capitán. Soy Tina. Hoy le hice un dibujo del tanque. Vuelva para que lo vea.", "Capitán, dice la enfermera que ya es tarde para llamar. Buena suerte.", "Soy Tina. Si ve a un señor que diga cacahuate, es mi papá."][int(principal.datos.operaciones) % 3], "tina")

# Lo encontrado se anuncia en el tablero sin parar la batalla.
func apuntar(id: String) -> void:
	var h := Libreta.hoja_de(id)
	if Libreta.completa(principal.datos, h):
		tablero.anunciar("HOJA COMPLETA: " + str(Libreta.HOJAS[h].titulo).to_upper())
	_premiar_hojas()

func _pausar() -> void:
	if terminado or panel.visible:
		return
	if mapa.abierto:
		_ver_mapa()
	principal.sonido.motor(-1.0)
	_menu_pausa()

func _ciclar_mun_canon() -> void:
	# Misiles y lanzacohetes llevan una sola munición.
	if str(tanque.v.get("arma_tipo", "canon")) in ["atgm", "mlrs"]:
		sonido("toque", -6.0, 0.7)
		return
	var idx: int = Balistica.MUNICION_CANON.find(mun_canon)
	mun_canon = Balistica.MUNICION_CANON[(idx + 1) % Balistica.MUNICION_CANON.size()]
	if mandos != null:
		mandos.etiqueta_mun = mun_canon
	if tablero != null:
		tablero.anunciar("MUNICIÓN CAÑÓN: %s" % mun_canon)
	sonido("recarga", -5.0, 1.15)

func _ciclar_mun_mg() -> void:
	if tanque.v.has("sin_mg"):
		return
	var idx: int = Balistica.MUNICION_MG.find(mun_mg)
	mun_mg = Balistica.MUNICION_MG[(idx + 1) % Balistica.MUNICION_MG.size()]
	if mandos != null:
		mandos.etiqueta_mg = mun_mg
	if tablero != null:
		tablero.anunciar("MUNICIÓN MG: %s" % mun_mg)
	sonido("cinta", -6.0, 1.15)

func _menu_pausa() -> void:
	if Misiones.ficha(principal.mision).has("prueba"):
		principal.sonido.callar_lazos()
		_mostrar("PAUSA · CAMPO DE MANIOBRAS", mision.parte(), [
			["CONTINUAR", _cerrar_panel, true],
			["Llamar oleada" if int(Misiones.ajuste("fuerza")) != 1 else "Desplegar columna enemiga", func() -> void:
				if mision.has_method("invocar_columna_enemiga"):
					mision.invocar_columna_enemiga()
				_cerrar_panel(), false],
			["Cambiar sector / batalla", _menu_laboratorio, false],
			["Despejar campo", func() -> void:
				mision.limpiar_campo()
				_cerrar_panel(), false],
			["Pasar a la noche" if mision.hora < 0.5 else "Pasar a la tarde", func() -> void:
				mision.cambiar_hora()
				_cerrar_panel(), false],
			["Lanzar bengala", func() -> void:
				bengala(tanque.position + tanque.mira() * 500.0, 16.0, 1350.0)
				_cerrar_panel(), false],
			["Ajustes", _menu_opciones, false],
			["Exportar reporte QA", telemetria.exportar, false],
			["Volver al menú", principal.menu, false]])
		return
	_mostrar("PAUSA", "Si abandona la operación, pierde las recompensas de esta misión.", [["CONTINUAR", _cerrar_panel, true], ["Opciones", _menu_opciones, false], ["Exportar reporte QA", telemetria.exportar, false], ["Abandonar la operación", _abandonar, false]])

func _menu_laboratorio() -> void:
	_abrir_hoja(Laboratorio.abrir(principal))

func _menu_opciones() -> void:
	_abrir_hoja(Ajustes.abrir(principal, _reajustar))

# Una hoja de la libreta encima de la pausa; al cerrarla, la pausa sigue ahí.
func _abrir_hoja(hoja: Papel) -> void:
	_capa.add_child(hoja)
	hoja.cerrado.connect(hoja.queue_free)

func _reajustar() -> void:
	mandos.al_soltar = principal.datos.disparo == 1
	mandos.puestos = principal.datos.botones
	mundo.mojar(atmosfera.luz.get_texture())
	atmosfera.reajustar()
	_encuadrar(0.0)
	atmosfera.avanzar(0.0)

func _abandonar() -> void:
	if terminado:
		return
	escena = false
	ritmo = 1.0
	frenazo = 0.0
	invulnerable = false
	camara = Vector2.INF
	if pantalla != null:
		pantalla._tapa = 0.0
		pantalla._tapa_va = 0.0
		pantalla._tapa_dura = 0.01
		pantalla.telefono = {}
	if _salto != null:
		_salto.visible = false
	if _lamina != null:
		_lamina.queue_free()
		_lamina = null
	if tablero != null:
		tablero.salta_todo = false
		tablero.solo_voz = false
	_abandonada = true
	botin = {"chatarra": 0.0, "aleacion": 0}
	asegurado = {"chatarra": 0, "aleacion": 0}
	if principal.datos.get("puestos") is Dictionary:
		principal.datos.puestos.erase(principal.mision)
	_cerrar_panel()
	_terminar("OPERACIÓN ABANDONADA", "Salió antes de terminar. No conservó recompensas.", false)

# Con el panel abierto no se lee nada más: lo de atrás se aparta.
func _despejar(quita: bool) -> void:
	if abierto:
		for cual: Node in _capa.get_children():
			if cual is CanvasItem and cual != panel and cual != herida:
				cual.modulate.a = 0.0 if quita else 1.0
		capa_avisos.visible = not quita

func _cerrar_panel() -> void:
	_despejar(false)
	panel.visible = false
	mandos.soltar()

const ICONO_DE := {"Ajustes": 3, "Opciones": 3, "Cambiar sector / batalla": 5, "Exportar reporte QA": 7}

func _mostrar(titulo: String, texto: String, opciones: Array) -> void:
	mandos.soltar()
	for hijo in panel.get_children():
		panel.remove_child(hijo)
		hijo.queue_free()
	var columna := VBoxContainer.new()
	var ancho := 800.0 if opciones.size() > 4 else 660.0
	columna.custom_minimum_size.x = ancho
	columna.add_theme_constant_override("separation", 14)
	panel.add_child(columna)
	columna.add_child(Papel.rotulo(titulo, 38, Papel.ROJA, true))
	var cuerpo := Papel.rotulo(texto, 25)
	cuerpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cuerpo.custom_minimum_size.x = ancho
	cuerpo.visible = texto != ""
	columna.add_child(cuerpo)
	# Con muchas opciones, en dos columnas: una sola no cabe en la pantalla de un teléfono.
	var botones: Container = GridContainer.new() if opciones.size() > 4 else VBoxContainer.new()
	if botones is GridContainer:
		botones.columns = 2
		botones.add_theme_constant_override("h_separation", 14)
		botones.add_theme_constant_override("v_separation", 14)
	botones.add_theme_constant_override("separation", 14)
	columna.add_child(botones)
	for opcion: Array in opciones:
		var boton := Papel.pulsador(opcion[0], opcion[1], opcion[2], 20 if opciones.size() > 4 else 24)
		boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if ICONO_DE.has(opcion[0]):
			boton.icon = Papel.icono(int(ICONO_DE[opcion[0]]))
			boton.expand_icon = true
			boton.add_theme_constant_override("icon_max_width", 42)
		botones.add_child(boton)
	panel.visible = true
	_despejar(true)
	panel.reset_size()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH

func resumen() -> String:
	return "Calidad %s%s · Tiempo %d:%02d · %s %d · %s %d\nMarea máxima %d · FPS medio %d · peor cuadro %d ms (a los %d:%02d%s) · lógica %.1f ms · visión %.1f ms\nProceso %.1f ms · envío %.1f ms · órdenes %d" % [Calidad.NIVELES[Calidad.nivel].nombre, " −%d" % Calidad.recorte if Calidad.recorte > 0 else "", int(tiempo) / 60, int(tiempo) % 60, Horda.varios("rastrero"), muertes.rastrero, Horda.varios("coloso"), muertes.coloso, pico_marea, roundi(cuadros / maxf(suma_delta, 0.01)), roundi(peor_ms), int(peor_en) / 60, int(peor_en) % 60, peor_por, logica / maxi(cuadros, 1), luces_ms / maxi(cuadros, 1), proceso_ms / maxi(cuadros, 1), envio_ms / maxi(cuadros, 1), int(ordenes / maxi(cuadros, 1))]

func _terminar(titulo: String, texto: String, victoria: bool) -> void:
	if terminado:
		return
	telemetria.informe()
	terminado = true
	escena = false
	ritmo = 1.0
	frenazo = 0.0
	if pantalla != null:
		pantalla._tapa = 0.0
		pantalla._tapa_va = 0.0
		pantalla._tapa_dura = 0.01
		pantalla.telefono = {}
	if _salto != null:
		_salto.visible = false
	if tablero != null:
		tablero.solo_voz = false
		tablero.salta_todo = false
	mandos.soltar()
	principal.sonido.callar_lazos()
	principal.sonido.motor(-1.0)
	principal.sonido.musica(0.0)
	principal.sonido.musica_estado("calma")
	principal.sonido.acecho(0.0, 1.0)
	if Misiones.ficha(principal.mision).has("prueba"):
		_mostrar(titulo, "%s\n\n%s" % [texto, resumen()], [["REPETIR", Laboratorio.salir.bind(principal), true], ["Exportar reporte QA", telemetria.exportar, false], ["Cambiar la batalla", _menu_laboratorio, false], ["Volver al menú", principal.menu, false]])
		return
	panel.visible = false
	# Lo que aprende la tripulación (0 si abandonó).
	var xp: int = 0 if _abandonada else (int(muertes.rastrero / 20.0) + muertes.coloso * 15 + (300 if victoria else 0))
	var d: Dictionary = principal.datos
	if d.get("puestos") is Dictionary:
		d.puestos.erase(principal.mision)
	var chatarra_ganada: int = 0 if _abandonada else maxi(int(asegurado.chatarra), int(botin.chatarra))
	var aleacion_ganada: int = 0 if _abandonada else maxi(int(asegurado.aleacion), int(botin.aleacion))
	if not _abandonada:
		d.chatarra += chatarra_ganada
		d.aleacion += aleacion_ganada
		d.xp += xp
	d.bajas += muertes.rastrero
	d.operaciones += 1
	if victoria:
		d.completadas += 1
	Guardado.guardar(d)
	mandos.soltar()
	var hoja := Parte.new()
	hoja.principal = principal
	hoja.victoria = victoria
	hoja.titulo = titulo
	hoja.frase = texto
	hoja.pago = [chatarra_ganada, aleacion_ganada, xp]
	hoja.letra_chica = resumen()
	var cuentas_mision: Array = mision.cuentas() if mision != null else []
	hoja.filas = cuentas_mision + [["i_rastrero", "Rastreadores", str(muertes.rastrero)], ["i_coloso", "Caudillos", str(muertes.coloso)]]
	_despejar(true)
	_capa.add_child(hoja)

# Gancho de la niebla de guerra (BUG-25). Apagada, el minimapa enseña a todos en tiempo real; encendida,
# solo a los que están bajo un UAV Recon o a la vista de alguien de la escuadra.
var niebla_de_guerra := false
func enemigo_detectado(u: Node2D) -> bool:
	if not niebla_de_guerra or aviacion != null and aviacion.en_zona_uav(u.position):
		return true
	return en_pie.any(func(t: Node2D) -> bool: return mundo.choque(t.position, u.position, 8.0).is_empty())
