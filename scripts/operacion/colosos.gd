# Colosos: pastores blindados de la marea. Oyen, mandan a la manada por delante y embisten
# cuando te pillan recargando, quieto o de espaldas. Sin barra de vida: se les lee en el cuerpo.
extends Node2D

const Cerebro := preload("res://scripts/operacion/cerebro.gd")
const ANCHO := 190.0
const RADIO := 72.0
# De frente aguanta más que por el costado o la espalda.
const FRENTE := 3
const COSTADO := 2
const OIDO := 10.0
# Se queda justo fuera del alcance de un cañón medio; con la manada rota se acerca.
const PASTOREO := 640.0
const ACOSO := 300.0
const SALTO := 680.0
const AVISO := 1.2
const AMAGO := 0.8
const DANO := 90.0
const ROCE := 26.0
# Como mucho dos encima a la vez: los demás esperan su turno.
const TURNOS := 2
const PASOS := 16
# Lo que avanza en un ciclo del paso. Cargando galopa: cada zancada cubre más.
const ZANCADA := 82.4
const GALOPE := 190.0
# Aguantan el doble que antes: uno solo ya es un problema.
const AGUANTE := 1.9
# Lo que tarda en caer desde que lo matan.
const DERRUMBE := 1.9
const SAVIA := Color(0.16, 0.30, 0.06)
var op: Node
var lista: Array[Dictionary] = []
# Sitios donde uno de ellos acabó mal: durante un rato todos los evitan.
# Los que ya están muertos: se tambalean, caen y su cuerpo se queda.
var muertos: Array[Dictionary] = []
var _grune := 3.0
var peligros: Array[Dictionary] = []
var _tex: Texture2D
var _cerebro := Cerebro.new()
var _conductas := {}

func _ready() -> void:
	_tex = Datos.arte("coloso_hoja")
	var pintura := ShaderMaterial.new()
	pintura.shader = load("res://scripts/operacion/oculto.gdshader")
	material = pintura
	_conductas = {"dormir": _dormir, "buscar": _buscar, "mandar": _mandar, "pastorear": _pastorear, "amagar": _amagar, "embestir": _embestir, "retirarse": _retirarse}

func nacer(donde: Vector2, vida: float, manada: int = -1) -> void:
	vida *= AGUANTE
	var c := _cerebro.nuevo("buscar", OIDO, donde)
	c.merge({"presa": op.acosado(donde), "p": donde, "manada": manada, "g": 0.0, "vida": vida, "total": vida, "fase": "acecha", "t": 0.0, "d": Vector2.ZERO, "golpe": 0.0, "paso": randf() * TAU, "aire": randf() * TAU, "luz": 0.0,
		"descansa": randf_range(2.0, 4.0), "ansia": 0.0, "fallos": 0, "amagos": 1, "ojeo": -1, "envio": 0.0, "curado": false, "sanando": false, "jadeo": 0.0, "brillo": 1.0})
	lista.append(c)

# --- Lo que sabe ---

# Con quién se mide ahora: el que tiene más cerca de donde cree que estás. Una vez que
# se lanza no cambia de idea.
func _elegir(c: Dictionary) -> Node2D:
	if not is_instance_valid(c.presa) or c.fase == "acecha" or c.presa.caido:
		c.presa = op.acosado(c.p if op.mision.cerco else c.cree)
	return c.presa

func _sentir(c: Dictionary, delta: float) -> void:
	_cerebro.oir(c, op.ruidos, delta)
	var marea: Node = op.marea
	var cerca: Node2D = op.acosado(c.p)
	if op.mision.cerco:
		# Dentro del Cerco no hay dónde esconderse.
		_cerebro.saber(c, cerca.position, 1.0)
		return
	var visto: Node2D = null
	for t: Node2D in op.en_pie:
		var lejos: float = t.position.distance_to(c.p)
		# Apagado y sin luces, tiene que tenerte casi encima.
		if (lejos < (190.0 if op.motor_parado else 420.0) and op.atmosfera.sin_muros(c.p, t) or lejos < 900.0 and not op.motor_parado and op.atmosfera.alumbra(c.p, t) == 2) and (visto == null or t == cerca):
			visto = t
	if visto != null:
		_cerebro.saber(c, visto.position, 1.0)
	else:
		# La manada y los exploradores oyen por él.
		for g: int in [c.manada, c.ojeo]:
			if g >= 0 and marea.vivos[g] > 0 and marea.modo[g] == marea.ATACA and marea.sabe[g] == 1 and c.seguro < 0.7:
				_cerebro.saber(c, marea.centro[g], 0.7)

