# Izquierda: conducir, con la palanca fija en su sitio. Derecha: arrastrar para apuntar. El cañón solo dispara
# con el botón FUEGO (o al soltar la mira, según el ajuste del menú).
extends Control

signal pausa
signal mapa
signal motor
signal cambiar(cual: int)
signal mandar(orden: int)
signal artilleria(desplazamiento: Vector2)

const Mapa := preload("res://scripts/interfaz/mapa.gd")
const RADIO := 124.0
# Pasado este punto el motor ya va a fondo: el pulgar puede resbalar sin perder marcha.
const PLENO := 0.62
const RADIO_MIRA := 100.0
const BOTON := 58.0
const FUEGO := 84.0
const LLAVE := 48.0
const ORDEN := 40.0
const ORDENES := ["SÍGUEME", "DEFIENDE", "ATACA"]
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
var orden := -1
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
	var ahora := [_dedos[0], _dedos[1], _punto[0], _punto[1], mover, reversa, fuego, marcando, viendo_mapa, permite.canon, permite.artilleria, permite.motor, apagado, insiste, int(arranque * 24.0), al_soltar, int(recarga * 24.0), int(carga * 24.0), recarga >= 1.0, carga >= 1.0, get_viewport_rect().size, aliados, orden]
	if ahora != _dibujado:
		_dibujado = ahora
		queue_redraw()

func _centro_mover() -> Vector2:
	return Vector2(Mapa.margen(self) + 168.0, get_viewport_rect().size.y - 178.0)

# La dirección se mide siempre desde el centro fijo de la palanca.
func _conducir(donde: Vector2) -> void:
	var desvio := donde - _centro_mover()
	_punto[0] = _centro_mover() + desvio.limit_length(RADIO)
	var parte := desvio.length() / RADIO
	mover = Vector2.ZERO if parte < 0.15 else desvio.normalized() * lerpf(0.22, 1.0, clampf((parte - 0.15) / (PLENO - 0.15), 0.0, 1.0))

func _centro_artilleria() -> Vector2:
	var vista := get_viewport_rect().size
	return Vector2(vista.x - 118.0, vista.y * 0.36)

# Por encima de la placa de radio: más abajo taparía el retrato de quien habla.
func _centro_motor() -> Vector2:
	return _centro_mover() + Vector2(154.0, -112.0)

# La fila de la escuadra, encima de la palanca: un botón por compañero y las tres órdenes.
func _centro_escuadra(cual: int) -> Vector2:
	return Vector2(Mapa.margen(self) + 50.0 + 94.0 * cual, get_viewport_rect().size.y * 0.44)

func zona_escuadra(desde: int, hasta: int) -> Rect2:
	return Rect2(_centro_escuadra(desde), Vector2.ZERO).expand(_centro_escuadra(hasta)).grow(ORDEN + 8.0)

# Tocar a un compañero es pasar a conducirlo.
func zona_cambiar() -> Rect2:
	return zona_escuadra(0, aliados.size() - 1)

func zona_ordenes() -> Rect2:
	return zona_escuadra(aliados.size(), aliados.size() + 2)

func _centro_fuego() -> Vector2:
	var vista := get_viewport_rect().size
	return Vector2(vista.x - 168.0, vista.y - 158.0)

func _centro_pausa() -> Vector2:
	return Vector2(get_viewport_rect().size.x - 80.0, 62.0)

func _unhandled_input(evento: InputEvent) -> void:
	if not is_visible_in_tree():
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
		marca = ((donde - _centro_artilleria()) * ESCALA_APUNTADO).limit_length(1000.0)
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
	if viendo_mapa or Rect2(0.0, 0.0, Mapa.margen(self) + Mapa.LADO + 12.0, Mapa.LADO + 32.0).has_point(donde):
		mapa.emit()
		return
	if donde.distance_to(_centro_pausa()) < 56.0:
		pausa.emit()
		return
	if permite.artilleria and donde.distance_to(_centro_artilleria()) < BOTON * 1.2:
		if carga >= 1.0:
			_dedo_marca = dedo
			marcando = true
			marca = Vector2.ZERO
		return
	if permite.canon and not al_soltar and donde.distance_to(_centro_fuego()) < FUEGO * 1.15:
		_dedo_fuego = dedo
		_origen_fuego = donde
		fuego = true
		tiro = 1.3
		return
	if permite.motor and donde.distance_to(_centro_motor()) < LLAVE * 1.1:
		motor.emit()
		return
	if not aliados.is_empty():
		for i in aliados.size() + 3:
			if donde.distance_to(_centro_escuadra(i)) < ORDEN * 1.12:
				if i < aliados.size():
					cambiar.emit(i)
				else:
					mandar.emit(i - aliados.size())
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

