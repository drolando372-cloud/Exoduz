# Suelo, muros, objetos y choques. Los objetos altos se inclinan según la cámara,
# así un edificio enseña su pared y el mapa deja de verse plano.
extends Node2D

const Rutas := preload("res://scripts/operacion/rutas.gd")
const Irwin := preload("res://scripts/operacion/piezas_irwin.gd")
const Campo := preload("res://scripts/operacion/piezas_campo.gd")
const MURO := 300.0
const GRUESO := 40.0
# Una textura de suelo cubre 640 unidades: 25 metros, como pide la hoja de estilo.
const TEJA := 640.0
# Los suelos que miden otra cosa.
const LADOS := {"patio": 625.0, "fi_campo": 2256.0, "fi_monte": 1504.0, "fi_pista": 1128.0, "fi_lago": 1128.0, "fi_asfalto": 1128.0}
const TROZO := 700.0
# Escala: 25,6 unidades son un metro, para el largo, el ancho y también la altura.
# para: detiene un proyectil aunque se vea por encima
# w ancho dibujado · v vida (0 = indestructible) · s sólido · tapa la vista · h altura
# rueda: vehículo parado, se dibuja con costados y sombra propia
# a se aplasta al pasar · c parte del dibujo que choca · pared color del costado
const BASE := {
	"muro": {"w": 300.0, "v": 0.0, "s": true, "tapa": true, "h": 70.0, "pared": Color(0.40, 0.39, 0.36)},
	"pilar": {"w": 124.0, "v": 0.0, "s": true, "tapa": true, "h": 205.0, "pared": Color(0.40, 0.39, 0.36), "c": 0.56},
	"cabina": {"w": 106.0, "v": 260.0, "s": true, "tapa": true, "h": 76.0, "pared": Color(0.36, 0.36, 0.35)},
	"barrera": {"w": 214.0, "v": 10.0, "s": true, "h": 10.0, "a": true},
	"resto_casco": {"rueda": true, "w": 192.0, "v": 0.0, "s": true, "para": true, "h": 50.0},
	"resto_apc": {"rueda": true, "w": 188.0, "v": 0.0, "s": true, "para": true, "h": 56.0},
	"resto_camion": {"rueda": true, "w": 200.0, "v": 0.0, "s": true, "tapa": true, "h": 56.0},
	"resto_tanque": {"w": 240.0, "v": 0.0, "s": true, "para": true, "h": 60.0, "c": 0.90, "rueda": true},
	"antena_0": {"w": 210.0, "v": 0.0, "s": true, "h": 0.0, "c": 0.42},
	"antena_1": {"w": 210.0, "v": 0.0, "s": true, "h": 0.0, "c": 0.42},
	"antena_2": {"w": 210.0, "v": 0.0, "s": true, "h": 0.0, "c": 0.42},
	"contenedor": {"w": 305.0, "v": 420.0, "s": true, "tapa": true, "h": 66.0, "pared": Color(0.30, 0.30, 0.29)},
	"cisterna": {"rueda": true, "w": 235.0, "v": 110.0, "s": true, "tapa": true, "h": 58.0},
	"camion": {"rueda": true, "w": 200.0, "v": 160.0, "s": true, "tapa": true, "h": 58.0},
	"ambulancia": {"rueda": true, "w": 175.0, "v": 60.0, "s": true, "h": 56.0, "a": true},
	"auto": {"rueda": true, "w": 118.0, "v": 50.0, "s": true, "h": 36.0, "a": true},
	"auto_quemado": {"rueda": true, "w": 118.0, "v": 50.0, "s": true, "h": 36.0, "a": true},
	"barriles": {"w": 66.0, "v": 12.0, "s": true, "h": 20.0, "a": true},
	"sacos": {"w": 128.0, "v": 90.0, "s": true, "h": 14.0, "a": true},
	"bunker": {"w": 340.0, "v": 0.0, "s": true, "tapa": true, "h": 100.0, "pared": Color(0.34, 0.34, 0.32), "c": 0.94},
	"tienda": {"w": 214.0, "v": 0.0, "s": true, "tapa": true, "h": 115.0, "pared": Color(0.33, 0.33, 0.32), "c": 0.96},
	"nave": {"w": 1024.0, "v": 0.0, "s": true, "tapa": true, "h": 205.0, "pared": Color(0.30, 0.30, 0.30), "c": 0.98},
	"bulto": {"w": 100.0, "v": 0.0, "s": true, "h": 0.0},
	"casa_0": {"w": 384.0, "v": 0.0, "s": true, "tapa": true, "h": 150.0, "pared": Color(0.42, 0.37, 0.30), "c": 0.98},
	"casa_1": {"w": 384.0, "v": 0.0, "s": true, "tapa": true, "h": 130.0, "pared": Color(0.36, 0.33, 0.29), "c": 0.98},
	"granero": {"w": 560.0, "v": 0.0, "s": true, "tapa": true, "h": 170.0, "pared": Color(0.29, 0.25, 0.21), "c": 0.98},
	"capilla": {"w": 330.0, "v": 0.0, "s": true, "tapa": true, "h": 260.0, "pared": Color(0.42, 0.41, 0.38), "c": 0.98},
	"oficina": {"w": 256.0, "v": 0.0, "s": true, "tapa": true, "h": 100.0, "pared": Color(0.36, 0.36, 0.35), "c": 0.98},
	"coche_0": {"rueda": true, "w": 108.0, "v": 50.0, "s": true, "h": 36.0, "a": true},
	"coche_1": {"rueda": true, "w": 118.0, "v": 50.0, "s": true, "h": 36.0, "a": true},
	"coche_2": {"rueda": true, "w": 118.0, "v": 50.0, "s": true, "h": 36.0, "a": true},
	"coche_3": {"rueda": true, "w": 140.0, "v": 60.0, "s": true, "h": 36.0, "a": true},
	"coche_4": {"rueda": true, "w": 118.0, "v": 50.0, "s": true, "h": 36.0, "a": true},
	"coche_5": {"rueda": true, "w": 150.0, "v": 60.0, "s": true, "h": 36.0, "a": true},
	"coche_6": {"rueda": true, "w": 136.0, "v": 60.0, "s": true, "h": 36.0, "a": true},
	"coche_7": {"rueda": true, "w": 106.0, "v": 50.0, "s": true, "h": 36.0, "a": true},
	"autobus": {"rueda": true, "w": 307.0, "v": 420.0, "s": true, "tapa": true, "h": 82.0},
	"trailer": {"rueda": true, "w": 420.0, "v": 380.0, "s": true, "tapa": true, "h": 95.0},
	"maderero": {"rueda": true, "w": 400.0, "v": 380.0, "s": true, "tapa": true, "h": 85.0},
	"tractor": {"rueda": true, "w": 125.0, "v": 120.0, "s": true, "h": 60.0},
	"pacas": {"w": 90.0, "v": 20.0, "s": true, "h": 34.0, "a": true},
	"pozo": {"w": 64.0, "v": 0.0, "s": true, "h": 22.0, "para": true},
	"remolque": {"rueda": true, "w": 150.0, "v": 90.0, "s": true, "h": 34.0, "a": true, "c": 0.9},
	"parada": {"w": 140.0, "v": 80.0, "s": true, "h": 64.0, "a": true, "c": 0.9},
	"capillita": {"w": 70.0, "v": 0.0, "s": true, "h": 60.0, "para": true, "c": 0.9},
	"tendedero": {"w": 165.0, "v": 10.0, "s": true, "h": 40.0, "a": true, "c": 0.8},
	"cerca_rota": {"w": 200.0, "v": 10.0, "s": true, "h": 12.0, "a": true, "c": 0.8},
	"farola": {"w": 135.0, "v": 0.0, "h": 230.0},
	"baranda": {"w": 168.0, "v": 10.0, "s": true, "h": 7.0, "a": true},
	"baranda_rota": {"w": 168.0, "v": 0.0, "h": 0.0},
	"bloque": {"w": 158.0, "v": 0.0, "s": true, "para": true, "h": 24.0, "pared": Color(0.40, 0.39, 0.36)},
	"bloque_roto": {"w": 162.0, "v": 100.0, "s": true, "para": true, "h": 10.0, "c": 0.9, "paso": true},
	"valla": {"w": 130.0, "v": 10.0, "s": true, "h": 6.0, "a": true},
	"conos": {"w": 44.0, "v": 0.0, "h": 0.0},
	"carpa": {"w": 100.0, "v": 20.0, "s": true, "h": 16.0, "a": true},
	"t_carpa": {"w": 172.0, "v": 60.0, "s": true, "h": 64.0, "a": true, "c": 0.7},
	"t_mando": {"w": 190.0, "v": 0.0, "h": 0.0},
	"t_generador": {"w": 104.0, "v": 60.0, "s": true, "h": 16.0, "a": true},
	"t_cajas": {"w": 88.0, "v": 30.0, "s": true, "h": 12.0, "a": true},
	"t_camas": {"w": 110.0, "v": 30.0, "s": true, "h": 10.0, "a": true},
	"pedestal_0": {"w": 300.0, "v": 0.0, "s": true, "h": 0.0, "c": 0.68},
	"pedestal_1": {"w": 300.0, "v": 0.0, "s": true, "h": 0.0, "c": 0.68},
	"copa_0": {"w": 290.0, "v": 45.0, "s": true, "h": 330.0, "a": true, "c": 0.15, "tronco": true},
	"copa_1": {"w": 230.0, "v": 45.0, "s": true, "h": 270.0, "a": true, "c": 0.15, "tronco": true},
	"copa_2": {"w": 280.0, "v": 45.0, "s": true, "h": 310.0, "a": true, "c": 0.15, "tronco": true},
	"copa_3": {"w": 220.0, "v": 45.0, "s": true, "h": 250.0, "a": true, "c": 0.15, "tronco": true},
	"tocon": {"w": 58.0, "v": 0.0, "h": 8.0},
	"grieta": {"w": 480.0, "v": 2100.0, "h": 0.0},
	"grieta_chica": {"w": 230.0, "v": 90.0, "h": 0.0},
	"clavado": {"w": 270.0, "v": 0.0, "s": true, "para": true, "h": 60.0, "c": 0.90, "rueda": true},
	"estacion": {"w": 250.0, "v": 0.0, "s": true, "h": 0.0, "c": 0.62}}
static var CLASES: Dictionary = BASE.merged(Irwin.CLASES).merged(Campo.CLASES)
# Uno partido por la altura de la cámara: unos cien metros.
const INCLINA := 0.0004
var datos: Dictionary
var largo := 1.0
var alto := 1.0
var centro := 0.0
var medio_via := 330.0
var via := Rect2()
var inicio := Vector2.ZERO
var limite := Vector2.ZERO
var patios: Array[Rect2] = []
var accesos: Array[Rect2] = []
# Calles y caminos que no son la autopista: {arte, tinte, ancho, linea, piezas}.
var caminos: Array[Dictionary] = []
# Celdas de calle asfaltada, para saber si se levanta polvo o agua.
var _firme := {}
# Calles sin asfaltar: levantan polvo y sus orillas se deshacen más.
const SUELTOS := ["tierra", "fi_pista", "fi_lago"]
# Lo que cuelga por encima del suelo y no mide lo de siempre.
const ALTURAS := {"fi_antena_plato": 70.0, "fi_antena_menor": 40.0, "fi_red_camuflaje": 30.0, "fi_museo": 140.0, "fi_garaje_techo": 100.0, "fi_deposito_techo": 115.0, "fi_hangar": 120.0, "fi_taller_autos": 100.0, "fi_control": 130.0}
# Material del campo abierto.
var campo := "tierra"
# Bosque cerrado dentro del mapa: ningún blindado pasa.
var montes: Array[Rect2] = []
# De qué están hechos: suelo, dibujo que los cubre y su altura. En el desierto son peñas.
var suelo_monte := "n1_bosque"
var copas := "copa"
var alto_monte := 300.0
# Paredes de roca que bordean los montes: {arte, piezas}.
var riscos: Array[Dictionary] = []
# Lo que arde desde antes de que llegues: lugar y tamaño.
var fuegos: Array[Vector3] = []
var claros: Array[Rect2] = []
var objetos: Array[Dictionary] = []
var marcas: Array[Dictionary] = []
# Grietas pequeñas junto al bosque: de ahí sale la horda.
var bocas: Array[Vector2] = []
# Las que ya cerró una explosión: no echan nada más ni vuelven a brillar.
var selladas: Array[bool] = []
# Mapa con relieve: distancia a la roca, cuatro niveles por metro y 128 en la orilla.
var _roca := PackedByteArray()
var _lado_roca := 1.0
var _cols_roca := 0
var _filas_roca := 0
var _pena := {"tipo": "bulto", "vivo": true, "solido": true, "vida": INF, "p": Vector2.ZERO, "g": 0.0, "m": Vector2.ZERO, "t": Vector2.ZERO}
var lotes: Array[Rect2] = []
var rayas: Array[Dictionary] = []
# Donde se entra con el tanque: nombre y su planta.
var edificios := {}
# Rodadas de la columna que entró el primer día: marcan el camino de vuelta.
var rodadas: Array[PackedVector2Array] = []
# INF si el lugar no tiene puesto de control.
var puesto := Vector2.INF
var nidos: Array[Dictionary] = []
var huellas: Array[Vector3] = []
# Donde un Coloso apoyó su peso.
var pisotones: Array[Vector3] = []
var vista := Rect2()
# Punto de fuga de la inclinación: el centro de la cámara.
var ojo := Vector2.ZERO
var suelo: Node2D
# Encima del terreno: losas, arcén, líneas y huellas.
var pisos: Node2D
# Copas, puentes y marquesinas: por encima de los vehículos.
var techos: Node2D
var zona := Rect2()
var rutas: RefCounted
# Lo mismo con holgura para un cuerpo de Coloso; solo se calcula cuando hay alguno.
var rutas_anchas: RefCounted
# Dónde está el tanque: los techos se abren si pasa por debajo.
var quien := Vector2.ZERO
# El otro tanque del monumento, el que no elegiste.
var vecino := {}
var _trozos := {}
# Lo que mide más que un trozo de mapa se busca aparte: si no, sus puntas no chocan.
var _largos: Array[Dictionary] = []
# Los que quedan cerca de cada zona de LEJOS unidades, contando hasta ALREDEDOR más allá.
const LEJOS := 3000.0
const ALREDEDOR := 1500.0
var _largos_de := {}
var _hoyos: Array[Dictionary] = []
var _tiempo := 0.0
var _techos: Array[Dictionary] = []
# Árboles del límite por dibujo: así el teléfono los pinta en cuatro tandas.
var _bosque: Array[PackedVector3Array] = []

