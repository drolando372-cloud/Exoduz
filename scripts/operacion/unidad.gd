# Una unidad que no llevas tú: tanque, camión, pelotón o gente. Se mueve por una senda, dispara
# a lo que tiene cerca y la horda la persigue igual que a ti, por eso habla como un vehículo.
extends Node2D

# largo: lo que mide el dibujo · clase: cómo estalla · tiro: [daño, radio, recarga, alcance] del cañón
# rafaga: [daño por ráfaga, recarga, alcance] · luz: radio de su lámpara
const FICHAS := {
	"tanque": {"nombre": "Abrams", "arte": "fi_tanque_casco", "largo": 202.0, "torreta": "fi_tanque_torreta", "largo_torreta": 230.0, "pivote": Vector2(0.318, 0.55), "aro": 12.0, "vida": 1100.0, "vel": 165.0, "radio": 62.0, "clase": "pesado", "tiro": [150.0, 120.0, 3.1, 900.0], "rafaga": [14.0, 0.16, 480.0], "luz": 560.0},
	"blindado": {"nombre": "Bradley", "arte": "fi_oruga_infanteria", "largo": 177.0, "vida": 620.0, "vel": 185.0, "radio": 56.0, "clase": "medio", "rafaga": [16.0, 0.13, 620.0], "luz": 480.0},
	"camion": {"nombre": "Camión", "arte": "fi_camion_lona", "largo": 210.0, "vida": 520.0, "vel": 150.0, "radio": 52.0, "clase": "camion", "luz": 520.0},
	"ambulancia": {"nombre": "Ambulancia", "arte": "fi_ambulancia", "largo": 143.0, "vida": 420.0, "vel": 160.0, "radio": 46.0, "clase": "camion", "luz": 460.0},
	"autobus": {"nombre": "Autobús", "arte": "autobus", "largo": 307.0, "vida": 900.0, "vel": 128.0, "radio": 58.0, "clase": "camion", "luz": 620.0},
	"helicoptero": {"nombre": "Halcón", "arte": "fi_helicoptero", "largo": 422.0, "vida": 400.0, "vel": 330.0, "radio": 0.0, "clase": "medio", "vuela": true, "rafaga": [16.0, 0.10, 760.0], "luz": 620.0},
	"peloton": {"nombre": "Infantería", "gente": true, "vida": 26.0, "vel": 100.0, "radio": 40.0, "rafaga": [9.0, 0.20, 520.0], "luz": 300.0},
	"gente": {"nombre": "Civiles", "gente": true, "vida": 20.0, "vel": 92.0, "radio": 34.0, "luz": 0.0}}
# Los nombres viejos de cada dibujo, con quién es ahora.
const QUIEN := {"soldado_linterna": "soldado", "soldado_guia": "soldado", "soldado_sentado": "pena", "andres_sentado": "andres"}

var op: Node
var tipo := ""
var bando: String = "aliado"
var rama_ia: String = "medio"
var blindaje: float = 0.25
var inmovil: float = 0.0
var incendio: float = 0.0
var _objetivo: Node2D = null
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
# Ametralladora y casco, pero ni un proyectil.
var sin_proyectiles := false
# Dónde le toca estar y cuánto puede apartarse de ahí para pelear. Con 0 no se mueve.
var puesto := Vector2.INF
var correa := 260.0
# Lo que hace ahora mismo con el casco: "", "embiste", "gira", "retrocede" o "vuelve".
var manera := ""
var _meta := Vector2.INF
var _maneja := 0.0
var _repasa := 0.0
var _sentido := 1.0
# A qué le apunta el cañón; la ametralladora va por su cuenta.
var apunta := Vector2.INF
# Rodear lo que estorba: cuánto se desvía, cuánto lleva parada y cuánto le queda de reversa.
var _desvio := 0.0
var _ojea := 0.0
var _parada := 0.0
var _recula := 0.0
var _frena := 1.0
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
	puesto = donde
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
	rama_ia = str(ficha.get("clase", "peloton" if ficha.has("gente") else "medio"))
	blindaje = 0.35 if rama_ia == "pesado" else (0.20 if rama_ia == "medio" else 0.08)
	libre.resize(180)
	libre.fill(600.0)

