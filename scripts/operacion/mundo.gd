# Autopista Norte: suelo, muros, objetos y choques.
extends Node2D

const VIA := 340.0
const MURO := 300.0
# Lo bastante alto para tapar la vista.
const TAPAN := ["muro", "muro_roto", "contenedor", "cisterna"]
var datos: Dictionary
var largo := 1.0
var y0 := 0.0
var y1 := 0.0
var centro := 0.0
var patios: Array[Dictionary] = []
var objetos: Array[Dictionary] = []
var marcas: Array[Dictionary] = []
var bocas: Array[Vector2] = []
var nidos: Array[Dictionary] = []
var huellas: Array[Vector3] = []
var puertas: Array[float] = []
var vista := Rect2()
var suelo: Node2D
# Encima del terreno: losas, borde de la carretera, líneas y huellas.
var pisos: Node2D
var zona := Rect2()
var _bordes := PackedVector2Array()
var _tex := {}

func _ready() -> void:
	datos = Datos.leer("res://data/autopista_norte.json")
	largo = float(datos.largo)
	y0 = float(datos.y_min)
	y1 = float(datos.y_max)
	centro = (y0 + y1) * 0.5
	puertas = [float(datos.puerta_1), float(datos.puerta_2)]
	for p: Dictionary in datos.patios:
		patios.append(p)
	for nombre: String in ["asfalto", "tierra", "borde", "patio", "muro", "cisterna", "ambulancia", "contenedor", "generador", "grieta", "puesto_control", "crater", "muro_roto", "escombro"]:
		_tex[nombre] = Datos.arte(nombre)
	_tex["estacion"] = _tex.generador
	suelo = Node2D.new()
	suelo.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	suelo.show_behind_parent = true
	suelo.draw.connect(_dibujar_suelo)
	add_child(suelo)
	pisos = Node2D.new()
	pisos.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	pisos.show_behind_parent = true
	pisos.draw.connect(_dibujar_pisos)
	add_child(pisos)
	zona = Rect2(0.0, 700.0, largo, 4300.0)
	_poblar()
	_levantar()

# Material de suelo mojado; en calidad baja se dibuja la textura tal cual.
func mojar(luz: Texture2D) -> void:
	if Calidad.v("agua") < 1.0:
		return
	var pintura := ShaderMaterial.new()
	pintura.shader = load("res://scripts/operacion/suelo.gdshader")
	pintura.set_shader_parameter("ruido", Datos.arte("ruido"))
	pintura.set_shader_parameter("luz", luz)
	suelo.material = pintura
	pisos.material = pintura.duplicate()
	(pisos.material as ShaderMaterial).set_shader_parameter("mezcla", 0.0)

func _poner(tipo: String, donde: Vector2, giro: float, ancho: float, vida: float, solido: bool = true) -> Dictionary:
	var textura: Texture2D = _tex[tipo]
	var tamano := Vector2(ancho, ancho * textura.get_height() / textura.get_width())
	var o := {"tipo": tipo, "p": donde, "g": giro, "m": tamano * 0.5, "vida": vida, "total": vida, "solido": solido, "vivo": true}
	objetos.append(o)
	return o

