# Una unidad que no llevas tú: tanque, camión, pelotón o gente. Se mueve por una senda, dispara
# a lo que tiene cerca y la horda la persigue igual que a ti, por eso habla como un vehículo.
extends Node2D

# largo: lo que mide el dibujo · clase: cómo estalla · tiro: [daño, radio, recarga, alcance] del cañón
# rafaga: [daño por ráfaga, recarga, alcance] · luz: radio de su lámpara
const FICHAS := {
	"tanque": {"nombre": "Abrams", "arte": "fi_tanque_casco", "largo": 202.0, "torreta": "fi_tanque_torreta", "largo_torreta": 230.0, "pivote": Vector2(0.318, 0.55), "aro": 12.0, "vida": 1100.0, "vel": 165.0, "radio": 62.0, "clase": "pesado", "tiro": [150.0, 120.0, 3.1, 900.0], "rafaga": [14.0, 0.16, 480.0], "luz": 560.0},
	"blindado": {"nombre": "Bradley", "arte": "fi_oruga_infanteria", "largo": 177.0, "vida": 620.0, "vel": 185.0, "radio": 56.0, "clase": "medio", "rafaga": [16.0, 0.13, 620.0], "luz": 480.0},
	"camion": {"nombre": "Camión", "arte": "fi_camion_lona", "largo": 210.0, "vida": 520.0, "vel": 150.0, "radio": 52.0, "clase": "camion", "luz": 520.0},
	"autobus": {"nombre": "Autobús", "arte": "autobus", "largo": 307.0, "vida": 900.0, "vel": 128.0, "radio": 58.0, "clase": "camion", "luz": 620.0},
	"helicoptero": {"nombre": "Halcón", "arte": "fi_helicoptero", "largo": 422.0, "vida": 400.0, "vel": 330.0, "radio": 0.0, "clase": "medio", "vuela": true, "rafaga": [16.0, 0.10, 760.0], "luz": 620.0},
	"peloton": {"nombre": "Infantería", "gente": true, "vida": 26.0, "vel": 100.0, "radio": 40.0, "rafaga": [9.0, 0.20, 520.0], "luz": 300.0},
	"gente": {"nombre": "Civiles", "gente": true, "vida": 20.0, "vel": 92.0, "radio": 34.0, "luz": 0.0}}
# Los nombres viejos de cada dibujo, con quién es ahora.
const QUIEN := {"soldado_linterna": "soldado", "soldado_guia": "soldado", "soldado_sentado": "pena", "andres_sentado": "andres"}

var op: Node
var tipo := ""
var ficha: Dictionary
var v: Dictionary
var vida := 1.0
var maxima := 1.0
var radio := 50.0
var rumbo := 0.0
var torre := 0.0
var impulso := Vector2.ZERO
var marcha := 0.0
var recarga := 0.0
var caido := false
# Lo que pesan los que lleva encima, de 0 a 1.
var lastre := 0.0
var libre := PackedFloat32Array()
var lados := PackedFloat32Array([0, 0, 0, 0])
# Nadie puede acabar con ella: el guion la necesita.
var intocable := false
# Para la horda no existe: ni la busca ni la muerde.
var oculta := false
var senda := PackedVector2Array()
var tramo := 0
var velocidad := 1.0
# Lo que hacen con las manos mientras no andan: ver Figuras.POSES.
var pose := ""
# Hacia dónde mira si no hay nada que tirar.
var vigila := Vector2.INF
var callada := false
# Cuánto lleva esperando a que le dejen pasar.
var pita := 0.0
# Antes de estallar, unos segundos echando humo.
var agoniza := -1.0
var nombre := ""
# Cada persona: {p, d (su sitio en el grupo), g, anda, vivo, arte}
var gente: Array[Dictionary] = []
var foco := {}
var _rafaga := 0.0
var _blanco := Vector2.INF
var _busca := 0.0
var _mirada := 0.0
var _mordida := 0.0
var _pala := 0.0