func _init(cual: String) -> void:
	datos = Datos.leer("res://data/%s.json" % Misiones.mapa(cual))
	# Un mismo mapa empieza distinto según la misión.
	datos.merge(datos.get("variantes", {}).get(Misiones.ficha(cual).get("variante", cual), {}), true)

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	suelo = _capa(_dibujar_suelo)
	pisos = _capa(_dibujar_pisos)
	_leer()
	for o in objetos:
		_archivar(o)
		if o.tipo == "grieta":
			_hoyos.append(o)
	rutas = Rutas.new()
	rutas.preparar(self)
	rutas_anchas = Rutas.new()
	rutas_anchas.margen = 70.0
	rutas_anchas.alcance = 26
	rutas_anchas.por_cuadro = 90
	rutas_anchas.preparar(self)

func _capa(dibujo: Callable) -> Node2D:
	var nodo := Node2D.new()
	nodo.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	nodo.show_behind_parent = true
	nodo.draw.connect(dibujo)
	add_child(nodo)
	return nodo

# --- El lugar se describe entero en su archivo ---

func _v(lista: Array) -> Vector2:
	return Vector2(float(lista[0]), float(lista[1]))

func _rectos(lista: Array) -> Array[Rect2]:
	var salida: Array[Rect2] = []
	for r: Array in lista:
		salida.append(Rect2(r[0], r[1], r[2], r[3]))
	return salida

func _leer() -> void:
	largo = float(datos.largo)
	alto = float(datos.alto)
	if largo > 30000.0:
		grano = 25.0
	if datos.has("distancias"):
		var d: Dictionary = datos.distancias
		_lado_roca = float(d.lado)
		_cols_roca = int(d.columnas)
		_filas_roca = int(d.filas)
		_roca = _suelta(d.datos, _cols_roca * _filas_roca)
		grano = 40.0
	for l: Array in datos.get("lotes", []):
		lotes.append(Rect2(l[0], l[1], l[2], l[3]))
	for l: Array in datos.get("rayas", []):
		var a := Vector2(l[0], l[1])
		rayas.append({"a": a, "b": Vector2(l[2], l[3]), "pista": int(l[4]) == 1, "r": Rect2(a, Vector2.ZERO).expand(Vector2(l[2], l[3])).grow(40.0)})
	for e: Array in datos.get("edificios", []):
		edificios[e[0]] = Rect2(e[1], e[2], e[3], e[4])
	centro = float(datos.centro)
	medio_via = float(datos.medio)
	via = Rect2(datos.via[0], centro - medio_via, float(datos.via[1]) - float(datos.via[0]), medio_via * 2.0)
	limite = _v(datos.limite)
	zona = Rect2(0.0, 0.0, largo, alto)
	inicio = _v(datos.inicio)
	patios = _rectos(datos.patios)
	accesos = _rectos(datos.accesos)
	campo = str(datos.get("campo", campo))
	if datos.has("monte"):
		suelo_monte = str(datos.monte[0])
		copas = str(datos.monte[1])
		alto_monte = float(datos.monte[2])
	for c: Array in datos.get("caminos", []):
		_trazar(c)
	for c: Array in datos.get("riscos", []):
		_acantilar(c)
	for f: Array in datos.get("fuegos", []):
		fuegos.append(Vector3(f[0], f[1], f[2]))
	claros = _rectos(datos.claros)
	var azar := RandomNumberGenerator.new()
	azar.seed = 312
	for g: Array in datos.grietas:
		var grieta := _poner("grieta", _v(g), 0.0, float(g[3]))
		grieta["grupo"] = int(g[2])
		grieta.vida = float(g[4])
		grieta["total"] = float(g[4])
		grieta["abre"] = 1.0
		if int(g[2]) == 2 or g.size() > 5:
			# No está cuando llegas: se abre delante de ti.
			grieta["dormida"] = true
			grieta.vivo = false
			grieta.abre = 0.0
	for a: Array in datos.adornos:
		if str(a[0]) == "crater" and str(datos.get("escena", "")) != "":
			# Hoyos viejos del terreno, con la misma hoja que los nuevos.
			var hoyo := _v([a[1], a[2]])
			var firme := en_asfalto(hoyo)
			marcar("crateres_asfalto" if firme else "crateres_tierra", hoyo, float(a[3]), true, float(a[4]), Rect2(azar.randi_range(0, 2) * 256.0, 256.0 if float(a[3]) > 170.0 else 0.0, 256.0, 256.0), Color(1, 1, 1, 0.85) if firme else Color(TIERRA_HOYO, 0.85))
			continue
		marcar(a[0], _v([a[1], a[2]]), float(a[3]), true, float(a[4]) if a.size() > 4 else INF)
	for c: Array in datos.objetos + datos.get("mas", []):
		var p := Vector2(c[1], c[2])
		var tipo: String = c[0]
		if tipo == "zanja":
			marcar("zanja", p, 420.0, true, float(c[3]))
			_bulto(p, float(c[3]), Vector2(400.0, 96.0))
		elif tipo == "bulto":
			_bulto(p, float(c[3]), _v(c[4]))
		else:
			_poner(tipo, p, float(c[3]), float(c[4]) if c.size() > 4 else 0.0)
	if datos.has("escena"):
		_leer_escena(str(datos.escena))
	for muro: Array in datos.muros:
		_murar(_v(muro), Vector2(muro[2], muro[3]))
	if not datos.estacion.is_empty():
		var taller := _poner("estacion", _v(datos.estacion), 0.0)
		taller["reserva"] = 0.5
		taller.solido = false
	if not datos.puesto.is_empty():
		puesto = _v(datos.puesto)
	for linea: Array in datos.huellas:
		var senda := PackedVector2Array()
		for p: Array in linea:
			senda.append(_v(p))
		rodadas.append(_suave(senda))
	for b: Array in datos.brotes:
		bocas.append(_v(b))
		selladas.append(false)
		_poner("grieta_chica", _v(b), azar.randf() * TAU)["boca"] = bocas.size() - 1
	for n: Array in datos.nidos:
		nidos.append({"p": _v(n), "n": int(n[2]), "duerme": str(n[3]) == "duerme", "hecho": false})
	for m: Array in datos.techos:
		var arte := Datos.arte(m[0])
		_techos.append({"arte": m[0], "cercha": m[1], "p": Vector2(m[2], m[3]), "g": float(m[4]), "t": Vector2(m[5], float(m[5]) * arte.get_height() / arte.get_width()), "k": float(ALTURAS.get(m[0], 110.0 if m[1] == "casa" else 154.0)) * INCLINA, "alfa": 1.0})
	for p: Array in datos.puentes:
		# Tramos encadenados: el dibujo se repite de arriba abajo.
		var tramo: float = float(p[3]) * 1590.0 / 560.0
		var y: float = float(p[1]) + tramo * 0.5
		var fin: float = float(p[1]) + float(p[2])
		while y - tramo * 0.5 < fin - 1.0:
			# El último tramo se corta donde acaba el puente, para que se vea por dónde se pasa.
			var parte := minf(1.0, (fin - y + tramo * 0.5) / tramo)
			_techos.append({"arte": "puente", "cercha": "", "p": Vector2(p[0], y - tramo * 0.5 * (1.0 - parte)), "g": 0.0, "t": Vector2(p[3], tramo * parte), "k": 205.0 * INCLINA, "alfa": 1.0, "parte": parte})
			y += tramo
	_sembrar(azar)

# Las piezas colocadas en una escena del editor: cada cuerpo con `pieza` en sus metadatos pasa a la
# lista de objetos, que es con lo que trabajan disparos, rutas y derrumbes. La escena no queda en el
# árbol: cien cuerpos físicos dormidos solo costarían tiempo en el teléfono.
func _leer_escena(ruta: String) -> void:
	var raiz: Node = (load(ruta) as PackedScene).instantiate()
	for grupo: Node in raiz.get_children():
		for n: Node in grupo.get_children():
			if n is Node2D and n.has_meta("pieza"):
				var pieza := n as Node2D
				var puesta := _poner(str(pieza.get_meta("pieza")), pieza.position, pieza.rotation)
				if es(puesta, "via"):
					_vialidad(puesta)
	raiz.free()

# Puente: el canal sigue por debajo, a los lados del tablero, y el vano solo corta el paso cuando se
# hunde. Peaje: la isleta central parte los carriles y la cubierta se aclara al pasar por debajo.
const VADO := Vector2(150.0, 130.0)
func _vialidad(o: Dictionary) -> void:
	o["ligado"] = []
	if es(o, "puente"):
		for k: Array in [[-195.0, 65.0, true], [195.0, 65.0, true], [0.0, VADO.y, false]]:
			var b := _poner("canal_tramo", o.p + Vector2(0.0, float(k[0])).rotated(o.g), o.g)
			b.m = Vector2(VADO.x, float(k[1]))
			b["dentro"] = true
			b.solido = bool(k[2])
			if not b.solido:
				o.ligado.append(b)
	else:
		var isla := _poner("peaje_isla", o.p, o.g)
		isla.m = Vector2(157.0, 14.0)
		isla["dentro"] = true
		o.ligado.append(isla)
		var dibujo := Datos.arte("edificios/peaje_techo")
		var k: float = float(o.t.x) / 984.0
		_techos.append({"arte": "edificios/peaje_techo", "cercha": "", "p": o.p, "g": o.g, "t": Vector2(dibujo.get_size()) * k, "k": 0.0, "alfa": 1.0, "de": o})

# Lo que cuelga de un puente o un peaje que se cae. Devuelve las piezas que cambiaron de estado.
func hundir_via(o: Dictionary) -> Array:
	for b: Dictionary in o.ligado:
		b.solido = es(o, "puente")
		b.vivo = b.solido
	for i in range(_techos.size() - 1, -1, -1):
		if _techos[i].has("de") and is_same(_techos[i].de, o):
			_techos.remove_at(i)
	return o.ligado

# Calle con sus curvas: [material, ancho, puntos]. Se arma una vez, en piezas cortas, y
# sus orillas se funden con el campo.
func _trazar(c: Array) -> void:
	var puntos := PackedVector2Array()
	for p: Array in c[2]:
		puntos.append(_v(p))
	var linea := _suave(puntos)
	var medio := float(c[1]) * 0.5
	var calle := {"arte": c[0], "ancho": float(c[1]), "linea": linea, "piezas": []}
	var asfalto: bool = not SUELTOS.has(c[0])
	var orilla: float = 26.0 if asfalto else 420.0 if c[0] == "fi_lago" else 110.0
	var cortes: Array[PackedVector2Array] = []
	for i in linea.size():
		var d := (linea[mini(i + 1, linea.size() - 1)] - linea[maxi(i - 1, 0)]).normalized().orthogonal()
		cortes.append(PackedVector2Array([linea[i] - d * (medio + orilla), linea[i] - d * medio, linea[i] + d * medio, linea[i] + d * (medio + orilla)]))
		if asfalto and i > 0:
			var tramo := linea[i] - linea[i - 1]
			for a in range(0, ceili(tramo.length() / 25.0) + 1):
				for b in range(-int(medio / 25.0), int(medio / 25.0) + 1):
					_firme[Vector2i(((linea[i - 1] + tramo.normalized() * a * 25.0 + d * b * 25.0) / 50.0).floor())] = true
	for desde in range(0, linea.size() - 1, 10):
		var lista := PackedVector2Array()
		var uvs := PackedVector2Array()
		var colores := PackedColorArray()
		var indices := PackedInt32Array()
		var caja := Rect2(linea[desde], Vector2.ZERO)
		for i in range(desde, mini(desde + 11, linea.size())):
			var n := lista.size()
			for k in 4:
				lista.append(cortes[i][k])
				uvs.append(cortes[i][k] / float(LADOS.get(c[0], TEJA)))
				colores.append(Color(1, 1, 1, 1.0 if k == 1 or k == 2 else 0.0))
				caja = caja.expand(cortes[i][k])
			if n > 0:
				for k in 3:
					indices.append_array(PackedInt32Array([n - 4 + k, n - 3 + k, n + k, n - 3 + k, n + 1 + k, n + k]))
		calle.piezas.append({"r": caja, "p": lista, "u": uvs, "c": colores, "i": indices})
	caminos.append(calle)

