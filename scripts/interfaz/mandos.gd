# Izquierda: conducir, con la palanca fija en su sitio. Derecha: arrastrar para apuntar. El cañón solo dispara
# con el botón FUEGO (o al soltar la mira, según el ajuste del menú). Solo hay tres clases de botón:
# disparar, cambiar de tanque y apoyos; todos se mueven y cambian de tamaño en Opciones.
extends Control

signal pausa
signal mapa
signal motor
signal cambiar(cual: int)
signal artilleria(desplazamiento: Vector2)

const Mapa := preload("res://scripts/interfaz/mapa.gd")
# Pasado este punto el motor ya va a fondo: el pulgar puede resbalar sin perder marcha.
const PLENO := 0.62
const RADIO_MIRA := 100.0
# Radio de fábrica de cada pieza movible.
const RADIOS := {"palanca": 124.0, "fuego": 86.0, "salva": 62.0, "tanque0": 46.0, "tanque1": 46.0, "motor": 48.0}
const NOMBRES := {"palanca": "Palanca", "fuego": "Disparar", "salva": "Apoyo: artillería", "tanque0": "Cambiar al segundo tanque", "tanque1": "Cambiar al tercer tanque"}
const ESCALA_APUNTADO := 4.5
var mover := Vector2.ZERO
var apuntar := Vector2.ZERO
var apuntando := false
# FUEGO mantenido y petición de disparo que espera a la recarga o a la torreta.
var fuego := false
var tiro := 0.0
var al_soltar := false
var recarga := 1.0
var marcando := false
var viendo_mapa := false
# Los botones aparecen cuando ya te enseñaron a usarlos.
var permite := {"canon": true, "artilleria": true, "motor": true}
var marca := Vector2.ZERO
var carga := 1.0
var reversa := false
var apagado := false
var arranque := 1.0
# Empuja la palanca con el motor apagado: el botón se enciende para decir por qué no anda.
var insiste := false
# Los que no llevas tú: {nombre, plano, vida, caido, auxilio}. Vacío si vas solo.
var aliados := []
# Cómo los dejó el jugador, tal como está en la partida guardada. Lo que falta va de fábrica.
var puestos := {}
# En la pantalla de botones: cuál está elegido. Ahí no se juega, solo se dibujan.
var elegido := ""
var _alfa := 1.0
var _dibujado := []
var _dedos := [-1, -1]
var _origen := [Vector2.ZERO, Vector2.ZERO]
var _punto := [Vector2.ZERO, Vector2.ZERO]
var _dedo_marca := -1
var _dedo_fuego := -1
var _origen_fuego := Vector2.ZERO

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func soltar() -> void:
	_dedos = [-1, -1]
	_dedo_marca = -1
	_dedo_fuego = -1
	marcando = false
	apuntando = false
	fuego = false
	tiro = 0.0
	mover = Vector2.ZERO
	apuntar = Vector2.ZERO
	queue_redraw()

func _process(_delta: float) -> void:
	var ahora := [_dedos[0], _dedos[1], _punto[0], _punto[1], mover, reversa, fuego, marcando, viendo_mapa, permite.canon, permite.artilleria, permite.motor, apagado, insiste, int(arranque * 24.0), al_soltar, int(recarga * 24.0), int(carga * 24.0), recarga >= 1.0, carga >= 1.0, get_viewport_rect().size, aliados, elegido, hash(puestos)]
	if ahora != _dibujado:
		_dibujado = ahora
		queue_redraw()

func _de_fabrica(cual: String) -> Vector2:
	var v := get_viewport_rect().size
	var m := Mapa.margen(self)
	match cual:
		"palanca": return Vector2(m + 168.0, v.y - 178.0)
		"fuego": return Vector2(v.x - 160.0, v.y - 150.0)
		"salva": return Vector2(v.x - 112.0, v.y * 0.40)
		"motor": return centro("palanca") + Vector2(154.0, -112.0)
	return Vector2(m + 58.0 + 112.0 * int(cual.right(1)), v.y * 0.44)

func centro(cual: String) -> Vector2:
	if not puestos.has(cual):
		return _de_fabrica(cual)
	var v := get_viewport_rect().size
	var r := radio(cual)
	return Vector2(clampf(float(puestos[cual][0]) * v.x, r, v.x - r), clampf(float(puestos[cual][1]) * v.y, r, v.y - r))

func radio(cual: String) -> float:
	return RADIOS[cual] * (float(puestos[cual][2]) if puestos.has(cual) else 1.0)

func opacidad(cual: String) -> float:
	return float(puestos[cual][3]) if puestos.has(cual) else 1.0

