# Suelo, muros, objetos y choques. Los objetos altos se inclinan según la cámara,
# así un edificio enseña su pared y el mapa deja de verse plano.
extends Node2D

const Rutas := preload("res://scripts/operacion/rutas.gd")
const VIA := 340.0
const MURO := 300.0
const GRUESO := 54.0
# Una textura de suelo cubre 640 unidades: 25 metros, como pide la hoja de estilo.
const TEJA := 640.0
const TROZO := 700.0
# w ancho dibujado · v vida (0 = indestructible) · s sólido · tapa la vista · h altura
# a se aplasta al pasar · c parte del dibujo que choca · pared color del costado
const CLASES := {
	"muro": {"w": 300.0, "v": 0.0, "s": true, "tapa": true, "h": 62.0, "pared": Color(0.40, 0.39, 0.36)},
	"muro_roto": {"w": 300.0, "v": 140.0, "s": true, "tapa": true, "h": 62.0, "pared": Color(0.40, 0.38, 0.34)},
	"pilar": {"w": 124.0, "v": 0.0, "s": true, "tapa": true, "h": 190.0, "pared": Color(0.40, 0.39, 0.36), "c": 0.56},
	"columna": {"w": 62.0, "v": 0.0, "s": true, "h": 129.0, "pared": Color(0.30, 0.31, 0.32), "c": 0.46},
	"cabina": {"w": 106.0, "v": 260.0, "s": true, "tapa": true, "h": 66.0, "pared": Color(0.36, 0.36, 0.35)},
	"barrera": {"w": 214.0, "v": 10.0, "s": true, "h": 10.0, "a": true},
	"bolardos": {"w": 70.0, "v": 20.0, "s": true, "h": 8.0, "a": true},
	"resto_casco": {"w": 214.0, "v": 0.0, "s": true, "tapa": true, "h": 40.0},
	"resto_apc": {"w": 188.0, "v": 0.0, "s": true, "tapa": true, "h": 46.0},
	"resto_camion": {"w": 200.0, "v": 0.0, "s": true, "tapa": true, "h": 46.0},
	"resto_hundido": {"w": 290.0, "v": 0.0, "s": true, "tapa": true, "h": 14.0, "c": 0.78},
	"antena_0": {"w": 210.0, "v": 0.0, "s": true, "h": 0.0, "c": 0.42},
	"antena_1": {"w": 210.0, "v": 0.0, "s": true, "h": 0.0, "c": 0.42},
	"antena_2": {"w": 210.0, "v": 0.0, "s": true, "h": 0.0, "c": 0.42},
	"contenedor": {"w": 305.0, "v": 420.0, "s": true, "tapa": true, "h": 70.0, "pared": Color(0.30, 0.30, 0.29)},
	"cisterna": {"w": 235.0, "v": 110.0, "s": true, "tapa": true, "h": 46.0},
	"camion": {"w": 235.0, "v": 160.0, "s": true, "tapa": true, "h": 46.0},
	"ambulancia": {"w": 175.0, "v": 60.0, "s": true, "h": 34.0, "a": true},
	"auto": {"w": 118.0, "v": 50.0, "s": true, "h": 20.0, "a": true},
	"auto_quemado": {"w": 118.0, "v": 50.0, "s": true, "h": 20.0, "a": true},
	"llantas": {"w": 74.0, "v": 30.0, "s": true, "h": 18.0, "a": true},
	"barriles": {"w": 66.0, "v": 12.0, "s": true, "h": 20.0, "a": true},
	"sacos": {"w": 128.0, "v": 90.0, "s": true, "h": 14.0, "a": true},
	"poste": {"w": 200.0, "v": 0.0, "h": 6.0},
	"garita": {"w": 150.0, "v": 320.0, "s": true, "tapa": true, "h": 92.0, "pared": Color(0.33, 0.30, 0.27)},
	"oficina": {"w": 430.0, "v": 0.0, "s": true, "tapa": true, "h": 190.0, "pared": Color(0.38, 0.37, 0.34)},
	"subestacion": {"w": 290.0, "v": 0.0, "s": true, "tapa": true, "h": 120.0, "pared": Color(0.37, 0.37, 0.35), "c": 0.94},
	"torre": {"w": 135.0, "v": 240.0, "s": true, "h": 230.0},
	"copa_0": {"w": 290.0, "v": 45.0, "s": true, "h": 210.0, "a": true, "c": 0.15, "tronco": true},
	"copa_1": {"w": 230.0, "v": 45.0, "s": true, "h": 170.0, "a": true, "c": 0.15, "tronco": true},
	"copa_2": {"w": 280.0, "v": 45.0, "s": true, "h": 200.0, "a": true, "c": 0.15, "tronco": true},
	"copa_3": {"w": 220.0, "v": 45.0, "s": true, "h": 160.0, "a": true, "c": 0.15, "tronco": true},
	"tocon": {"w": 84.0, "v": 0.0, "h": 8.0},
	"tronco": {"w": 150.0, "v": 60.0, "s": true, "h": 14.0, "a": true, "c": 0.8},
	"grieta": {"w": 480.0, "v": 2100.0, "h": 0.0},
	"puesto_control": {"w": 560.0, "v": 0.0, "h": 0.0},
	"generador": {"w": 150.0, "v": 0.0, "s": true, "h": 22.0},
	"estacion": {"w": 250.0, "v": 0.0, "s": true, "h": 0.0, "c": 0.62}}