func _boton(centro: Vector2, radio: float, nombre: String, parte: float, pulsado: bool, letra: int, icono: Callable) -> void:
	var lista := parte >= 1.0
	var tinta := Estilo.HUESO if lista else Estilo.GRIS
	Trazo.disco(self, centro, radio, Color(0.03, 0.04, 0.04, 0.66) if not pulsado else Color(0.32, 0.20, 0.06, 0.8))
	Trazo.arco(self, centro, radio - 9.0, 0.0, TAU, Color(1, 1, 1, 0.10), 1.5)
	# Aro partido en dientes: se llena mientras recarga.
	var dientes := 24
	for i in dientes:
		var a := -PI / 2.0 + TAU * i / dientes
		var lleno := (i + 1.0) / dientes <= parte + 0.001
		Trazo.arco(self, centro, radio, a + 0.035, a + TAU / dientes - 0.035, Color(Estilo.SODIO, 1.0 if lista else 0.8) if lleno else Color(1, 1, 1, 0.14), 7.0)
	icono.call(centro - Vector2(0, radio * 0.20), radio * 0.34, tinta)
	draw_string(ThemeDB.fallback_font, centro + Vector2(-radio, radio * 0.52), nombre, HORIZONTAL_ALIGNMENT_CENTER, radio * 2.0, letra, tinta)

# Proyectil de perfil: banda de cobre, cuerpo y ojiva.
func _proyectil(p: Vector2, k: float, color: Color) -> void:
	var cuerpo := PackedVector2Array([Vector2(-0.36, 1.0), Vector2(-0.36, -0.15), Vector2(-0.26, -0.62), Vector2(0.0, -1.05), Vector2(0.26, -0.62), Vector2(0.36, -0.15), Vector2(0.36, 1.0)])
	for i in cuerpo.size():
		cuerpo[i] = p + cuerpo[i] * k
	Trazo.lamina(self, PackedVector2Array([cuerpo[0], cuerpo[1], cuerpo[5], cuerpo[6]]), color)
	Trazo.lamina(self, PackedVector2Array([cuerpo[1], cuerpo[2], cuerpo[4], cuerpo[5]]), color)
	Trazo.lamina(self, PackedVector2Array([cuerpo[2], cuerpo[3], cuerpo[4]]), color)
	draw_rect(Rect2(p + Vector2(-0.46, 0.48) * k, Vector2(0.92, 0.18) * k), Estilo.SODIO)

# Tres proyectiles que caen.
func _salva(p: Vector2, k: float, color: Color) -> void:
	for d: Vector2 in [Vector2(-0.95, 0.15), Vector2(0.0, -0.25), Vector2(0.95, 0.15)]:
		var c := p + d * k
		Trazo.lamina(self, PackedVector2Array([c + Vector2(-0.24, -0.7) * k, c + Vector2(0.24, -0.7) * k, c + Vector2(0.24, 0.25) * k, c + Vector2(-0.24, 0.25) * k]), color)
		Trazo.lamina(self, PackedVector2Array([c + Vector2(0.24, 0.25) * k, c + Vector2(0.0, 0.8) * k, c + Vector2(-0.24, 0.25) * k]), color)

# Llave de contacto: el aro abierto y la raya de encender.
func _contacto(p: Vector2, k: float, color: Color) -> void:
	Trazo.arco(self, p, k * 0.9, -PI / 2.0 + 0.6, TAU - PI / 2.0 - 0.6, color, 4.0)
	draw_line(p + Vector2(0.0, -k * 1.15), p + Vector2(0.0, -k * 0.1), color, 4.0)

# Flecha tras un punto, escudo y diana.
func _sena(cual: int, p: Vector2, k: float, color: Color) -> void:
	match cual:
		0:
			for i in 2:
				var q := p + Vector2(0.0, (i - 0.6) * k * 0.9)
				Trazo.quebrada(self, PackedVector2Array([q + Vector2(-0.7, 0.5) * k, q + Vector2(0.0, -0.2) * k, q + Vector2(0.7, 0.5) * k]), color, 4.0)
		1:
			Trazo.quebrada(self, PackedVector2Array([p + Vector2(-0.75, -0.8) * k, p + Vector2(0.75, -0.8) * k, p + Vector2(0.75, 0.1) * k, p + Vector2(0.0, 1.0) * k, p + Vector2(-0.75, 0.1) * k, p + Vector2(-0.75, -0.8) * k]), color, 3.5)
		2:
			Trazo.arco(self, p, k * 0.72, 0.0, TAU, color, 3.5)
			for i in 4:
				var d := Vector2.from_angle(i * PI / 2.0)
				draw_line(p + d * k * 0.35, p + d * k * 1.1, color, 3.5)

func _escuadra() -> void:
	var fuente := ThemeDB.fallback_font
	var sordos := true
	for i in aliados.size():
		_companero(fuente, _centro_escuadra(i), aliados[i])
		sordos = sordos and aliados[i].caido
	for i in 3:
		var p := _centro_escuadra(aliados.size() + i)
		var puesta: bool = orden == i
		var color := Estilo.SODIO if puesta else (Estilo.GRIS if sordos else Estilo.HUESO)
		Trazo.disco(self, p, ORDEN, Color(0.32, 0.20, 0.06, 0.8) if puesta else Color(0.03, 0.04, 0.04, 0.66))
		Trazo.arco(self, p, ORDEN, 0.0, TAU, Color(color, 0.9 if puesta else 0.35), 3.0)
		_sena(i, p - Vector2(0, 7), 14.0, color)
		_rotulo(fuente, p, ORDENES[i], color)