func _rebano(c: Dictionary) -> float:
	var g: int = c.manada
	return float(op.marea.vivos[g]) / maxf(1.0, op.marea.inicial[g]) if g >= 0 else 0.0

func _herido(c: Dictionary) -> float:
	return 1.0 - float(c.vida) / float(c.total)

func _ocupados() -> int:
	return lista.filter(func(c: Dictionary) -> bool: return c.fase != "acecha").size()

# Con el cañón cargado y apuntándole, sabe que le toca a él.
func _encanonado(c: Dictionary) -> bool:
	if not op.permite.canon:
		return false
	for t: Node2D in op.en_pie:
		if t.recarga <= 0.0 and t.mira().dot((c.p - t.position).normalized()) > 0.96:
			return true
	return false

func _a_tiro(c: Dictionary) -> bool:
	if c.seguro < 0.6 or c.descansa > 0.0 or _ocupados() >= TURNOS or not op.atmosfera.sin_muros(c.p, c.presa):
		return false
	# Mide el hueco con los hombros: no se lanza por donde no cabe.
	var ancho: Vector2 = (c.presa.position - c.p).normalized().orthogonal() * RADIO * 0.8
	if not op.atmosfera.sin_muros(c.p + ancho, c.presa) or not op.atmosfera.sin_muros(c.p - ancho, c.presa):
		return false
	# Tras dos fallos deja de tirarse desde lejos.
	return c.p.distance_to(c.presa.position) < (SALTO if c.fallos < 2 else 380.0)

# --- Cuánto le apetece cada cosa ---

func _dormir(c: Dictionary) -> float:
	return 1.0 if c.seguro < 0.3 and c.manada >= 0 and op.marea.vivos[c.manada] > 0 and op.marea.modo[c.manada] == op.marea.DUERME else 0.0

func _buscar(_c: Dictionary) -> float:
	return 0.25

func _mandar(c: Dictionary) -> float:
	return 0.5 if c.seguro >= 0.3 and c.seguro <= 0.6 and c.envio <= 0.0 and c.manada >= 0 and op.marea.vivos[c.manada] >= 30 else 0.0

func _pastorear(c: Dictionary) -> float:
	return 0.55 if c.seguro > 0.6 else 0.0

func _amagar(c: Dictionary) -> float:
	return 0.95 if c.amagos > 0 and _encanonado(c) and _a_tiro(c) else 0.0

func _embestir(c: Dictionary) -> float:
	if not _a_tiro(c):
		return 0.0
	var t: Node2D = c.presa
	var de_espaldas: bool = t.mira().dot((c.p - t.position).normalized()) < -0.2
	if _encanonado(c) and c.ansia < 6.0:
		return 0.0
	return 0.9 if t.recarga > 0.4 or absf(t.marcha) < 30.0 or de_espaldas or c.ansia > 6.0 else 0.0

# Malherido vuelve una sola vez a su grieta, si le queda alguna cerca.
func _retirarse(c: Dictionary) -> float:
	if c.curado:
		return 0.0
	return 1.0 if c.sanando or _herido(c) > 0.65 and _refugio(c) != Vector2.INF else 0.0

func _refugio(c: Dictionary) -> Vector2:
	if c.manada < 0:
		return Vector2.INF
	for o: Dictionary in op.especiales:
		if o.tipo == "grieta" and o.vivo and o.clave == op.marea.raiz[c.manada] and c.p.distance_to(o.p) < 2200.0:
			return o.p
	return Vector2.INF

# --- Lo que hace ---