# Pared de roca a lo largo de una línea cerrada: [dibujo, ancho, cuánto entra en la roca,
# puntos]. La roca queda a la izquierda del sentido en que se recorre.
func _acantilar(c: Array) -> void:
	var linea := PackedVector2Array()
	for i in range(0, c[3].size(), 2):
		linea.append(Vector2(c[3][i], c[3][i + 1]))
	var ancho := float(c[1])
	var textura := Datos.arte(c[0])
	var paso := ancho * textura.get_width() / textura.get_height()
	var total := linea.size() - 1
	var vuelta := 0.0
	for i in total:
		vuelta += linea[i].distance_to(linea[i + 1])
	# Un número entero de repeticiones: al cerrar la vuelta no se ve la costura.
	paso = vuelta / maxf(1.0, roundf(vuelta / paso))
	var piezas := []
	var hecho := 0.0
	for desde in range(0, total, 12):
		var lista := PackedVector2Array()
		var uvs := PackedVector2Array()
		var indices := PackedInt32Array()
		var caja := Rect2(linea[desde], Vector2.ZERO)
		for i in range(desde, mini(desde + 13, total + 1)):
			var d := (linea[(i + 1) % total] - linea[posmod(i - 1, total)]).normalized().orthogonal()
			for k in 2:
				var p := linea[i] + d * (float(c[2]) - ancho * k)
				lista.append(p)
				uvs.append(Vector2(hecho / paso, float(k)) if not LADOS.has(c[0]) else p / float(LADOS[c[0]]))
				caja = caja.expand(p)
			var n := lista.size()
			if n > 2:
				indices.append_array(PackedInt32Array([n - 4, n - 3, n - 2, n - 3, n - 1, n - 2]))
			if i < mini(desde + 12, total):
				hecho += linea[i].distance_to(linea[i + 1])
		piezas.append({"r": caja, "p": lista, "u": uvs, "i": indices})
	riscos.append({"arte": c[0], "piezas": piezas})

func _dibujar_riscos(r: Rect2) -> void:
	for risco in riscos:
		for m: Dictionary in risco.piezas:
			if r.intersects(m.r):
				RenderingServer.canvas_item_add_triangle_array(pisos.get_canvas_item(), m.i, m.p, PackedColorArray([Color.WHITE if LADOS.has(risco.arte) else Color(0.86, 0.84, 0.84)]), m.u, PackedInt32Array(), PackedFloat32Array(), Datos.arte(risco.arte).get_rid())

func _dibujar_caminos(r: Rect2) -> void:
	var lienzo := pisos.get_canvas_item()
	# Primero la tierra: donde se cruzan, el asfalto queda encima.
	for asfalto: bool in [false, true]:
		for calle in caminos:
			if SUELTOS.has(calle.arte) == asfalto:
				continue
			for m: Dictionary in calle.piezas:
				if r.intersects(m.r):
					RenderingServer.canvas_item_add_triangle_array(lienzo, m.i, m.p, m.c, m.u, PackedInt32Array(), PackedFloat32Array(), Datos.arte(calle.arte).get_rid())

func _bulto(p: Vector2, giro: float, tamano: Vector2) -> void:
	var o := _poner("bulto", p, giro)
	o.t = tamano
	o.m = tamano * 0.5
	if tamano.x > 200.0 and tamano.y > 200.0:
		o["para"] = true

# Muro recto por tramos de 300.
func _murar(a: Vector2, b: Vector2) -> void:
	var largo_muro := a.distance_to(b)
	var tramos := maxi(1, roundi(largo_muro / MURO))
	for i in tramos:
		_poner("muro", a.lerp(b, (i + 0.5) / tramos), (b - a).angle())

# Árboles sueltos con su maleza, y el bosque cerrado que limita el Corredor.
func _sembrar(azar: RandomNumberGenerator) -> void:
	for punto: Array in datos.arboles:
		var p := _v(punto)
		_poner("copa_%d" % azar.randi_range(0, 3), p, azar.randf() * TAU, azar.randf_range(230.0, 320.0))
		for i in azar.randi_range(3, 6):
			var cerca := p + Vector2.from_angle(azar.randf() * TAU) * azar.randf_range(90.0, 300.0)
			if not en_asfalto(cerca):
				marcar("maleza_%d" % [0, 1, 2, 3, 4, 5, 7][azar.randi() % 7], cerca, azar.randf_range(80.0, 150.0), true, azar.randf_range(-0.5, 0.5))
	for i in 4:
		_bosque.append(PackedVector3Array())
	if copas == "":
		montes = _rectos(datos.cimas)
		for r in _rectos(datos.arboledas):
			_bulto(r.get_center(), 0.0, r.size)
			objetos[-1]["monte"] = true
		return
	var x := -400.0
	while x < largo + 420.0:
		for lado in 2:
			for fila in 3:
				var y := -30.0 + fila * 150.0 + azar.randf_range(-45.0, 45.0)
				_bosque[azar.randi() % 4].append(Vector3(x + azar.randf_range(-60.0, 60.0), y if lado == 0 else alto - y, azar.randf() * TAU))
		x += 168.0
	if datos.has("arboledas"):
		_arbolar(azar)

# Bosque cerrado dentro del mapa y en los costados. Los blindados lo rodean; la horda sale de él.
func _arbolar(azar: RandomNumberGenerator) -> void:
	var lugares := _rectos(datos.arboledas)
	for r in lugares:
		montes.append(r.grow(-40.0))
		_bulto(r.get_center(), 0.0, r.size)
		objetos[-1]["monte"] = true
	for x: float in [-390.0, largo - 10.0]:
		lugares.append(Rect2(x, 0.0, 400.0, alto))
	for r in lugares:
		var y := r.position.y + 70.0
		while y < r.end.y:
			var x := r.position.x + 70.0
			while x < r.end.x:
				_bosque[azar.randi() % 4].append(Vector3(x + azar.randf_range(-60.0, 60.0), y + azar.randf_range(-60.0, 60.0), azar.randf() * TAU))
				x += 175.0
			y += 165.0
	for i in 4:
		# Se busca por `x`: cada lista tiene que ir de izquierda a derecha.
		var fila := Array(_bosque[i])
		fila.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.x < b.x)
		_bosque[i] = PackedVector3Array(fila)

const LAMPARA := Color(1.0, 0.90, 0.72)

# Luces fijas: [lugar, radio, color, fuerza, cuánto deja ver, clave].
func luces() -> Array:
	var lista := []
	if puesto != Vector2.INF:
		lista.append([puesto, 900.0, LAMPARA, 0.46, 1.0, "puesto"])
	for l: Array in datos.luces:
		lista.append([_v(l), float(l[2]) * 0.86, LAMPARA, 0.60, 0.9, "farola"])
	for f in fuegos:
		lista.append([Vector2(f.x, f.y), 330.0 + f.z * 4.0, Color(1.0, 0.70, 0.40), 0.40, 0.7, "fuego"])
	return lista

static func _suelta(texto: String, cuantos: int) -> PackedByteArray:
	return Marshalls.base64_to_raw(texto).decompress(cuantos, FileAccess.COMPRESSION_DEFLATE)

# A cuánto queda la roca, hasta 32 metros. Negativo: dentro de ella.
func roca(p: Vector2) -> float:
	if _roca.is_empty():
		return 813.0
	var q := p / _lado_roca - Vector2(0.5, 0.5)
	var x := clampi(int(q.x), 0, _cols_roca - 2)
	var y := clampi(int(q.y), 0, _filas_roca - 2)
	var fx := clampf(q.x - x, 0.0, 1.0)
	var fy := clampf(q.y - y, 0.0, 1.0)
	var i := y * _cols_roca + x
	return (lerpf(lerpf(_roca[i], _roca[i + 1], fx), lerpf(_roca[i + _cols_roca], _roca[i + _cols_roca + 1], fx), fy) - 128.0) * 6.4

func con_relieve() -> bool:
	return not _roca.is_empty()

# Hasta dónde se llega desde `p` hacia `d` sin dar con la roca.
func hasta_roca(p: Vector2, d: Vector2, lejos: float) -> float:
	var va := 0.0
	for i in 24:
		var libre := roca(p + d * va)
		if libre < 8.0:
			break
		va += maxf(libre * 0.95, 26.0)
		if va >= lejos:
			return lejos
	return va

# La rejilla de las rutas ya viene calculada: hacerlo aquí tardaría segundos.
func reja(margen: float) -> PackedByteArray:
	var clave := str(int(margen))
	if not datos.has("rejas") or not datos.rejas.has(clave):
		return PackedByteArray()
	return _suelta(datos.rejas[clave], int(largo / Rutas.CELDA) * int(alto / Rutas.CELDA))

# Una explosión pequeña basta: la boca se cierra y no vuelve a salir nada.
func sellar_boca(o: Dictionary) -> void:
	selladas[int(o.boca)] = true

func en_asfalto(p: Vector2) -> bool:
	if via.has_point(p) or _firme.has(Vector2i((p / 50.0).floor())):
		return true
	for r in patios + lotes:
		if r.has_point(p):
			return true
	return false

func dentro(p: Vector2) -> bool:
	return p.x > 60.0 and p.x < largo - 60.0 and p.y > 240.0 and p.y < alto - 240.0

func _limitar(p: Vector2, radio: float) -> Vector2:
	return Vector2(clampf(p.x, 80.0 + radio, largo - 120.0 - radio), clampf(p.y, limite.x + radio, limite.y - radio))

func _plano_base(imagen: Image) -> void:
	_franja_plano(imagen, Rect2(0.0, limite.x, largo, limite.y - limite.x), CAMPO)
	for r in datos.get("arboledas", []):
		_franja_plano(imagen, Rect2(r[0], r[1], r[2], r[3]), Color(0.075, 0.10, 0.09))
	for calle in caminos:
		var medio: float = calle.ancho * 0.5
		var tinta := FIRME if not SUELTOS.has(calle.arte) else Color(0.25, 0.255, 0.215)
		for i in calle.linea.size() - 1:
			for k in 4:
				var p: Vector2 = calle.linea[i].lerp(calle.linea[i + 1], k / 4.0)
				_franja_plano(imagen, Rect2(p - Vector2(medio, medio) * 0.8, Vector2(medio, medio) * 1.6), tinta)
	for r in patios + accesos:
		_franja_plano(imagen, r, LOSA)
	for r in claros:
		_franja_plano(imagen, r, CAMPO.lightened(0.05))
	_via_plano(imagen, via, true)

func _dibujar_suelo() -> void:
	var r := vista.grow(40.0)
	_tapiz(suelo, campo, r)
	if not _roca.is_empty():
		return
	for monte in montes:
		_tapiz(suelo, suelo_monte, monte.intersection(r))
	_tapiz(suelo, "asfalto", via.intersection(r))

func _dibujar_pisos() -> void:
	var r := vista.grow(40.0)
	_dibujar_caminos(r)
	var x0 := maxf(via.position.x, r.position.x)
	var x1 := minf(via.end.x, r.end.x)
	if x1 > x0:
		_arcen(x0, x1, via.position.y, -1.0)
		_arcen(x0, x1, via.end.y, 1.0)
		_carriles(x0, x1)
	for losa in lotes:
		if r.intersects(losa.grow(60.0)):
			_explanada(losa)
	for l in rayas:
		if r.intersects(l.r):
			if l.pista:
				pisos.draw_line(l.a, l.b, Color(0.30, 0.25, 0.19, 0.30), 30.0)
			else:
				pisos.draw_line(l.a, l.b, Color(0.84, 0.80, 0.70, 0.55), 4.5)
	for losa in accesos:
		_tapiz(pisos, "asfalto", losa.intersection(r))
	for losa in patios:
		_tapiz(pisos, "patio", losa.intersection(r))
	_dibujar_rodadas(r)
	_dibujar_riscos(r)
	_dibujar_huellas()

# Un estacionamiento: asfalto gastado que la arena se come por los bordes. Con el canto recto y
# oscuro parecía un techo con los camiones encima.
func _explanada(losa: Rect2) -> void:
	var puntos := PackedVector2Array()
	var colores := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var orilla := PackedVector2Array()
	var n := [maxi(2, int(losa.size.x / 90.0)), maxi(2, int(losa.size.y / 90.0))]
	for i in n[0]:
		orilla.append(losa.position + Vector2(losa.size.x * i / n[0], 0))
	for i in n[1]:
		orilla.append(Vector2(losa.end.x, losa.position.y + losa.size.y * i / n[1]))
	for i in n[0]:
		orilla.append(losa.end - Vector2(losa.size.x * i / n[0], 0))
	for i in n[1]:
		orilla.append(Vector2(losa.position.x, losa.end.y - losa.size.y * i / n[1]))
	var c := losa.get_center()
	var dentro_ := (losa.size * 0.5 - Vector2(70, 70)).max(losa.size * 0.2)
	puntos.append(c)
	for k in 3:
		for i in orilla.size():
			var q := orilla[i] - c
			var azar := 0.5 + 0.5 * sin(i * 2.7 + losa.position.x) * cos(i * 1.3)
			if k == 0:
				q = q.clamp(-dentro_, dentro_)
			elif k == 2:
				q += q.normalized() * lerpf(14.0, 62.0, azar)
			puntos.append(c + q)
	for i in puntos.size():
		colores.append(Color(1.42, 1.30, 1.14, 0.86 if i <= orilla.size() else 0.62 if i <= orilla.size() * 2 else 0.0))
		uvs.append(puntos[i] / float(LADOS.fi_asfalto))
	var m := orilla.size()
	for i in m:
		var j := (i + 1) % m
		indices.append_array(PackedInt32Array([0, 1 + i, 1 + j]))
		for k in 2:
			var a := 1 + k * m
			indices.append_array(PackedInt32Array([a + i, a + m + i, a + j, a + j, a + m + i, a + m + j]))
	RenderingServer.canvas_item_add_triangle_array(pisos.get_canvas_item(), indices, puntos, colores, uvs, PackedInt32Array(), PackedFloat32Array(), Datos.arte("fi_asfalto").get_rid())