func preparar(cual: String, donde: Vector2, giro: float, artes: Array = [], cuantos: int = 0) -> void:
	tipo = cual
	ficha = FICHAS[cual]
	nombre = ficha.nombre
	position = donde
	rumbo = giro
	torre = giro
	radio = ficha.radio
	vida = ficha.vida
	recarga = randf_range(0.4, 2.0)
	v = {"nombre": ficha.nombre, "vision": 500.0, "clase": ficha.get("clase", "")}
	if ficha.has("gente"):
		var lista: Array = artes if not artes.is_empty() else range(cuantos).map(func(_i: int) -> String: return "soldado")
		for i in lista.size():
			var d := Vector2(-(i / 3) * 34.0, (i % 3 - 1) * 38.0) + Vector2(fposmod(i * 7.3, 13.0) - 6.0, fposmod(i * 5.1, 11.0) - 5.0)
			var suyo := giro
			if cual == "gente" and lista.size() > 1:
				# La gente no forma: cada cual mira a los suyos.
				d = Vector2(-(i / 3) * 62.0, (i % 3 - 1) * 66.0) + Vector2(fposmod(i * 17.3, 40.0) - 20.0, fposmod(i * 23.1, 44.0) - 22.0)
				suyo += fposmod(i * 2.4, TAU)
			gente.append({"p": donde + d.rotated(giro), "d": d, "g": suyo, "anda": i * 0.31, "vivo": true, "arte": QUIEN.get(lista[i], lista[i]), "quieta": 0.0, "corre": false})
		vida *= lista.size()
	maxima = vida
	libre.resize(180)
	libre.fill(600.0)

func mira() -> Vector2:
	return Vector2.from_angle(torre)

func frente() -> Vector2:
	return Vector2.from_angle(rumbo)

func casco() -> Vector2:
	if ficha.has("gente") or ficha.has("vuela"):
		return Vector2.ZERO
	var dibujo := Datos.arte(ficha.arte)
	return Vector2(ficha.largo, float(ficha.largo) * dibujo.get_height() / dibujo.get_width()) * 0.47

# De dónde sale una ráfaga suya.
func boca_chica() -> Vector2:
	if ficha.has("gente"):
		for g in gente:
			if g.vivo:
				return g.p
	return position + mira() * 40.0

func ir(puntos: PackedVector2Array, prisa: float = 1.0) -> void:
	senda = puntos
	tramo = 0
	velocidad = prisa

func parar() -> void:
	senda = PackedVector2Array()

func llego() -> bool:
	return tramo >= senda.size()

func vivos() -> int:
	var n := 0
	for g in gente:
		n += 1 if g.vivo else 0
	return n

func herida(dano: float) -> void:
	if intocable or caido or agoniza >= 0.0:
		return
	vida -= dano
	if ficha.has("gente"):
		while vivos() > 0 and vida < float(ficha.vida) * (vivos() - 1):
			_cae_uno()
		if vivos() == 0:
			caido = true
	elif vida <= 0.0:
		agoniza = randf_range(1.8, 3.4)
		parar()
		op.sonido("golpe", -4.0, 0.6)

func _cae_uno() -> void:
	var vivas := gente.filter(func(g: Dictionary) -> bool: return g.vivo)
	var g: Dictionary = vivas.pick_random()
	g.vivo = false
	op.impactos.manchar(g.p, 58.0, 1)
	for i in op.tantas(5):
		op.restos.soltar(g.p, Vector2.from_angle(randf() * TAU) * randf_range(40, 180), randf_range(2, 4), 0.0, randf_range(2, 6), Color(0.22, 0.03, 0.02), op.restos.TERRON)

func avanzar(delta: float) -> void:
	if caido:
		return
	_andar(delta)
	_busca -= delta
	if _busca <= 0.0:
		_busca = randf_range(0.30, 0.55)
		_buscar()
	if agoniza >= 0.0:
		agoniza -= delta
		if randf() < delta * 22.0:
			op.humo.soltar(position + Vector2(randf_range(-24, 24), randf_range(-14, 14)), Vector2(randf_range(10, 40), -90), 24.0, 46.0, randf_range(1.2, 2.2), Color(0.06, 0.055, 0.05, 0.62))
			op.fuego.soltar(position, Vector2(randf_range(-20, 20), -40), 26.0, -8.0, 0.5, Color(1.0, 0.55, 0.18, 0.4), op.fuego.LLAMA)
		if agoniza < 0.0:
			caido = true
			op.unidades.reventar(self)
			return
	elif not callada:
		_disparar(delta)
	_mirada -= delta
	if _mirada <= 0.0 and not oculta:
		_mirada = randf_range(1.0, 1.6)
		libre = op.atmosfera.rayos(position, 700.0)
	if not oculta and not intocable or tipo != "helicoptero" and not oculta:
		_mordida -= delta
		if _mordida <= 0.0:
			_mordida = 0.4
			var encima: Vector2i = op.marea.golpear(position, position, radio + 26.0, 0.0, 12)
			if encima.x > 0:
				herida(encima.x * (2.4 if ficha.has("gente") else 3.0))
	queue_redraw()