func avanzar(delta: float) -> void:
	_caer(delta)
	_grunir(delta)
	if op.escena:
		# Mientras te lo presentan, respira en su sitio.
		for c in lista:
			c.aire += delta * 1.4
		queue_redraw()
		return
	for i in range(peligros.size() - 1, -1, -1):
		peligros[i].t -= delta
		if peligros[i].t <= 0.0:
			peligros.remove_at(i)
	for i in range(lista.size() - 1, -1, -1):
		var c := lista[i]
		var presa := _elegir(c)
		var hacia: Vector2 = presa.position - c.p
		if op.distancia(c.p) > 2600.0:
			lista.remove_at(i)
			continue
		for reloj: String in ["golpe", "descansa", "envio"]:
			c[reloj] -= delta
		c.luz = maxf(0.0, c.luz - delta * 6.0)
		c.aire += delta * (0.8 if c.hace == "dormir" else 5.0 if _herido(c) > 0.65 else 2.6)
		_sentir(c, delta)
		_sangrar(c, delta)
		if c.fase == "acecha":
			_cerebro.pensar(c, _conductas, delta)
			_actuar(c, delta)
		else:
			_atacar(c, hacia, delta)
		if c.golpe <= 0.0:
			# Se lleva por delante a cualquiera, aunque no fuera a por él.
			for t: Node2D in op.perseguidos:
				if is_instance_valid(t) and t.position.distance_to(c.p) < RADIO + t.radio:
					_chocar(c, t)
					break
	queue_redraw()

# Se oye antes de verlo: un gruñido tan grave que se nota en la mano.
func _grunir(delta: float) -> void:
	_grune -= delta
	if _grune > 0.0:
		return
	_grune = randf_range(2.6, 4.6)
	var lejos := INF
	for c in lista:
		if c.hace != "dormir":
			lejos = minf(lejos, op.tanque.position.distance_to(c.p))
	if lejos < 2300.0:
		var cerca := 1.0 - lejos / 2300.0
		op.sonido("rugido", lerpf(-17.0, 1.0, cerca), lerpf(0.26, 0.36, cerca))
		op.sacudida = maxf(op.sacudida, 4.5 * cerca)
		if cerca > 0.3:
			Input.vibrate_handheld(int(150.0 * cerca))

func _matar(i: int) -> void:
	var c := lista[i]
	lista.remove_at(i)
	op.cayo_coloso(c.p, c.manada)
	c.muere = 0.0
	c.cayo = false
	c.luz = 1.0
	c.fase = "muere"
	muertos.append(c)
	if muertos.size() > 14:
		muertos.pop_front()

# Primero no se lo cree: da dos pasos, sangra a chorros. Después, toneladas contra el suelo.
func _caer(delta: float) -> void:
	for c in muertos:
		if c.cayo:
			continue
		c.muere += delta
		c.luz = 0.5 + 0.5 * sin(c.muere * 40.0)
		c.paso += delta * 2.2
		c.g += sin(c.muere * 9.0) * delta * 0.9
		c.p += Vector2.from_angle(c.g) * 26.0 * delta
		for i in op.tantas(delta * 70.0):
			op.restos.soltar(c.p, Vector2.from_angle(randf() * TAU) * randf_range(80.0, 420.0), randf_range(5.0, 12.0), 0.0, randf_range(8.0, 26.0), SAVIA, op.restos.TERRON)
		if c.muere < DERRUMBE:
			continue
		c.cayo = true
		c.luz = 0.0
		var cerca: float = clampf(1.0 - op.tanque.position.distance_to(c.p) / 1700.0, 0.0, 1.0)
		op.sacudida = maxf(op.sacudida, 30.0 * cerca)
		Input.vibrate_handheld(int(380.0 * cerca))
		op.sonido("explosion", lerpf(-14.0, 2.0, cerca), 0.36)
		op.sonido("golpe", lerpf(-12.0, 4.0, cerca), 0.42)
		op.estallido.soltar_onda(c.p, 620.0, 0.0)
		op.marea.golpear(c.p, c.p, 120.0, 400.0, 60)
		op.marea.espantar(c.p, 130.0, 420.0)
		op.impactos.manchar(c.p, 330.0, 6)
		for i in op.tantas(34):
			var a := Vector2.from_angle(randf() * TAU)
			op.humo.soltar(c.p + a * 70.0, a * randf_range(90.0, 330.0), 40.0, 70.0, randf_range(1.2, 2.8), Color(0.34, 0.30, 0.25, 0.42))
			op.restos.soltar(c.p + a * 60.0, a * randf_range(120.0, 460.0), randf_range(4.0, 11.0), 0.0, randf_range(6.0, 22.0), Color(0.24, 0.21, 0.17), op.restos.TERRON)