const INCLINA := 0.00058
var datos: Dictionary
var largo := 1.0
var y0 := 0.0
var y1 := 0.0
var centro := 0.0
var inicio := Vector2.ZERO
var patios: Array[Dictionary] = []
var objetos: Array[Dictionary] = []
var marcas: Array[Dictionary] = []
var bocas: Array[Vector2] = []
# Luces de emergencia que dejó el pelotón de Vega, en orden hacia la salida.
var rojas: Array[Vector2] = []
var nidos: Array[Dictionary] = []
var huellas: Array[Vector3] = []
var puertas: Array[float] = []
var vista := Rect2()
# Punto de fuga de la inclinación: el centro de la cámara.
var ojo := Vector2.ZERO
var suelo: Node2D
# Encima del terreno: losas, borde de la carretera, líneas y huellas.
var pisos: Node2D
# Copas, puentes y marquesinas: por encima de los vehículos.
var techos: Node2D
var zona := Rect2()
var rutas: RefCounted
var muestra := false
# Dónde está el tanque: los techos se abren si pasa por debajo.
var quien := Vector2.ZERO
var _bordes := PackedVector2Array()
var _trozos := {}
var _abiertas := 0
var _tiempo := 0.0

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	suelo = _capa(_dibujar_suelo)
	pisos = _capa(_dibujar_pisos)
	_leer()
	for o in objetos:
		_archivar(o)
	rutas = Rutas.new()
	rutas.preparar(self)

func _capa(dibujo: Callable) -> Node2D:
	var nodo := Node2D.new()
	nodo.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	nodo.show_behind_parent = true
	nodo.draw.connect(dibujo)
	add_child(nodo)
	return nodo

# --- Datos del escenario; una zona nueva cambia desde aquí hasta «Objetos» ---

func _leer() -> void:
	datos = Datos.leer("res://data/autopista_norte.json")
	largo = float(datos.largo)
	y0 = float(datos.y_min)
	y1 = float(datos.y_max)
	centro = (y0 + y1) * 0.5
	inicio = Vector2(500, centro + 60.0)
	puertas = [float(datos.puerta_1), float(datos.puerta_2)]
	for p: Dictionary in datos.patios:
		patios.append(p)
	zona = Rect2(0.0, 700.0, largo, 4300.0)
	_poblar()
	_levantar()