# Franja de grava entre el asfalto y el campo.
func _arcen(x0: float, x1: float, y: float, lado: float) -> void:
	var dibujo := Datos.arte("arcen")
	var ancho := float(dibujo.get_width())
	var k := ancho / 720.0
	var fondo := 720.0 * dibujo.get_height() / ancho
	pisos.draw_set_transform(Vector2(0.0, y - 5.0 * lado), 0.0, Vector2(1.0, lado))
	pisos.draw_texture_rect_region(dibujo, Rect2(x0, 0.0, x1 - x0, fondo), Rect2(x0 * k, 0.0, (x1 - x0) * k, dibujo.get_height()))
	pisos.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _carriles(x0: float, x1: float) -> void:
	var cal := Color(0.70, 0.69, 0.62, 0.40)
	var ocre := Color(0.66, 0.50, 0.22, 0.44)
	for y: float in [via.position.y + 26.0, via.end.y - 32.0]:
		pisos.draw_rect(Rect2(x0, y, x1 - x0, 6.0), cal)
	for y: float in [centro - 9.0, centro + 4.0]:
		pisos.draw_rect(Rect2(x0, y, x1 - x0, 5.0), ocre)
	var x := floorf(x0 / 230.0) * 230.0
	while x < x1:
		var a := maxf(x, x0)
		var b := minf(x + 95.0, x1)
		if b > a:
			for y: float in [centro - medio_via * 0.5 - 6.0, centro + medio_via * 0.5 + 1.0]:
				pisos.draw_rect(Rect2(a, y, b - a, 5.0), Color(cal, 0.32))
		x += 230.0

# Sombras de lo que pasa por arriba y suelo removido de los claros.
func _dibujar_fondo() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for r in claros:
		if vista.intersects(r):
			draw_texture_rect(Datos.arte("luz"), r.grow(150.0), false, Color(0.02, 0.015, 0.01, 0.42))
	for y: float in ([-400.0, alto + 400.0] if copas != "" else []):
		# Bajo las copas del bosque no llega la luz.
		if vista.position.y < limite.x + 160.0 or vista.end.y > limite.y - 160.0:
			var borde := limite.x - 120.0 if y < 0.0 else limite.y + 120.0
			var claro := borde + (190.0 if y < 0.0 else -190.0)
			var a := vista.position.x - 80.0
			var b := vista.end.x + 80.0
			var negro := Color(0.01, 0.012, 0.012, 0.80)
			draw_primitive(PackedVector2Array([Vector2(a, y), Vector2(b, y), Vector2(b, borde), Vector2(a, borde)]), PackedColorArray([negro, negro, negro, negro]), PackedVector2Array())
			draw_primitive(PackedVector2Array([Vector2(a, borde), Vector2(b, borde), Vector2(b, claro), Vector2(a, claro)]), PackedColorArray([negro, negro, Color(negro, 0.0), Color(negro, 0.0)]), PackedVector2Array())

func _dibujar_sombras_altas() -> void:
	for m in _techos:
		if not m.has("de") and vista.grow(m.t.length() * 0.5).has_point(m.p):
			_imagen(Datos.arte(m.arte), m.p + (Vector2(12, 18) if m.cercha == "casa" else Vector2(46, 62)), m.g, m.t, Color(0, 0, 0, 0.50 * lerpf(0.35, 1.0, m.alfa)))

# Curva que pasa por los puntos, en tramos cortos.
func _suave(puntos: PackedVector2Array) -> PackedVector2Array:
	var salida := PackedVector2Array()
	for i in puntos.size() - 1:
		var a := puntos[maxi(i - 1, 0)]
		var b := puntos[i]
		var c := puntos[i + 1]
		var d := puntos[mini(i + 2, puntos.size() - 1)]
		var tramos := maxi(2, int(b.distance_to(c) / 90.0))
		for k in tramos:
			salida.append(b.cubic_interpolate(c, a, d, float(k) / tramos))
	salida.append(puntos[puntos.size() - 1])
	return salida

# Barro seco que dejaron las orugas: varios blindados en fila, algo desviados entre sí.
func _dibujar_rodadas(r: Rect2) -> void:
	var dibujo := Datos.arte("rodada")
	var alto_dibujo := float(dibujo.get_height())
	for linea in rodadas:
		var hecho := 0.0
		for i in linea.size() - 1:
			var a := linea[i]
			var tramo := linea[i + 1] - a
			var mide := tramo.length()
			if r.grow(160.0).has_point(a):
				pisos.draw_set_transform(a, tramo.angle(), Vector2.ONE)
				for carro: float in [-13.0, 74.0]:
					for lado: float in [-31.0, 31.0]:
						pisos.draw_texture_rect_region(dibujo, Rect2(-1.0, carro + lado - 11.0, mide + 3.0, 22.0), Rect2(hecho * 2.0, 0.0, (mide + 4.0) * 2.0, alto_dibujo), Color(1.0, 1.0, 1.0, 0.78 if carro < 0.0 else 0.46))
			hecho = fposmod(hecho + mide, 256.0)
	pisos.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# --- Objetos ---

func _poner(tipo: String, donde: Vector2, giro: float = 0.0, ancho: float = 0.0) -> Dictionary:
	var clase: Dictionary = CLASES[tipo]
	var arte: String = str(clase.get("arte", tipo))
	if tipo == "pilar":
		arte = "pilar_redondo"
	if tipo == "clavado":
		arte = "fi_tanque"
	if tipo == "contenedor":
		arte = "contenedor_%d" % (absi(int(donde.x * 7.0 + donde.y * 3.0)) % 4)
	# Ancho negativo: el dibujo va en espejo; -1 conserva su medida.
	var w: float = clase.w if ancho == 0.0 or ancho == -1.0 else absf(ancho)
	var t := Vector2(w, GRUESO)
	if tipo != "muro" and tipo != "bulto":
		var textura := Datos.arte(arte)
		t = Vector2(w, w * textura.get_height() / textura.get_width())
	var vida_ini: float = clase.v if clase.v > 0.0 else INF
	var o := {"tipo": tipo, "arte": arte, "p": donde, "g": giro, "t": t, "m": t * 0.5 * float(clase.get("c", 1.0)),
		"vida": vida_ini, "total": vida_ini, "fase": 0, "solido": clase.has("s"), "vivo": true, "k": float(clase.h) * INCLINA, "r": t.length() * 0.5 + 60.0}
	if clase.has("tronco"):
		o.m = Vector2(20, 20)
	if clase.has("planta"):
		# El dibujo ya trae su volumen: apoya en el suelo y no se inclina.
		o.m = t * 0.5 * Vector2(clase.mx, clase.my)
		o.k = 0.0
		o["espejo"] = ancho < 0.0
		var lustre := fposmod(donde.x * 0.137 + donde.y * 0.071, 1.0)
		o["tinte"] = Color(0.84 + 0.16 * lustre, 0.84 + 0.15 * lustre, 0.83 + 0.14 * lustre)
	elif clase.has("rueda"):
		o.k *= 0.5
	elif not clase.has("pared") and not clase.has("tronco"):
		o.k = 0.0
	objetos.append(o)
	if clase.has("agua"):
		_vias.push_front(o)
	elif clase.has("via"):
		_vias.append(o)
	if clase.has("parque") or clase.has("via"):
		parques.append(o)
	return o

func _archivar(o: Dictionary) -> void:
	if Vector2(o.m).length() > 280.0:
		_largos.append(o)
		return
	var c := Vector2i((o.p / TROZO).floor())
	if not _trozos.has(c):
		_trozos[c] = []
	_trozos[c].append(o)

# Algo suelto cambió de sitio: se guarda en su zona nueva.
func trasladar(o: Dictionary, p: Vector2, giro: float) -> void:
	p = ajustar_suelto(p)
	var antes := Vector2i((o.p / TROZO).floor())
	var ahora := Vector2i((p / TROZO).floor())
	o.p = p
	o.g = giro
	if antes == ahora:
		return
	if _trozos.has(antes):
		_trozos[antes] = _trozos[antes].filter(func(x: Dictionary) -> bool: return not is_same(x, o))
	if not _trozos.has(ahora):
		_trozos[ahora] = []
	_trozos[ahora].append(o)

func ajustar_suelto(p: Vector2) -> Vector2:
	return _limitar(p, 40.0)

# Objetos cuyo centro queda a menos de `radio`, sin recorrer el mapa entero.
func cercanos(p: Vector2, radio: float) -> Array:
	var lista := []
	var a := Vector2i(((p - Vector2(radio, radio)) / TROZO).floor())
	var b := Vector2i(((p + Vector2(radio, radio)) / TROZO).floor())
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			lista.append_array(_trozos.get(Vector2i(x, y), []))
	for o: Dictionary in _largos if radio > ALREDEDOR else _largos_cerca(p):
		# La distancia a su caja, no a su centro: uno alargado no estorba a lo que tiene de lado.
		if toca(o, p, radio):
			lista.append(o)
	return lista

func _largos_cerca(p: Vector2) -> Array:
	var c := Vector2i((p / LEJOS).floor())
	if not _largos_de.has(c):
		var medio := (Vector2(c) + Vector2(0.5, 0.5)) * LEJOS
		_largos_de[c] = _largos.filter(func(o: Dictionary) -> bool: return toca(o, medio, LEJOS * 0.71 + ALREDEDOR))
	return _largos_de[c]

func es(o: Dictionary, rasgo: String) -> bool:
	return CLASES[o.tipo].has(rasgo)

# La horda rodea lo alto, las peñas y los blindados; por encima de autos y sacos trepa.
func corta_paso(o: Dictionary) -> bool:
	return o.vivo and o.solido and (es(o, "tapa") or es(o, "cierra"))

# Lo que un tanque tiene que rodear; lo que aplasta o rompe de un tiro no cuenta,
# salvo que el guion lo haya dado por cerrado.
func frena(o: Dictionary) -> bool:
	return o.vivo and o.solido and not es(o, "a") and (o.has("cerrado") or not es(o, "paso"))

# Lo roto deja pasar la vista, al tanque y a la horda.
func derribar(o: Dictionary) -> void:
	if corta_paso(o):
		rutas.pintar(self, o, -1)
		rutas_anchas.pintar(self, o, -1)
	o.vivo = false
	o.solido = false
	if es(o, "ruina") and not o.has("arrasado"):
		ruinas.append(o)

# Edificios caídos: parapeto bajo que frena el fuego ligero y a los vehículos.
var ruinas: Array[Dictionary] = []

# Puentes, peajes y canales: se dibujan a ras de suelo, el canal primero.
var _vias: Array[Dictionary] = []

# Plazas: cobertura ligera que se cruza por encima. También puentes y peajes.
var parques: Array[Dictionary] = []

func parque_en(p: Vector2) -> Dictionary:
	for o in parques:
		if (es(o, "via") or not o.has("arrasado")) and toca(o, p, 1.0):
			return o
	return {}

func en_ruina(p: Vector2) -> bool:
	for o in ruinas:
		if not es(o, "parque") and not es(o, "via") and toca(o, p, 1.0):
			return true
	return false

# A cuánto de `a` (0 a 1) entra la línea en la caja de `o`; -1 si no la cruza.
func _cruza(o: Dictionary, a: Vector2, b: Vector2) -> float:
	var p: Vector2 = (a - o.p).rotated(-o.g)
	var d: Vector2 = (b - a).rotated(-o.g)
	var medio: Vector2 = o.m
	var entra := 0.0
	var sale := 1.0
	for eje in 2:
		if absf(d[eje]) < 0.001:
			if absf(p[eje]) > medio[eje]:
				return -1.0
		else:
			var u := (-medio[eje] - p[eje]) / d[eje]
			var w := (medio[eje] - p[eje]) / d[eje]
			entra = maxf(entra, minf(u, w))
			sale = minf(sale, maxf(u, w))
	return entra if entra <= sale else -1.0

# Ruinas y cobertura baja contra ametralladora y cañón automático. Quien está pegado a ella tira
# por encima; los grandes calibres ni la notan.
func choque_bajo(a: Vector2, b: Vector2, tirador: Vector2) -> Array:
	var mejor := []
	for o: Dictionary in ruinas:
		if es(o, "via"):
			continue
		var k := _cruza(o, a, b)
		if k >= 0.0 and not toca(o, tirador, 170.0) and (mejor.is_empty() or k < mejor[0]):
			mejor = [k, o]
	for o: Dictionary in cercanos((a + b) * 0.5, a.distance_to(b) * 0.5 + 120.0):
		if o.vivo and es(o, "bajo") and not es(o, "a") and not es(o, "via"):
			var k := _cruza(o, a, b)
			if k >= 0.0 and not toca(o, tirador, 170.0) and (mejor.is_empty() or k < mejor[0]):
				mejor = [k, o]
	return mejor

# Lo bajo que hay justo donde cae un disparo apuntado al suelo.
func bajo_en(p: Vector2) -> Dictionary:
	for o: Dictionary in cercanos(p, 220.0):
		if o.vivo and es(o, "bajo") and toca(o, p, 12.0):
			return o
	return {}

# El parapeto que tapa el casco de quien está en `p` contra algo que viene de `desde`.
func parapeto(p: Vector2, desde: Vector2) -> Dictionary:
	if desde == Vector2.INF:
		return {}
	for o: Dictionary in cercanos(p, 300.0):
		if o.vivo and es(o, "parapeto") and toca(o, p, 165.0) and _cruza(o, p, desde) >= 0.0:
			return o
	return {}

# `pesado`: un MBT o un ingeniero, que pasa por encima de muros y barreras de hormigón.
func aplasta(o: Dictionary, pesado: bool) -> bool:
	return es(o, "a") or pesado and es(o, "pesa")

func inclinado(p: Vector2, k: float) -> Vector2:
	return ojo + (p - ojo) * (1.0 + k)