func _poblar() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 1986
	for g: Array in datos.grietas:
		var grieta := _poner("grieta", Vector2(g[0], g[1]), 0.0, 460.0, 2100.0, false)
		grieta["grupo"] = int(g[2])
		for i in 7:
			marcar("escombro", grieta.p + Vector2.from_angle(azar.randf() * TAU) * azar.randf_range(150.0, 270.0), azar.randf_range(120.0, 230.0))
	for clave: String in ["puesto_1", "puesto_2"]:
		_poner("puesto_control", Vector2(datos[clave][0], datos[clave][1]), 0.0, 560.0, INF, false)
	_poner("generador", Vector2(datos.generador[0], datos.generador[1]), 0.3, 150.0, INF)
	# Muros que separan los patios: ceden ante el cañón.
	for patio in patios:
		var arriba: bool = patio.y1 <= y0 + 1.0
		var y := y0 if arriba else y1
		var x: float = patio.x0 + MURO * 0.5
		while x < patio.x1:
			# Un hueco ya abierto enseña que por ahí se pasa.
			if absf(x - (patio.x0 + MURO * 1.5)) > 10.0:
				_poner("muro_roto", Vector2(x, y), 0.0, MURO, 140.0)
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
				_poner("contenedor", donde, azar.randf_range(-0.5, 0.5), 290.0, 420.0)
	# Ambulancias de auxilio junto al generador.
	for desvio: Vector2 in [Vector2(-520, -420), Vector2(560, 380), Vector2(-300, 560)]:
		_poner("ambulancia", Vector2(datos.generador[0], datos.generador[1]) + desvio, azar.randf() * TAU, 165.0, 60.0)
	# Laterales de las puertas; el paso central se abre con el objetivo.
	for puerta in puertas:
		for y: float in [y0 + 150.0, y0 + 450.0, y1 - 450.0, y1 - 150.0]:
			_poner("muro", Vector2(puerta, y), PI / 2.0, MURO, INF)
	for e: Array in datos.estaciones:
		var estacion := _poner("estacion", Vector2(e[0], e[1]), -0.2, 150.0, INF)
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
			if suerte < 0.42:
				_poner("cisterna", donde, azar.randf_range(-0.6, 0.6) + (PI if azar.randf() < 0.5 else 0.0), 270.0, 110.0)
			elif suerte < 0.75:
				_poner("ambulancia", donde, azar.randf() * TAU, 165.0, 60.0)
			elif suerte < 0.88:
				_poner("contenedor", donde, azar.randf_range(-0.8, 0.8), 290.0, 420.0)
			else:
				marcar("crater", donde, 210.0)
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

# Pares de puntos que cortan la vista cerca de un lugar.
func tapias(desde: Vector2, radio: float) -> PackedVector2Array:
	var lista := PackedVector2Array()
	for i in range(0, _bordes.size(), 2):
		if Geometry2D.get_closest_point_to_segment(desde, _bordes[i], _bordes[i + 1]).distance_to(desde) < radio:
			lista.append(_bordes[i])
			lista.append(_bordes[i + 1])
	for i in range(_abiertas, puertas.size()):
		if absf(puertas[i] - desde.x) < radio:
			lista.append(Vector2(puertas[i], centro - 300.0))
			lista.append(Vector2(puertas[i], centro + 300.0))
	for o in objetos:
		if not o.vivo or absf(o.p.x - desde.x) > radio + 160.0 or not TAPAN.has(o.tipo):
			continue
		var eje := Vector2.from_angle(o.g)
		var ex: Vector2 = eje * o.m.x
		var ey: Vector2 = Vector2(-eje.y, eje.x) * o.m.y
		var p: Vector2 = o.p
		var esquinas: Array[Vector2] = [p - ex - ey, p + ex - ey, p + ex + ey, p - ex + ey]
		for i in 4:
			var a := esquinas[i]
			var b := esquinas[(i + 1) % 4]
			if (a - desde).cross(b - desde) > 0.0:
				lista.append(a)
				lista.append(b)
	return lista

# Plano del sector para el minimapa, a 25 unidades por punto.
const PLANO := 25.0
const TINTAS := {"contenedor": Color(0.40, 0.33, 0.26), "cisterna": Color(0.36, 0.34, 0.28), "muro": Color(0.62, 0.60, 0.53), "muro_roto": Color(0.52, 0.42, 0.32)}

func _franja_plano(imagen: Image, r: Rect2, color: Color) -> void:
	imagen.fill_rect(Rect2i(Vector2i(((r.position - zona.position) / PLANO).floor()), Vector2i((r.size / PLANO).ceil())), color)

