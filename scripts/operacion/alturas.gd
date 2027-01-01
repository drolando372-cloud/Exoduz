# Lo que queda por encima del tanque: farolas, cables, redes, copas, un viaducto y techos. Cada
# cosa tiene un pie en el suelo y una parte alta que se corre con la cámara más deprisa que él,
# echa su sombra sobre lo que pasa por debajo y se aclara cuando el que pasa eres tú.
extends Node2D

# Cuánto se corre cada unidad de altura. Una torre de 8 metros en el borde se aparta 2.
const CORRE := 0.00095
# La cámara mira un poco desde el sur: lo alto se recuesta hacia el norte y siempre se le ve la
# fachada, también cuando está en el centro de la pantalla.
const RECUESTA := 0.20
const METRO := 25.6
const PORTON := 210.0
const ESQUINAS := [Vector2(-0.48, -0.42), Vector2(0.48, -0.42), Vector2(0.48, 0.42), Vector2(-0.48, 0.42)]
const LUZ := Color(1.0, 0.86, 0.60)
var op: Node
var farolas: Array[Dictionary] = []
var postes: Array[Dictionary] = []
var cables: Array[Dictionary] = []
var redes: Array[Dictionary] = []
var copas: Array[Dictionary] = []
var torres: Array[Dictionary] = []
var portones: Array[Dictionary] = []
var cajas: Array[Dictionary] = []
var viaductos: Array[Dictionary] = []
# Muros gruesos de piedra {r, h}, el portón de acero y quién vigila desde arriba {p, h, quien, g, pose}.
var murallas: Array[Dictionary] = []
var acero := {}
var vigias: Array[Dictionary] = []
# Suelo de lo que se ve al levantar un techo; va debajo de los vehículos.
var _suelos: Node2D
var _sombras: Node2D
var _losas: Node2D
var _cae := Vector2.ZERO
var _ojo := Vector2.ZERO
var _yo := Vector2.ZERO

func preparar(lienzo: Node) -> void:
	_suelos = Node2D.new()
	_suelos.draw.connect(_dibujar_suelos)
	lienzo.add_child(_suelos)
	lienzo.move_child(_suelos, op.mundo.get_index() + 1)
	_sombras = Node2D.new()
	_sombras.draw.connect(_dibujar_sombras)
	lienzo.add_child(_sombras)
	lienzo.move_child(_sombras, op.mundo.techos.get_index() + 1)
	lienzo.add_child(self)
	lienzo.move_child(self, _sombras.get_index() + 1)
	_losas = Node2D.new()
	_losas.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_losas.draw.connect(_dibujar_viaductos)
	add_child(_losas)
	draw.connect(_dibujar)

# --- Poner cosas ---

func farola(p: Vector2, hacia: float, con_luz: bool = true) -> void:
	var f := {"p": p, "d": Vector2.from_angle(hacia), "h": 205.0, "a": 1.0, "foco": {}}
	if con_luz:
		op.atmosfera._foco(p + f.d * 118.0, 430.0, LUZ, 0.0, 0.9, "farola")
		f.foco = op.atmosfera.focos[-1]
		f.foco.hecha = true
	_solido(p, 0.0, Vector2(18, 18))
	farolas.append(f)

func poste(p: Vector2, giro: float) -> int:
	_solido(p, 0.0, Vector2(18, 18))
	postes.append({"p": p, "g": giro, "h": 235.0})
	return postes.size() - 1

func cable(a: int, b: int) -> void:
	cables.append({"a": postes[a], "b": postes[b]})

func red(p: Vector2, ancho: float, giro: float) -> void:
	var dibujo := Datos.arte("alto_red")
	redes.append({"p": p, "g": giro, "t": Vector2(ancho, ancho * dibujo.get_height() / dibujo.get_width()), "h": 105.0, "a": 1.0})

# Un árbol del mapa deja de dibujarse en el suelo: su copa pasa aquí mientras siga en pie.
func copa(o: Dictionary, cual: String, ancho: float, alto: float) -> void:
	o["dentro"] = true
	var dibujo := Datos.arte(cual)
	copas.append({"o": o, "arte": cual, "p": o.p, "g": o.g, "t": Vector2(ancho, ancho * dibujo.get_height() / dibujo.get_width()), "h": alto, "a": 1.0, "hoja": cual == "alto_copa_mezquite"})

const COPAS := {"fi_josue_alto": "alto_copa_josue", "fi_josue_joven": "alto_copa_josue", "fi_josue_seco": "alto_copa_seca"}
# Edificios que no son un rectángulo: su bulto se levanta repitiendo la silueta.
const RAROS := ["fi_edificio_esquina", "fi_enfermeria", "fi_alcaldia", "fi_casa_patio_techos", "fi_hotel_falso", "fi_ruina"]
# Tienen tamaño de caseta pero no son edificios: se quedan en el suelo con su sombra.
const BAJOS := ["fi_garita", "fi_camion_lona", "fi_camion_cisterna", "fi_autobus_entero"]
# Qué parte de abajo del dibujo es fachada y no techo.
const FACHADAS := {"fi_hangar": 0.075, "fi_barracon": 0.115, "fi_barracon_roto": 0.09, "fi_comedor": 0.075, "fi_casa_1": 0.06, "fi_casa_2": 0.17, "fi_tienda_falsa": 0.17, "fi_cochera": 0.10, "fi_lavanderia": 0.10, "fi_taller_autos": 0.10}
var moles: Array[Dictionary] = []

# Todo el mapa cobra altura: cada árbol su copa y cada edificio sus paredes y su techo.
func levantar_mapa() -> void:
	op.mundo.alturas = self
	for o: Dictionary in op.mundo.objetos:
		if o.has("dentro") or not o.has("arte"):
			continue
		if COPAS.has(o.tipo):
			var ancho: float = float(o.t.x) * (1.55 if o.tipo != "fi_josue_joven" else 1.45)
			var cual: String = COPAS[o.tipo]
			if o.tipo == "fi_josue_alto" and int(o.p.x * 0.31 + o.p.y * 0.17) % 3 != 0:
				cual = "alto_copa_mezquite"
			copa(o, cual, ancho, ancho * randf_range(0.60, 0.72))
			continue
		var clase: Dictionary = op.mundo.CLASES[o.tipo]
		if clase.has("planta") and clase.has("tapa") and float(clase.h) >= 60.0 and not clase.has("llano") and absf(wrapf(o.g, -PI, PI)) < 0.02 and not o.tipo in BAJOS:
			o["dentro"] = true
			var techo: String = "fi_casa_patio_techos" if o.tipo == "fi_casa_patio" else o.arte
			var raro: bool = o.tipo in RAROS or techo in RAROS
			if raro:
				_contorno(techo)
			moles.append({"o": o, "p": o.p, "t": o.t, "h": minf(float(clase.h), 230.0), "raro": raro, "techo": techo, "f": float(FACHADAS.get(o.tipo, 0.0))})