# Instancia cualquier vehículo real de data/vehiculos/*.json como IA unificada (aliada o enemiga).
func preparar_vehiculo(veh_id: String, donde: Vector2, giro: float, bando_nuevo: String = "enemigo") -> void:
	var dat: Dictionary = Datos.vehiculo(veh_id)
	bando = bando_nuevo
	tipo = veh_id
	rama_ia = str(dat.get("clase", "medio"))
	blindaje = float(dat.get("blindaje", 0.25))
	var esc: float = float(dat.get("escala", 0.31))
	var casco_tex: Texture2D = Datos.arte(str(dat.casco))
	var largo_c: float = float(casco_tex.get_width()) * esc
	var torre_tex: Texture2D = Datos.arte(str(dat.torreta))
	var torre_esc: float = float(dat.get("torre_escala", 0.9))
	var largo_t: float = float(torre_tex.get_width()) * esc * torre_esc
	var piv_arr: Array = dat.get("pivote", [0.0, 0.0])
	var piv_norm := Vector2(0.5 + float(piv_arr[0]) / maxf(1.0, float(torre_tex.get_width())), 0.5 + float(piv_arr[1]) / maxf(1.0, float(torre_tex.get_height())))
	var anillo_arr: Array = dat.get("anillo", [0.0, 0.0])
	ficha = {
		"nombre": str(dat.get("nombre", veh_id)),
		"arte": str(dat.casco),
		"largo": largo_c,
		"torreta": str(dat.torreta),
		"largo_torreta": largo_t,
		"pivote": piv_norm,
		"aro": float(anillo_arr[0]) * esc,
		"vida": float(dat.get("integridad", 500.0)),
		"vel": float(dat.get("velocidad", 170.0)) * 0.78,
		"radio": clampf(largo_c * 0.32, 46.0, 68.0),
		"clase": rama_ia,
		"tiro": [float(dat.get("dano", 150.0)), float(dat.get("radio", 120.0)), maxf(1.2, float(dat.get("recarga", 2.4)) * 1.15), float(dat.get("alcance", 780.0))],
		"rafaga": [float(dat.get("mg_dano", 10.0)), maxf(0.14, 1.0 / maxf(1.0, float(dat.get("mg_cadencia", 6.0)))), float(dat.get("mg_alcance", 540.0))],
		"penetracion": float(dat.get("penetracion", 3.0)),
		"arma_tipo": str(dat.get("arma_tipo", "canon")),
		"salva": int(dat.get("salva", 1)),
		"salva_dt": float(dat.get("salva_dt", 0.0)),
		"curvo": bool(dat.get("curvo", false)),
		"termobarico": bool(dat.get("termobarico", false)),
		"luz": 500.0
	}
	nombre = str(ficha.nombre)
	position = donde
	puesto = donde
	rumbo = giro
	torre = giro
	radio = float(ficha.radio)
	vida = float(ficha.vida)
	maxima = vida
	recarga = randf_range(0.6, 2.2)
	v = {"nombre": nombre, "vision": float(dat.get("vision", 750.0)), "clase": rama_ia}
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
	manera = ""
	puesto = puntos[-1] if not puntos.is_empty() else position
	velocidad = prisa