# Pares de puntos que cortan la vista cerca de un lugar. Con `inclina` se usa el borde
# del tejado tal como se dibuja, para que la sombra empiece justo detrás.
# `alto`: lo que mide menos no tapa; una farola alumbra por encima de los restos bajos.
func tapias(desde: Vector2, radio: float, inclina: bool = false, alto_minimo: float = 0.0) -> PackedVector2Array:
	var lista := PackedVector2Array()
	for o: Dictionary in cercanos(desde, radio + 160.0):
		if not o.vivo or not es(o, "tapa") or float(CLASES[o.tipo].h) < alto_minimo:
			continue
		# Una luz dentro de un objeto quedaría encerrada en su caja.
		if toca(o, desde, 14.0):
			continue
		var resto: bool = str(o.tipo).begins_with("resto")
		var esquinas := _ochavado(o.p, o.g, o.m) if resto else _esquinas(o.p, o.g, o.m)
		var cuantas := esquinas.size()
		for i in cuantas:
			var a := esquinas[i]
			var b := esquinas[(i + 1) % cuantas]
			if (a - desde).cross(b - desde) > 0.0:
				lista.append(inclinado(a, o.k) if inclina else a)
				lista.append(inclinado(b, o.k) if inclina else b)
	return lista

# Un vehículo destruido no es una caja: su sombra va sin puntas.
func _ochavado(p: Vector2, giro: float, medio: Vector2) -> PackedVector2Array:
	var lista := PackedVector2Array()
	for q: Vector2 in [Vector2(-0.45, -0.86), Vector2(0.45, -0.86), Vector2(0.86, -0.4), Vector2(0.86, 0.4), Vector2(0.45, 0.86), Vector2(-0.45, 0.86), Vector2(-0.86, 0.4), Vector2(-0.86, -0.4)]:
		lista.append(p + (q * medio).rotated(giro))
	return lista

func _esquinas(p: Vector2, giro: float, medio: Vector2) -> PackedVector2Array:
	var eje := Vector2.from_angle(giro)
	var ex := eje * medio.x
	var ey := Vector2(-eje.y, eje.x) * medio.y
	return PackedVector2Array([p - ex - ey, p + ex - ey, p + ex + ey, p - ex + ey])

# --- Plano táctico para el minimapa ---

# Unidades por punto. Un mapa enorme usa el doble: si no, el plano pesa más que el terreno.
var grano := 12.5
const MASA := Color(0.62, 0.64, 0.59)
const CHICO := Color(0.50, 0.53, 0.50)
const TINTAS := {"contenedor": MASA, "cisterna": CHICO, "camion": CHICO, "muro": Color(0.90, 0.89, 0.83), "bloque": Color(0.90, 0.89, 0.83), "bloque_roto": Color(0.86, 0.60, 0.34), "cabina": MASA, "bunker": MASA, "casa_0": MASA, "casa_1": MASA, "granero": MASA, "capilla": MASA, "oficina": MASA, "autobus": CHICO, "trailer": CHICO, "maderero": CHICO, "tienda": MASA, "nave": MASA, "resto_casco": CHICO, "resto_apc": CHICO, "resto_camion": CHICO, "resto_tanque": CHICO, "pilar": Color(0.80, 0.80, 0.75), "t_carpa": CHICO}

const CAMPO := Color(0.135, 0.175, 0.16)
const LOSA := Color(0.235, 0.29, 0.285)
const FIRME := Color(0.40, 0.455, 0.475)

# Carretera con bordes claros y su línea central.
func _via_plano(imagen: Image, r: Rect2, linea: bool) -> void:
	_franja_plano(imagen, r, FIRME.lightened(0.16))
	var acostada := r.size.x > r.size.y
	_franja_plano(imagen, r.grow_individual(0.0, -26.0, 0.0, -26.0) if acostada else r.grow_individual(-26.0, 0.0, -26.0, 0.0), FIRME)
	if linea and acostada:
		var x := r.position.x
		while x < r.end.x:
			_franja_plano(imagen, Rect2(x, r.get_center().y - 10.0, minf(110.0, r.end.x - x), 20.0), Color(0.82, 0.85, 0.80))
			x += 210.0

func _franja_plano(imagen: Image, r: Rect2, color: Color) -> void:
	imagen.fill_rect(Rect2i(Vector2i(((r.position - zona.position) / grano).floor()), Vector2i((r.size / grano).ceil())), color)

func plano() -> Image:
	if not _roca.is_empty():
		var hecho := Datos.arte("fi_plano").get_image()
		if hecho.is_compressed():
			hecho.decompress()
		hecho.convert(Image.FORMAT_RGB8)
		return hecho
	var imagen := Image.create(int(zona.size.x / grano), int(zona.size.y / grano), false, Image.FORMAT_RGB8)
	imagen.fill(Color(0.055, 0.07, 0.075))
	_plano_base(imagen)
	for o in objetos:
		if TINTAS.has(o.tipo):
			en_plano(imagen, o, TINTAS[o.tipo])
		elif es(o, "planta"):
			if es(o, "via"):
				en_plano(imagen, o, FIRME.lightened(0.10))
			elif es(o, "agua"):
				if not o.has("dentro") or o.solido:
					en_plano(imagen, o, Color(0.10, 0.20, 0.25))
			elif o.solido and not es(o, "a"):
				en_plano(imagen, o, MASA if es(o, "tapa") else CHICO)
			elif es(o, "parque"):
				en_plano(imagen, o, LOSA.lerp(Color(0.24, 0.36, 0.24), 0.7))
		elif o.tipo == "bulto" and not o.has("monte") and Vector2(o.m).length() > 500.0:
			en_plano(imagen, o, MASA)
	return imagen

func en_plano(imagen: Image, o: Dictionary, color: Color) -> void:
	var r: float = Vector2(o.m).length() + grano
	var desde := Vector2i((o.p - Vector2(r, r) - zona.position) / grano)
	var hasta := Vector2i((o.p + Vector2(r, r) - zona.position) / grano)
	for y in range(maxi(0, desde.y), mini(imagen.get_height(), hasta.y + 1)):
		for x in range(maxi(0, desde.x), mini(imagen.get_width(), hasta.x + 1)):
			if toca(o, zona.position + Vector2(x + 0.5, y + 0.5) * grano, 9.0):
				imagen.set_pixel(x, y, color)

# --- Marcas del suelo ---

# `trozo` es la casilla cuando el dibujo es una hoja con varios.
func marcar(tipo: String, donde: Vector2, ancho: float, fija: bool = false, giro: float = INF, trozo: Rect2 = Rect2(), tinte: Color = Color.WHITE) -> void:
	var m := {"tipo": tipo, "p": donde, "a": ancho, "g": giro if giro != INF else randf() * TAU, "trozo": trozo, "tinte": tinte, "esp": Vector2(-1.0 if randf() < 0.5 else 1.0, 1.0) if giro == INF else Vector2.ONE}
	if fija:
		var c := Vector2i((donde / TROZO).floor())
		if not _adornos.has(c):
			_adornos[c] = []
		_adornos[c].append(m)
		return
	if marcas.size() > 160:
		marcas.pop_front()
	marcas.append(m)

# Hoyos de combate (Edificios v2.5, sec. 5): pool circular; al pasar del cupo, el más viejo se borra
# poco a poco.
const CRATERES := 70
const TIERRA_HOYO := Color(0.69, 0.56, 0.43)
var crateres: Array[Dictionary] = []

func crater(tipo: String, donde: Vector2, ancho: float, trozo: Rect2, tinte: Color) -> void:
	crateres.append({"tipo": tipo, "p": donde, "a": ancho, "g": randf() * TAU, "trozo": trozo, "tinte": tinte, "esp": Vector2(-1.0 if randf() < 0.5 else 1.0, -1.0 if randf() < 0.5 else 1.0), "sale": -1.0})
	# Nunca hay más de CRATERES a la vez: los que se despiden también cuentan.
	while crateres.size() > CRATERES:
		crateres.pop_front()
	for i in maxi(0, crateres.size() - (CRATERES - 8)):
		if crateres[i].sale < 0.0:
			crateres[i].sale = 1.0

# Orificios de 30 mm (4E-1): su propio cupo circular, para que una pasada de A-10 no borre los hoyos
# grandes. Salen de una sola hoja: todos van en el mismo dibujo.
const ORIFICIOS := 110
var orificios: Array[Dictionary] = []

func orificio(donde: Vector2, ancho: float, trozo: Rect2, tinte: Color) -> void:
	orificios.append({"p": donde, "a": ancho, "g": randf() * TAU, "trozo": trozo, "tinte": tinte, "sale": -1.0})
	while orificios.size() > ORIFICIOS:
		orificios.pop_front()
	for i in maxi(0, orificios.size() - (ORIFICIOS - 12)):
		if orificios[i].sale < 0.0:
			orificios[i].sale = 1.0