func _companero(fuente: Font, c: Vector2, aliado: Dictionary) -> void:
	var tinta: Color = Estilo.ROJO.lightened(0.2) if aliado.caido else Estilo.HUESO
	Trazo.disco(self, c, ORDEN, Color(0.03, 0.04, 0.04, 0.72))
	Trazo.arco(self, c, ORDEN, 0.0, TAU, Color(1, 1, 1, 0.14), 6.0)
	# El aro es su vida; caído, lo que falta para ponerlo en marcha.
	var parte: float = aliado.auxilio if aliado.caido else aliado.vida
	if parte > 0.0:
		var color: Color = Estilo.SODIO if aliado.caido else Estilo.HUESO.lerp(Estilo.ROJO, smoothstep(0.55, 0.15, parte))
		Trazo.arco(self, c, ORDEN, -PI / 2.0, -PI / 2.0 + TAU * parte, color, 6.0)
	var plano := Datos.arte(aliado.plano)
	var t := Vector2(58.0, 58.0 * plano.get_height() / plano.get_width())
	draw_texture_rect(plano, Rect2(c - t * 0.5 - Vector2(0, 7), t), false, tinta)
	_rotulo(fuente, c, "CAÍDO" if aliado.caido else str(aliado.nombre).to_upper(), tinta)

func _rotulo(fuente: Font, c: Vector2, letra: String, color: Color) -> void:
	draw_string_outline(fuente, c + Vector2(-50, 26), letra, HORIZONTAL_ALIGNMENT_CENTER, 100, 13, 4, Color(0, 0, 0, 0.8))
	draw_string(fuente, c + Vector2(-50, 26), letra, HORIZONTAL_ALIGNMENT_CENTER, 100, 13, color)

func _palanca() -> void:
	var c := _centro_mover()
	var usada: bool = _dedos[0] != -1
	var fuerza := 1.0 if usada else 0.55
	Trazo.disco(self, c, RADIO, Color(0.03, 0.04, 0.04, 0.42 * fuerza))
	Trazo.arco(self, c, RADIO, 0.0, TAU, Color(1, 1, 1, 0.26 * fuerza), 3.0)
	Trazo.arco(self, c, RADIO * PLENO, 0.0, TAU, Color(1, 1, 1, 0.10 * fuerza), 1.5)
	for i in 4:
		var d := Vector2.from_angle(i * PI / 2.0)
		var punta := c + d * (RADIO - 12.0)
		Trazo.lamina(self, PackedVector2Array([punta, punta - d * 13.0 + d.orthogonal() * 10.0, punta - d * 13.0 - d.orthogonal() * 10.0]), Color(1, 1, 1, 0.34 * fuerza))
	var perilla: Vector2 = _punto[0] if usada else c
	if mover != Vector2.ZERO:
		var color := Color("c9705a") if reversa else Estilo.HUESO
		Trazo.arco(self, c, RADIO + 2.0, mover.angle() - 0.42, mover.angle() + 0.42, Color(color, 0.35 + 0.6 * mover.length()), 8.0)
		if reversa:
			draw_string(ThemeDB.fallback_font, c + Vector2(-60, -RADIO - 14.0), "REVERSA", HORIZONTAL_ALIGNMENT_CENTER, 120, 17, color)
	Trazo.disco(self, perilla, 46.0, Color(0.10, 0.12, 0.12, 0.85 * fuerza))
	Trazo.arco(self, perilla, 46.0, 0.0, TAU, Color(Estilo.HUESO, 0.75 * fuerza), 3.0)
	Trazo.disco(self, perilla, 9.0, Color(Estilo.HUESO, 0.5 * fuerza))

func _draw() -> void:
	if viendo_mapa:
		return
	_palanca()
	if not aliados.is_empty():
		_escuadra()
	if _dedos[1] != -1:
		Trazo.arco(self, _origen[1], RADIO_MIRA, 0.0, TAU, Color(1, 1, 1, 0.22), 3.0)
		Trazo.disco(self, _punto[1], 32.0, Color(1, 1, 1, 0.22))
	if permite.artilleria:
		_boton(_centro_artilleria(), BOTON, "SALVA", carga, marcando, 15, _salva)
	if permite.motor:
		_boton(_centro_motor(), LLAVE, "ENCENDER" if apagado else "MOTOR", arranque if apagado and arranque < 1.0 else (0.0 if apagado else 1.0), insiste, 15, _contacto)
	if permite.canon and not al_soltar:
		_boton(_centro_fuego(), FUEGO, "FUEGO", recarga, fuego, 24, _proyectil)
	var p := _centro_pausa()
	Trazo.disco(self, p, 34.0, Color(0.03, 0.04, 0.04, 0.6))
	draw_rect(Rect2(p + Vector2(-11, -13), Vector2(7, 26)), Estilo.HUESO)
	draw_rect(Rect2(p + Vector2(4, -13), Vector2(7, 26)), Estilo.HUESO)