func _actuar(c: Dictionary, delta: float) -> void:
	c.brillo = move_toward(c.brillo, 0.0 if c.hace == "dormir" else 1.0, delta * 0.7)
	c.ansia = c.ansia + delta if c.hace == "pastorear" and c.descansa <= 0.0 else 0.0
	match c.hace:
		"dormir":
			_ir(c, op.marea.centro[c.manada], 50.0, 90.0, delta)
		"buscar":
			# Camina hasta donde le pareció oírte y allí se queda escuchando.
			_ir(c, c.cree, 70.0, 130.0, delta)
		"mandar":
			c.envio = 9.0
			c.ojeo = op.marea.apartar(c.manada, maxi(4, int(op.marea.vivos[c.manada] * 0.13)), c.cree)
			op.sonido("rugido", -12.0, 1.35)
			c.hace = "buscar"
			c.cree = c.p
		"pastorear":
			_empujar_manada(c)
			# Si te le escapas aprieta el paso para no perder a la manada.
			_ir(c, _puesto_de_pastor(c), 110.0 if c.p.distance_to(c.cree) < 900.0 else 175.0, 50.0, delta)
		"retirarse":
			_curarse(c, delta)
		"amagar":
			# Hasta que no embista dos veces de verdad, no vuelve a amagar.
			c.amagos = -1
			_encender(c, "amaga", AMAGO, 0.10)
		"embestir":
			_encender(c, "anuncia", AVISO, 0.16)

# Deja a la manada entre los dos, y no vuelve a pisar donde ya le hicieron daño.
func _puesto_de_pastor(c: Dictionary) -> Vector2:
	var tu: Vector2 = c.cree
	var aleja: Vector2 = (c.p - tu).normalized()
	var entera := _rebano(c) >= 0.5
	if entera:
		var suya: Vector2 = op.marea.centro[c.manada] - tu
		if suya.length() > 160.0:
			aleja = suya.normalized()
	# No se planta: va y viene a tu alrededor buscándote el costado.
	aleja = aleja.rotated(0.55 * sin(c.aire * 0.17))
	# Si se le agotó la paciencia, se acerca aunque la manada siga entera.
	var sitio := tu + aleja * (PASTOREO if entera and c.ansia < 6.0 else ACOSO)
	for z in peligros:
		if sitio.distance_to(z.p) < 220.0:
			sitio += aleja.orthogonal() * 300.0
	return sitio

func _empujar_manada(c: Dictionary) -> void:
	var g: int = c.manada
	var marea: Node = op.marea
	if g < 0 or marea.vivos[g] <= 0 or (marea.modo[g] != marea.DUERME and marea.modo[g] != marea.VAGA):
		return
	if c.seguro > 0.85 and c.p.distance_to(c.cree) < 1000.0:
		op.manadas.detectar(g)
	else:
		marea.modo[g] = marea.VAGA
		marea.meta[g] = c.cree
		marea.brio[g] = 1.6

func _curarse(c: Dictionary, delta: float) -> void:
	var nido := _refugio(c)
	if nido == Vector2.INF:
		# Se la cerraron: ya solo le queda pelear.
		c.curado = true
		c.sanando = false
		c.hace = "pastorear"
		return
	if c.p.distance_to(nido) > 190.0:
		_ir(c, nido, 110.0, 150.0, delta)
		return
	c.sanando = true
	c.vida += float(c.total) * 0.05 * delta
	if c.vida >= float(c.total) * 0.5:
		c.curado = true
		c.sanando = false