func parar() -> void:
	senda = PackedVector2Array()
	puesto = position
	manera = ""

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
			if bando == "enemigo" and op != null and op.unidades != null:
				op.unidades.contar_baja(self)
	elif vida <= 0.0:
		agoniza = randf_range(1.8, 3.4)
		# La baja cuenta al recibir el golpe mortal: GEM-1 da el parte antes de que el casco estalle.
		if bando == "enemigo":
			op.unidades.contar_baja(self)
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
	if inmovil > 0.0:
		inmovil = maxf(0.0, inmovil - delta)
		if randf() < delta * 8.0:
			op.humo.soltar(position + Vector2(randf_range(-18, 18), randf_range(-18, 18)), Vector2(8.0, -35.0), 12.0, 26.0, 0.8, Color(0.24, 0.22, 0.20, 0.42))
	if incendio > 0.0:
		incendio = maxf(0.0, incendio - delta)
		herida(14.0 * delta)
		if randf() < delta * 14.0:
			op.fuego.soltar(position - frente() * 34.0, Vector2(randf_range(-14, 14), -40.0), 18.0, -6.0, 0.42, Color(1.0, 0.52, 0.16, 0.55), op.fuego.LLAMA)
			op.humo.soltar(position - frente() * 34.0, Vector2(16.0, -70.0), 18.0, 42.0, 1.1, Color(0.08, 0.07, 0.06, 0.55))
	_tactica(delta)
	if inmovil <= 0.0:
		_andar(delta)
	else:
		marcha = 0.0
		impulso = Vector2.ZERO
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
		# Solo alumbra de noche: de día no hace falta saber hasta dónde llegan sus faros.
		if op.atmosfera.noche > 0.15 or not op.abierto:
			libre = op.atmosfera.rayos(position, 700.0)
	if not oculta and not intocable or tipo != "helicoptero" and not oculta:
		_mordida -= delta
		if _mordida <= 0.0:
			_mordida = 0.4
			var encima: Vector2i = op.marea.golpear(position, position, radio + 26.0, 0.0, 12)
			if encima.x > 0:
				herida(encima.x * (2.4 if ficha.has("gente") else 3.0))
	# PERF-01: lo que no sale en pantalla no se vuelve a dibujar.
	visible = op.vista.grow(460.0).has_point(position)
	if visible:
		queue_redraw()

func _andar(delta: float) -> void:
	var deseo := Vector2.ZERO
	if tramo < senda.size() and agoniza < 0.0:
		var falta := senda[tramo] - position
		if falta.length() < ((26.0 if radio > 10.0 else 5.0) if tramo == senda.size() - 1 else 90.0):
			tramo += 1
		else:
			deseo = falta.normalized()
	elif _meta != Vector2.INF and agoniza < 0.0:
		var falta := _meta - position
		if falta.length() < 34.0:
			_meta = Vector2.INF
		else:
			deseo = falta.normalized()
	var tope := float(ficha.vel) * (velocidad if tramo < senda.size() else 1.0) * (1.0 - lastre)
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
	_rodar(deseo, tope, delta)

# El casco: gira, avanza o recula, rodea lo que estorba y aplasta lo que se deja.
func _rodar(deseo: Vector2, tope: float, delta: float) -> void:
	var va_atras := manera == "retrocede" or manera == "vuelve"
	var empuja := 0.0
	if manera == "gira":
		rumbo = wrapf(rumbo + 1.9 * _sentido * delta, -PI, PI)
	elif deseo != Vector2.ZERO:
		if _recula > 0.0:
			# Trabada: marcha atrás, torciendo, y lo vuelve a intentar.
			_recula -= delta
			rumbo += 0.7 * _sentido * delta
			empuja = -0.55 * tope
		else:
			if not va_atras:
				_ojear(deseo, delta)
				deseo = deseo.rotated(_desvio)
			var gira := wrapf((-deseo if va_atras else deseo).angle() - rumbo, -PI, PI)
			rumbo += clampf(gira, -1.35 * delta, 1.35 * delta)
			empuja = maxf(0.0, cos(gira)) * tope * (-0.62 if va_atras else _frena)
	marcha = move_toward(marcha, empuja, 190.0 * delta)
	if absf(marcha) > 40.0 and op.mundo.en_ruina(position):
		var lento: float = tope * op.freno_ruina(str(ficha.get("clase", "")))
		marcha = clampf(marcha, -lento, lento)
	if op.abierto and absf(marcha) > 40.0:
		var lento_p: float = tope * op.hollar(position, absf(marcha), rama_ia == "pesado", delta)
		marcha = clampf(marcha, -lento_p, lento_p)
	impulso = frente() * marcha
	if absf(marcha) <= 1.0 and (deseo == Vector2.ZERO or manera == "gira"):
		_parada = 0.0
		return
	var antes := position
	var va := position + impulso * delta
	# Lo que se aplasta no lo detiene.
	if randf() < 0.3:
		for o: Dictionary in op.mundo.cercanos(va, 240.0):
			if o.vivo and o.solido and op.mundo.aplasta(o, str(ficha.get("clase", "")) == "pesado") and op.mundo.toca(o, va, radio):
				op.romper(o)
	position = op.mundo.ajustar(va, radio * 0.8)
	if absf(marcha) > 45.0:
		var morro := position + frente() * signf(marcha) * (casco().x + 8.0)
		var ancho := frente().orthogonal() * casco().y * 0.85
		var pisa: Vector2i = op.marea.golpear(morro - ancho, morro + ancho, 24.0, 70.0, 24)
		if pisa.y > 0 and op.vista.has_point(position):
			op.sonido("topetazo", -9.0 - op.distancia(position) / 160.0, randf_range(0.8, 1.05))
	if randf() < delta * 9.0:
		op.humo.soltar(position - frente() * 80.0 * signf(marcha), -frente() * 20.0, 14.0, 34.0, 1.0, Color(0.34, 0.30, 0.24, 0.30))
	if tramo >= senda.size() or _recula > 0.0:
		return
	_parada = _parada + delta if position.distance_to(antes) < tope * 0.12 * delta else maxf(0.0, _parada - delta * 2.0)
	if _parada > 1.3:
		_parada = 0.0
		_recula = 1.2
		_sentido = -_sentido
		_ojea = 0.0
		# Si lo trabado es una esquina de la ruta, busca el punto siguiente.
		if tramo < senda.size() - 1:
			tramo += 1