var _reparte := 0.0
var _cerca_copas: Array[Dictionary] = []
var _cerca_moles: Array[Dictionary] = []
var _cerca_farolas: Array[Dictionary] = []
var _cerca_postes: Array[Dictionary] = []
var _cerca_cables: Array[Dictionary] = []
var _cerca_redes: Array[Dictionary] = []
var _cerca_portones: Array[Dictionary] = []
var _cerca_cajas: Array[Dictionary] = []
var _cerca_murallas: Array[Dictionary] = []

# Solo se trabaja con lo que rodea a la vista: el mapa tiene cientos.
func _escoger(delta: float) -> void:
	_reparte -= delta
	if _reparte > 0.0:
		return
	_reparte = 0.25
	var r: Rect2 = op.vista.grow(620.0)
	_cerca_copas = copas.filter(func(c: Dictionary) -> bool: return c.o.vivo and r.has_point(c.p))
	_cerca_moles = moles.filter(func(c: Dictionary) -> bool: return c.o.vivo and r.has_point(c.p))
	_cerca_moles.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.p.y < b.p.y)
	var r_chico: Rect2 = op.vista.grow(460.0)
	_cerca_farolas = farolas.filter(func(f: Dictionary) -> bool: return r_chico.has_point(f.p))
	_cerca_postes = postes.filter(func(o: Dictionary) -> bool: return r_chico.has_point(o.p))
	_cerca_cables = cables.filter(func(c: Dictionary) -> bool: return r.has_point((c.a.p + c.b.p) * 0.5) or r_chico.has_point(c.a.p) or r_chico.has_point(c.b.p))
	_cerca_redes = redes.filter(func(x: Dictionary) -> bool: return r.has_point(x.p))
	_cerca_portones = portones.filter(func(x: Dictionary) -> bool: return r.has_point(x.p))
	_cerca_cajas = cajas.filter(func(x: Dictionary) -> bool: return r.grow(float(x.t.x) * 0.6).has_point(x.p))
	_cerca_murallas = murallas.filter(func(c: Dictionary) -> bool: return r_chico.has_point((c.r as Rect2).get_center()))

# Cubierta sobre la vía, en cuatro patas: se cruza por el lado corto del dibujo.
func porton(p: Vector2, ancho: float, giro: float) -> void:
	var dibujo := Datos.arte("alto_porton")
	var t := Vector2(ancho, ancho * dibujo.get_height() / dibujo.get_width())
	portones.append({"p": p, "g": giro, "t": t, "h": 140.0, "a": 1.0})
	for q in ESQUINAS:
		_solido(p + (t * q).rotated(giro), 0.0, Vector2(16, 16))

func torre_agua(p: Vector2, ancho: float) -> void:
	torres.append({"p": p, "w": ancho, "h": 270.0, "a": 1.0})
	for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_solido(p + q * ancho * 0.36, 0.0, Vector2(20, 20))

# Edificio con el techo aparte. `zona` es lo techado, en el dibujo del suelo; `abre`, si se entra.
func caja(arte: String, p: Vector2, ancho: float, zona: Rect2, alto: float, techo: String, frente: Rect2, abre: bool) -> void:
	var dibujo := Datos.arte(arte)
	var k := ancho / dibujo.get_width()
	var t := Vector2(dibujo.get_size()) * k
	var r := Rect2(p - t * 0.5 + zona.position * k, zona.size * k)
	cajas.append({"arte": arte, "p": p, "t": t, "zona": zona, "r": r, "h": alto, "techo": techo, "frente": frente, "abre": abre, "a": 1.0})
	if abre:
		# Atrás hay un portón: el taller se cruza de lado a lado.
		var lado: float = (r.size.x - PORTON) * 0.5
		for x: float in [r.position.x + lado * 0.5, r.end.x - lado * 0.5]:
			_solido(Vector2(x, r.position.y + 8.0), 0.0, Vector2(lado, 16.0))
		for x: float in [r.position.x + 8.0, r.end.x - 8.0]:
			_solido(Vector2(x, r.get_center().y), 0.0, Vector2(16.0, r.size.y))
	else:
		_solido(r.get_center(), 0.0, r.size)

# De norte a sur, sobre la vía. Sube por una rampa maciza y baja por la otra.
func viaducto(x: float, y0: float, y1: float, ancho: float, rampa: float, alto: float) -> void:
	viaductos.append({"x": x, "y0": y0, "y1": y1, "w": ancho, "rampa": rampa, "h": alto, "a": 1.0})
	for y: float in [y0 + rampa * 0.5, y1 - rampa * 0.5]:
		_solido(Vector2(x, y), 0.0, Vector2(ancho, rampa))

# Muralla de `a` a `b`, recta. Se dibuja por tramos: la vista solo cubre uno o dos.
func muralla(a: Vector2, b: Vector2, grueso: float, alto: float, firme: bool = true) -> void:
	var largo := a.distance_to(b)
	var n := maxi(1, roundi(largo / 218.0))
	var d := (b - a) / n
	for i in n:
		var p := a + d * (i + 0.5)
		var t := Vector2(maxf(absf(d.x), grueso), maxf(absf(d.y), grueso))
		murallas.append({"r": Rect2(p - t * 0.5, t), "h": alto})
		if firme:
			_solido(p, 0.0, t)

# Dos hojas entre `a` y `b`: abre va de 0 a 1 y cae, de 0 (en pie) a 1 (en el suelo).
func porton_acero(a: Vector2, b: Vector2, alto: float) -> void:
	acero = {"a": a, "b": b, "h": alto, "abre": 0.0, "cae": 0.0, "golpe": 0.0, "tope": {}}
	cerrar_porton()

func cerrar_porton() -> void:
	_solido((acero.a + acero.b) * 0.5, 0.0, Vector2(acero.a.distance_to(acero.b), 46.0))
	acero.tope = op.mundo.objetos[-1]

func abrir_porton() -> void:
	if not acero.tope.is_empty():
		op.guia.abrir(acero.tope)
		quitar(acero.tope, false)
		acero.tope = {}

# Una pieza del mapa que esta historia no tiene, o que ahora se dibuja de otra manera.
func quitar(o: Dictionary, busca: bool = true) -> void:
	if not o.vivo or not o.solido:
		o["dentro"] = true
		return
	if busca and op.mundo.frena(o):
		op.guia.abrir(o)
	# Lo que puso `_solido` cierra el plano de la horda aunque no tape la vista.
	if op.mundo.corta_paso(o) or o.tipo == "bulto":
		op.mundo.rutas.pintar(op.mundo, o, -1)
		op.mundo.rutas_anchas.pintar(op.mundo, o, -1)
	o.solido = false
	o["dentro"] = true

func _solido(p: Vector2, giro: float, tamano: Vector2) -> void:
	var antes: int = op.mundo.objetos.size()
	op.mundo._bulto(p, giro, tamano)
	var o: Dictionary = op.mundo.objetos[antes]
	op.mundo._archivar(o)
	# Lo largo se busca en una lista ya repartida por zonas: hay que rehacerla.
	op.mundo._largos_de.clear()
	op.mundo.rutas.pintar(op.mundo, o, 1)
	op.mundo.rutas_anchas.pintar(op.mundo, o, 1)
	op.guia.cerrar(o)