# Camina hacia un sitio rodeando muros; al llegar se planta mirando hacia donde te cree.
func _ir(c: Dictionary, sitio: Vector2, rapidez: float, basta: float, delta: float) -> void:
	var va: Vector2 = sitio - c.p
	var mira: Vector2 = c.cree - c.p
	if va.length() > basta:
		var por := va.normalized()
		# El campo de rutas lleva hacia el vehículo más próximo: solo sirve si va hacia allí.
		if por.dot((op.acosado(c.p).position - c.p).normalized()) > 0.3:
			por = op.mundo.rutas_anchas.rumbo(c.p, op.mundo.rutas.rumbo(c.p, por))
		# Malherido cojea: una zancada sí y otra no.
		var cojea := 0.62 + 0.30 * sin(c.paso * 0.5) if _herido(c) > 0.65 else 1.0
		var antes: Vector2 = c.p
		mira = por
		# Pesa demasiado para andar de lado: primero gira, y avanza hacia donde mira.
		var frente := Vector2.from_angle(c.g)
		c.p = op.mundo.rutas.deslizar(c.p, c.p + frente * maxf(0.0, frente.dot(por)) * rapidez * delta * cojea * (0.75 + 0.35 * absf(sin(c.paso))))
		_pisar(c, antes, ZANCADA)
	if mira.length_squared() > 1.0:
		c.g = lerp_angle(c.g, mira.angle(), minf(1.0, 3.0 * delta))

# El paso avanza con lo que recorre. Cada medio ciclo cae una mano: huella, polvo y golpe sordo.
func _pisar(c: Dictionary, antes: Vector2, zancada: float) -> void:
	var va: float = c.paso + TAU * antes.distance_to(c.p) / zancada
	if int(va / PI) != int(c.paso / PI):
		var lado := 1.0 if int(va / PI) % 2 == 0 else -1.0
		var d := Vector2.from_angle(c.g)
		op.pisoton(c.p + d * 78.0 + d.orthogonal() * 58.0 * lado, c.g, 1.0 if zancada == ZANCADA else 1.7)
		op.mundo.hundir(c.p - d * 62.0 - d.orthogonal() * 48.0 * lado, c.g)
	c.paso = va

func _cuadro(c: Dictionary) -> Rect2:
	var n := int(fposmod(c.paso / TAU, 1.0) * PASOS) % PASOS
	return Rect2((n % 4) * 256.0, int(n / 4) * 224.0, 256.0, 224.0)

func _encender(c: Dictionary, fase: String, dura: float, brilla: float) -> void:
	c.fase = fase
	c.t = dura
	c.brillo = 1.0
	op.sonido("rugido", -2.0, 1.0 if fase == "anuncia" else 1.25)
	op.voces.coloso(c)
	# La embestida siempre se ve venir, incluso a oscuras.
	op.atmosfera.destello(c.p, 330.0, Color(0.34, 0.90, 0.08, brilla), dura, 0.95)

func _atacar(c: Dictionary, hacia: Vector2, delta: float) -> void:
	c.t -= delta
	var antes: Vector2 = c.p
	match c.fase:
		"anuncia", "amaga":
			var rumbo := hacia.angle()
			if c.fallos >= 2 and c.fase == "anuncia":
				# Ya aprendió: no va adonde estás, va adonde vas a estar.
				var luego: Vector2 = hacia + c.presa.impulso * (hacia.length() / 640.0)
				rumbo += clampf(angle_difference(rumbo, luego.angle()), -deg_to_rad(25.0), deg_to_rad(25.0))
			c.g = lerp_angle(c.g, rumbo, minf(1.0, 5.0 * delta))
			if c.t <= 0.0:
				c.d = Vector2.from_angle(c.g)
				if c.fase == "amaga":
					c.fase = "finta"
					c.t = 0.36
					return
				c.fase = "embiste"
				c.t = 0.95
				op.atmosfera.destello(c.p, 420.0, Color(0.46, 1.0, 0.12, 0.22), 0.7, 0.95)
		"finta":
			# Arranca, frena en seco y espera a que gastes el disparo.
			c.p = op.mundo.rutas.deslizar(c.p, c.p + c.d * 420.0 * delta)
			if c.t <= 0.0:
				_acabar(c, "pastorear", 0.5)
		"embiste":
			c.p += c.d * 640.0 * delta
			if op.arrollar(c.p, 78.0):
				# Se estrella contra algo que no cede: queda aturdido.
				c.p -= c.d * 26.0
				temer(c.p)
				_fallar(c, 4.5)
			elif c.t <= 0.0:
				_fallar(c, randf_range(3.0, 4.5))
	_pisar(c, antes, GALOPE)

