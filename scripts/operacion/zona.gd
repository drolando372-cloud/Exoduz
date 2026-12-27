# Zona abierta descrita por completo en un archivo: vías, patios, muros, edificios,
# techos y luces. Es la base del mapa grande de tres rutas.
extends "res://scripts/operacion/mundo.gd"

var vias: Array[Dictionary] = []
var losas: Array[Rect2] = []
var _focos: Array[Dictionary] = []
var _marquesinas: Array[Dictionary] = []

func _leer() -> void:
	muestra = true
	datos = Datos.leer("res://data/zona_peaje.json")
	largo = float(datos.largo)
	y0 = 0.0
	y1 = float(datos.alto)
	zona = Rect2(0.0, 0.0, largo, y1)
	inicio = _v(datos.inicio)
	centro = inicio.y
	for via: Dictionary in datos.vias:
		vias.append({"a": _v(via.a), "b": _v(via.b), "medio": float(via.medio), "linea": bool(via.linea), "cruce": via.has("cruce"), "orilla": via.get("orilla", [])})
	for r: Array in datos.patios:
		losas.append(Rect2(r[0], r[1], r[2], r[3]))
	for muro: Array in datos.muros:
		_murar(_v(muro), Vector2(muro[2], muro[3]), str(muro[4]))
	var azar := RandomNumberGenerator.new()
	azar.seed = 312
	for p: Array in datos.rojas:
		_luz_roja(_v(p))
	for g: Array in datos.grietas:
		var grieta := _poner("grieta", _v(g))
		grieta["grupo"] = int(g[2])
		_enraizar(grieta.p, azar)
	_poner("puesto_control", _v(datos.puesto_1))
	for e: Array in datos.estaciones:
		var estacion := _poner("estacion", _v(e))
		estacion["reserva"] = 0.5
	for c: Array in datos.cosas:
		_poner(c[0], Vector2(c[1], c[2]), float(c[3]))
	_sembrar()
	for a: Array in datos.adornos:
		marcar(a[0], Vector2(a[1], a[2]), float(a[3]), true, float(a[4]) if a.size() > 4 else INF)
	for b: Array in datos.bocas:
		bocas.append(_v(b))
	for n: Array in datos.nidos:
		nidos.append({"p": _v(n), "n": int(n[2]), "hecho": false})
	for m: Array in datos.marquesinas:
		_marquesinas.append({"arte": "peaje", "p": _v(m), "g": float(m[2]), "t": Vector2(m[3], m[3] * 404.0 / 1400.0), "k": 0.075, "alfa": 1.0})
	for p: Array in datos.puentes:
		# Tramos encadenados: el dibujo se repite de arriba abajo.
		var alto: float = float(p[3]) * 1590.0 / 560.0
		var y: float = float(p[1]) + alto * 0.5
		while y - alto * 0.5 < float(p[2]):
			_marquesinas.append({"arte": "puente", "p": Vector2(p[0], y), "g": 0.0, "t": Vector2(p[3], alto), "k": 0.11, "alfa": 1.0})
			y += alto

func _v(lista: Array) -> Vector2:
	return Vector2(float(lista[0]), float(lista[1]))

# Cada letra es un tramo de 300: x entero, r agrietado, punto = paso abierto.
func _murar(a: Vector2, b: Vector2, traza: String) -> void:
	var largo_muro := a.distance_to(b)
	var tramos := maxi(1, roundi(largo_muro / MURO))
	var d := (b - a).normalized()
	for i in tramos:
		var letra := traza[i] if i < traza.length() else "x"
		if traza == "x" or traza == "":
			letra = "x"
		var p := a + d * (largo_muro * (i + 0.5) / tramos)
		if letra == ".":
			marcar("escombro", p + d.orthogonal() * 70.0, 170.0, true)
			continue
		_poner("muro" if letra == "x" else "muro_roto", p, d.angle())

# Vegetación muerta alrededor de los puntos marcados, siempre igual.
func _sembrar() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 77
	for punto: Array in datos.bosque:
		var p := _v(punto)
		_poner("copa_%d" % azar.randi_range(0, 3), p, azar.randf() * TAU, azar.randf_range(230.0, 320.0))
		for i in azar.randi_range(4, 8):
			var cerca := p + Vector2.from_angle(azar.randf() * TAU) * azar.randf_range(90.0, 330.0)
			if zona.grow(-120.0).has_point(cerca) and not en_asfalto(cerca):
				if azar.randf() < 0.12:
					_poner("tocon", cerca, azar.randf() * TAU)
				else:
					marcar("maleza_%d" % [0, 1, 2, 3, 4, 5, 7][azar.randi() % 7], cerca, azar.randf_range(80.0, 150.0), true, azar.randf_range(-0.5, 0.5))

func luces() -> Array:
	var lista := [[_v(datos.puesto_1), 820.0, Color(1.0, 0.68, 0.32), 0.46, 1.0, "puesto_1"]]
	for l: Array in datos.luces:
		lista.append([_v(l), float(l[2]), Color(1.0, 0.70, 0.36), 0.50, 0.9, "farola"])
	return lista

func llegada(clave: String) -> Vector2:
	return _v(datos[clave])

func alcance_puesto() -> float:
	return 330.0