# --- Cada cuadro ---

func avanzar(delta: float) -> void:
	_ojo = op.mundo.ojo
	_yo = op.tanque.position
	# De noche alumbra la luna: sombra más corta y floja.
	_cae = Trazo.sol if Trazo.sol != Vector2.ZERO else Vector2(0.22, 0.30)
	var paso := delta * 3.2
	_escoger(delta)
	for r in _cerca_redes:
		var q: Vector2 = (_yo - r.p).rotated(-r.g).abs()
		r.a = move_toward(r.a, 0.42 if q.x < r.t.x * 0.5 + 20.0 and q.y < r.t.y * 0.5 + 20.0 else 1.0, paso)
	for r in _cerca_portones:
		var q: Vector2 = (_yo - r.p).rotated(-r.g).abs()
		r.a = move_toward(r.a, 0.40 if q.x < r.t.x * 0.5 and q.y < r.t.y * 0.5 + 60.0 else 1.0, paso)
	for c in _cerca_copas:
		c.a = move_toward(c.a, 0.45 if _yo.distance_to(_alto(c.p, c.h)) < c.t.x * 0.42 + 30.0 else 1.0, paso)
	for t in torres:
		t.a = move_toward(t.a, 0.32 if _yo.distance_to(_alto(t.p, t.h)) < t.w * 0.5 + 30.0 else 1.0, paso)
	for f in _cerca_farolas:
		var punta: Vector2 = _alto(f.p, f.h)
		f.a = move_toward(f.a, 0.62 if Geometry2D.get_closest_point_to_segment(_yo, punta, punta + f.d * 150.0).distance_to(_yo) < 66.0 else 1.0, paso)
		if not f.foco.is_empty():
			f.foco.base = 0.72
	for c in _cerca_cajas:
		if c.abre:
			c.a = move_toward(c.a, 0.0 if (c.r as Rect2).grow(float(c.get("asoma", 18.0))).has_point(_yo) else 1.0, paso)
	for u in vigias:
		if u.has("arma"):
			u.arma = maxf(0.0, u.arma - delta)
	if not acero.is_empty():
		acero.golpe = maxf(0.0, acero.golpe - delta * 3.4)
	for v in viaductos:
		var bajo: bool = absf(_yo.x - v.x) < v.w * 0.5 + 95.0 and _yo.y > v.y0 and _yo.y < v.y1
		v.a = move_toward(v.a, 0.34 if bajo else 1.0, paso)
	for capa: Node2D in [_suelos, _sombras, _losas, self]:
		capa.queue_redraw()

func _alto(p: Vector2, h: float) -> Vector2:
	return _ojo + (p - _ojo) * (1.0 + h * CORRE) - Vector2(0, h * RECUESTA)

func techo_en(p: Vector2, h: float) -> Vector2:
	return _alto(p, h)

func techo_crece(h: float) -> float:
	return 1.0 + h * CORRE

func _se_ve(p: Vector2, r: float) -> bool:
	return op.vista.grow(r + 260.0).has_point(p)

func _lamina(l: Node2D, dibujo: Texture2D, p: Vector2, giro: float, t: Vector2, color: Color) -> void:
	l.draw_set_transform(p, giro, Vector2.ONE)
	l.draw_texture_rect(dibujo, Rect2(-t * 0.5, t), false, color)

# Un palo del suelo a su punta: más ancho arriba, porque está más cerca.
func _palo(p: Vector2, h: float, grueso: float, color: Color, desde: float = 0.0) -> void:
	var a := _alto(p, desde)
	var b := _alto(p, h)
	var n := (b - a).normalized().orthogonal() * grueso * 0.5
	if b.distance_to(a) < 1.0:
		return
	draw_primitive(PackedVector2Array([a - n, a + n, b + n * 1.15, b - n * 1.15]), PackedColorArray([color.darkened(0.55), color.darkened(0.35), color.lightened(0.10), color.darkened(0.12)]), PackedVector2Array())

# --- Sombras: por encima de los vehículos, para que también caigan sobre el tuyo ---