func plano() -> Image:
	var imagen := Image.create(int(zona.size.x / PLANO), int(zona.size.y / PLANO), false, Image.FORMAT_RGB8)
	imagen.fill(Color(0.03, 0.035, 0.04))
	_franja_plano(imagen, Rect2(0.0, y0, largo, y1 - y0), Color(0.17, 0.165, 0.14))
	for patio in patios:
		_franja_plano(imagen, Rect2(patio.x0, patio.y0, patio.x1 - patio.x0, patio.y1 - patio.y0), Color(0.23, 0.225, 0.21))
	_franja_plano(imagen, Rect2(0.0, centro - VIA, largo, VIA * 2.0), Color(0.29, 0.295, 0.30))
	for i in range(0, _bordes.size(), 2):
		var a := _bordes[i]
		var b := _bordes[i + 1]
		_franja_plano(imagen, Rect2(minf(a.x, b.x), minf(a.y, b.y), maxf(absf(a.x - b.x), PLANO * 1.5), maxf(absf(a.y - b.y), PLANO * 1.5)), TINTAS.muro)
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

func en_asfalto(p: Vector2) -> bool:
	return absf(p.y - centro) < VIA or p.y < y0 or p.y > y1

func marcar(tipo: String, donde: Vector2, ancho: float) -> void:
	if marcas.size() > 220:
		marcas.pop_front()
	marcas.append({"tipo": tipo, "p": donde, "a": ancho, "g": randf() * TAU})

func pisar(donde: Vector2, giro: float) -> void:
	if huellas.size() > 240:
		huellas.pop_front()
	huellas.append(Vector3(donde.x, donde.y, giro))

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

func ajustar(antes: Vector2, p: Vector2, radio: float, abiertas: int) -> Vector2:
	p.x = clampf(p.x, 200.0, largo - 200.0)
	if abiertas < puertas.size():
		p.x = minf(p.x, puertas[abiertas] - radio - 30.0)
	var f := franja(p.x, radio)
	if p.y < f.x or p.y > f.y:
		# Dentro de un patio, la pared lateral frena en x en lugar de expulsar.
		var previa := franja(antes.x, radio)
		if antes.y < y0 or antes.y > y1:
			p.x = antes.x
			f = previa
		p.y = clampf(p.y, f.x, f.y)
	for o in objetos:
		if not o.vivo or not o.solido or absf(o.p.x - p.x) > 260.0:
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

# Una textura de suelo cubre 640 unidades: 25 metros, como pide la hoja de estilo.
const TEJA := 640.0

func _dibujar_suelo() -> void:
	var r := vista.grow(40.0)
	var k := 1024.0 / TEJA
	suelo.draw_texture_rect_region(_tex.tierra, r, Rect2(r.position * k, r.size * k))
	var via := Rect2(r.position.x, centro - VIA, r.size.x, VIA * 2.0)
	suelo.draw_texture_rect_region(_tex.asfalto, via, Rect2(via.position * k, via.size * k))

func _dibujar_pisos() -> void:
	var r := vista.grow(40.0)
	var k := 1024.0 / 625.0
	for patio in patios:
		var zona_patio := Rect2(patio.x0, patio.y0, patio.x1 - patio.x0, patio.y1 - patio.y0).intersection(r)
		if zona_patio.has_area():
			pisos.draw_texture_rect_region(_tex.patio, zona_patio, Rect2(zona_patio.position * k, zona_patio.size * k))
	# Borde roto del asfalto; una pieza sí y otra no va en espejo.
	var borde: Texture2D = _tex.borde
	var ancho := float(borde.get_width())
	var alto := float(borde.get_height())
	var alto_mundo := TEJA * alto / ancho
	for i in range(floori(r.position.x / TEJA), floori(r.end.x / TEJA) + 1):
		var lado := -1.0 if i & 1 else 1.0
		pisos.draw_texture_rect_region(borde, Rect2(i * TEJA, centro + VIA - alto_mundo * 0.47, TEJA, alto_mundo), Rect2(0, 0, ancho * lado, alto))
		pisos.draw_texture_rect_region(borde, Rect2((i + 0.5) * TEJA, centro - VIA - alto_mundo * 0.53, TEJA, alto_mundo), Rect2(0, 0, ancho * lado, -alto))
	var x := floorf(r.position.x / 190.0) * 190.0 - 320.0
	while x < r.end.x:
		pisos.draw_rect(Rect2(x, centro - 4.0, 92.0, 7.0), Color(0.62, 0.52, 0.27, 0.42))
		x += 190.0
	_dibujar_huellas()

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