func _dibujar_orificios(r: Rect2) -> void:
	var hoja := Datos.arte("impactos_suelo")
	for c in orificios:
		if r.has_point(c.p):
			draw_set_transform(c.p, c.g, Vector2.ONE)
			draw_texture_rect_region(hoja, Rect2(-c.a * 0.5, -c.a * 0.5, c.a, c.a), c.trozo, Color(c.tinte, c.tinte.a * (c.sale if c.sale >= 0.0 else 1.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _dibujar_crateres(r: Rect2) -> void:
	for c in crateres:
		if r.has_point(c.p):
			draw_set_transform(c.p, c.g, c.esp)
			draw_texture_rect_region(Datos.arte(c.tipo), Rect2(-c.a * 0.5, -c.a * 0.5, c.a, c.a), c.trozo, Color(c.tinte, c.tinte.a * (c.sale if c.sale >= 0.0 else 1.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Por zonas de TROZO: son miles.
var _adornos := {}
# Los adornos no pueden brillar más que el suelo.
const APAGA := Color(0.82, 0.80, 0.79)
var _adornos_cerca: Array[Dictionary] = []
var _zona_adornos := Rect2()

func quitar_adornos(donde: Vector2, radio: float, tipos: Array) -> void:
	for c: Vector2i in _adornos:
		_adornos[c] = _adornos[c].filter(func(a: Dictionary) -> bool: return not (a.tipo in tipos and a.p.distance_to(donde) < radio))
	_zona_adornos = Rect2()

# Restos que quedan para siempre donde cayeron.
func caer(arte: String, donde: Vector2, largo_dibujo: float, giro: float) -> void:
	marcar(arte, donde, largo_dibujo, true, giro, Rect2(), Color(0.26, 0.23, 0.21))
	_zona_adornos = Rect2()

func pisar(donde: Vector2, giro: float) -> void:
	if huellas.size() > 240:
		huellas.pop_front()
	huellas.append(Vector3(donde.x, donde.y, giro))

func hundir(donde: Vector2, giro: float) -> void:
	if pisotones.size() > 70:
		pisotones.pop_front()
	pisotones.append(Vector3(donde.x, donde.y, giro))

# --- Choques ---

# Lo ponen a cierto los flotadores de La Horda mientras se mueven: pasan por encima de lo bajo
# (dientes de dragón, barreras y autos), no de edificios ni muros.
var flota := false

func ajustar(p: Vector2, radio: float) -> Vector2:
	p = _limitar(p, radio)
	if not _roca.is_empty():
		for i in 3:
			var falta := radio - roca(p)
			if falta <= 0.0:
				break
			var sale := Vector2(roca(p + Vector2(60, 0)) - roca(p - Vector2(60, 0)), roca(p + Vector2(0, 60)) - roca(p - Vector2(0, 60)))
			if sale.length() < 1.0:
				break
			p += sale.normalized() * falta
	for o: Dictionary in cercanos(p, 360.0):
		if not o.vivo or not o.solido or flota and (es(o, "bajo") or es(o, "agua")):
			continue
		var local: Vector2 = (p - o.p).rotated(-o.g)
		var medio: Vector2 = o.m
		var borde := local.clamp(-medio, medio)
		var hueco := local - borde
		var d := hueco.length()
		if d < radio:
			if d < 0.01:
				hueco = Vector2(0, signf(local.y) if local.y != 0.0 else 1.0)
				d = 1.0
				borde = Vector2(local.x, medio.y * hueco.y)
			p = o.p + (borde + hueco / d * radio).rotated(o.g)
	# Al borde de una grieta abierta el tanque frena: dentro no hay suelo.
	for o in _hoyos:
		if o.vivo:
			var tope: float = _borde(o, radio)
			var hacia: Vector2 = p - o.p
			if hacia.length() < tope:
				p = o.p + (hacia / maxf(hacia.length(), 0.01) if hacia != Vector2.ZERO else Vector2.LEFT) * tope
	return p

# Hasta dónde llega un vehículo: el casco toca lo negro y no pasa.
func _borde(o: Dictionary, radio: float) -> float:
	return float(o.t.x) * 0.30 * float(o.abre) * entereza(o) + radio * 1.55

# Si ahí está la boca de una grieta abierta.
func en_hoyo(p: Vector2, radio: float) -> bool:
	for o in _hoyos:
		if o.vivo and p.distance_to(o.p) < _borde(o, radio) - 5.0:
			return true
	return false

# Primer obstáculo que corta la línea de `a` a `b`: [cuánto avanzó de 0 a 1, objeto], o nada.
func choque(a: Vector2, b: Vector2, grueso: float) -> Array:
	var mejor := []
	if not _roca.is_empty():
		var tramo := a.distance_to(b)
		if roca((a + b) * 0.5) < tramo * 0.5 + 30.0:
			var hasta := hasta_roca(a, a.direction_to(b), tramo)
			if hasta < tramo:
				_pena.p = b
				mejor = [hasta / maxf(tramo, 0.01), _pena]
	for o: Dictionary in cercanos((a + b) * 0.5, a.distance_to(b) * 0.5 + 380.0):
		if not o.vivo or not (es(o, "tapa") or es(o, "para") or o.has("para")):
			continue
		var p: Vector2 = (a - o.p).rotated(-o.g)
		var d: Vector2 = (b - a).rotated(-o.g)
		var medio: Vector2 = Vector2(o.m) + Vector2(grueso, grueso)
		var entra := 0.0
		var sale := 1.0
		for eje in 2:
			if absf(d[eje]) < 0.001:
				if absf(p[eje]) > medio[eje]:
					sale = -1.0
			else:
				var u := (-medio[eje] - p[eje]) / d[eje]
				var w := (medio[eje] - p[eje]) / d[eje]
				entra = maxf(entra, minf(u, w))
				sale = minf(sale, maxf(u, w))
		if entra <= sale and (mejor.is_empty() or entra < mejor[0]):
			mejor = [entra, o]
	return mejor

# BUG-14: Altura balística real por categoría de edificio frente a fuego curvo (Artillería y MLRS).
func altura_balistica(o: Dictionary) -> float:
	if not bool(o.get("vivo", false)) or not es(o, "tapa"):
		return 0.0
	var tipo_o: String = str(o.get("tipo", ""))
	var clase: Dictionary = CLASES.get(tipo_o, {})
	var cat: String = str(clase.get("cat", ""))
	var h_raw: float = float(clase.get("h", 0.0))
	if cat == "hospital":
		# Nivel Muy Alto: ni el arco de un obús le pasa por encima.
		return 430.0
	if cat == "apartamentos" or cat == "supermercado" or h_raw >= 198.0:
		return 340.0
	if cat == "residencial" or h_raw >= 175.0:
		return 245.0
	if cat == "industrial" or tipo_o in ["fi_taller", "fi_hangar", "fi_museo", "fi_barracon", "fi_mando", "nave", "granero"]:
		return 215.0
	if cat == "casa" or h_raw >= 95.0:
		return 125.0
	return h_raw

func altura_arco(origen: Vector2, punto: Vector2, alcance_total: float) -> float:
	var alc: float = maxf(120.0, alcance_total)
	var d_sal: float = punto.distance_to(origen)
	var d_fin: float = maxf(0.0, alc - d_sal)
	var u: float = clampf(d_sal / alc, 0.0, 1.0)
	var apogeo: float = clampf(alc * 0.34, 145.0, 390.0)
	var h_parabola: float = 4.0 * u * (1.0 - u) * apogeo
	return minf(h_parabola, minf(d_sal * 0.56, d_fin * 0.64) + 18.0)

# Comprueba si un tramo de proyectil curvo (MLRS/Artillería) choca contra un edificio más alto que su arco actual.
func choque_curvo(a: Vector2, b: Vector2, origen: Vector2, alcance_total: float, grueso: float = 6.0) -> Array:
	var mejor := []
	for o: Dictionary in cercanos((a + b) * 0.5, a.distance_to(b) * 0.5 + 380.0):
		var h_edif: float = altura_balistica(o)
		if h_edif <= 0.0:
			continue
		var p: Vector2 = (a - o.p).rotated(-o.g)
		var d: Vector2 = (b - a).rotated(-o.g)
		var medio: Vector2 = Vector2(o.m) + Vector2(grueso, grueso)
		var entra := 0.0
		var sale := 1.0
		for eje in 2:
			if absf(d[eje]) < 0.001:
				if absf(p[eje]) > medio[eje]:
					sale = -1.0
			else:
				var u := (-medio[eje] - p[eje]) / d[eje]
				var w := (medio[eje] - p[eje]) / d[eje]
				entra = maxf(entra, minf(u, w))
				sale = minf(sale, maxf(u, w))
		if entra <= sale:
			var p_hit: Vector2 = a.lerp(b, clampf(entra, 0.0, 1.0))
			if altura_arco(origen, p_hit, alcance_total) < h_edif and (mejor.is_empty() or entra < mejor[0]):
				mejor = [entra, o]
	return mejor

func arco_libre(origen: Vector2, destino: Vector2) -> bool:
	return choque_curvo(origen, destino, origen, origen.distance_to(destino), 8.0).is_empty()

func toca(o: Dictionary, p: Vector2, radio: float) -> bool:
	var local: Vector2 = (p - o.p).rotated(-o.g)
	var medio: Vector2 = o.m
	return local.distance_to(local.clamp(-medio, medio)) < radio

# --- Dibujo ---

# Material de suelo mojado; en calidad baja se dibuja la textura tal cual.
func mojar(luz: Texture2D) -> void:
	if not _roca.is_empty():
		if suelo.material == null:
			var tierra := ShaderMaterial.new()
			tierra.shader = load("res://scripts/operacion/terreno.gdshader")
			tierra.set_shader_parameter("monte", Datos.arte(suelo_monte))
			tierra.set_shader_parameter("lago", Datos.arte("fi_lago"))
			tierra.set_shader_parameter("relieve", Datos.arte(datos.relieve))
			tierra.set_shader_parameter("ruido", Datos.arte("ruido"))
			tierra.set_shader_parameter("tamano", Vector2(largo, alto))
			suelo.material = tierra
		return
	if Calidad.v("agua") < 1.0 or bool(datos.get("seco", false)):
		suelo.material = null
		pisos.material = null
		return
	var pintura := ShaderMaterial.new()
	pintura.shader = load("res://scripts/operacion/suelo.gdshader")
	pintura.set_shader_parameter("ruido", Datos.arte("ruido"))
	pintura.set_shader_parameter("luz", luz)
	suelo.material = pintura
	pisos.material = pintura.duplicate()
	(pisos.material as ShaderMaterial).set_shader_parameter("mezcla", 0.0)

func _tapiz(lienzo: Node2D, nombre: String, r: Rect2) -> void:
	if r.has_area():
		var dibujo := Datos.arte(nombre)
		var k := dibujo.get_width() / float(LADOS.get(nombre, TEJA))
		lienzo.draw_texture_rect_region(dibujo, r, Rect2(r.position * k, r.size * k))

func _dibujar_huellas() -> void:
	var r := vista.grow(40.0)
	for i in huellas.size():
		var h := huellas[i]
		if not r.has_point(Vector2(h.x, h.y)):
			continue
		pisos.draw_set_transform(Vector2(h.x, h.y), h.z, Vector2.ONE)
		var tinta := Color(0.03, 0.03, 0.03, 0.34 * minf(1.0, i / 90.0))
		for lado: float in [-31.0, 31.0]:
			pisos.draw_rect(Rect2(-13.0, lado - 7.0, 9.0, 14.0), tinta)
			pisos.draw_rect(Rect2(2.0, lado - 7.0, 9.0, 14.0), tinta)
	var hueco := Datos.arte("luz")
	for i in pisotones.size():
		var h := pisotones[i]
		if r.has_point(Vector2(h.x, h.y)):
			pisos.draw_set_transform(Vector2(h.x, h.y), h.z, Vector2.ONE)
			pisos.draw_texture_rect(hueco, Rect2(-27.0, -20.0, 54.0, 40.0), false, Color(0.02, 0.02, 0.015, 0.8 * minf(1.0, (i + 8.0) / 40.0)))
	pisos.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _imagen(textura: Texture2D, donde: Vector2, giro: float, tamano: Vector2, color: Color = Color.WHITE) -> void:
	draw_set_transform(donde, giro, Vector2.ONE)
	draw_texture_rect(textura, Rect2(-tamano * 0.5, tamano), false, color)

# Paredes que se ven desde la cámara, entre la base y el tejado.
func _costados(p: Vector2, giro: float, medio: Vector2, k: float, tinte: Color) -> void:
	var base := _esquinas(p, giro, medio)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in 4:
		var a := base[i]
		var b := base[(i + 1) % 4]
		if (a - ojo).cross(b - ojo) * k > -160.0:
			continue
		var e := (b - a).normalized()
		var claro := 0.52 + 0.40 * maxf(0.0, Vector2(e.y, -e.x).dot(Vector2(-0.6, -0.8)))
		var abajo := Color(tinte.r * claro * 0.42, tinte.g * claro * 0.42, tinte.b * claro * 0.44)
		var arriba := Color(tinte.r * claro, tinte.g * claro, tinte.b * claro)
		draw_primitive(PackedVector2Array([a, b, inclinado(b, k), inclinado(a, k)]), PackedColorArray([abajo, abajo, arriba, arriba]), PackedVector2Array())

# Muro con volumen: costados y, encima, la tira de hormigón con alambre.
func _bloque(tipo: String, p: Vector2, giro: float, k: float) -> void:
	var medio := Vector2(MURO * 0.5, GRUESO * 0.5)
	_imagen(Datos.arte("luz"), p + Vector2(6, 9), giro, Vector2(MURO * 1.25, GRUESO * 2.6), Color(0, 0, 0, 0.55))
	_costados(p, giro, medio, k, CLASES[tipo].pared)
	draw_set_transform(inclinado(p, k), giro, Vector2.ONE * (1.0 + k))
	var fase := fposmod(p.x * 2.87 + p.y * 1.31, 1536.0)
	draw_texture_rect_region(Datos.arte("muro_recto"), Rect2(-MURO * 0.5 - 1.0, -GRUESO * 0.5, MURO + 2.0, GRUESO), Rect2(fase, 0, 830, 146))

func dibujar(tiempo: float) -> void:
	for cupo: Array[Dictionary] in [crateres, orificios]:
		for i in range(cupo.size() - 1, -1, -1):
			if cupo[i].sale >= 0.0:
				cupo[i].sale -= clampf(tiempo - _tiempo, 0.0, 0.1) / 3.0
				if cupo[i].sale < 0.0:
					cupo.remove_at(i)
	_tiempo = tiempo
	if suelo.material != null and pisos.material != null:
		for piso: Node2D in [suelo, pisos]:
			(piso.material as ShaderMaterial).set_shader_parameter("tiempo", tiempo)
	pisos.queue_redraw()
	suelo.queue_redraw()
	queue_redraw()
	if techos != null:
		techos.queue_redraw()

func _draw() -> void:
	# Margen para adornos y para lo que cae de la vista por medio cuerpo.
	var r := vista.grow(420.0)
	_dibujar_fondo()
	# Los adornos son cientos y no se mueven: se eligen de nuevo solo al desplazarse la vista.
	if not _zona_adornos.encloses(r):
		_zona_adornos = r.grow(260.0)
		_adornos_cerca.clear()
		var desde := Vector2i((_zona_adornos.position / TROZO).floor())
		var hasta := Vector2i((_zona_adornos.end / TROZO).floor())
		for cy in range(desde.y, hasta.y + 1):
			for cx in range(desde.x, hasta.x + 1):
				_adornos_cerca.append_array(_adornos.get(Vector2i(cx, cy), []))
		# Los de un mismo dibujo, seguidos: el teléfono los pinta de una vez.
		_adornos_cerca.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.tipo < b.tipo)
	_dibujar_vias(r)
	_dibujar_crateres(r)
	_dibujar_orificios(r)
	for grupo: Array[Dictionary] in [_adornos_cerca, marcas]:
		for m in grupo:
			if r.has_point(m.p):
				if m.tipo == "marca_entrada":
					_dibujar_entrada(m.p, m.g, float(m.a))
					continue
				var dibujo := Datos.arte(m.tipo)
				if m.trozo.size.x > 0.0:
					draw_set_transform(m.p, m.g, m.get("esp", Vector2.ONE))
					draw_texture_rect_region(dibujo, Rect2(-m.a * 0.5, -m.a * 0.5, m.a, m.a), m.trozo, m.tinte)
					continue
				_imagen(dibujo, m.p, m.g, Vector2(1.0, float(dibujo.get_height()) / dibujo.get_width()) * float(m.a), m.tinte if m.tinte != Color.WHITE else APAGA if str(m.tipo).begins_with("fi_") else Color.WHITE)
	_dibujar_sombras_altas()
	var cerca := cercanos(r.get_center(), r.size.length() * 0.5).filter(func(o: Dictionary) -> bool: return vista.grow(o.r).has_point(o.p))
	# Lo plantado no se inclina: va primero, de arriba abajo, como se ven sus fachadas.
	var plantados := cerca.filter(func(o: Dictionary) -> bool: return o.vivo and es(o, "planta"))
	plantados.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.p.y + a.m.y < b.p.y + b.m.y)
	cerca = cerca.filter(func(o: Dictionary) -> bool: return not (o.vivo and es(o, "planta")))
	for o: Dictionary in plantados:
		_plantar(o)
	# Primero lo lejano: al inclinarse, lo cercano lo tapa.
	cerca.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return ojo.distance_squared_to(a.p) > ojo.distance_squared_to(b.p))
	for o: Dictionary in cerca:
		_objeto(o)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# El canal y lo que va sobre la calzada: por debajo de hoyos, marcas y todo lo demás.
func _dibujar_vias(r: Rect2) -> void:
	for o in _vias:
		if r.grow(o.r).has_point(o.p) and not o.has("dentro"):
			var queda: String = o.arte if o.vivo else str(CLASES[o.tipo].resto)
			_imagen(Datos.arte(queda), o.p, o.g, o.t, Color(0.94, 0.94, 0.92))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _plantar(o: Dictionary) -> void:
	if es(o, "via") or es(o, "agua"):
		return
	if o.has("dentro"):
		# Lo dibuja otra capa: un árbol con copa o un edificio con su techo en alto.
		return
	var clase: Dictionary = CLASES[o.tipo]
	var dibujo := Datos.arte(o.arte)
	var caja := Rect2(-o.t * 0.5, o.t)
	var lado := Vector2(-1.0 if o.espejo else 1.0, 1.0)
	if not clase.has("llano"):
		# Sombra corta y pegada: separada, el objeto parece flotar.
		var cae: float = minf(15.0, 4.0 + float(clase.h) * 0.06)
		draw_set_transform(o.p + Vector2(cae * 0.7, cae), o.g, lado * 1.02)
		draw_texture_rect(dibujo, caja, false, Color(0, 0, 0, 0.50))
	if o.tipo == "fi_tanque":
		# Casco y torreta aparte: así no hay dos iguales en la formación.
		var gira := (fposmod(o.p.x * 0.31 + o.p.y * 0.17, 2.0) - 1.0) * (0.5 if fposmod(o.p.x, 7.0) > 2.0 else 2.6)
		var aro: Vector2 = o.p + Vector2(202.0 * 0.06 - 26.0, 0.0).rotated(o.g)
		_imagen(Datos.arte("fi_tanque_casco"), o.p + Vector2(-26.0, 0.0).rotated(o.g), o.g, Vector2(202, 97), o.tinte)
		for sombra: bool in [true, false]:
			draw_set_transform(aro + (Vector2(5, 7) if sombra else Vector2.ZERO), o.g + gira, Vector2.ONE)
			draw_texture_rect(Datos.arte("fi_tanque_torreta"), Rect2(-230.0 * 0.318, -98.0 * 0.55, 230, 98), false, Color(0, 0, 0, 0.5) if sombra else o.tinte)
		return
	var tinte_dib: Color = o.tinte as Color
	# Con dibujo propio del daño no hace falta ensuciar el sano.
	var fase_dano: int = 0 if clase.has("danado") else int(o.get("fase", 0))
	if fase_dano == 1:
		tinte_dib = tinte_dib.darkened(0.20)
	elif fase_dano >= 2:
		tinte_dib = tinte_dib.darkened(0.38)
	draw_set_transform(o.p, o.g, lado)
	draw_texture_rect(dibujo, caja, false, tinte_dib)
	if fase_dano >= 1 and float(o.get("total", 0.0)) >= 400.0:
		# BUG-04: Brechas estructurales y marcas de hollín deterministas según fase de daño.
		var sem: float = fposmod(o.p.x * 0.037 + o.p.y * 0.071, TAU)
		var b1 := Vector2(cos(sem) * o.t.x * 0.22, sin(sem) * o.t.y * 0.20)
		var b2 := Vector2(-cos(sem * 1.7) * o.t.x * 0.24, sin(sem * 1.3) * o.t.y * 0.22)
		var r1: float = minf(o.t.x, o.t.y) * (0.14 if fase_dano == 1 else 0.22)
		draw_circle(b1, r1, Color(0.08, 0.07, 0.06, 0.72))
		draw_circle(b1, r1 * 0.58, Color(0.03, 0.03, 0.03, 0.85))
		if fase_dano >= 2:
			var r2: float = minf(o.t.x, o.t.y) * 0.18
			draw_circle(b2, r2, Color(0.07, 0.06, 0.05, 0.78))
			draw_circle(b2, r2 * 0.45, Color(0.85, 0.32, 0.08, 0.52 + 0.18 * sin(_tiempo * 7.5 + sem)))
			draw_circle(b1, r1 * 0.32, Color(0.95, 0.42, 0.10, 0.45 + 0.15 * cos(_tiempo * 6.0 + sem)))

# Una grieta herida se encoge: así se ve cuánto le falta sin ponerle barra.
func entereza(o: Dictionary) -> float:
	if not o.vivo:
		return 1.0
	# Al tragar aire se encoge un poco más, a tirones.
	var traga := float(o.get("carga", 0.0))
	return lerpf(0.74, 1.0, clampf(float(o.vida) / float(o.total), 0.0, 1.0)) - 0.10 * traga * traga + 0.02 * traga * sin(_tiempo * 40.0)

func _objeto(o: Dictionary) -> void:
	var tipo: String = o.tipo
	var t: Vector2 = o.t
	if tipo == "grieta":
		if o.abre <= 0.0:
			return
		t *= float(o.abre) * entereza(o)
		var hace: float = _tiempo - float(o.get("sello", -9.0))
		if not o.vivo:
			_imagen(Datos.arte("grieta_sellada"), o.p, 0.0, t, Color(1, 1, 1, clampf(hace / 0.8, 0.0, 1.0)))
		# El agujero lo dibuja grietas_negras.gd.
		return
	if tipo == "bulto" or o.has("dentro"):
		return
	if not o.vivo:
		_resto(o)
		return
	if Trazo.sol != Vector2.ZERO and float(CLASES[tipo].get("h", 0.0)) > 6.0 and o.has("arte"):
		Trazo.sombra_sol(self, Datos.arte(o.arte), o.p, o.g, t, minf(CLASES[tipo].h, 190.0))
	if tipo == "estacion":
		_dibujar_plataforma_reparacion(o)
		return
	if tipo == "muro":
		_bloque(tipo, o.p, o.g, o.k)
		return
	if tipo == "pilar":
		_pilar(o)
		return
	if tipo == "cabina":
		var isla := Datos.arte("isla")
		_imagen(isla, o.p + Vector2(5, 7), o.g, Vector2(330.0, 66.0), Color(0, 0, 0, 0.45))
		_imagen(isla, o.p, o.g, Vector2(330.0, 66.0))
	var dibujo := Datos.arte(o.arte)
	var clase: Dictionary = CLASES[tipo]
	if tipo == "farola":
		# La base está en el punto; el brazo y la lámpara van por encima.
		var brazo: Vector2 = o.p + Vector2.from_angle(o.g) * t.x * 0.42
		_imagen(dibujo, brazo + Vector2(9, 12), o.g, t, Color(0, 0, 0, 0.45))
		_imagen(dibujo, brazo, o.g, t)
		return
	if tipo == "pedestal_1" and not vecino.is_empty():
		_imagen(dibujo, o.p, o.g, t)
		var lugar: Vector2 = o.p + Vector2(-16, -2)
		var k: float = t.x * 0.5 / 512.0
		_imagen(Datos.arte(vecino.casco), lugar + Vector2(5, 7), 0.0, Vector2(512, 512) * k, Color(0, 0, 0, 0.5))
		_imagen(Datos.arte(vecino.casco), lugar, 0.0, Vector2(512, 512) * k, Color(0.78, 0.77, 0.74))
		_imagen(Datos.arte(vecino.torreta), lugar + Vector2(float(vecino.anillo[0]) - float(vecino.pivote[0]) * 0.9, 0.0) * k, 0.0, Vector2(512, 512) * k * 0.9, Color(0.78, 0.77, 0.74))
		return
	if clase.has("tronco"):
		# La copa va en la capa de arriba; aquí queda la sombra del ramaje.
		_imagen(dibujo, o.p + Vector2(26, 34), o.g, t * 0.96, Color(0, 0, 0, 0.42))
		return
	if clase.has("rueda"):
		if tipo == "clavado":
			_imagen(dibujo, o.p + Vector2(6, 9), o.g, t, Color(0, 0, 0, 0.55))
			_imagen(dibujo, o.p, o.g, t)
		else:
			_vehiculo(dibujo, o, clase.h)
		if tipo == "clavado":
			# Lo atravesó algo de siete metros, de arriba abajo.
			_imagen(Datos.arte("clavo"), o.p + Vector2(12, 16), o.g + 1.1, Vector2(180, 39), Color(0, 0, 0, 0.6))
			_imagen(Datos.arte("clavo"), o.p, o.g + 1.1, Vector2(180, 39))
		return
	if o.k > 0.0:
		var cae: float = 5.0 + clase.h * 0.13
		_imagen(dibujo, o.p + Vector2(cae * 0.8, cae), o.g, t * 1.02, Color(0, 0, 0, 0.48))
	if clase.has("pared"):
		_costados(o.p, o.g, o.m, o.k, clase.pared)
	draw_set_transform(inclinado(o.p, o.k), o.g, Vector2.ONE * (1.0 + o.k))
	draw_texture_rect(dibujo, Rect2(-t * 0.5, t), false)

# Un vehículo parado: apoya en el suelo, proyecta sombra y enseña el costado que da a la
# cámara. Con una sola capa y sombra corta parecía hundido en la vía.
func _vehiculo(dibujo: Texture2D, o: Dictionary, altura: float) -> void:
	var t: Vector2 = o.t
	_imagen(dibujo, o.p, o.g, t * Vector2(1.05, 1.13), Color(0, 0, 0, 0.55))
	_imagen(dibujo, o.p + Vector2(0.20, 0.30) * altura, o.g, t, Color(0, 0, 0, 0.55))
	for i in 3:
		var k: float = o.k * i / 3.0
		_imagen(dibujo, inclinado(o.p, k) + Vector2(0.0, (3 - i) * 2.0), o.g, t * (1.0 + k), Color(0.30, 0.30, 0.29))
	_imagen(dibujo, inclinado(o.p, o.k), o.g, t * (1.0 + o.k), Color(1.22, 1.20, 1.14))

# Pilar redondo de puente: bordillo en el suelo, fuste con volumen y su corte arriba.
func _pilar(o: Dictionary) -> void:
	var dibujo := Datos.arte("pilar_redondo")
	var t: Vector2 = o.t
	var r := t.x * 0.302
	_imagen(dibujo, o.p + Vector2(8, 11), 0.0, t * 1.02, Color(0, 0, 0, 0.45))
	_imagen(dibujo, o.p, 0.0, t)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var tinte: Color = CLASES.pilar.pared
	var antes: Vector2 = o.p + Vector2(r, 0)
	for i in 14:
		var ahora: Vector2 = o.p + Vector2.from_angle((i + 1) * TAU / 14.0) * r
		if (antes - ojo).cross(ahora - ojo) < 0.0:
			var n: Vector2 = ((antes + ahora) * 0.5 - o.p).normalized()
			var claro := 0.45 + 0.45 * maxf(0.0, n.dot(Vector2(-0.6, -0.8)))
			var abajo := Color(tinte.r * claro * 0.42, tinte.g * claro * 0.42, tinte.b * claro * 0.44)
			var arriba := Color(tinte.r * claro, tinte.g * claro, tinte.b * claro)
			draw_primitive(PackedVector2Array([antes, ahora, inclinado(ahora, o.k), inclinado(antes, o.k)]), PackedColorArray([abajo, abajo, arriba, arriba]), PackedVector2Array())
		antes = ahora
	draw_set_transform(inclinado(o.p, o.k), 0.0, Vector2.ONE * (1.0 + o.k))
	var lado := dibujo.get_width() * 0.43
	var medio := Vector2(dibujo.get_size()) * 0.5
	Trazo.disco(self, Vector2.ZERO, r, Color(0.36, 0.355, 0.33))
	draw_texture_rect_region(dibujo, Rect2(-Vector2(r, r) * 0.712, Vector2(r, r) * 1.424), Rect2(medio - Vector2(lado, lado) * 0.5, Vector2(lado, lado)))

# Un auto pisado o calcinado: el dibujo es de un sedán plateado y toma la pintura del que era.
func _chafado(o: Dictionary) -> void:
	var t: Vector2 = o.t
	if str(o.tipo).begins_with("kit_"):
		var chatarra := Datos.arte("edificios/kit_camion_quemado" if str(o.tipo).begins_with("kit_camion") else "edificios/kit_sedan_quemado")
		_imagen(Datos.arte("luz"), o.p, o.g, t * Vector2(1.3, 1.7), Color(0, 0, 0, 0.5))
		_imagen(chatarra, o.p, o.g, t * Vector2(1.05, 0.84), Color(0.78, 0.76, 0.74))
		return
	var arde: bool = o.has("quemado")
	var dibujo := Datos.arte("sedan_quemado" if arde else "sedan_aplastado")
	var mide := Vector2(1.0, float(dibujo.get_height()) / dibujo.get_width()) * t.x * (1.0 if arde else 1.06)
	_imagen(Datos.arte("luz"), o.p, o.g, mide * Vector2(1.35, 1.6), Color(0, 0, 0, 0.55))
	_imagen(dibujo, o.p + Vector2(3, 5), o.g, mide, Color(0, 0, 0, 0.5))
	_imagen(dibujo, o.p, o.g, mide, Color(0.62, 0.58, 0.55) if arde else _pintura(o.arte))

# Medidas en el dibujo: leerlas en el teléfono, con la textura comprimida, daba negro.
const PINTURAS := {"coche_0": Color(0.54, 0.32, 0.31), "coche_1": Color(0.79, 0.81, 0.82), "coche_2": Color(0.25, 0.24, 0.23), "coche_3": Color(0.45, 0.44, 0.37), "coche_4": Color(0.42, 0.43, 0.44), "coche_5": Color(0.48, 0.49, 0.49), "coche_6": Color(0.52, 0.55, 0.51), "coche_7": Color(0.43, 0.36, 0.32), "fi_furgoneta": Color(1.00, 1.00, 1.00)}
static var _pinturas := {}

func _pintura(arte: String) -> Color:
	if PINTURAS.has(arte):
		return PINTURAS[arte]
	if not _pinturas.has(arte):
		var chica := Datos.arte(arte).get_image()
		if chica.is_compressed():
			chica.decompress()
		# Franja del capó: ni vidrios ni ruedas.
		var suma := Vector3.ZERO
		var n := 0
		for y in range(int(chica.get_height() * 0.35), int(chica.get_height() * 0.65), 3):
			for x in range(int(chica.get_width() * 0.78), int(chica.get_width() * 0.93), 3):
				var c := chica.get_pixel(x, y)
				if c.a > 0.9:
					suma += Vector3(c.r, c.g, c.b)
					n += 1
		suma /= maxf(1.0, n)
		_pinturas[arte] = Color(minf(1.0, suma.x * 1.55), minf(1.0, suma.y * 1.55), minf(1.0, suma.z * 1.55))
	return _pinturas[arte]

func _resto(o: Dictionary) -> void:
	var t: Vector2 = o.t
	if o.has("oculto") or es(o, "via"):
		return
	if o.has("aplaste") or o.has("quemado"):
		_chafado(o)
		return
	if es(o, "planta"):
		if o.has("arrasado") and CLASES[o.tipo].has("danado"):
			# Nivel 4: no queda parapeto ni cascote que cubra, solo el cráter calcinado.
			var lado_cr: float = minf(t.x, t.y)
			for e: Array in [[Vector2.ZERO, 1.25, 0.6, 0.0], [Vector2(-0.24, 0.18), 0.72, 2.1, 1.0], [Vector2(0.26, -0.20), 0.66, 4.0, 2.0]]:
				draw_set_transform(o.p + ((e[0] as Vector2) * t).rotated(o.g), o.g + float(e[2]), Vector2.ONE)
				var lc: float = lado_cr * float(e[1])
				draw_texture_rect_region(Datos.arte("crateres_asfalto"), Rect2(-lc * 0.5, -lc * 0.5, lc, lc), Rect2(float(e[3]) * 256.0, 256, 256, 256), Color(0.86, 0.86, 0.86, 0.96))
			_imagen(Datos.arte("luz"), o.p, o.g, t * 1.20, Color(0.035, 0.032, 0.03, 0.55))
			return
		if o.has("arrasado"):
			draw_set_transform(o.p, o.g, Vector2.ONE)
			var r_cr: float = minf(t.x, t.y) * 0.48
			draw_circle(Vector2.ZERO, r_cr, Color(0.11, 0.10, 0.09, 0.72))
			draw_circle(Vector2.ZERO, r_cr * 0.62, Color(0.06, 0.055, 0.05, 0.80))
			return
		var queda: String = CLASES[o.tipo].get("resto", "")
		if queda == "":
			# La mata aplastada se seca; lo demás se quema.
			_imagen(Datos.arte(o.arte), o.p, o.g, t * Vector2(1.03, 0.92), Color(0.52, 0.47, 0.40, 0.9) if o.tipo.begins_with("fi_josue") else Color(0.24, 0.22, 0.20))
		else:
			var dibujo := Datos.arte(queda)
			_imagen(dibujo, o.p, o.g, Vector2(1.0, float(dibujo.get_height()) / dibujo.get_width()) * t.x, (o.tinte as Color).darkened(0.05 if CLASES[o.tipo].has("arte") else 0.18))
		return
	match o.tipo:
		"cabina":
			_imagen(Datos.arte("isla_rota"), o.p + Vector2(0, -7).rotated(o.g), o.g, Vector2(330.0, 106.0))
		"barrera":
			_imagen(Datos.arte("barrera_rota"), o.p, o.g, Vector2(1.0, 0.257) * t.x)
		"bloque_roto":
			_imagen(Datos.arte("derrumbe"), o.p, o.g, Vector2(210.0, 150.0))
		"baranda":
			_imagen(Datos.arte("baranda_rota"), o.p, o.g, Vector2(168.0, 72.0))
		"t_carpa":
			_imagen(Datos.arte("t_mando"), o.p, o.g, Vector2(190.0, 178.0))
		"copa_0", "copa_1", "copa_2", "copa_3":
			_imagen(Datos.arte("tocon"), o.p, o.g, Vector2(58, 50))
			_imagen(Datos.arte("maleza_7"), o.p + Vector2(70, 20).rotated(o.g), o.g, Vector2(190, 122))
		"barriles", "sacos", "valla", "carpa", "t_generador", "t_cajas", "t_camas":
			_imagen(Datos.arte(o.arte), o.p, o.g, t * Vector2(1.12, 0.85), Color(0.26, 0.24, 0.23, 0.85))
		_:
			_imagen(Datos.arte(o.arte), o.p, o.g, t * Vector2(1.02, 0.93), Color(0.16, 0.15, 0.15))

# Primer árbol que puede estar a la derecha de `x`.
func _desde(fila: PackedVector3Array, x: float) -> int:
	var a := 0
	var b := fila.size()
	while a < b:
		var medio := (a + b) / 2
		if fila[medio].x < x:
			a = medio + 1
		else:
			b = medio
	return a

# Pinta la marca de taller (llave mecánica) en el techo que hay sobre ese punto.
func cruz(p: Vector2) -> void:
	for m in _techos:
		if absf(m.p.x - p.x) < m.t.x * 0.5 and absf(m.p.y - p.y) < m.t.y * 0.5:
			m["cruz"] = true

# Emblema de llave mecánica pintada en el techo (reemplaza el círculo rojo anterior).
func _dibujar_llave_taller(lienzo: Node2D, alfa: float) -> void:
	var amarillo := Color(0.92, 0.82, 0.48, 0.92 * alfa)
	var sombra := Color(0.05, 0.05, 0.04, 0.55 * alfa)
	lienzo.draw_rect(Rect2(-68, -68, 136, 136), Color(0.10, 0.11, 0.10, 0.48 * alfa))
	lienzo.draw_rect(Rect2(-68, -68, 136, 136), amarillo, false, 4.0)
	for pase: Array in [[Vector2(3, 4), sombra], [Vector2.ZERO, amarillo]]:
		var o: Vector2 = pase[0]
		var col: Color = pase[1]
		var d := Vector2(0.707, -0.707)
		var n := d.orthogonal()
		lienzo.draw_line(o - d * 36.0, o + d * 36.0, col, 16.0)
		lienzo.draw_circle(o + d * 40.0, 20.0, col)
		lienzo.draw_circle(o + d * 48.0, 9.0, Color(0.12, 0.12, 0.11, 0.95 * alfa))
		lienzo.draw_line(o - d * 42.0 - n * 10.0, o - d * 32.0 - n * 10.0, col, 9.0)
		lienzo.draw_line(o - d * 42.0 + n * 10.0, o - d * 32.0 + n * 10.0, col, 9.0)

# Franja amarilla de seguridad + flecha + marca P blanca en el suelo de toda entrada transitable.
func _dibujar_entrada(p: Vector2, g: float, ancho: float) -> void:
	draw_set_transform(p, g, Vector2.ONE)
	var w := maxf(120.0, ancho * 0.82)
	var h := 58.0
	var am := Color(0.92, 0.76, 0.22, 0.78)
	var oscuro := Color(0.05, 0.05, 0.05, 0.46)
	draw_rect(Rect2(-w * 0.5, -h * 0.5, w, h), oscuro)
	var paso := 26.0
	var x := -w * 0.5
	while x < w * 0.5 - 10.0:
		draw_polygon(PackedVector2Array([Vector2(x, h * 0.5), Vector2(x + 12.0, h * 0.5), Vector2(x + 22.0, h * 0.5 - 12.0), Vector2(x + 10.0, h * 0.5 - 12.0)]), PackedColorArray([am]))
		x += paso
	draw_rect(Rect2(-w * 0.5, -h * 0.5, w, 5.0), am)
	var bl := Color(0.94, 0.94, 0.90, 0.88)
	draw_string_outline(ThemeDB.fallback_font, Vector2(-24, 14), "P", HORIZONTAL_ALIGNMENT_CENTER, 48, 34, 6, Color(0, 0, 0, 0.72))
	draw_string(ThemeDB.fallback_font, Vector2(-24, 14), "P", HORIZONTAL_ALIGNMENT_CENTER, 48, 34, bl)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Zona de Reparación de Campaña al aire libre: parqueadero táctico señalizado con cruz de reparación.
func _dibujar_plataforma_reparacion(o: Dictionary) -> void:
	if o.has("campana"):
		_imagen(Datos.arte("edificios/zona_reparacion"), o.p, o.g, o.t)
		return
	var activa: bool = float(o.get("reserva", 1.0)) > 0.01
	draw_set_transform(o.p, o.g, Vector2.ONE)
	var rw := 284.0
	var rh := 228.0
	var caja_p := Rect2(-rw * 0.5, -rh * 0.5, rw, rh)
	draw_rect(caja_p.grow(8.0), Color(0.04, 0.045, 0.04, 0.65))
	draw_rect(caja_p, Color(0.14, 0.15, 0.15, 0.90))
	var am := Color(0.88, 0.66, 0.20, 0.86) if activa else Color(0.45, 0.44, 0.42, 0.55)
	draw_rect(caja_p.grow(-6.0), am, false, 3.5)
	# Esquinas de estacionamiento táctico reforzadas.
	var L := 38.0
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var esq := Vector2(sx * (rw * 0.5 - 14.0), sy * (rh * 0.5 - 14.0))
			draw_line(esq, esq - Vector2(sx * L, 0.0), am, 6.0)
			draw_line(esq, esq - Vector2(0.0, sy * L), am, 6.0)
	# Cruz central de reparación y llave mecánica en el suelo.
	var col_cruz := Color(0.92, 0.88, 0.78, 0.88) if activa else Color(0.42, 0.42, 0.40, 0.5)
	draw_circle(Vector2.ZERO, 54.0, Color(0.08, 0.09, 0.09, 0.85))
	draw_arc(Vector2.ZERO, 54.0, 0.0, TAU, 32, am, 3.5)
	draw_rect(Rect2(-32.0, -10.0, 64.0, 20.0), col_cruz)
	draw_rect(Rect2(-10.0, -32.0, 20.0, 64.0), col_cruz)
	var fuente := ThemeDB.fallback_font
	var rot := "ZONA DE REPARACIÓN" if activa else "RESERVA AGOTADA"
	draw_string_outline(fuente, Vector2(-130.0, rh * 0.5 - 22.0), rot, HORIZONTAL_ALIGNMENT_CENTER, 260.0, 16, 4, Color(0, 0, 0, 0.80))
	draw_string(fuente, Vector2(-130.0, rh * 0.5 - 22.0), rot, HORIZONTAL_ALIGNMENT_CENTER, 260.0, 16, am)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Capa alta: copas de árboles y techos de edificios como pura cobertura sólida (sin interiores).
func dibujar_techos() -> void:
	var r := vista.grow(320.0)
	for m in _techos:
		if not vista.grow(m.t.length() * 0.5 + 200.0).has_point(m.p):
			continue
		var local: Vector2 = (quien - m.p).rotated(-m.g).abs()
		var debajo: bool = local.x < m.t.x * 0.5 + 60.0 and local.y < m.t.y * 0.5 + 60.0
		var casa: bool = m.cercha == "casa"
		var cercha: bool = m.cercha != "" and not casa
		if casa:
			m.alfa = 1.0
		else:
			m.alfa = move_toward(m.alfa, (0.0 if cercha else 0.16) if debajo else 1.0, 0.085)
		var pos_techo: Vector2 = inclinado(m.p, m.k)
		if casa and m.alfa > 0.15:
			# Sombra proyectada y borde elevado para que el techo se lea sobre los muros y no en el suelo.
			techos.draw_set_transform(pos_techo + Vector2(18.0, 22.0), m.g, Vector2.ONE * (1.0 + m.k))
			techos.draw_rect(Rect2(-m.t * 0.5, m.t), Color(0.0, 0.0, 0.0, 0.42 * m.alfa))
		techos.draw_set_transform(pos_techo, m.g, Vector2.ONE * (1.0 + m.k))
		if m.has("de") and int(m.de.fase) > 0:
			m.arte = "edificios/peaje_techo_danado"
		var dibujo := Datos.arte(m.arte)
		var tinte := Color(1, 1, 1, m.alfa) if cercha or casa or m.has("de") else Color(0.72, 0.72, 0.72, m.alfa)
		techos.draw_texture_rect_region(dibujo, Rect2(-m.t * 0.5, m.t), Rect2(Vector2.ZERO, dibujo.get_size() * Vector2(1.0, float(m.get("parte", 1.0)))), tinte)
		if casa:
			techos.draw_rect(Rect2(-m.t * 0.5, m.t), Color(0.18, 0.17, 0.15, 0.65 * m.alfa), false, 8.0)
		if m.has("cruz"):
			_dibujar_llave_taller(techos, m.alfa)
		if cercha and m.alfa < 0.98:
			techos.draw_texture_rect(Datos.arte(m.cercha), Rect2(-m.t * 0.5, m.t), false, Color(1, 1, 1, 0.8 * (1.0 - m.alfa)))
	for o: Dictionary in cercanos(r.get_center(), r.size.length() * 0.5):
		if o.vivo and es(o, "tronco") and vista.grow(o.r).has_point(o.p):
			techos.draw_set_transform(inclinado(o.p, o.k), o.g, Vector2.ONE * (1.0 + o.k))
			techos.draw_texture_rect(Datos.arte(o.arte), Rect2(-o.t * 0.5, o.t), false, Color(1, 1, 1, 0.92))
	for i in (4 if copas != "" else 0):
		var copa := Datos.arte("%s_%d" % [copas, i])
		# Van de izquierda a derecha, con un desorden menor de 130: basta mirar el tramo a la vista.
		var fila := _bosque[i]
		for n in range(_desde(fila, r.position.x - 130.0), fila.size()):
			var a := fila[n]
			if a.x > r.end.x + 130.0:
				break
			var p := Vector2(a.x, a.y)
			if r.has_point(p):
				techos.draw_set_transform(inclinado(p, alto_monte * INCLINA), a.z, Vector2.ONE)
				techos.draw_texture_rect(copa, Rect2(-155.0, -155.0, 310.0, 310.0), false, Color(0.62, 0.62, 0.62))
	techos.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