# Por dónde cabe: el desvío más pequeño que no acaba contra otro vehículo o contra un muro.
func _ojear(deseo: Vector2, delta: float) -> void:
	_ojea -= delta
	if _ojea > 0.0:
		return
	_ojea = 0.16
	var hasta := radio + 120.0 + absf(marcha) * 0.8
	var otros: Array[Node2D] = []
	_frena = 1.0
	for o: Node2D in op.escuadra + op.unidades.lista:
		if o == self or o.caido or o.radio < 45.0 or o.position.distance_to(position) > hasta + 120.0:
			continue
		var d: Vector2 = o.position - position
		if o.impulso.dot(deseo) > 14.0 and d.dot(deseo) > 0.0:
			# Va para el mismo lado: se guarda la distancia, no se rodea.
			if d.length() < radio + o.radio + 130.0 and absf(d.dot(deseo.orthogonal())) < radio + o.radio:
				_frena = minf(_frena, clampf(o.impulso.length() / maxf(float(ficha.vel), 1.0) * 0.92, 0.0, 1.0))
			continue
		otros.append(o)
	var final := tramo >= senda.size() - 1
	for giro: float in [0.0, 0.4, 0.8, 1.2]:
		for lado: float in ([_sentido] if giro == 0.0 else [_sentido, -_sentido]):
			var d := deseo.rotated(giro * lado)
			if _cabe(d, hasta, otros, giro != 0.0):
				_desvio = giro * lado
				if giro != 0.0:
					_sentido = lado
				return
	_desvio = 0.0
	_frena = 0.0
	if final and not senda.is_empty() and position.distance_to(senda[-1]) < 320.0:
		# El sitio está ocupado y ya llegó: se queda ahí.
		tramo = senda.size()

func _cabe(d: Vector2, hasta: float, otros: Array[Node2D], muros: bool) -> bool:
	for o in otros:
		var h: Vector2 = o.position - position
		var delante := h.dot(d)
		if delante > 0.0 and delante < hasta + o.radio and absf(h.dot(d.orthogonal())) < (radio + o.radio) * 0.92:
			return false
	return not muros or op.guia.libre(position + d * 120.0) and op.guia.libre(position + d * 230.0)