func _poblar() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 1986
	for g: Array in datos.grietas:
		var grieta := _poner("grieta", Vector2(g[0], g[1]))
		grieta["grupo"] = int(g[2])
		_enraizar(grieta.p, azar)
		for i in 7:
			marcar("escombro", grieta.p + Vector2.from_angle(azar.randf() * TAU) * azar.randf_range(150.0, 270.0), azar.randf_range(120.0, 230.0))
	for clave: String in ["puesto_1", "puesto_2"]:
		_poner("puesto_control", Vector2(datos[clave][0], datos[clave][1]))
	_poner("generador", Vector2(datos.generador[0], datos.generador[1]), 0.3)
	# Muros que separan los patios: ceden ante el cañón.
	for patio in patios:
		var arriba: bool = patio.y1 <= y0 + 1.0
		var y := y0 if arriba else y1
		var x: float = patio.x0 + MURO * 0.5
		while x < patio.x1:
			# Un hueco ya abierto enseña que por ahí se pasa.
			if absf(x - (patio.x0 + MURO * 1.5)) > 10.0:
				_poner("muro_roto", Vector2(x, y))
			else:
				marcar("escombro", Vector2(x - 60.0, y), 230.0)
			x += MURO
		for i in int((patio.x1 - patio.x0) / 480.0):
			var donde := Vector2(patio.x0 + 260.0 + i * 480.0, azar.randf_range(patio.y0 + 180.0, patio.y1 - 260.0))
			var tapado := false
			for g: Array in datos.grietas:
				if donde.distance_to(Vector2(g[0], g[1])) < 480.0:
					tapado = true
			if not tapado:
				_poner("contenedor", donde, azar.randf_range(-0.5, 0.5))
	# Ambulancias de auxilio junto al generador.
	for desvio: Vector2 in [Vector2(-520, -420), Vector2(560, 380), Vector2(-300, 560)]:
		_poner("ambulancia", Vector2(datos.generador[0], datos.generador[1]) + desvio, azar.randf() * TAU)
	# Laterales de las puertas; el paso central se abre con el objetivo.
	for puerta in puertas:
		for y: float in [y0 + 150.0, y0 + 450.0, y1 - 450.0, y1 - 150.0]:
			_poner("muro", Vector2(puerta, y), PI / 2.0)
	for e: Array in datos.estaciones:
		var estacion := _poner("estacion", Vector2(e[0], e[1]), -0.2)
		estacion["reserva"] = 0.5
	# Bocas por donde sale la marea, a ambos lados del Corredor.
	var bx := 700.0
	var arriba_boca := true
	while bx < largo:
		var by := y0 + 30.0 if arriba_boca else y1 - 30.0
		if _patio_en(bx, -200.0).is_empty():
			bocas.append(Vector2(bx, by))
		bx += 430.0
		arriba_boca = not arriba_boca
	# El camino de salida: una luz cada treinta metros, a un lado y a otro.
	var rx := 1000.0
	while rx < largo - 700.0:
		_luz_roja(Vector2(rx, centro + (270.0 if rojas.size() % 2 == 0 else -270.0)))
		rx += 780.0
	# Manadas dormidas.
	var nx := 2300.0
	while nx < largo - 2500.0:
		var lejos_puesto: bool = absf(nx - float(datos.puesto_1[0])) > 900.0 and absf(nx - float(datos.generador[0])) > 900.0
		if lejos_puesto:
			nidos.append({"p": Vector2(nx, centro + azar.randf_range(-650.0, 650.0)), "n": azar.randi_range(90, 210), "hecho": false})
		nx += azar.randf_range(1100.0, 1700.0)
	# Tráfico abandonado.
	var x := 1100.0
	while x < largo - 1800.0:
		var libre := true
		for g: Array in datos.grietas:
			if int(g[1]) == 3000 and absf(x - float(g[0])) < 620.0:
				libre = false
		for e: Array in datos.estaciones:
			if absf(x - float(e[0])) < 300.0:
				libre = false
		for clave: String in ["puesto_1", "puesto_2", "generador"]:
			if absf(x - float(datos[clave][0])) < 620.0:
				libre = false
		for puerta in puertas:
			if absf(x - puerta) < 320.0:
				libre = false
		if libre:
			var donde := Vector2(x, centro + azar.randf_range(-620.0, 620.0))
			var suerte := azar.randf()
			var giro := azar.randf_range(-0.6, 0.6) + (PI if azar.randf() < 0.5 else 0.0)
			if suerte < 0.24:
				_poner("cisterna", donde, giro)
			elif suerte < 0.36:
				_poner("camion", donde, giro)
			elif suerte < 0.48:
				_poner("ambulancia", donde, giro)
			elif suerte < 0.72:
				_poner("auto" if azar.randf() < 0.5 else "auto_quemado", donde, azar.randf() * TAU)
			elif suerte < 0.82:
				_poner("contenedor", donde, azar.randf_range(-0.8, 0.8))
			elif suerte < 0.90:
				_poner("barriles", donde, azar.randf() * TAU)
			else:
				_poner(["sacos", "llantas", "poste"][azar.randi() % 3], donde, azar.randf() * TAU)
			marcar(["charco_0", "charco_1", "charco_2", "fisura_0", "fisura_1", "aceite_0", "aceite_1", "vainas"][azar.randi() % 8], donde + Vector2(azar.randf_range(-200, 200), azar.randf_range(-260, 260)), azar.randf_range(120.0, 220.0), true)
		x += azar.randf_range(230.0, 430.0)

# Perímetro como tramos rectos, para calcular qué tapa la vista.
func _levantar() -> void:
	for arriba: bool in [true, false]:
		var y := y0 if arriba else y1
		var x := 0.0
		for patio in patios:
			if (patio.y1 <= y0 + 1.0) != arriba:
				continue
			var fondo: float = patio.y0 if arriba else patio.y1
			for punto: Vector2 in [Vector2(x, y), Vector2(patio.x0, y), Vector2(patio.x0, y), Vector2(patio.x0, fondo), Vector2(patio.x0, fondo), Vector2(patio.x1, fondo), Vector2(patio.x1, fondo), Vector2(patio.x1, y)]:
				_bordes.append(punto)
			x = patio.x1
		_bordes.append(Vector2(x, y))
		_bordes.append(Vector2(largo, y))