func _fallar(c: Dictionary, descansa: float) -> void:
	c.fallos += 1
	c.amagos = mini(c.amagos + 1, 1)
	_acabar(c, "pastorear", descansa)

func _acabar(c: Dictionary, hace: String, descansa: float) -> void:
	c.fase = "acecha"
	c.hace = hace
	c.lleva = 0.0
	c.descansa = descansa
	c.ansia = 0.0

func _chocar(c: Dictionary, t: Node2D) -> void:
	var fuerte: bool = c.fase == "embiste"
	c.golpe = 1.1
	op.herir(DANO if fuerte else ROCE, c.p, fuerte, t)
	op.empujar((t.position - c.p).normalized() * (46.0 if fuerte else 16.0), t)
	if fuerte:
		c.fallos = 0
		c.amagos = mini(c.amagos + 1, 1)
		_acabar(c, "pastorear", 3.0)

func temer(donde: Vector2) -> void:
	peligros.append({"p": donde, "t": 40.0})
	if peligros.size() > 3:
		peligros.pop_front()

# El daño se lee en el cuerpo: gotea, deja rastro y al final cojea y resuella.
func _sangrar(c: Dictionary, delta: float) -> void:
	var herido := _herido(c)
	if herido > 0.3 and randf() < delta * 11.0 * herido:
		op.restos.soltar(c.p, Vector2.from_angle(randf() * TAU) * randf_range(30.0, 150.0), randf_range(4.0, 9.0), 0.0, randf_range(5.0, 12.0), SAVIA, op.restos.TERRON)
	if herido <= 0.65:
		return
	c.jadeo -= delta
	if c.jadeo <= 0.0:
		c.jadeo = randf_range(1.8, 2.8)
		op.sonido("rugido", lerpf(-12.0, -26.0, clampf(c.p.distance_to(op.tanque.position) / 1400.0, 0.0, 1.0)), 0.55)
		for i in op.tantas(4):
			op.humo.soltar(c.p + Vector2.from_angle(c.g) * 78.0, Vector2.from_angle(c.g + randf_range(-0.4, 0.4)) * randf_range(40.0, 120.0), 12.0, 34.0, 1.1, Color(0.42, 0.50, 0.38, 0.30))

# Cayó la grieta de su manada: el Coloso se apaga con ella.
func apagar(donde: Vector2, radio: float, clave: int, todos: bool = false) -> void:
	for i in range(lista.size() - 1, -1, -1):
		var c := lista[i]
		if (todos or c.manada >= 0 and op.marea.raiz[c.manada] == clave) and c.p.distance_to(donde) < radio:
			_matar(i)

# `desde` es de dónde viene el disparo; sin él (artillería, barriles) cuenta como costado.
# Lo que no penetra hace solo el 30 % del daño, salta en chispas y suena a seco.
# Lo que penetra de sobra entra hasta dentro: por eso conviene buscarle el costado.
func golpear(a: Vector2, b: Vector2, radio: float, dano: float, penetracion: int, desde: Vector2 = Vector2.INF) -> int:
	var golpes := 0
	for i in range(lista.size() - 1, -1, -1):
		var c := lista[i]
		var cerca := Geometry2D.get_closest_point_to_segment(c.p, a, b)
		if cerca.distance_to(c.p) > RADIO + radio:
			continue
		golpes += 1
		var viene: Vector2 = (desde - c.p).normalized() if desde != Vector2.INF else Vector2.from_angle(randf() * TAU)
		var de_frente: bool = desde != Vector2.INF and viene.dot(Vector2.from_angle(c.g)) > 0.64
		var blindaje := FRENTE if de_frente else COSTADO
		var entra := penetracion >= blindaje
		c.vida -= dano * (0.3 if not entra else 1.25 if penetracion > blindaje else 1.0)
		c.luz = 1.0
		_marcar_golpe(c, viene, entra, dano > 30.0)
		if desde != Vector2.INF:
			# El dolor dice de dónde vino.
			_cerebro.saber(c, desde, 1.0)
		if dano > 200.0:
			temer(c.p)
		if c.vida <= 0.0:
			_matar(i)
	return golpes