# Un blindado parado no espera a que se lo coman: embiste al montón, gira para sacudirse o recula,
# siempre cerca de su puesto. La infantería da unos pasos atrás.
func _tactica(delta: float) -> void:
	if not op.abierto or op.escena or callada or agoniza >= 0.0 or correa <= 0.0 or ficha.has("vuela") or not ficha.has("rafaga"):
		return
	if tramo < senda.size():
		if manera != "":
			manera = ""
			_meta = Vector2.INF
		return
	_maneja -= delta
	_repasa -= delta
	if manera != "" and (_meta == Vector2.INF and manera != "gira" or _maneja <= 0.0):
		if manera != "vuelve" and position.distance_to(puesto) > 60.0:
			manera = "vuelve"
			_meta = puesto
			_maneja = 5.0
		else:
			manera = ""
			_meta = Vector2.INF
			_repasa = randf_range(1.2, 3.0)
	if _repasa > 0.0 or manera != "":
		return
	_repasa = randf_range(0.35, 0.6)
	if ficha.has("gente"):
		var cerca: Vector2 = op.marea.cercana(position, 190.0)
		if cerca != Vector2.INF:
			var atras := position + cerca.direction_to(position) * 110.0
			if atras.distance_to(puesto) < correa and op.guia.libre(atras):
				manera = "retrocede"
				_meta = atras
				_maneja = 1.4
		return
	var apretan: int = op.marea.golpear(position, position, radio + 80.0, 0.0, 30).x
	var encima: int = op.trepadores.cuantos(self)
	if apretan < 9 and encima < 5:
		return
	var monton: Vector2 = op.marea.sector(position, 420.0, frente(), true)
	if encima >= 5 and randf() < 0.45:
		manera = "gira"
		_sentido = 1.0 if randf() < 0.5 else -1.0
		_maneja = randf_range(0.9, 1.8)
		return
	if monton == Vector2.INF:
		return
	var hacia := position.direction_to(monton)
	# Con el cañón vacío o la horda pegada, el casco es el arma.
	manera = "embiste" if sin_proyectiles or randf() < 0.62 or vida > maxima * 0.6 else "retrocede"
	var meta := position + hacia * (correa if manera == "embiste" else -correa * 0.6)
	meta = puesto + (meta - puesto).limit_length(correa)
	if not op.guia.libre(meta):
		manera = ""
		return
	_meta = meta
	_maneja = 4.0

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

# BUG-06: Busca trincheras, puestos de sacos, ruinas o cobertura tras edificios cercanos para infantería.
func _buscar_cobertura(amenaza: Vector2) -> Vector2:
	var mejor_cob := Vector2.INF
	var mejor_d: float = 420.0
	for o: Dictionary in op.mundo.cercanos(position, 420.0):
		var t_o: String = str(o.get("tipo", ""))
		var es_trinchera: bool = t_o == "fi_trinchera" or t_o == "fi_puesto_sacos" or t_o == "sacos" or t_o == "fi_bunker_tierra" or t_o == "fi_ruina"
		var es_edificio: bool = bool(o.get("vivo", false)) and op.mundo.es(o, "tapa")
		if not es_trinchera and not es_edificio:
			continue
		var p_o: Vector2 = o.p as Vector2
		var punto_cob: Vector2 = p_o if es_trinchera else p_o + amenaza.direction_to(p_o) * (Vector2(o.m).length() + 42.0)
		var d_cob: float = position.distance_to(punto_cob)
		if d_cob < mejor_d:
			mejor_d = d_cob
			mejor_cob = punto_cob
	return mejor_cob