# Luces fijas: [lugar, radio, color, fuerza, cuánto deja ver, clave].
func luces() -> Array:
	var lista := []
	for clave: String in ["puesto_1", "puesto_2"]:
		lista.append([Vector2(datos[clave][0], datos[clave][1]), 900.0, Color(1.0, 0.68, 0.32), 0.46, 1.0, clave])
	lista.append([Vector2(datos.generador[0], datos.generador[1]), 1050.0, Color(1.0, 0.66, 0.34), 0.0, 0.0, "generador"])
	return lista

# Dónde hay que llegar para tocar un puesto y a qué distancia cuenta.
func llegada(clave: String) -> Vector2:
	return Vector2(datos[clave][0], datos[clave][1]) + Vector2(0, 420)

func alcance_puesto() -> float:
	return 640.0

func _plano_base(imagen: Image) -> void:
	_franja_plano(imagen, Rect2(0.0, y0, largo, y1 - y0), CAMPO)
	for patio in patios:
		_franja_plano(imagen, Rect2(patio.x0, patio.y0, patio.x1 - patio.x0, patio.y1 - patio.y0), LOSA)
	_via_plano(imagen, Rect2(0.0, centro - VIA, largo, VIA * 2.0), true)

func en_asfalto(p: Vector2) -> bool:
	return absf(p.y - centro) < VIA or p.y < y0 or p.y > y1

func _patio_en(x: float, margen: float) -> Dictionary:
	for patio in patios:
		if x > patio.x0 + margen and x < patio.x1 - margen:
			return patio
	return {}

# Franja transitable a la altura de x.
func franja(x: float, margen: float) -> Vector2:
	var f := Vector2(y0 + margen, y1 - margen)
	var patio := _patio_en(x, margen)
	if not patio.is_empty():
		f.x = minf(f.x, patio.y0 + margen)
		f.y = maxf(f.y, patio.y1 - margen)
	return f

func dentro(p: Vector2) -> bool:
	var f := franja(p.x, 20.0)
	return p.x > 60.0 and p.x < largo - 60.0 and p.y > f.x and p.y < f.y

# Límites del terreno para el tanque; los objetos se resuelven aparte.
func _limitar(antes: Vector2, p: Vector2, radio: float, abiertas: int) -> Vector2:
	p.x = clampf(p.x, 200.0, largo - 200.0)
	if abiertas < puertas.size():
		p.x = minf(p.x, puertas[abiertas] - radio - 30.0)
	var f := franja(p.x, radio)
	if p.y < f.x or p.y > f.y:
		# Dentro de un patio, la pared lateral frena en x en lugar de expulsar.
		if antes.y < y0 or antes.y > y1:
			p.x = antes.x
			f = franja(antes.x, radio)
		p.y = clampf(p.y, f.x, f.y)
	return p

func _dibujar_suelo() -> void:
	var r := vista.grow(40.0)
	_tapiz(suelo, "tierra", r)
	_tapiz(suelo, "asfalto", Rect2(r.position.x, centro - VIA, r.size.x, VIA * 2.0))

func _dibujar_pisos() -> void:
	var r := vista.grow(40.0)
	for patio in patios:
		_tapiz(pisos, "patio", Rect2(patio.x0, patio.y0, patio.x1 - patio.x0, patio.y1 - patio.y0).intersection(r))
	_orilla(Vector2(r.position.x, centro - VIA), Vector2(r.end.x, centro - VIA), -1.0, 1.0)
	_orilla(Vector2(r.position.x, centro + VIA), Vector2(r.end.x, centro + VIA), 1.0, 1.0)
	_linea(r.position.x, r.end.x, centro)
	_dibujar_huellas()