func _marcar_golpe(c: Dictionary, viene: Vector2, entra: bool, grande: bool) -> void:
	var p: Vector2 = c.p + viene * RADIO * 0.8
	if entra:
		for i in op.tantas(14 if grande else 2):
			op.restos.soltar(p, viene.rotated(randf_range(-0.8, 0.8)) * randf_range(160.0, 520.0), randf_range(4.0, 10.0), 0.0, randf_range(6.0, 20.0), Color(0.06, 0.075, 0.05), op.restos.TERRON)
		if grande:
			_abrir_herida(c, viene)
			op.impactos.salpicar(p, viene, 62.0)
			op.humo.soltar(p, viene * 90.0, 26.0, 60.0, 0.7, Color(0.20, 0.34, 0.08, 0.5))
		return
	for i in op.tantas(9 if grande else 0.8):
		op.fuego.soltar(p, viene.rotated(randf_range(-1.1, 1.1)) * randf_range(180.0, 620.0), randf_range(2.5, 4.5), 0.0, randf_range(0.15, 0.4), Color(1.0, 0.82, 0.5), op.fuego.CHISPA)
	if grande:
		op.sonido("golpe", 2.0, 1.7)

# La herida se queda en la carne, por el lado que miraba al disparo. Las últimas son peores.
func _abrir_herida(c: Dictionary, viene: Vector2) -> void:
	if not c.has("heridas"):
		c["heridas"] = []
	var lado := viene.rotated(-c.g)
	var p := Vector2(lado.x * randf_range(20.0, 52.0), lado.y * randf_range(12.0, 30.0))
	var cual := 3 if _herido(c) > 0.7 else randi() % 3
	c.heridas.append([p, randf() * TAU, cual, randf_range(44.0, 58.0)])
	if c.heridas.size() > 5:
		c.heridas.pop_front()

# Al borde de la muerte la luz le falla.
func _parpadeo(c: Dictionary) -> float:
	return 1.0 if _herido(c) <= 0.65 else 0.35 + 0.65 * absf(sin(c.aire * 2.3) * sin(c.aire * 0.9))

# La savia: un hilo casi apagado en el espinazo al acechar; al cargar llena el cuerpo de la cola a la
# cabeza, y embiste cuando llega. Se dibuja sobre la niebla.
func savia(l: Node2D) -> void:
	var luz := Datos.arte("coloso_luz")
	var lado := Vector2(230.0, 201.0)
	for c in lista:
		var lejos: float = op.distancia(c.p)
		if lejos > 1250.0 or not op.atmosfera.a_la_vista(c.p):
			continue
		var lleno := 0.0
		var fuerza: float = (0.09 + 0.03 * sin(c.aire)) * c.brillo * _parpadeo(c)
		if c.fase == "anuncia":
			lleno = 1.0 - clampf(c.t / AVISO, 0.0, 1.0)
			fuerza = 0.44
		elif c.fase == "amaga" or c.fase == "finta":
			# En el amago la savia nunca llega a la cabeza: quien se fija, no dispara.
			lleno = 0.55 * (1.0 - clampf(c.t / AMAGO, 0.0, 1.0)) if c.fase == "amaga" else 0.35
			fuerza = 0.40
		elif c.fase == "embiste":
			lleno = 1.0
			fuerza = 0.52
		l.draw_set_transform(c.p, c.g, Vector2.ONE)
		l.draw_texture_rect_region(luz, Rect2(-lado * 0.5, lado), _cuadro(c), Color(lleno, 0.0, 0.0, fuerza * smoothstep(1250.0, 800.0, lejos)))
	l.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Cuencas y, al cargar, el suelo encendido por donde va a pasar.