func _buscar() -> void:
	_blanco = Vector2.INF
	apunta = Vector2.INF
	_objetivo = null
	if not ficha.has("rafaga") or agoniza >= 0.0:
		return
	# BUG-06 + BUG-14: IA Táctica Mecanizada (Artillería/MLRS respeta altura de edificios, Domo EW degrada sensores).
	if ficha.has("gente"):
		caido = true
		visible = false
		return
	var arma_ia: String = str(ficha.get("arma_tipo", "canon"))
	var es_arti: bool = rama_ia == "artilleria" or arma_ia == "mlrs"
	var es_caza: bool = rama_ia == "cazacarros" or arma_ia == "atgm"
	var interferido: bool = bando == "enemigo" and op.aviacion != null and op.aviacion.en_zona_jammer(position)
	var mejor: Node2D = null
	var mejor_dist: float = 1950.0 if es_arti else (1550.0 if es_caza else (1350.0 if ficha.has("tiro") else 780.0))
	if ficha.has("tiro"):
		# Quien dispara más lejos también busca más lejos.
		mejor_dist = maxf(mejor_dist, float(ficha.tiro[3]) * 1.05)
	if bando == "aliado":
		# BUG-31: los aliados buscan pelea a La Horda desde más lejos.
		mejor_dist *= 1.3
	if interferido:
		mejor_dist *= 0.48
	var candidatos: Array[Node2D] = []
	if bando == "enemigo":
		for p_t: Node2D in op.en_pie:
			if is_instance_valid(p_t) and not p_t.caido:
				candidatos.append(p_t)
		for u_a: Node2D in op.unidades.lista:
			if is_instance_valid(u_a) and u_a != self and u_a.bando == "aliado" and not u_a.caido and u_a.agoniza < 0.0 and not u_a.oculta:
				candidatos.append(u_a)
	else:
		for u_e: Node2D in op.unidades.lista:
			if is_instance_valid(u_e) and u_e != self and u_e.bando == "enemigo" and not u_e.caido and u_e.agoniza < 0.0 and not u_e.oculta:
				# Con cañón de tanque no se persigue a lo que vuela.
				if u_e.ficha.has("vuela") and arma_ia != "autocanon":
					continue
				candidatos.append(u_e)
	var bloqueado_altura: Node2D = null
	# PERF-01: lanzar un rayo contra el mapa por cada rival, con 40 en pie, era lo más caro de la IA.
	# De cerca a lejos y como mucho cuatro rayos: el primero que se ve es el blanco.
	var orden: Array[Array] = []
	for cand: Node2D in candidatos:
		var d2: float = position.distance_squared_to(cand.position)
		if d2 < mejor_dist * mejor_dist:
			orden.append([d2, cand])
	orden.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for par: Array in orden.slice(0, 4):
		if mejor != null:
			break
		var cand: Node2D = par[1]
		var d_c: float = sqrt(float(par[0]))
		if d_c < mejor_dist:
			if op.unidades.en_humo(cand.position) or op.unidades.en_humo(position):
				continue
			if es_arti:
				if op.mundo.arco_libre(position, cand.position):
					mejor_dist = d_c
					mejor = cand
				elif bloqueado_altura == null:
					bloqueado_altura = cand
			elif op.mundo.choque(position, cand.position, 8.0).is_empty():
				mejor_dist = d_c
				mejor = cand
	if mejor == null and es_arti and bloqueado_altura != null and tramo >= senda.size():
		# BUG-14: Edificio alto bloquea el arco de MLRS/artillería -> se desplaza para despejar la línea de tiro.
		var dir_b: Vector2 = position.direction_to(bloqueado_altura.position)
		manera = "retrocede"
		_meta = position - dir_b * 260.0 + dir_b.orthogonal() * _sentido * 220.0
		_maneja = 2.4
		return
	if mejor != null:
		_objetivo = mejor
		var desv_ew: Vector2 = Vector2.from_angle(randf() * TAU) * randf_range(95.0, 210.0) if interferido else Vector2.ZERO
		_blanco = mejor.position + desv_ew
		if ficha.has("tiro") and not sin_proyectiles:
			apunta = _blanco
		if tramo >= senda.size() and not ficha.has("vuela"):
			var dir_obj: Vector2 = position.direction_to(mejor.position)
			if es_arti:
				# Artillería / MLRS mantiene distancia segura y retrocede si el enemigo cierra el cerco.
				if mejor_dist < 780.0:
					manera = "retrocede"
					_meta = position - dir_obj * 320.0
					_maneja = 2.6
				elif mejor_dist > maxf(1550.0, float(ficha.tiro[3]) * 0.9 if ficha.has("tiro") else 0.0):
					manera = "embiste"
					_meta = position + dir_obj * 220.0
					_maneja = 2.2
			elif es_caza:
				# Cazacarros / ATGM combate a distancia media-larga y evita duelo cuerpo a cuerpo.
				if mejor_dist < 620.0:
					manera = "retrocede"
					_meta = position - dir_obj * 260.0
					_maneja = 2.4
				elif mejor_dist > 1180.0:
					manera = "embiste"
					_meta = position + dir_obj * 240.0
					_maneja = 2.4
			elif rama_ia == "medio" or rama_ia == "ligero":
				# IFV / Recon flanquea lateralmente para evitar blindaje frontal de MBT.
				if mejor_dist < 320.0:
					manera = "retrocede"
					_meta = position - dir_obj * 180.0
					_maneja = 1.8
				elif mejor_dist > 640.0:
					manera = "embiste"
					_meta = position + (dir_obj + dir_obj.orthogonal() * _sentido * 0.45).normalized() * 250.0
					_maneja = 2.5
				else:
					manera = "embiste"
					_meta = position + dir_obj.orthogonal() * _sentido * 220.0
					_maneja = 2.0
			else:
				# MBT pesado lidera el empuje frontal manteniendo distancia de combate efectiva.
				if mejor_dist > 540.0:
					manera = "embiste"
					_meta = position + dir_obj * 260.0
					_maneja = 2.8
		return
	# Si no hay unidades humanas rivales a la vista y somos aliados, mantenemos compatibilidad con campaña.
	if bando == "enemigo":
		# Aproximación doctrinal respetando distancia de seguridad por rol (sin lanzarse a lo loco).
		if op.tanque != null and not op.tanque.caido and tramo >= senda.size() and not ficha.has("vuela"):
			var dist_j: float = position.distance_to(op.tanque.position)
			var dist_min: float = 1250.0 if es_arti else (920.0 if es_caza else 540.0)
			if dist_j > dist_min and dist_j < 4200.0:
				manera = "embiste"
				_meta = op.tanque.position - position.direction_to(op.tanque.position) * (dist_min * 0.85)
				_maneja = 3.0
		return
	_blanco = op.marea.cercana(position, 340.0)
	if _blanco == Vector2.INF:
		_blanco = op.marea.cercana(position + mira() * 330.0, 420.0)
	var coloso := Vector2.INF
	for c: Dictionary in op.colosos.lista:
		if c.fase != "muere" and position.distance_to(c.p) < 820.0:
			coloso = c.p
	if coloso != Vector2.INF and not ficha.has("gente"):
		_blanco = coloso
	if not ficha.has("tiro"):
		return
	# El cañón va al montón más grande que nadie más tenga ya apuntado.
	apunta = coloso
	if apunta == Vector2.INF and not sin_proyectiles:
		var ajenos := PackedVector2Array()
		for u: Node2D in op.unidades.lista:
			if u != self and u.apunta != Vector2.INF:
				ajenos.append(u.apunta)
		apunta = op.marea.sector(position, float(ficha.tiro[3]), mira(), true, ajenos)