# Muros fijos que no son objetos: el perímetro del Corredor.
func _dibujar_limites(r: Rect2) -> void:
	var x := floorf(r.position.x / MURO) * MURO
	while x < r.end.x:
		var medio := x + MURO * 0.5
		var patio := _patio_en(medio, 0.0)
		var es_arriba: bool = not patio.is_empty() and patio.y1 <= y0 + 1.0
		if patio.is_empty() or not es_arriba:
			_bloque("muro", Vector2(medio, y0), 0.0)
		if patio.is_empty() or es_arriba:
			_bloque("muro", Vector2(medio, y1), 0.0)
		if not patio.is_empty():
			_bloque("muro", Vector2(medio, patio.y0 if es_arriba else patio.y1), 0.0)
		x += MURO
	for b in bocas:
		if r.has_point(b):
			_boca(Vector2(b.x, y0 if b.y < centro else y1), Vector2(0, 1.0 if b.y < centro else -1.0))
	for patio in patios:
		for lado: float in [patio.x0, patio.x1]:
			if absf(lado - r.get_center().x) < r.size.x * 0.5:
				var y: float = patio.y0 + MURO * 0.5
				while y < patio.y1:
					_bloque("muro", Vector2(lado, y), PI / 2.0)
					y += MURO
	for i in range(_abiertas, puertas.size()):
		if absf(puertas[i] - r.get_center().x) < r.size.x * 0.5:
			for y: float in [centro - 150.0, centro + 150.0]:
				_bloque("muro", Vector2(puertas[i], y), PI / 2.0)

# Grieta pequeña que asoma bajo un muro: de aquí sale la horda.
func _boca(en_muro: Vector2, adentro: Vector2) -> void:
	var dibujo := Datos.arte("boca_%d" % (absi(int(en_muro.x + en_muro.y)) % 2))
	var t := Vector2(300.0, 300.0 * dibujo.get_height() / dibujo.get_width())
	_imagen(dibujo, en_muro + adentro * (GRUESO * 0.5 + t.y * 0.5 - 8.0), adentro.angle() - PI / 2.0, t)

func _luz_roja(p: Vector2) -> void:
	rojas.append(p)
	marcar("luz_roja", p, 32.0, true)

# Venas negras que salen de la grieta y se afinan al alejarse.
func _enraizar(p: Vector2, azar: RandomNumberGenerator) -> void:
	var brazos := 5
	var desfase := azar.randf() * TAU
	for i in brazos:
		var rumbo := desfase + TAU * i / brazos + azar.randf_range(-0.25, 0.25)
		var donde := p + Vector2.from_angle(rumbo) * 205.0
		var ancho := 230.0
		for n in azar.randi_range(2, 4):
			# El dibujo corre en diagonal, de abajo a la izquierda hacia arriba a la derecha.
			marcar("raiz_%d" % azar.randi_range(0, 5), donde, ancho, true, rumbo + PI / 4.0 + (PI if azar.randf() < 0.5 else 0.0))
			rumbo += azar.randf_range(-0.45, 0.45)
			ancho *= 0.84
			donde += Vector2.from_angle(rumbo) * ancho * 1.02

# --- Objetos ---

func _poner(tipo: String, donde: Vector2, giro: float = 0.0, ancho: float = 0.0) -> Dictionary:
	var clase: Dictionary = CLASES[tipo]
	var arte := tipo
	if tipo == "pilar":
		arte = "pilar_redondo"
	if tipo == "contenedor":
		arte = "contenedor_%d" % (absi(int(donde.x * 7.0 + donde.y * 3.0)) % 4)
	var w: float = ancho if ancho > 0.0 else clase.w
	var t := Vector2(w, GRUESO)
	if not tipo.begins_with("muro"):
		var textura := Datos.arte(arte)
		t = Vector2(w, w * textura.get_height() / textura.get_width())
	var o := {"tipo": tipo, "arte": arte, "p": donde, "g": giro, "t": t, "m": t * 0.5 * float(clase.get("c", 1.0)),
		"vida": clase.v if clase.v > 0.0 else INF, "solido": clase.has("s"), "vivo": true, "k": float(clase.h) * INCLINA}
	if clase.has("tronco"):
		o.m = Vector2(20, 20)
	objetos.append(o)
	return o

func _archivar(o: Dictionary) -> void:
	var c := Vector2i((o.p / TROZO).floor())
	if not _trozos.has(c):
		_trozos[c] = []
	_trozos[c].append(o)

# Objetos cuyo centro queda a menos de `radio`, sin recorrer el mapa entero.
func cercanos(p: Vector2, radio: float) -> Array:
	var lista := []
	var a := Vector2i(((p - Vector2(radio, radio)) / TROZO).floor())
	var b := Vector2i(((p + Vector2(radio, radio)) / TROZO).floor())
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			lista.append_array(_trozos.get(Vector2i(x, y), []))
	return lista

func es(o: Dictionary, rasgo: String) -> bool:
	return CLASES[o.tipo].has(rasgo)

# La horda rodea lo alto; por encima de autos y sacos trepa.
func corta_paso(o: Dictionary) -> bool:
	return o.vivo and o.solido and es(o, "tapa")