func ojos(l: Node2D) -> void:
	for c in lista:
		var lejos: float = op.distancia(c.p)
		if lejos > 1250.0 or not op.atmosfera.a_la_vista(c.p):
			continue
		var d := Vector2.from_angle(c.g)
		var color: Color = Estilo.VENENO
		var fuerza: float = (0.15 + 0.04 * sin(c.aire)) * c.brillo * _parpadeo(c)
		if c.fase == "anuncia":
			var sube: float = 1.0 - clampf(c.t / AVISO, 0.0, 1.0)
			fuerza = 0.8 + 0.2 * sin(c.t * 30.0)
			var ancho := d.orthogonal() * 58.0
			var fin: Vector2 = c.p + d * lerpf(120.0, 600.0, sube)
			var claro := Color(color, 0.0)
			l.draw_primitive(PackedVector2Array([c.p - ancho, c.p + ancho, fin + ancho * 0.7, fin - ancho * 0.7]), PackedColorArray([Color(color, 0.24 * sube), Color(color, 0.24 * sube), claro, claro]), PackedVector2Array())
		elif c.fase == "embiste":
			fuerza = 1.0
		for lado: float in [-1.0, 1.0]:
			# En la cara, no en la nuca: la cabeza está un poco cargada a su izquierda.
			var p: Vector2 = c.p + d * 80.0 + d.orthogonal() * (6.5 * lado + 2.0)
			Trazo.halo(l, p, 15.0, Color(color, 0.5 * fuerza))
			Trazo.disco(l, p, 2.6 * op.trazo, Color(color.lerp(Color.WHITE, 0.45), fuerza))

func _draw() -> void:
	var mancha := Datos.arte("luz")
	var lado := Vector2(230.0, 201.0)
	for c in muertos:
		if not op.vista.grow(200.0).has_point(c.p):
			continue
		draw_set_transform(c.p, c.g, Vector2.ONE)
		draw_texture_rect(mancha, Rect2(-lado * 0.8, lado * 1.6), false, Color(0, 0, 0, 0.8))
		# Tumbado se ensancha y pierde el alto.
		var hunde := clampf((float(c.muere) - DERRUMBE + 0.25) / 0.25, 0.0, 1.0)
		draw_set_transform(c.p, c.g, Vector2(lerpf(1.0, 1.06, hunde), lerpf(1.0, 1.12, hunde)))
		draw_texture_rect_region(_tex, Rect2(-lado * 0.5, lado), _cuadro(c), Color(0.62, 0.60, 0.57).lerp(Color(0.30, 0.29, 0.27), hunde).lerp(Color(0.95, 1.2, 0.7), c.luz * 0.6))
	for c in lista:
		var trozo := _cuadro(c)
		# Va a ras de suelo: mancha ancha debajo y la silueta apenas corrida. Lejos, flotaría.
		draw_set_transform(c.p, c.g, Vector2.ONE)
		draw_texture_rect(mancha, Rect2(-lado * 0.74, lado * 1.48), false, Color(0, 0, 0, 0.75))
		draw_set_transform(c.p + Vector2(3, 5), c.g, Vector2.ONE * 1.02)
		draw_texture_rect_region(_tex, Rect2(-lado * 0.5, lado), trozo, Color(0, 0, 0, 0.5))
		# Respira aunque no camine.
		draw_set_transform(c.p, c.g, Vector2(1.0, 1.0 + 0.018 * sin(c.aire)))
		var tinte := Color(0.88, 0.87, 0.85).lerp(Color(1.05, 1.3, 0.85), c.luz)
		if c.fase == "anuncia":
			tinte = tinte.lerp(Color(0.86, 1.08, 0.74), 0.5 + 0.3 * sin(c.t * 22.0))
		elif c.fase == "embiste":
			tinte = Color(0.92, 1.12, 0.78)
		# Se ennegrece con cada herida.
		tinte = tinte.darkened(0.42 * _herido(c))
		draw_texture_rect_region(_tex, Rect2(-lado * 0.5, lado), trozo, tinte)
		for h: Array in c.get("heridas", []):
			draw_set_transform(c.p + h[0].rotated(c.g), c.g + h[1], Vector2.ONE)
			draw_texture_rect_region(Datos.arte("heridas"), Rect2(-h[3] * 0.5, -h[3] * 0.5, h[3], h[3]), Rect2(h[2] * 192.0, 0.0, 192.0, 192.0), Color(0.82, 0.78, 0.76).darkened(0.2 * _herido(c)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