func _andar(delta: float) -> void:
	var deseo := Vector2.ZERO
	if tramo < senda.size() and agoniza < 0.0:
		var falta := senda[tramo] - position
		if falta.length() < ((26.0 if radio > 10.0 else 5.0) if tramo == senda.size() - 1 else 90.0):
			tramo += 1
		else:
			deseo = falta.normalized()
	var tope := float(ficha.vel) * velocidad * (1.0 - lastre)
	if ficha.has("gente"):
		marcha = lerpf(marcha, tope if deseo != Vector2.ZERO else 0.0, 1.0 - exp(-5.0 * delta))
		if deseo != Vector2.ZERO:
			rumbo = rotate_toward(rumbo, deseo.angle(), 3.0 * delta)
		impulso = deseo * marcha
		position += impulso * delta
		for g in gente:
			if g.vivo:
				_andar_uno(g, delta, tope)
		return
	if ficha.has("vuela"):
		_pala += delta * 31.0
		impulso = impulso.lerp(deseo * tope, 1.0 - exp(-1.6 * delta))
		position += impulso * delta
		if impulso.length() > 40.0 and _blanco == Vector2.INF:
			rumbo = rotate_toward(rumbo, impulso.angle(), 1.4 * delta)
		torre = rumbo
		return
	var de_frente := 0.0
	if deseo != Vector2.ZERO:
		var gira := wrapf(deseo.angle() - rumbo, -PI, PI)
		rumbo += clampf(gira, -1.15 * delta, 1.15 * delta)
		de_frente = maxf(0.0, cos(gira)) * tope
		# No se echa encima del de delante.
		if op.unidades.estorba(self):
			de_frente = 0.0
	marcha = move_toward(marcha, de_frente, 150.0 * delta)
	impulso = frente() * marcha
	if marcha > 1.0:
		var va := position + impulso * delta
		# Lo que se aplasta no lo detiene.
		if randf() < 0.3:
			for o: Dictionary in op.mundo.cercanos(va, 240.0):
				if o.vivo and o.solido and op.mundo.es(o, "a") and op.mundo.toca(o, va, radio):
					op.romper(o)
		position = op.mundo.ajustar(va, radio * 0.8)
		if randf() < delta * 9.0:
			op.humo.soltar(position - frente() * 80.0, -frente() * 20.0, 14.0, 34.0, 1.0, Color(0.34, 0.30, 0.24, 0.30))

func _andar_uno(g: Dictionary, delta: float, tope: float) -> void:
	var meta: Vector2 = position + Vector2(g.d).rotated(rumbo)
	var falta: Vector2 = meta - g.p
	if falta.length() > (10.0 if marcha > 8.0 else 26.0 if radio > 10.0 else 5.0):
		var paso := minf(falta.length(), tope * (1.35 if falta.length() > 60.0 else 1.0) * delta)
		g.p += falta.normalized() * paso
		g.g = lerp_angle(g.g, falta.angle(), 1.0 - exp(-9.0 * delta))
		var va := paso / maxf(delta, 0.001)
		g.corre = va > (62.0 if g.corre else 74.0)
		g.anda = fposmod(float(g.anda) + paso / Figuras.ciclo(Figuras.CORRE if g.corre else Figuras.CAMINA, Figuras.talla(g.arte)), 1.0)
		g.quieta = 0.0
	else:
		g.quieta += delta
		var hacia: float = (_blanco - g.p).angle() if _blanco != Vector2.INF else (vigila - g.p).angle() if vigila != Vector2.INF else rumbo
		g.g = lerp_angle(g.g, hacia, 1.0 - exp(-6.0 * delta))
	# Nadie se deja pisar: se apartan del blindado que se les viene encima.
	for quien: Variant in op.perseguidos:
		if not is_instance_valid(quien):
			continue
		var t: Node2D = quien
		if t != self and t.radio > 45.0 and absf(t.position.x - g.p.x) < 130.0 and absf(t.position.y - g.p.y) < 130.0:
			var d: Vector2 = (g.p - t.position).rotated(-t.rumbo)
			var medio: Vector2 = t.casco() + Vector2(20.0, 18.0)
			if absf(d.x) < medio.x and absf(d.y) < medio.y:
				d.y = lerpf(d.y, medio.y * (1.0 if d.y >= 0.0 else -1.0), minf(1.0, 9.0 * delta))
				g.p = t.position + d.rotated(t.rumbo)

func _buscar() -> void:
	_blanco = Vector2.INF
	if not ficha.has("rafaga") or agoniza >= 0.0:
		return
	_blanco = op.marea.cercana(position, 620.0)
	if ficha.has("tiro") and _blanco == Vector2.INF or not ficha.has("gente"):
		for c: Dictionary in op.colosos.lista:
			if c.fase != "muere" and position.distance_to(c.p) < 820.0:
				_blanco = c.p