func _muro(donde: Vector2, giro: float) -> void:
	var tamano := Vector2(MURO + 6.0, MURO * 0.18)
	_imagen(_tex.muro, donde + Vector2(5, 8), giro, tamano, Color(0, 0, 0, 0.5))
	_imagen(_tex.muro, donde, giro, tamano)

func dibujar(abiertas: int, tiempo: float) -> void:
	_abiertas = abiertas
	_tiempo = tiempo
	if suelo.material != null:
		for piso: Node2D in [suelo, pisos]:
			(piso.material as ShaderMaterial).set_shader_parameter("tiempo", tiempo)
	pisos.queue_redraw()
	suelo.queue_redraw()
	queue_redraw()

var _abiertas := 0
var _tiempo := 0.0

func _draw() -> void:
	var r := vista.grow(320.0)
	for m in marcas:
		if r.has_point(m.p):
			_imagen(_tex[m.tipo], m.p, m.g, Vector2.ONE * float(m.a))
	# Perímetro del Corredor.
	var x := floorf(r.position.x / MURO) * MURO
	while x < r.end.x:
		var medio := x + MURO * 0.5
		var patio := _patio_en(medio, 0.0)
		var es_arriba: bool = not patio.is_empty() and patio.y1 <= y0 + 1.0
		if patio.is_empty() or not es_arriba:
			_muro(Vector2(medio, y0), 0.0)
		if patio.is_empty() or es_arriba:
			_muro(Vector2(medio, y1), 0.0)
		if not patio.is_empty():
			_muro(Vector2(medio, patio.y0 if es_arriba else patio.y1), 0.0)
		x += MURO
	for b in bocas:
		if r.has_point(b):
			# Muro reventado desde fuera: oscuridad y cascotes.
			draw_set_transform(b + Vector2(0, -30.0 if b.y < centro else 30.0), 0.0, Vector2(1.0, 0.42))
			draw_circle(Vector2.ZERO, 105.0, Color(0.015, 0.02, 0.02))
			_imagen(_tex.escombro, b, b.x, Vector2(250, 170))
	for patio in patios:
		for lado: float in [patio.x0, patio.x1]:
			if absf(lado - r.get_center().x) < r.size.x * 0.5:
				var y: float = patio.y0 + MURO * 0.5
				while y < patio.y1:
					_muro(Vector2(lado, y), PI / 2.0)
					y += MURO
	for i in range(_abiertas, puertas.size()):
		if absf(puertas[i] - r.get_center().x) < r.size.x * 0.5:
			for y: float in [centro - 150.0, centro + 150.0]:
				_muro(Vector2(puertas[i], y), PI / 2.0)
	for o in objetos:
		if not r.has_point(o.p):
			continue
		var tamano: Vector2 = o.m * 2.0
		if o.tipo == "grieta":
			if o.vivo:
				# Respira: es carne, no luz.
				_imagen(_tex.grieta, o.p, 0.0, tamano * (1.0 + 0.018 * sin(_tiempo * 1.9)))
			else:
				_imagen(_tex.grieta, o.p, 0.0, tamano * 0.94, Color(0.22, 0.19, 0.18, 0.9))
				_imagen(_tex.escombro, o.p + Vector2(-60, 5), 0.7, Vector2(270, 180))
				_imagen(_tex.escombro, o.p + Vector2(75, -10), 2.4, Vector2(290, 190))
			continue
		if o.vivo:
			_imagen(_tex[o.tipo], o.p + Vector2(7, 10), o.g, tamano, Color(0, 0, 0, 0.5))
			_imagen(_tex[o.tipo], o.p, o.g, tamano)
		elif o.tipo == "muro_roto":
			_imagen(_tex.escombro, o.p, o.p.x, Vector2(330, 190))
		elif o.tipo != "muro":
			_imagen(_tex[o.tipo], o.p, o.g, tamano, Color(0.13, 0.12, 0.12))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