# La dirección se mide siempre desde el centro fijo de la palanca.
func _conducir(donde: Vector2) -> void:
	var desvio := donde - centro("palanca")
	_punto[0] = centro("palanca") + desvio.limit_length(radio("palanca"))
	var parte := desvio.length() / radio("palanca")
	mover = Vector2.ZERO if parte < 0.15 else desvio.normalized() * lerpf(0.22, 1.0, clampf((parte - 0.15) / (PLENO - 0.15), 0.0, 1.0))

# Tocar a un compañero es pasar a conducirlo.
func zona_cambiar() -> Rect2:
	var r := Rect2(centro("tanque0"), Vector2.ZERO)
	for i in mini(aliados.size(), 2):
		r = r.expand(centro("tanque%d" % i))
	return r.grow(radio("tanque0") + 8.0)

func _toca(cual: String, donde: Vector2) -> bool:
	return donde.distance_to(centro(cual)) < maxf(radio(cual) * 1.15, 44.0)

func _centro_pausa() -> Vector2:
	return Vector2(get_viewport_rect().size.x - 80.0, 62.0)

func _unhandled_input(evento: InputEvent) -> void:
	if not is_visible_in_tree() or elegido != "":
		return
	if evento is InputEventScreenTouch:
		if evento.pressed:
			_tocar(evento.index, evento.position)
		else:
			_levantar(evento.index)
	elif evento is InputEventScreenDrag:
		_arrastrar(evento.index, evento.position)

func _arrastrar(dedo: int, donde: Vector2) -> void:
	if dedo == _dedo_marca:
		marca = ((donde - centro("salva")) * ESCALA_APUNTADO).limit_length(1000.0)
	if dedo == _dedo_fuego and _dedos[1] == -1:
		# Sin levantar el dedo de FUEGO también se corrige la puntería.
		var corre := donde - _origen_fuego
		# Margen amplio: rodar el pulgar al pulsar no debe mover la mira.
		if corre.length() > 46.0 or apuntando:
			apuntando = corre.length() > 30.0
			apuntar = _limpio((corre - corre.normalized() * 26.0) / RADIO_MIRA) if apuntando else Vector2.ZERO
	if _dedos[0] == dedo:
		_conducir(donde)
	if _dedos[1] == dedo:
		var desvio: Vector2 = donde - _origen[1]
		if desvio.length() > RADIO_MIRA:
			# Aquí la base sí sigue al dedo: cambiar de sentido no obliga a volver al centro.
			_origen[1] = donde - desvio.limit_length(RADIO_MIRA)
			desvio = desvio.limit_length(RADIO_MIRA)
		_punto[1] = _origen[1] + desvio
		apuntar = _limpio(desvio / RADIO_MIRA)
		apuntando = apuntar != Vector2.ZERO

func _limpio(valor: Vector2) -> Vector2:
	var largo := minf(valor.length(), 1.0)
	if largo < 0.12:
		return Vector2.ZERO
	return valor.normalized() * (largo - 0.12) / 0.88

func _tocar(dedo: int, donde: Vector2) -> void:
	if viendo_mapa:
		return
	if Rect2(0.0, 0.0, Mapa.margen(self) + Mapa.LADO + 12.0, Mapa.LADO + 32.0).has_point(donde):
		mapa.emit()
		return
	if donde.distance_to(_centro_pausa()) < 56.0:
		pausa.emit()
		return
	if permite.artilleria and _toca("salva", donde):
		if carga >= 1.0:
			_dedo_marca = dedo
			marcando = true
			marca = Vector2.ZERO
		return
	if permite.canon and not al_soltar and _toca("fuego", donde):
		_dedo_fuego = dedo
		_origen_fuego = donde
		fuego = true
		tiro = 1.3
		return
	if permite.motor and _toca("motor", donde):
		motor.emit()
		return
	for i in mini(aliados.size(), 2):
		if _toca("tanque%d" % i, donde):
			cambiar.emit(i)
			return
	var lado := 0 if donde.x < get_viewport_rect().size.x * 0.5 else 1
	if _dedos[lado] == -1:
		_dedos[lado] = dedo
		_origen[lado] = donde
		_punto[lado] = donde
		if lado == 0:
			_conducir(donde)

func _levantar(dedo: int) -> void:
	if dedo == _dedo_marca:
		_dedo_marca = -1
		marcando = false
		# Soltar sin arrastrar cancela la petición.
		if marca.length() > 90.0:
			artilleria.emit(marca)
	if dedo == _dedo_fuego:
		_dedo_fuego = -1
		fuego = false
		if _dedos[1] == -1:
			apuntando = false
			apuntar = Vector2.ZERO
	if _dedos[0] == dedo:
		_dedos[0] = -1
		mover = Vector2.ZERO
	if _dedos[1] == dedo:
		_dedos[1] = -1
		if al_soltar and apuntar.length() > 0.1:
			tiro = 1.8
		apuntando = false
		apuntar = Vector2.ZERO