func _dibujar_sombras() -> void:
	var l := _sombras
	var tinta := Color(0.045, 0.035, 0.06, 0.52 * Trazo.fuerza)
	if Trazo.fuerza < 0.04:
		return
	for f in _cerca_farolas:
		if _se_ve(f.p, 300.0):
			var q: Vector2 = f.p + _cae * f.h
			l.draw_line(f.p, q, tinta, 8.0)
			l.draw_line(q, q + f.d * 118.0, tinta, 6.0)
			l.draw_line(q + f.d * 108.0, q + f.d * 150.0, tinta, 19.0)
	for o in _cerca_postes:
		if _se_ve(o.p, 300.0):
			var q: Vector2 = o.p + _cae * o.h
			var brazo := Vector2.from_angle(o.g) * 38.0
			l.draw_line(o.p, q, tinta, 10.0)
			l.draw_line(q - brazo, q + brazo, tinta, 7.0)
	for c in _cerca_cables:
		if not _se_ve((c.a.p + c.b.p) * 0.5, c.a.p.distance_to(c.b.p) * 0.5):
			continue
		for j in [-1.0, 0.0, 1.0]:
			var antes := Vector2.INF
			for i in 13:
				var u := i / 12.0
				var h := 230.0 - 150.0 * u * (1.0 - u)
				var q: Vector2 = c.a.p.lerp(c.b.p, u) + Vector2.from_angle(lerp_angle(c.a.g, c.b.g, u)) * 34.0 * j + _cae * h
				if i > 0:
					l.draw_line(antes, q, Color(tinta, tinta.a * 0.62), 3.2)
				antes = q
	for r in _cerca_redes:
		if _se_ve(r.p, r.t.x):
			_lamina(l, Datos.arte("alto_red"), r.p + _cae * r.h, r.g, r.t, Color(tinta, tinta.a * 1.25))
	for r in _cerca_portones:
		if _se_ve(r.p, r.t.x):
			l.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			for q in ESQUINAS:
				var pie: Vector2 = r.p + (r.t * q).rotated(r.g)
				l.draw_line(pie, pie + _cae * r.h, tinta, 9.0)
			_lamina(l, Datos.arte("alto_porton"), r.p + _cae * r.h, r.g, r.t, Color(tinta, tinta.a * 1.2))
	for c in _cerca_moles:
		if not c.o.vivo:
			continue
		# La silueta corrida varias veces hacia donde cae la luz; el edificio tapa el arranque.
		l.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var q: Vector2 = _cae * c.h
		var r := Rect2(c.p - Vector2(c.o.m), Vector2(c.o.m) * 2.0)
		if c.raro:
			# Todo lo que barre el contorno al caer, en una sola pieza.
			var barre := PackedVector2Array()
			for v in _contorno(c.techo):
				barre.append(c.p + v * c.t)
				barre.append(c.p + v * c.t + q)
			l.draw_colored_polygon(_sin_cierre(Geometry2D.convex_hull(barre)), tinta)
			continue
		var x: float = r.end.x if q.x > 0.0 else r.position.x
		l.draw_primitive(PackedVector2Array([Vector2(x, r.position.y), Vector2(x, r.position.y) + q, Vector2(x, r.end.y) + q, Vector2(x, r.end.y)]), PackedColorArray([tinta]), PackedVector2Array())
		l.draw_primitive(PackedVector2Array([Vector2(r.position.x, r.end.y), r.end, r.end + q, Vector2(r.position.x, r.end.y) + q]), PackedColorArray([tinta]), PackedVector2Array())
	for c in _cerca_copas:
		if c.o.vivo and _se_ve(c.p, c.t.x):
			l.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			l.draw_line(c.p, c.p + _cae * c.h * 0.8, tinta, 13.0)
			for q in [Vector2(-5, -3), Vector2(5, 2), Vector2(0, 6)]:
				_lamina(l, Datos.arte(c.arte), c.p + _cae * c.h + q, c.g + _mece(c), c.t * 1.05, Color(tinta, tinta.a * 0.40))
	l.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for c in _cerca_murallas:
		if _se_ve((c.r as Rect2).get_center(), 160.0):
			_sombra_caja(l, c.r, _cae * c.h, tinta)
	for t in torres:
		if _se_ve(t.p, t.w):
			for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				l.draw_line(t.p + q * t.w * 0.36, t.p + q * t.w * 0.30 + _cae * t.h, tinta, 9.0)
			Trazo.disco(l, t.p + _cae * t.h, t.w * 0.47, tinta)
	for c in _cerca_cajas:
		if _se_ve((c.r as Rect2).get_center(), c.t.x):
			# La sombra del edificio entero, sin repetir donde ya hay edificio.
			var r: Rect2 = c.r
			var q: Vector2 = _cae * c.h
			if q.x > 0.0:
				l.draw_primitive(PackedVector2Array([Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.position.y) + q, r.end + q, r.end]), PackedColorArray([tinta]), PackedVector2Array())
			else:
				l.draw_primitive(PackedVector2Array([r.position, r.position + q, Vector2(r.position.x, r.end.y) + q, Vector2(r.position.x, r.end.y)]), PackedColorArray([tinta]), PackedVector2Array())
			l.draw_primitive(PackedVector2Array([Vector2(r.position.x, r.end.y), r.end, r.end + q, Vector2(r.position.x, r.end.y) + q]), PackedColorArray([tinta]), PackedVector2Array())
	for v in viaductos:
		if not _se_ve(Vector2(v.x, (v.y0 + v.y1) * 0.5), (v.y1 - v.y0) * 0.5):
			continue
		var a: float = v.y0 + v.rampa
		var b: float = v.y1 - v.rampa
		var x0: float = v.x - v.w * 0.5
		var x1: float = v.x + v.w * 0.5
		var q: Vector2 = _cae * v.h
		var losa := Color(tinta, minf(0.72, tinta.a * 1.35))
		# El tablero, y a cada lado el costado de la rampa.
		l.draw_primitive(PackedVector2Array([Vector2(x0, a) + q, Vector2(x1, a) + q, Vector2(x1, b) + q, Vector2(x0, b) + q]), PackedColorArray([losa]), PackedVector2Array())
		var lado: float = x1 if q.x > 0.0 else x0
		l.draw_primitive(PackedVector2Array([Vector2(lado, v.y0), Vector2(lado, a) + q, Vector2(lado, a)]), PackedColorArray([losa]), PackedVector2Array())
		l.draw_primitive(PackedVector2Array([Vector2(lado, b), Vector2(lado, b) + q, Vector2(lado, v.y1)]), PackedColorArray([losa]), PackedVector2Array())

func _sombra_caja(l: Node2D, r: Rect2, q: Vector2, tinta: Color) -> void:
	# Con el sol justo de frente el contorno se aplasta y no se puede rellenar.
	q = Vector2(q.x if absf(q.x) > 1.0 else 1.0, q.y if absf(q.y) > 1.0 else 1.0)
	var x: float = r.end.x if q.x > 0.0 else r.position.x
	var y: float = r.end.y if q.y > 0.0 else r.position.y
	var x2: float = r.position.x if q.x > 0.0 else r.end.x
	var y2: float = r.position.y if q.y > 0.0 else r.end.y
	# Un solo contorno: así no se oscurece dos veces donde se cruzan los costados.
	l.draw_colored_polygon(PackedVector2Array([Vector2(x, y2), Vector2(x, y2) + q, Vector2(x, y) + q, Vector2(x2, y) + q, Vector2(x2, y), Vector2(x, y)]), tinta)

# --- Suelos bajo techo ---

func _dibujar_suelos() -> void:
	for c in _cerca_moles:
		if c.o.vivo and c.o.tipo == "fi_casa_patio":
			var medio := Vector2(c.o.m) * 0.96
			_suelos.draw_rect(Rect2(c.p - medio, medio * 2.0), Color(0.36, 0.33, 0.28))
	for c in _cerca_cajas:
		if not _se_ve(c.p, c.t.x * 0.6):
			continue
		_suelos.draw_texture_rect(Datos.arte(c.arte), Rect2(c.p - c.t * 0.5, c.t), false, Color(0.93, 0.92, 0.90))
		if c.abre and c.a < 1.0:
			var r: Rect2 = c.r
			var piso := Datos.arte("int_taller")
			_suelos.draw_texture_rect(piso, Rect2(r.position, Vector2(r.size.x, r.size.x * piso.get_height() / piso.get_width())), false, Color(1.12, 1.10, 1.06))
			_suelos.draw_texture_rect_region(piso, Rect2(r.get_center().x - PORTON * 0.5, r.position.y - 6.0, PORTON, 74.0), Rect2(590, 385, 170, 55), Color(1.05, 1.03, 1.0))

# --- Lo alto ---

func _mece(c: Dictionary) -> float:
	return 0.018 * sin(op.tiempo * 1.1 + c.p.x * 0.01) + 0.008 * sin(op.tiempo * 2.7 + c.p.y)