# Lo roto deja pasar la vista, al tanque y a la horda.
func derribar(o: Dictionary) -> void:
	if corta_paso(o):
		rutas.pintar(self, o, -1)
	o.vivo = false
	o.solido = false

func inclinado(p: Vector2, k: float) -> Vector2:
	return ojo + (p - ojo) * (1.0 + k)

# Pares de puntos que cortan la vista cerca de un lugar. Con `inclina` se usa el borde
# del tejado tal como se dibuja, para que la sombra empiece justo detrás.
func tapias(desde: Vector2, radio: float, inclina: bool = false) -> PackedVector2Array:
	var lista := PackedVector2Array()
	for i in range(0, _bordes.size(), 2):
		if Geometry2D.get_closest_point_to_segment(desde, _bordes[i], _bordes[i + 1]).distance_to(desde) < radio:
			lista.append(_bordes[i])
			lista.append(_bordes[i + 1])
	for i in range(_abiertas, puertas.size()):
		if absf(puertas[i] - desde.x) < radio:
			lista.append(Vector2(puertas[i], centro - 300.0))
			lista.append(Vector2(puertas[i], centro + 300.0))
	for o: Dictionary in cercanos(desde, radio + 160.0):
		if not o.vivo or not es(o, "tapa"):
			continue
		var esquinas := _esquinas(o.p, o.g, o.m)
		for i in 4:
			var a := esquinas[i]
			var b := esquinas[(i + 1) % 4]
			if (a - desde).cross(b - desde) > 0.0:
				lista.append(inclinado(a, o.k) if inclina else a)
				lista.append(inclinado(b, o.k) if inclina else b)
	return lista

func _esquinas(p: Vector2, giro: float, medio: Vector2) -> PackedVector2Array:
	var eje := Vector2.from_angle(giro)
	var ex := eje * medio.x
	var ey := Vector2(-eje.y, eje.x) * medio.y
	return PackedVector2Array([p - ex - ey, p + ex - ey, p + ex + ey, p - ex + ey])

# --- Plano táctico para el minimapa, a 12,5 unidades por punto ---

const PLANO := 12.5
const MASA := Color(0.62, 0.64, 0.59)
const CHICO := Color(0.50, 0.53, 0.50)
const TINTAS := {"contenedor": MASA, "cisterna": CHICO, "camion": CHICO, "muro": Color(0.90, 0.89, 0.83), "muro_roto": Color(0.86, 0.60, 0.34), "cabina": MASA, "resto_casco": CHICO, "resto_apc": CHICO, "resto_camion": CHICO, "resto_hundido": CHICO, "garita": MASA, "oficina": MASA, "subestacion": MASA, "torre": Color(0.74, 0.70, 0.58), "pilar": Color(0.80, 0.80, 0.75)}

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
	imagen.fill_rect(Rect2i(Vector2i(((r.position - zona.position) / PLANO).floor()), Vector2i((r.size / PLANO).ceil())), color)

func plano() -> Image:
	var imagen := Image.create(int(zona.size.x / PLANO), int(zona.size.y / PLANO), false, Image.FORMAT_RGB8)
	imagen.fill(Color(0.055, 0.07, 0.075))
	_plano_base(imagen)
	for i in range(0, _bordes.size(), 2):
		var a := _bordes[i]
		var b := _bordes[i + 1]
		_franja_plano(imagen, Rect2(minf(a.x, b.x), minf(a.y, b.y), maxf(absf(a.x - b.x), 42.0), maxf(absf(a.y - b.y), 42.0)), TINTAS.muro)
	for o in objetos:
		if TINTAS.has(o.tipo):
			en_plano(imagen, o, TINTAS[o.tipo])
	return imagen

func en_plano(imagen: Image, o: Dictionary, color: Color) -> void:
	var r: float = Vector2(o.m).length() + PLANO
	var desde := Vector2i((o.p - Vector2(r, r) - zona.position) / PLANO)
	var hasta := Vector2i((o.p + Vector2(r, r) - zona.position) / PLANO)
	for y in range(maxi(0, desde.y), mini(imagen.get_height(), hasta.y + 1)):
		for x in range(maxi(0, desde.x), mini(imagen.get_width(), hasta.x + 1)):
			if toca(o, zona.position + Vector2(x + 0.5, y + 0.5) * PLANO, 9.0):
				imagen.set_pixel(x, y, color)

# --- Marcas del suelo ---

func marcar(tipo: String, donde: Vector2, ancho: float, fija: bool = false, giro: float = INF) -> void:
	var m := {"tipo": tipo, "p": donde, "a": ancho, "g": giro if giro != INF else randf() * TAU}
	if fija:
		_adornos.append(m)
		return
	if marcas.size() > 160:
		marcas.pop_front()
	marcas.append(m)