func _disparar(delta: float) -> void:
	recarga = maxf(0.0, recarga - delta)
	_rafaga -= delta
	var hacia := (_blanco - position).angle() if _blanco != Vector2.INF else (vigila - position).angle() if vigila != Vector2.INF else rumbo
	if ficha.has("torreta") or ficha.has("vuela"):
		torre = rotate_toward(torre, hacia, 1.5 * delta)
		if ficha.has("vuela") and _blanco != Vector2.INF:
			rumbo = torre
	else:
		torre = hacia
	if _blanco == Vector2.INF or absf(wrapf(hacia - torre, -PI, PI)) > 0.2:
		return
	var lejos := position.distance_to(_blanco)
	if ficha.has("tiro") and recarga <= 0.0 and lejos > 190.0 and lejos < float(ficha.tiro[3]):
		recarga = float(ficha.tiro[2]) * randf_range(0.9, 1.3)
		op.unidades.canonazo(self, _blanco)
	if _rafaga > 0.0 or lejos > float(ficha.rafaga[2]):
		return
	_rafaga = float(ficha.rafaga[1]) * randf_range(0.8, 1.3) * (9.0 if randf() < 0.07 else 1.0)
	var desde := position + mira() * 40.0
	if ficha.has("gente"):
		var tiran := gente.filter(func(g: Dictionary) -> bool: return g.vivo and g.quieta > 0.1)
		if tiran.is_empty():
			return
		var g: Dictionary = tiran.pick_random()
		desde = g.p + Vector2.from_angle(g.g) * 24.0
	op.unidades.rafaga(self, desde, _blanco, float(ficha.rafaga[0]))

# --- Dibujo ---

func _poner(arte: String, donde: Vector2, giro: float, largo: float, centro: Vector2, color: Color) -> void:
	var dibujo := Datos.arte(arte)
	var t := Vector2(largo, largo * dibujo.get_height() / dibujo.get_width())
	draw_set_transform(donde, giro, Vector2.ONE)
	draw_texture_rect(dibujo, Rect2(-t * centro, t), false, color)

func _draw() -> void:
	var medio := Vector2(0.5, 0.5)
	if ficha.has("gente"):
		for g in gente:
			if not g.vivo:
				continue
			if not op.vista.grow(80.0).has_point(g.p):
				continue
			var quieta: bool = g.quieta > 0.1
			Figuras.poner(self, g.arte, g.p - position, g.g, Figuras.QUIETO if quieta else Figuras.CORRE if g.corre else Figuras.CAMINA, g.anda, op.tiempo + g.d.x, pose if quieta else "bebe" if pose == "bebe" else "")
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if ficha.has("vuela"):
		_poner(ficha.arte, Vector2(110, 150), rumbo, ficha.largo, medio, Color(0, 0, 0, 0.35))
		_poner(ficha.arte, Vector2.ZERO, rumbo, float(ficha.largo) * 1.08, medio, Color(0.9, 0.9, 0.9))
		for i in 4:
			var d := Vector2.from_angle(_pala + i * PI / 2.0)
			draw_set_transform(frente() * 40.0, 0.0, Vector2.ONE)
			draw_line(d * 12.0, d * 205.0, Color(0.05, 0.05, 0.05, 0.42), 11.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	Trazo.sombra_sol(self, Datos.arte(ficha.arte), Vector2.ZERO, rumbo, Vector2(1.0, float(Datos.arte(ficha.arte).get_height()) / Datos.arte(ficha.arte).get_width()) * float(ficha.largo), 50.0)
	_poner(ficha.arte, Vector2(7, 10), rumbo, ficha.largo, medio, Color(0, 0, 0, 0.5))
	var tinte := Color(0.95, 0.94, 0.92) if agoniza < 0.0 else Color(0.62, 0.56, 0.50)
	_poner(ficha.arte, Vector2.ZERO, rumbo, ficha.largo, medio, tinte)
	if ficha.has("torreta"):
		var aro := frente() * float(ficha.aro)
		var atras := mira() * -9.0 * clampf(recarga - float(ficha.tiro[2]) + 0.5, 0.0, 1.0)
		_poner(ficha.torreta, aro + Vector2(6, 8), torre, ficha.largo_torreta, ficha.pivote, Color(0, 0, 0, 0.45))
		_poner(ficha.torreta, aro + atras, torre, ficha.largo_torreta, ficha.pivote, tinte)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