func _dibujar() -> void:
	for c in _cerca_moles:
		if c.o.vivo and _se_ve(c.p, c.t.x * 0.6):
			_mole(c)
	op.mundo.techar_casas(self)
	for c in _cerca_cajas:
		if _se_ve(c.p, c.t.x * 0.6):
			_techar(c)
	for r in _cerca_redes:
		if not _se_ve(r.p, r.t.x):
			continue
		for q in [Vector2(-0.47, -0.45), Vector2(0.47, -0.45), Vector2(0.47, 0.45), Vector2(-0.47, 0.45), Vector2(0, -0.48), Vector2(0, 0.48)]:
			_palo(r.p + (r.t * q).rotated(r.g), r.h, 6.0, Color(0.42, 0.34, 0.24))
		var k: float = 1.0 + r.h * CORRE
		_lamina(self, Datos.arte("alto_red"), _alto(r.p, r.h), r.g, r.t * k * (1.0 + 0.004 * sin(op.tiempo * 1.7)), Color(0.96, 0.92, 0.84, r.a))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for r in _cerca_portones:
		if _se_ve(r.p, r.t.x):
			for q in ESQUINAS:
				_palo(r.p + (r.t * q).rotated(r.g), r.h, 14.0, Color(0.42, 0.33, 0.27))
			_lamina(self, Datos.arte("alto_porton"), _alto(r.p, r.h), r.g, r.t * (1.0 + r.h * CORRE), Color(1, 1, 1, r.a))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for c in _cerca_copas:
		if c.o.vivo and _se_ve(c.p, c.t.x):
			_arbol(c)
	for t in torres:
		if _se_ve(t.p, t.w):
			var patas := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
			for i in 4:
				_palo(t.p + patas[i] * t.w * 0.36, t.h, 13.0, Color(0.44, 0.42, 0.39))
				var a: Vector2 = _alto(t.p + patas[i] * t.w * 0.36, 110.0)
				var b: Vector2 = _alto(t.p + patas[(i + 1) % 4] * t.w * 0.36, 110.0)
				draw_line(a, b, Color(0.30, 0.29, 0.27), 5.0)
			var k: float = 1.0 + t.h * CORRE
			var p := _alto(t.p, t.h)
			var ancho: float = t.w * k
			for i in 5:
				Trazo.disco(self, _alto(t.p, t.h - 70.0 + i * 14.0), ancho * 0.47, Color(0.33 + i * 0.03, 0.32 + i * 0.03, 0.31 + i * 0.03, t.a))
			draw_texture_rect_region(Datos.arte("edi_torre_agua"), Rect2(p - Vector2(ancho, ancho) * 0.5, Vector2(ancho, ancho)), Rect2(0, 0, 287, 287), Color(1, 1, 1, t.a))
	for o in _cerca_postes:
		if _se_ve(o.p, 200.0):
			_palo(o.p, o.h, 13.0, Color(0.40, 0.32, 0.25))
			var q := _alto(o.p, o.h)
			var cruz := Datos.arte("alto_poste_luz")
			_lamina(self, cruz, q, o.g, Vector2(92.0, 92.0 * cruz.get_height() / cruz.get_width()) * (1.0 + o.h * CORRE), Color.WHITE)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for c in _cerca_cables:
		if not _se_ve((c.a.p + c.b.p) * 0.5, c.a.p.distance_to(c.b.p) * 0.5):
			continue
		for j in [-1.0, 0.0, 1.0]:
			var antes := Vector2.INF
			for i in 13:
				var u := i / 12.0
				var h := 230.0 - 150.0 * u * (1.0 - u) + 3.0 * sin(op.tiempo * 1.3 + j)
				var q := _alto(c.a.p.lerp(c.b.p, u) + Vector2.from_angle(lerp_angle(c.a.g, c.b.g, u)) * 34.0 * j, h)
				if i > 0:
					draw_line(antes, q, Color(0.07, 0.07, 0.07, 0.92), 2.6)
				antes = q
	var dibujo := Datos.arte("alto_farola")
	for f in _cerca_farolas:
		if not _se_ve(f.p, 200.0):
			continue
		_palo(f.p, f.h, 11.0, Color(0.46, 0.48, 0.50))
		Trazo.disco(self, f.p, 13.0, Color(0.20, 0.20, 0.20))
		var k: float = (1.0 + f.h * CORRE) * 158.0 / 179.0
		var p := _alto(f.p, f.h)
		draw_set_transform(p, f.d.angle(), Vector2(k, k))
		draw_texture_rect(dibujo, Rect2(-5, -28, 179, 46), false, Color(1, 1, 1, f.a))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var prende: float = 0.0 if f.foco.is_empty() else clampf(float(f.foco.e) / 0.72, 0.0, 1.0)
		if prende > 0.03:
			var bombilla: Vector2 = p + (f.d * 142.0 - f.d.orthogonal() * -4.0) * k
			Trazo.halo(self, bombilla, 74.0, Color(1.0, 0.72, 0.34, 0.50 * prende))
			Trazo.halo(self, bombilla, 25.0, Color(1.0, 0.86, 0.56, 0.95 * prende))

	# Las bengalas bajan colgadas de su paracaídas.
	for b in op.bengalas:
		var p := _alto(b.p, 460.0 - 340.0 * clampf(b.t / b.dura, 0.0, 1.0)) + Vector2(sin(op.tiempo * 0.9 + b.p.x) * 14.0, 0)
		if b.t > 0.4 and op.vista.grow(150.0).has_point(p):
			_lamina(self, Datos.arte("alto_paracaidas"), p, 0.16 * sin(op.tiempo * 0.7 + b.p.y), Vector2(120, 118), Color(1.0, 0.95, 0.86))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			Trazo.halo(self, p + Vector2(0, 26), 60.0, Color(1.0, 0.80, 0.45, 0.85))

const GAJOS := 14
const ANILLOS := [0.0, 0.30, 0.66, 1.06]

# Un solo tronco que sale del suelo y se abre arriba. La copa no es una lámina plana: donde nace
# del tronco queda más baja y las puntas, más altas; una copa cerrada es al revés, una cúpula.
func _arbol(c: Dictionary) -> void:
	var horca: float = c.h * (0.74 if c.hoja else 0.46)
	var ancho: float = clampf(c.t.x * 0.10, 14.0, 28.0)
	_lamina(self, Datos.arte("arbol_pie"), c.p, c.g, Vector2.ONE * ancho * 2.5, Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# El tronco, estirado del pie a donde se abre: más ancho arriba, que está más cerca.
	var b := _alto(c.p, horca)
	var d: Vector2 = b - c.p
	if d.length() > 2.0:
		var n := d.normalized().orthogonal() * 0.5
		draw_colored_polygon(PackedVector2Array([b - n * ancho * 1.12, b + n * ancho * 1.12, c.p + n * ancho, c.p - n * ancho]), Color(0.96, 0.92, 0.88), PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]), Datos.arte("arbol_tronco"))
	if c.hoja:
		# El follaje de adentro, en sombra, cierra los huecos por donde se vería el suelo.
		_copa(c, 0.60, 0.72, 0.80, 0.9, Color(0.40, 0.39, 0.35, c.a))
		_copa(c, 1.0, 1.0, 0.74, 0.0, Color(1.0, 0.98, 0.94, c.a))
	else:
		_copa(c, 1.0, 0.46, 1.0, 0.0, Color(1.0, 0.98, 0.94, c.a))