func _c(color: Color, parte: float = 1.0) -> Color:
	return Color(color, color.a * parte * _alfa)

# El mismo aviso que marca dónde cae la artillería, hecho botón: disco oscuro, aro partido que se
# va encendiendo mientras recarga y cuatro puntas que se cierran al pulsar.
func _boton(cual: String, parte: float, pulsado: bool) -> void:
	var p := centro(cual)
	var r := radio(cual) * (0.95 if pulsado else 1.0)
	_alfa = opacidad(cual)
	var lista := parte >= 1.0
	var tinta := Color(1.0, 0.86, 0.60) if pulsado else Estilo.SODIO if lista else Estilo.GRIS
	Trazo.disco(self, p, r + 3.0, _c(Color(0, 0, 0, 0.30)))
	Trazo.disco(self, p, r, _c(Color(0.16, 0.13, 0.08, 0.80) if pulsado else Color(0.05, 0.06, 0.06, 0.68)))
	for i in 24:
		var a := -PI / 2.0 + i * TAU / 24.0
		var viva := i < parte * 24.0
		Trazo.arco(self, p, r - 3.0, a + 0.04, a + TAU / 24.0 - 0.04, _c(tinta if viva else Color(Estilo.GRIS, 0.35)), 5.0 if viva else 3.0, 3)
	for i in 4:
		var d := Vector2.from_angle(i * PI / 2.0 + PI / 4.0)
		var q := p + d * (r * (0.74 if pulsado else 0.82))
		Trazo.lamina(self, PackedVector2Array([q - d * r * 0.15, q + d.orthogonal() * r * 0.07, q - d.orthogonal() * r * 0.07]), _c(tinta, 0.85))
	if cual == "fuego":
		_proyectil(p, r * 0.62, tinta)
	elif cual == "salva":
		for x: float in [-0.30, 0.30, 0.0]:
			_proyectil(p + Vector2(x * r, r * (0.02 if x == 0.0 else 0.10)), r * (0.52 if x == 0.0 else 0.42), tinta)
	elif cual == "motor":
		_rotulo(p + Vector2(0, -18), "ENCENDER" if apagado else "MOTOR", tinta)

# Una munición de pie, con la punta hacia arriba y sus dos bandas.
func _proyectil(p: Vector2, alto: float, tinta: Color) -> void:
	var a := alto * 0.21
	var arriba := p.y - alto * 0.12
	var abajo := p.y + alto * 0.62
	draw_rect(Rect2(p.x - a, arriba, a * 2.0, abajo - arriba), _c(tinta))
	var antes := Vector2(a, arriba)
	for i in 6:
		var u := (i + 1) / 6.0
		var ahora := Vector2(a * (1.0 - u * u), arriba - alto * 0.56 * u)
		Trazo.lamina(self, PackedVector2Array([Vector2(p.x - antes.x, antes.y), Vector2(p.x + antes.x, antes.y), Vector2(p.x + ahora.x, ahora.y), Vector2(p.x - ahora.x, ahora.y)]), _c(tinta))
		antes = ahora
	for y: float in [0.05, 0.44]:
		draw_rect(Rect2(p.x - a, p.y + alto * y, a * 2.0, alto * 0.07), _c(Color(0.05, 0.05, 0.05, 0.85)))

# Un compañero: el aro es su vida; caído, lo que falta para ponerlo en marcha.
func _companero(cual: String, aliado: Dictionary) -> void:
	var c := centro(cual)
	var r := radio(cual)
	_alfa = opacidad(cual)
	var tinta: Color = Estilo.ROJO.lightened(0.2) if aliado.caido else Estilo.HUESO
	Trazo.disco(self, c, r + 3.0, _c(Color(0, 0, 0, 0.30)))
	Trazo.disco(self, c, r, _c(Color(0.05, 0.06, 0.06, 0.68)))
	Trazo.arco(self, c, r - 3.0, 0.0, TAU, _c(Color(Estilo.GRIS, 0.35)), 3.0)
	var parte: float = aliado.auxilio if aliado.caido else aliado.vida
	if parte > 0.0:
		var color: Color = Estilo.SODIO if aliado.caido else Estilo.HUESO.lerp(Estilo.ROJO, smoothstep(0.55, 0.15, parte))
		Trazo.arco(self, c, r - 3.0, -PI / 2.0, -PI / 2.0 + TAU * parte, _c(color), 5.0)
	var plano := Datos.arte(aliado.plano)
	var t := Vector2(r * 1.42, r * 1.42 * plano.get_height() / plano.get_width())
	draw_texture_rect(plano, Rect2(c - t * 0.5 - Vector2(0, r * 0.12), t), false, _c(tinta))
	_rotulo(c + Vector2(0, r * 0.62 - 20.0), "CAÍDO" if aliado.caido else str(aliado.nombre).to_upper(), tinta)