var _adornos: Array[Dictionary] = []

func pisar(donde: Vector2, giro: float) -> void:
	if huellas.size() > 240:
		huellas.pop_front()
	huellas.append(Vector3(donde.x, donde.y, giro))

# --- Choques ---

func ajustar(antes: Vector2, p: Vector2, radio: float, abiertas: int) -> Vector2:
	p = _limitar(antes, p, radio, abiertas)
	for o: Dictionary in cercanos(p, 360.0):
		if not o.vivo or not o.solido:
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
	return p

func toca(o: Dictionary, p: Vector2, radio: float) -> bool:
	var local: Vector2 = (p - o.p).rotated(-o.g)
	var medio: Vector2 = o.m
	return local.distance_to(local.clamp(-medio, medio)) < radio

# --- Dibujo ---

# Material de suelo mojado; en calidad baja se dibuja la textura tal cual.
func mojar(luz: Texture2D) -> void:
	if Calidad.v("agua") < 1.0:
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
		var k := 1024.0 / (625.0 if nombre == "patio" else TEJA)
		lienzo.draw_texture_rect_region(Datos.arte(nombre), r, Rect2(r.position * k, r.size * k))

# Borde roto del asfalto a lo largo de un lado. `lado` dice hacia dónde queda el barro.
func _orilla(a: Vector2, b: Vector2, lado: float, escala: float) -> void:
	var borde := Datos.arte("borde")
	var ancho := float(borde.get_width())
	var alto := float(borde.get_height())
	var largo_teja := TEJA * escala
	var alto_mundo := largo_teja * alto / ancho
	var vertical := absf(b.y - a.y) > absf(b.x - a.x)
	var desde := a.y if vertical else a.x
	var hasta := b.y if vertical else b.x
	# En vertical el lienzo gira un cuarto de vuelta: su eje X baja y su eje Y va a la izquierda.
	pisos.draw_set_transform(Vector2(a.x, 0.0) if vertical else Vector2(0.0, a.y), PI / 2.0 if vertical else 0.0, Vector2.ONE)
	var volteado := (lado < 0.0) != vertical
	var y := -alto_mundo * (0.53 if volteado else 0.47)
	var x := floorf(desde / largo_teja) * largo_teja
	while x < hasta:
		var i := maxf(x, desde)
		var f := minf(x + largo_teja, hasta)
		var parte := Rect2((i - x) / largo_teja * ancho, 0.0, (f - i) / largo_teja * ancho, -alto if volteado else alto)
		pisos.draw_texture_rect_region(borde, Rect2(i, y, f - i, alto_mundo), parte)
		x += largo_teja
	pisos.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _linea(desde: float, hasta: float, y: float) -> void:
	var x := floorf(desde / 190.0) * 190.0
	while x < hasta:
		pisos.draw_rect(Rect2(x, y - 4.0, 92.0, 7.0), Color(0.62, 0.52, 0.27, 0.42))
		x += 190.0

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
func _bloque(tipo: String, p: Vector2, giro: float, k: float = 0.036) -> void:
	var medio := Vector2(MURO * 0.5, GRUESO * 0.5)
	_imagen(Datos.arte("luz"), p + Vector2(6, 9), giro, Vector2(MURO * 1.25, GRUESO * 2.6), Color(0, 0, 0, 0.55))
	_costados(p, giro, medio, k, CLASES[tipo].pared)
	draw_set_transform(inclinado(p, k), giro, Vector2.ONE * (1.0 + k))
	var fase := fposmod(p.x * 2.87 + p.y * 1.31, 1536.0)
	draw_texture_rect_region(Datos.arte("muro_agrietado" if tipo == "muro_roto" else "muro_recto"), Rect2(-MURO * 0.5 - 1.0, -GRUESO * 0.5, MURO + 2.0, GRUESO), Rect2(fase, 0, 830, 146))

func dibujar(abiertas: int, tiempo: float) -> void:
	_abiertas = abiertas
	_tiempo = tiempo
	if suelo.material != null:
		for piso: Node2D in [suelo, pisos]:
			(piso.material as ShaderMaterial).set_shader_parameter("tiempo", tiempo)
	pisos.queue_redraw()
	suelo.queue_redraw()
	queue_redraw()
	if techos != null:
		techos.queue_redraw()