func _copa(c: Dictionary, talla: float, dentro: float, fuera: float, gira: float, color: Color) -> void:
	var puntos := PackedVector2Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var giro: float = c.g + gira + _mece(c)
	for j in ANILLOS.size():
		var r: float = ANILLOS[j]
		var alto: float = c.h * lerpf(dentro, fuera, minf(1.0, r))
		for i in GAJOS:
			var q := Vector2.from_angle(i * TAU / GAJOS) * r * 0.5
			uvs.append(Vector2(0.5, 0.5) + q)
			puntos.append(_alto(c.p + (q * (c.t as Vector2) * talla).rotated(giro), alto))
			if j > 0:
				var a := (j - 1) * GAJOS + i
				var b := (j - 1) * GAJOS + (i + 1) % GAJOS
				indices.append_array(PackedInt32Array([a, a + GAJOS, b, b, a + GAJOS, b + GAJOS]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, puntos, PackedColorArray([color]), uvs, PackedInt32Array(), PackedFloat32Array(), Datos.arte(c.arte).get_rid())

# Un edificio del mapa: el suelo que ocupa, sus paredes y el techo en alto con su dibujo.
# Contorno de un edificio visto desde arriba, en partes de su dibujo y con el centro en cero.
var _contornos := {}
func _contorno(arte: String) -> PackedVector2Array:
	if _contornos.has(arte):
		return _contornos[arte]
	var foto: Image = Datos.arte(arte).get_image()
	if foto.is_compressed():
		foto.decompress()
	foto.resize(96, 96, Image.INTERPOLATE_BILINEAR)
	var mapa := BitMap.new()
	mapa.create_from_image_alpha(foto, 0.55)
	var mejor := PackedVector2Array()
	for lazo in mapa.opaque_to_polygons(Rect2i(0, 0, 96, 96), 2.4):
		if lazo.size() > 2 and (mejor.is_empty() or Rect2(lazo[0], Vector2.ZERO).expand(lazo[lazo.size() / 2]).get_area() > Rect2(mejor[0], Vector2.ZERO).expand(mejor[mejor.size() / 2]).get_area()):
			mejor = lazo
	var sale := PackedVector2Array()
	for v in mejor:
		sale.append(v / 96.0 - Vector2(0.5, 0.5))
	_contornos[arte] = sale
	return sale

func _sin_cierre(p: PackedVector2Array) -> PackedVector2Array:
	if p.size() > 1 and p[0].is_equal_approx(p[-1]):
		p.remove_at(p.size() - 1)
	return p

func _mole(c: Dictionary) -> void:
	var dibujo := Datos.arte(c.techo)
	var tinte: Color = c.o.tinte
	var k: float = 1.0 + c.h * CORRE
	if c.raro:
		var borde := _contorno(c.techo)
		var corre: Vector2 = _alto(c.p, c.h) - c.p
		for i in borde.size():
			var u: Vector2 = borde[i] * c.t
			var w: Vector2 = borde[(i + 1) % borde.size()] * c.t
			var sale := (w - u).orthogonal().normalized()
			if sale.dot(u + w) < 0.0:
				sale = -sale
			# Solo las caras que quedan del lado contrario al que se corre el techo.
			if sale.dot(corre) > 0.0:
				continue
			var claro := 0.46 + 0.12 * sale.y - 0.06 * sale.x
			_pared(c.p + u, c.p + w, _alto(c.p, c.h) + w * k, _alto(c.p, c.h) + u * k, Color(claro, claro * 0.96, claro * 0.90))
			if absf(sale.y) > 0.9 and sale.y > 0.0:
				_ventanear(c.p + (u if u.x < w.x else w), c.p + (w if u.x < w.x else u), c.h, true)
		_lamina(self, dibujo, _alto(c.p, c.h), 0.0, c.t * k, tinte)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var medio := Vector2(c.o.m)
	var r := Rect2(c.p - medio, medio * 2.0)
	var a := _alto(r.position, c.h)
	var b := _alto(r.end, c.h)
	if a.x > r.position.x:
		_pared(r.position, Vector2(r.position.x, r.end.y), Vector2(a.x, b.y), a, Color(0.50, 0.48, 0.45))
		_ventanear(r.position, Vector2(r.position.x, r.end.y), c.h, false)
	if b.x < r.end.x:
		_pared(Vector2(r.end.x, r.position.y), r.end, b, Vector2(b.x, a.y), Color(0.42, 0.40, 0.38))
		_ventanear(Vector2(r.end.x, r.position.y), r.end, c.h, false)
	if a.y > r.position.y:
		_pared(r.position, Vector2(r.end.x, r.position.y), Vector2(b.x, a.y), a, Color(0.38, 0.37, 0.36))
	if r.end.y - b.y > 0.5:
		_pared(Vector2(r.position.x, r.end.y), r.end, b, Vector2(a.x, b.y), Color(0.62, 0.58, 0.52))
		if c.f > 0.0:
			# La franja de abajo del dibujo es su fachada: se estira hasta el suelo.
			var y0: float = 1.0 - float(c.f)
			draw_colored_polygon(PackedVector2Array([Vector2(a.x, b.y), b, r.end, Vector2(r.position.x, r.end.y)]), Color(0.92, 0.91, 0.89), PackedVector2Array([Vector2(0.02, y0), Vector2(0.98, y0), Vector2(0.98, 1), Vector2(0.02, 1)]), dibujo)
		else:
			_ventanear(Vector2(r.position.x, r.end.y), r.end, c.h, true)
	if c.f > 0.0:
		var alto_uv := float(dibujo.get_height()) * (1.0 - float(c.f))
		draw_set_transform(_alto(c.p, c.h), 0.0, Vector2.ONE)
		draw_texture_rect_region(dibujo, Rect2(-c.t * k * 0.5, c.t * k), Rect2(0.0, 0.0, float(dibujo.get_width()), alto_uv), tinte)
	else:
		_lamina(self, dibujo, _alto(c.p, c.h), 0.0, c.t * k, tinte)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Paredes desde el suelo hasta el alero y el techo encima.
func _techar(c: Dictionary) -> void:
	var r: Rect2 = c.r
	var k: float = 1.0 + c.h * CORRE
	var a := _alto(r.position, c.h)
	var b := _alto(r.end, c.h)
	var alfa: float = maxf(0.16 if c.abre else 1.0, c.a)
	if a.x > r.position.x:
		_pared(r.position, Vector2(r.position.x, r.end.y), Vector2(a.x, b.y), a, Color(0.50, 0.48, 0.45, alfa))
	if b.x < r.end.x:
		_pared(Vector2(r.end.x, r.position.y), r.end, b, Vector2(b.x, a.y), Color(0.42, 0.40, 0.38, alfa))
	if a.y > r.position.y:
		_pared(r.position, Vector2(r.end.x, r.position.y), Vector2(b.x, a.y), a, Color(0.38, 0.37, 0.36, alfa))
	if b.y < r.end.y:
		var dibujo := Datos.arte(c.arte)
		if c.frente.size.x > 0.0:
			var lado := Vector2(dibujo.get_size())
			var u0: Vector2 = c.frente.position / lado
			var u1: Vector2 = c.frente.end / lado
			draw_colored_polygon(PackedVector2Array([Vector2(a.x, b.y), b, r.end, Vector2(r.position.x, r.end.y)]), Color(0.92, 0.91, 0.89, alfa), PackedVector2Array([u0, Vector2(u1.x, u0.y), u1, Vector2(u0.x, u1.y)]), dibujo)
		else:
			_pared(Vector2(r.position.x, r.end.y), r.end, b, Vector2(a.x, b.y), Color(0.66, 0.63, 0.58, alfa))
	if c.a > 0.01:
		var tinte := Color(0.97, 0.96, 0.94, c.a)
		if c.techo != "":
			draw_texture_rect(Datos.arte(c.techo), Rect2(a, b - a), false, tinte)
		else:
			draw_texture_rect_region(Datos.arte(c.arte), Rect2(a, r.size * k), c.zona, tinte)

# Ventanas y puerta sobre una pared que va de `a` a `b`: dan la escala, y dicen cuántos pisos hay.
func _ventanear(a: Vector2, b: Vector2, h: float, con_puerta: bool) -> void:
	var vec_h := _alto(a, h) - a
	var largo_pared := vec_h.length()
	if largo_pared < 14.0:
		return
	var largo := a.distance_to(b)
	if largo < 24.0:
		return
	var n := maxi(1, int(largo / 86.0))
	var pisos := maxi(1, int(h / 86.0))
	# Limita la altura aparente de ventana en caras laterales para evitar estiramiento por paralaje.
	var tope_alto := 1.0 if con_puerta else clampf(90.0 / maxf(largo_pared, 1.0), 0.35, 0.72)
	var alto_ven := clampf(h / float(pisos) * 0.40, 14.0, 32.0) * tope_alto
	for j in pisos:
		var z := h * (j + 0.36) / pisos
		for i in n:
			var u := (i + 0.5) / n
			var medio := clampf(14.0 / largo, 0.04, 0.22)
			var baja := z
			var sube := minf(h * 0.94, z + alto_ven)
			if con_puerta and j == 0 and i == n / 2:
				medio = clampf(19.0 / largo, 0.05, 0.25)
				baja = 0.0
				sube = minf(h * 0.85, 56.0)
			var p := a.lerp(b, u - medio)
			var q := a.lerp(b, u + medio)
			draw_primitive(PackedVector2Array([_alto(p, baja), _alto(q, baja), _alto(q, sube), _alto(p, sube)]), PackedColorArray([Color(0.11, 0.12, 0.13), Color(0.11, 0.12, 0.13), Color(0.04, 0.05, 0.06), Color(0.04, 0.05, 0.06)]), PackedVector2Array())
			if baja > 0.0:
				draw_line(_alto(p, baja), _alto(q, baja), Color(0.68, 0.64, 0.56, 0.75), 2.5)

func _pared(a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
	var abajo := Color(color.r * 0.45, color.g * 0.45, color.b * 0.47, color.a)
	draw_primitive(PackedVector2Array([a, b, c, d]), PackedColorArray([abajo, abajo, color, color]), PackedVector2Array())

# --- Muralla ---

const PIEDRA := 205.0
func _cara(l: Node2D, a: Vector2, b: Vector2, h: float, claro: float) -> void:
	var u0 := (a.x + a.y) / PIEDRA
	var u1 := (b.x + b.y) / PIEDRA
	var c := Color(claro, claro * 0.98, claro * 0.95)
	var s := Color(claro * 0.55, claro * 0.54, claro * 0.55)
	l.draw_primitive(PackedVector2Array([a, b, _alto(b, h), _alto(a, h)]), PackedColorArray([s, s, c, c]), PackedVector2Array([Vector2(u0, h / 102.0), Vector2(u1, h / 102.0), Vector2(u1, 0), Vector2(u0, 0)]), Datos.arte("muralla"))

func _caja_piedra(l: Node2D, r: Rect2, h: float) -> void:
	var a := _alto(r.position, h)
	var b := _alto(r.end, h)
	var ne := Vector2(r.end.x, r.position.y)
	var so := Vector2(r.position.x, r.end.y)
	if a.x > r.position.x:
		_cara(l, r.position, so, h, 0.62)
	if b.x < r.end.x:
		_cara(l, ne, r.end, h, 0.52)
	if a.y > r.position.y:
		_cara(l, r.position, ne, h, 0.46)
	if b.y < r.end.y:
		_cara(l, so, r.end, h, 0.86)

func _tapa_piedra(l: Node2D, r: Rect2, h: float) -> void:
	var dibujo := Datos.arte("muralla")
	var a := _alto(r.position, h)
	var b := _alto(r.end, h)
	var uv := PackedVector2Array([r.position / PIEDRA, Vector2(r.end.x, r.position.y) / PIEDRA, r.end / PIEDRA, Vector2(r.position.x, r.end.y) / PIEDRA])
	l.draw_primitive(PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]), PackedColorArray([Color(1.45, 1.38, 1.26)]), uv, dibujo)
	# El paso de ronda, hundido entre los dos pretiles.
	var m := r.grow_individual(-13.0 if r.size.x < r.size.y or r.size.x < 200.0 else 0.0, -13.0 if r.size.x >= r.size.y or r.size.y < 200.0 else 0.0, -13.0 if r.size.x < r.size.y or r.size.x < 200.0 else 0.0, -13.0 if r.size.x >= r.size.y or r.size.y < 200.0 else 0.0)
	a = _alto(m.position, h - 16.0)
	b = _alto(m.end, h - 16.0)
	l.draw_primitive(PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]), PackedColorArray([Color(0.92, 0.88, 0.82)]), uv, dibujo)