func _plano_base(imagen: Image) -> void:
	_franja_plano(imagen, zona, CAMPO)
	for r in losas:
		_franja_plano(imagen, r, LOSA)
	for via in vias:
		_via_plano(imagen, _cinta(via), via.linea)

func _cinta(via: Dictionary) -> Rect2:
	var ancho := Vector2(0, via.medio) if via.a.y == via.b.y else Vector2(via.medio, 0)
	return Rect2(via.a - ancho, via.b - via.a + ancho * 2.0)

func en_asfalto(p: Vector2) -> bool:
	for via in vias:
		if _cinta(via).has_point(p):
			return true
	for r in losas:
		if r.has_point(p):
			return true
	return false

func dentro(p: Vector2) -> bool:
	return zona.grow(-46.0).has_point(p)

func _limitar(_antes: Vector2, p: Vector2, radio: float, _paso: int) -> Vector2:
	return p.clamp(zona.position + Vector2.ONE * (radio + 40.0), zona.end - Vector2.ONE * (radio + 40.0))

func _dibujar_suelo() -> void:
	_tapiz(suelo, "tierra", vista.grow(40.0).intersection(zona))
	for via in vias:
		_tapiz(suelo, "asfalto", _cinta(via).intersection(vista.grow(40.0)))

func _dibujar_pisos() -> void:
	var r := vista.grow(40.0)
	for via in vias:
		var cinta := _cinta(via)
		var visible_aqui := cinta.grow(140.0).intersection(r)
		if not visible_aqui.has_area():
			continue
		var escala := 1.0 if via.medio > 300.0 else 0.62
		if via.cruce:
			# Un ramal tapa el borde roto de la vía que cruza.
			_tapiz(pisos, "asfalto", cinta.grow_individual(-50.0, 0.0, -50.0, 0.0).intersection(r))
		if via.a.y == via.b.y:
			var x0 := maxf(via.a.x, r.position.x)
			var x1 := minf(via.b.x, r.end.x)
			_orilla(Vector2(x0, cinta.position.y), Vector2(x1, cinta.position.y), -1.0, escala)
			_orilla(Vector2(x0, cinta.end.y), Vector2(x1, cinta.end.y), 1.0, escala)
			if via.linea:
				_linea(x0, x1, via.a.y)
		else:
			var arriba := maxf(via.orilla[0], r.position.y)
			var abajo := minf(via.orilla[1], r.end.y)
			_orilla(Vector2(cinta.position.x, arriba), Vector2(cinta.position.x, abajo), -1.0, escala)
			_orilla(Vector2(cinta.end.x, arriba), Vector2(cinta.end.x, abajo), 1.0, escala)
	for losa in losas:
		_tapiz(pisos, "patio", losa.intersection(r))
	_dibujar_huellas()

func _dibujar_limites(_r: Rect2) -> void:
	# Sombra en el suelo de lo que pasa por arriba.
	for m in _marquesinas:
		if vista.grow(m.t.length() * 0.5).has_point(m.p):
			_imagen(Datos.arte(m.arte), m.p + Vector2(46, 62), m.g, m.t, Color(0, 0, 0, 0.46 * lerpf(0.35, 1.0, m.alfa)))
			if m.arte == "peaje" and m.alfa < 0.98:
				_imagen(Datos.arte("esqueleto"), m.p + Vector2(46, 62), m.g, m.t, Color(0, 0, 0, 0.55 * (1.0 - m.alfa)))
	for b in bocas:
		if vista.grow(300.0).has_point(b):
			# El muro de alrededor corre a 40 unidades del borde.
			if minf(b.x, largo - b.x) < minf(b.y, y1 - b.y):
				_boca(Vector2(40.0 if b.x < largo * 0.5 else largo - 40.0, b.y), Vector2(1.0 if b.x < largo * 0.5 else -1.0, 0))
			else:
				_boca(Vector2(b.x, 40.0 if b.y < y1 * 0.5 else y1 - 40.0), Vector2(0, 1.0 if b.y < y1 * 0.5 else -1.0))

func dibujar_techos() -> void:
	super()
	for m in _marquesinas:
		if not vista.grow(m.t.length() * 0.5 + 200.0).has_point(m.p):
			continue
		var local: Vector2 = (quien - m.p).rotated(-m.g).abs()
		var debajo: bool = local.x < m.t.x * 0.5 + 60.0 and local.y < m.t.y * 0.5 + 60.0
		# Al pasar por debajo, el techo deja ver su esqueleto de acero.
		var cercha: bool = m.arte == "peaje"
		m.alfa = move_toward(m.alfa, (0.0 if cercha else 0.16) if debajo else 1.0, 0.045)
		techos.draw_set_transform(inclinado(m.p, m.k), m.g, Vector2.ONE * (1.0 + m.k))
		techos.draw_texture_rect(Datos.arte(m.arte), Rect2(-m.t * 0.5, m.t), false, Color(1, 1, 1, m.alfa))
		if cercha and m.alfa < 0.98:
			techos.draw_texture_rect(Datos.arte("esqueleto"), Rect2(-m.t * 0.5, m.t), false, Color(1, 1, 1, 0.85 * (1.0 - m.alfa)))
	techos.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