func _draw() -> void:
	var r := vista.grow(320.0)
	for grupo: Array[Dictionary] in [_adornos, marcas]:
		for m in grupo:
			if r.has_point(m.p):
				var dibujo := Datos.arte(m.tipo)
				_imagen(dibujo, m.p, m.g, Vector2(1.0, float(dibujo.get_height()) / dibujo.get_width()) * float(m.a))
	_dibujar_limites(r)
	var cerca := cercanos(r.get_center(), r.size.length() * 0.5)
	# Primero lo lejano: al inclinarse, lo cercano lo tapa.
	cerca.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return ojo.distance_squared_to(a.p) > ojo.distance_squared_to(b.p))
	for o: Dictionary in cerca:
		if r.has_point(o.p):
			_objeto(o)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _objeto(o: Dictionary) -> void:
	var tipo: String = o.tipo
	var t: Vector2 = o.t
	if tipo == "grieta":
		if o.vivo:
			# Suelo quemado alrededor: el verde resalta también sobre concreto claro.
			_imagen(Datos.arte("luz"), o.p, o.g, t * 1.55, Color(0, 0, 0, 0.92))
		# Respira: es carne; su brillo va aparte, en brillos.gd.
		_imagen(Datos.arte("grieta" if o.vivo else "grieta_sellada"), o.p, o.g, t * (1.0 + 0.016 * sin(_tiempo * 1.9)) if o.vivo else t, Color(0.52, 0.55, 0.47) if o.vivo else Color.WHITE)
		return
	if not o.vivo:
		_resto(o)
		return
	if tipo.begins_with("muro"):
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
	if tipo == "columna":
		# La base queda en el suelo; el acero sube hasta la cercha del techo.
		_imagen(dibujo, o.p, o.g, t)
		_costados(o.p, o.g, o.m, o.k, clase.pared)
		return
	if clase.has("tronco"):
		# La copa va en la capa de arriba; aquí queda la sombra del ramaje.
		_imagen(dibujo, o.p + Vector2(26, 34), o.g, t * 0.96, Color(0, 0, 0, 0.42))
		return
	if o.k > 0.0:
		var cae: float = 5.0 + clase.h * 0.13
		_imagen(dibujo, o.p + Vector2(cae * 0.8, cae), o.g, t * 1.02, Color(0, 0, 0, 0.48))
	if clase.has("pared"):
		_costados(o.p, o.g, o.m, o.k, clase.pared)
	draw_set_transform(inclinado(o.p, o.k), o.g, Vector2.ONE * (1.0 + o.k))
	draw_texture_rect(dibujo, Rect2(-t * 0.5, t), false)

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

func _resto(o: Dictionary) -> void:
	var t: Vector2 = o.t
	match o.tipo:
		"cabina":
			_imagen(Datos.arte("isla_rota"), o.p + Vector2(0, -7).rotated(o.g), o.g, Vector2(330.0, 106.0))
		"barrera":
			_imagen(Datos.arte("barrera_rota"), o.p, o.g, Vector2(1.0, 0.257) * t.x)
		"muro_roto", "garita":
			_imagen(Datos.arte("derrumbe"), o.p, o.g + (0.0 if o.tipo == "muro_roto" else 0.6), Vector2(1.0, 0.79) * (330.0 if o.tipo == "muro_roto" else t.x * 1.5))
		"torre":
			_imagen(Datos.arte("torre"), o.p + Vector2(30, 20), o.g + 0.5, t * Vector2(1.25, 0.7), Color(0.30, 0.29, 0.28))
		"copa_0", "copa_1", "copa_2", "copa_3":
			_imagen(Datos.arte("tocon"), o.p, o.g, Vector2(84, 73))
			_imagen(Datos.arte("tronco"), o.p + Vector2(70, 20).rotated(o.g), o.g, Vector2(150, 68))
		"barriles", "llantas", "sacos", "tronco", "bolardos":
			_imagen(Datos.arte(o.arte), o.p, o.g, t * Vector2(1.12, 0.85), Color(0.26, 0.24, 0.23, 0.85))
		_:
			_imagen(Datos.arte(o.arte), o.p, o.g, t * Vector2(1.02, 0.93), Color(0.16, 0.15, 0.15))

# Capa alta: copas de árboles y techos que se abren cuando pasas por debajo.
func dibujar_techos() -> void:
	var r := vista.grow(320.0)
	for o: Dictionary in cercanos(r.get_center(), r.size.length() * 0.5):
		if o.vivo and es(o, "tronco") and r.has_point(o.p):
			techos.draw_set_transform(inclinado(o.p, o.k), o.g, Vector2.ONE * (1.0 + o.k))
			techos.draw_texture_rect(Datos.arte(o.arte), Rect2(-o.t * 0.5, o.t), false, Color(1, 1, 1, 0.92))
	techos.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