func _dibujar_murallas() -> void:
	var l := _losas
	var cerca := _cerca_murallas.filter(func(c: Dictionary) -> bool: return _se_ve((c.r as Rect2).get_center(), 160.0))
	for c: Dictionary in cerca:
		_caja_piedra(l, c.r, c.h)
	if not acero.is_empty() and acero.cae < 1.0 and _se_ve(acero.a, 260.0):
		_hojas(l)
	for c: Dictionary in cerca:
		_tapa_piedra(l, c.r, c.h)
	for u in vigias:
		if not _se_ve(u.p, 60.0):
			continue
		var p := _alto(u.p, u.h)
		Figuras.poner(l, u.quien, p, u.g, Figuras.QUIETO, 0.0, op.tiempo + u.p.x, u.get("pose", ""))
		if u.has("arma"):
			# Ametralladora pesada sobre su trípode, y el fogonazo cuando tira.
			var d := Vector2.from_angle(u.g)
			l.draw_line(p + d * 13.0, p + d * 50.0, Color(0.07, 0.07, 0.08), 6.0)
			l.draw_line(p + d * 13.0, p + d * 27.0, Color(0.17, 0.18, 0.17), 13.0)
			for q: float in [-0.7, 0.7]:
				l.draw_line(p + d * 24.0, p + d.rotated(q) * 40.0, Color(0.10, 0.10, 0.10), 3.0)
			if u.arma > 0.0:
				Trazo.halo(l, p + d * 60.0, randf_range(18.0, 34.0), Color(1.0, 0.78, 0.42, 0.95))