func _rotulo(c: Vector2, letra: String, color: Color) -> void:
	var fuente := ThemeDB.fallback_font
	draw_string_outline(fuente, c + Vector2(-50, 24), letra, HORIZONTAL_ALIGNMENT_CENTER, 100, 14, 4, _c(Color(0, 0, 0, 0.8)))
	draw_string(fuente, c + Vector2(-50, 24), letra, HORIZONTAL_ALIGNMENT_CENTER, 100, 14, _c(color))

func _palanca() -> void:
	var c := centro("palanca")
	var r := radio("palanca")
	_alfa = opacidad("palanca")
	var usada: bool = _dedos[0] != -1
	var fuerza := 1.0 if usada else 0.6
	Trazo.disco(self, c, r, _c(Color(0.05, 0.06, 0.06, 0.46), fuerza))
	for i in 24:
		var a := i * TAU / 24.0
		Trazo.arco(self, c, r - 3.0, a + 0.03, a + TAU / 24.0 - 0.03, _c(Color(Estilo.HUESO, 0.40), fuerza), 3.0, 3)
	for i in 4:
		var d := Vector2.from_angle(i * PI / 2.0)
		var punta := c + d * (r - 14.0)
		Trazo.lamina(self, PackedVector2Array([punta, punta - d * 13.0 + d.orthogonal() * 10.0, punta - d * 13.0 - d.orthogonal() * 10.0]), _c(Color(Estilo.SODIO, 0.65), fuerza))
	var perilla: Vector2 = _punto[0] if usada else c
	if mover != Vector2.ZERO:
		var color := Color("c9705a") if reversa else Estilo.SODIO
		Trazo.arco(self, c, r - 3.0, mover.angle() - 0.42, mover.angle() + 0.42, _c(Color(color, 0.35 + 0.6 * mover.length())), 7.0)
		if reversa:
			draw_string(ThemeDB.fallback_font, c + Vector2(-60, -r - 14.0), "REVERSA", HORIZONTAL_ALIGNMENT_CENTER, 120, 17, _c(color))
	Trazo.disco(self, perilla, r * 0.37, _c(Color(0.10, 0.12, 0.12, 0.85), fuerza))
	Trazo.arco(self, perilla, r * 0.37 - 2.0, 0.0, TAU, _c(Color(Estilo.HUESO, 0.75), fuerza), 3.0)
	Trazo.disco(self, perilla, r * 0.07, _c(Color(Estilo.HUESO, 0.6), fuerza))

func _draw() -> void:
	if viendo_mapa:
		return
	_palanca()
	for i in mini(aliados.size(), 2):
		_companero("tanque%d" % i, aliados[i])
	_alfa = 1.0
	if _dedos[1] != -1:
		Trazo.arco(self, _origen[1], RADIO_MIRA, 0.0, TAU, Color(1, 1, 1, 0.22), 3.0)
		Trazo.disco(self, _punto[1], 32.0, Color(1, 1, 1, 0.22))
	if permite.artilleria:
		_boton("salva", carga, marcando)
	if permite.motor:
		_boton("motor", arranque if apagado else 1.0, insiste)
	if permite.canon and not al_soltar:
		_boton("fuego", recarga, fuego)
	_alfa = 1.0
	if elegido != "":
		var r := radio(elegido) + 12.0
		for i in 4:
			var a := i * PI / 2.0
			Trazo.arco(self, centro(elegido), r, a + 0.3, a + PI / 2.0 - 0.3, Color.WHITE, 3.0)
		return
	var p := _centro_pausa()
	Trazo.disco(self, p, 32.0, Color(0.05, 0.06, 0.06, 0.62))
	Trazo.arco(self, p, 30.0, 0.0, TAU, Color(Estilo.HUESO, 0.4), 2.5)
	draw_rect(Rect2(p + Vector2(-9, -11), Vector2(6, 22)), Estilo.HUESO)
	draw_rect(Rect2(p + Vector2(3, -11), Vector2(6, 22)), Estilo.HUESO)