func _disparar(delta: float) -> void:
	recarga = maxf(0.0, recarga - delta)
	_rafaga -= delta
	var foco_tiro := apunta if apunta != Vector2.INF else _blanco
	var hacia := (foco_tiro - position).angle() if foco_tiro != Vector2.INF else (vigila - position).angle() if vigila != Vector2.INF else rumbo
	if ficha.has("torreta") or ficha.has("vuela"):
		torre = rotate_toward(torre, hacia, 1.9 * delta)
		if ficha.has("vuela") and _blanco != Vector2.INF:
			rumbo = torre
	else:
		torre = hacia
	if apunta != Vector2.INF and recarga <= 0.0 and not sin_proyectiles and absf(wrapf(hacia - torre, -PI, PI)) < 0.14:
		var tira := position.distance_to(apunta)
		var seguro_aliado: bool = bando == "enemigo" or op.tanque.position.distance_to(apunta) > float(ficha.tiro[1]) + 40.0
		if tira > 150.0 and tira < float(ficha.tiro[3]) and seguro_aliado:
			recarga = float(ficha.tiro[2]) * (randf_range(0.70, 0.95) if bando == "aliado" else randf_range(0.9, 1.3))
			op.unidades.canonazo(self, apunta)
	if _rafaga > 0.0 or not ficha.has("rafaga"):
		return
	if not ficha.has("vuela") and bando == "aliado" and not op.abierto:
		# Primero se limpia a sí mismo, después al vecino que esté más cubierto.
		var c: Dictionary = op.trepadores.sucio(self, 460.0)
		if not c.is_empty():
			_rafaga = float(ficha.rafaga[1]) * randf_range(0.9, 1.5)
			var p: Vector2 = op.trepadores.lugar(c)
			op.unidades.rafaga(self, position + position.direction_to(p) * (12.0 if c.t == self else 44.0), p, 0.0)
			op.impactos.chispa(p, 16.0)
			op.trepadores.quitar(c, position.direction_to(p) * randf_range(50.0, 100.0))
			return
	# La del techo gira aparte del cañón; un fusil o un helicóptero tiran hacia donde miran.
	if _blanco == Vector2.INF or not ficha.has("torreta") and absf(wrapf((_blanco - position).angle() - torre, -PI, PI)) > 0.2:
		return
	if position.distance_to(_blanco) > float(ficha.rafaga[2]):
		return
	_rafaga = float(ficha.rafaga[1]) * randf_range(0.8, 1.3) * (9.0 if randf() < 0.07 else 1.0)
	var desde := position + position.direction_to(_blanco) * 40.0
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
		if bando == "enemigo" and not caido:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_rect(Rect2(-24, -44, 48, 5), Color(0.1, 0.1, 0.1, 0.72))
			draw_rect(Rect2(-23, -43, 46.0 * clampf(vida / maxf(1.0, maxima), 0.0, 1.0), 3), Color(0.88, 0.24, 0.20, 0.92))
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
	var base_col := Color(0.76, 0.79, 0.72) if bando == "enemigo" else Color(0.95, 0.94, 0.92)
	var tinte := base_col if agoniza < 0.0 else Color(0.62, 0.56, 0.50)
	_poner(ficha.arte, Vector2.ZERO, rumbo, ficha.largo, medio, tinte)
	if ficha.has("torreta"):
		var aro := frente() * float(ficha.aro)
		var atras := mira() * -9.0 * clampf(recarga - float(ficha.tiro[2]) + 0.5, 0.0, 1.0)
		_poner(ficha.torreta, aro + Vector2(6, 8), torre, ficha.largo_torreta, ficha.pivote, Color(0, 0, 0, 0.45))
		_poner(ficha.torreta, aro + atras, torre, ficha.largo_torreta, ficha.pivote, tinte)
	if not caido and not oculta and agoniza < 0.0 and op != null and op.atmosfera != null:
		var noche_f := smoothstep(0.28, 0.72, float(op.atmosfera.hora))
		if noche_f > 0.02:
			var l := float(ficha.largo) * 0.46
			var w := float(ficha.radio) * 0.54
			var alc := minf(float(ficha.get("luz", 480.0)) * 0.72, 390.0)
			var luz_col := Color(0.95, 0.91, 0.78, 0.14 * noche_f)
			var cero_col := Color(0.95, 0.91, 0.78, 0.0)
			draw_set_transform(Vector2.ZERO, rumbo, Vector2.ONE)
			for s: float in [-1.0, 1.0]:
				var base_f := Vector2(l, s * w)
				var cono := PackedVector2Array([base_f, Vector2(l + alc, s * (w + 68.0)), Vector2(l + alc, s * (w - 34.0))])
				var cols := PackedColorArray([luz_col, cero_col, cero_col])
				draw_polygon(cono, cols)
				draw_circle(base_f, 4.5, Color(1.0, 0.96, 0.84, 0.82 * noche_f))
				draw_circle(Vector2(-l, s * w), 3.4, Color(0.95, 0.24, 0.18, 0.65 * noche_f))
	# Barra táctica de vida e identificador de bando sobre blindados enemigos o dañados.
	if not caido and agoniza < 0.0 and (bando == "enemigo" or vida < maxima * 0.99):
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var pct: float = clampf(vida / maxf(1.0, maxima), 0.0, 1.0)
		var col_b: Color = Color(0.88, 0.24, 0.20, 0.92) if bando == "enemigo" else Color(0.45, 0.78, 0.45, 0.88)
		draw_rect(Rect2(-34, -radio - 22.0, 68, 6), Color(0.08, 0.09, 0.08, 0.76))
		draw_rect(Rect2(-33, -radio - 21.0, 66.0 * pct, 4), col_b)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