func _hojas(l: Node2D) -> void:
	var medio: Vector2 = (acero.a + acero.b) * 0.5
	var h: float = acero.h
	# Al vencerse, el borde de arriba baja hacia adentro (el sur).
	var cae: float = clampf(acero.cae + 0.07 * acero.golpe, 0.0, 1.0) * PI * 0.5
	var arriba := func(p: Vector2, k: float) -> Vector2: return _alto(p + Vector2(0, sin(cae) * h * k), cos(cae) * h * k)
	# Marco oscuro fijo en el umbral para sensación de peso y cierre hermético.
	var j_izq: Vector2 = acero.a
	var j_der: Vector2 = acero.b
	l.draw_line(j_izq, arriba.call(j_izq, 1.0), Color(0.07, 0.075, 0.085), 20.0)
	l.draw_line(j_der, arriba.call(j_der, 1.0), Color(0.07, 0.075, 0.085), 20.0)
	for lado: float in [-1.0, 1.0]:
		var fijo: Vector2 = acero.a if lado < 0.0 else acero.b
		var corre: Vector2 = (fijo - medio) * acero.abre
		var a: Vector2 = fijo + corre
		var b: Vector2 = medio + corre
		var claro := 0.24 + 0.16 * sin(cae)
		var c_arriba := Color(claro * 1.06, claro * 1.08, claro * 1.12)
		var c_abajo := Color(claro * 0.52, claro * 0.55, claro * 0.58)
		# Placa blindada doble, mate y pesada.
		l.draw_primitive(PackedVector2Array([a, b, arriba.call(b, 1.0), arriba.call(a, 1.0)]), PackedColorArray([c_abajo, c_abajo, c_arriba, c_arriba]), PackedVector2Array())
		# Nervios verticales remachados.
		for i in 5:
			var q := a.lerp(b, i / 4.0)
			var top_q: Vector2 = arriba.call(q, 1.0)
			l.draw_line(q, top_q, Color(0.09, 0.10, 0.11), 11.0)
			l.draw_line(q + Vector2(2, 0), top_q + Vector2(2, 0), Color(0.36, 0.38, 0.40, 0.85), 2.5)
		# Vigas horizontales de acero macizo y remaches.
		for k: float in [0.08, 0.36, 0.64, 0.94]:
			var p0h: Vector2 = arriba.call(a, k)
			var p1h: Vector2 = arriba.call(b, k)
			l.draw_line(p0h, p1h, Color(0.08, 0.09, 0.10), 14.0)
			l.draw_line(p0h, p1h, Color(0.30, 0.32, 0.34), 6.0)
			for r_i in 4:
				var rem := p0h.lerp(p1h, (r_i + 0.5) / 4.0)
				l.draw_circle(rem, 3.0, Color(0.45, 0.47, 0.49))
		# Borde de encuentro central blindado.
		var canto := 18.0
		var p0: Vector2 = arriba.call(a, 1.0)
		var p1: Vector2 = arriba.call(b, 1.0)
		l.draw_line(p0, p1, Color(0.07, 0.075, 0.08), canto + 5.0)
		l.draw_line(p0, p1, Color(0.38, 0.40, 0.42), canto - 3.0)
		l.draw_line(b, arriba.call(b, 1.0), Color(0.06, 0.065, 0.07), 12.0)

# --- Viaducto ---

func _altura(v: Dictionary, y: float) -> float:
	return v.h * smoothstep(0.0, 1.0, minf(y - v.y0, v.y1 - y) / v.rampa)

func _dibujar_viaductos() -> void:
	_dibujar_murallas()
	var l := _losas
	var dibujo := Datos.arte("fi_puente")
	for v in viaductos:
		if not _se_ve(Vector2(v.x, (v.y0 + v.y1) * 0.5), (v.y1 - v.y0) * 0.5):
			continue
		var x0: float = v.x - v.w * 0.5
		var x1: float = v.x + v.w * 0.5
		var a: float = v.y0 + v.rampa
		var b: float = v.y1 - v.rampa
		var tapa: float = v.a
		# Estribos: la pared de cada rampa que da a la vía.
		for y: float in [a, b]:
			var claro := 0.40 if y == a else 0.30
			l.draw_primitive(PackedVector2Array([Vector2(x0, y), Vector2(x1, y), _alto(Vector2(x1, y), v.h), _alto(Vector2(x0, y), v.h)]), PackedColorArray([Color(claro, claro, claro * 0.95) * 0.5 + Color(0, 0, 0, 0.5), Color(claro, claro, claro * 0.95) * 0.5 + Color(0, 0, 0, 0.5), Color(claro, claro, claro * 0.95), Color(claro, claro, claro * 0.95)]), PackedVector2Array())
		var filas := 40
		var largo_uv: float = v.w * dibujo.get_height() / dibujo.get_width()
		for lado: float in [x0, x1]:
			# Costado: macizo en la rampa, solo la viga en el vano.
			var claro := 0.55 if lado == x0 else 0.42
			for i in filas:
				var ya: float = lerpf(v.y0, v.y1, float(i) / filas)
				var yb: float = lerpf(v.y0, v.y1, float(i + 1) / filas)
				var vano: bool = ya >= a - 1.0 and yb <= b + 1.0
				var ha := _altura(v, ya)
				var hb := _altura(v, yb)
				var c := Color(claro, claro * 0.98, claro * 0.92, tapa if vano else 1.0)
				var s := Color(c.r * 0.5, c.g * 0.5, c.b * 0.5, c.a)
				l.draw_primitive(PackedVector2Array([_alto(Vector2(lado, ya), ha - 42.0 if vano else 0.0), _alto(Vector2(lado, yb), hb - 42.0 if vano else 0.0), _alto(Vector2(lado, yb), hb), _alto(Vector2(lado, ya), ha)]), PackedColorArray([s, s, c, c]), PackedVector2Array())
		for i in filas:
			var ya: float = lerpf(v.y0, v.y1, float(i) / filas)
			var yb: float = lerpf(v.y0, v.y1, float(i + 1) / filas)
			var vano: bool = ya >= a - 1.0 and yb <= b + 1.0
			var ha := _altura(v, ya)
			var hb := _altura(v, yb)
			var c := Color(1.30, 1.28, 1.24, tapa if vano else 1.0)
			var va: float = (ya - v.y0) / largo_uv
			var vb: float = (yb - v.y0) / largo_uv
			l.draw_primitive(PackedVector2Array([_alto(Vector2(x0, ya), ha), _alto(Vector2(x1, ya), ha), _alto(Vector2(x1, yb), hb), _alto(Vector2(x0, yb), hb)]), PackedColorArray([c]), PackedVector2Array([Vector2(0, va), Vector2(1, va), Vector2(1, vb), Vector2(0, vb)]), dibujo)
		# Un camión detenido arriba: nada dice mejor que hay un piso encima del tuyo.
		var camion := Datos.arte("fi_camion_lona")
		var k: float = 1.0 + v.h * CORRE
		var t := Vector2(210.0, 210.0 * camion.get_height() / camion.get_width()) * k
		var p := _alto(Vector2(v.x - v.w * 0.19, (a + b) * 0.5 - 30.0), v.h)
		_lamina(l, camion, p + Vector2(10, 14), -PI / 2.0, t, Color(0, 0, 0, 0.5 * tapa))
		_lamina(l, camion, p, -PI / 2.0, t, Color(1.05, 1.03, 1.0, tapa))
		l.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
