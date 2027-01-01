# Izquierda: conducir, con la palanca fija en su sitio. Derecha: arrastrar para apuntar. El cañón solo dispara
# con el botón FUEGO (o al soltar la mira, según el ajuste del menú). Estilo minimalista translúcido moderno
# con anillos finos; conserva exactamente las posiciones, tamaños y opacidades guardadas en Opciones (`puestos`).
extends Control

signal pausa
signal mapa
signal cambiar(cual: int)
signal artilleria(desplazamiento: Vector2)
signal a10(desplazamiento: Vector2)
signal geran3(desplazamiento: Vector2)
signal nuke(desplazamiento: Vector2)
signal cable
signal cambiar_mun
signal cambiar_mg

const Mapa := preload("res://scripts/interfaz/mapa.gd")
# Pasado este punto el motor ya va a fondo: el pulgar puede resbalar sin perder marcha.
const PLENO := 0.62
const RADIO_MIRA := 100.0
# Radio de fábrica de cada pieza movible.
const RADIOS := {"palanca": 124.0, "fuego": 86.0, "salva": 62.0, "a10": 54.0, "geran3": 54.0, "nuke": 54.0, "tanque0": 46.0, "tanque1": 46.0, "cable": 50.0, "mun": 42.0, "mun_mg": 38.0}
const NOMBRES := {"palanca": "Palanca", "fuego": "Disparar", "salva": "Apoyo: artillería 155 mm", "a10": "Apoyo aéreo A-10", "geran3": "Salva de Drones Geran-3", "nuke": "Nuclear Táctica (0.5 kT)", "tanque0": "Cambiar al segundo tanque", "tanque1": "Cambiar al tercer tanque", "cable": "Remolcar aliado", "mun": "Munición cañón (AP/HE/HEAT/Humo)", "mun_mg": "Munición MG (FMJ/AP-I)"}
const ESCALA_APUNTADO := 4.5
var etiqueta_mun: String = "APFSDS"
var etiqueta_mg: String = "FMJ"
var mover := Vector2.ZERO
var apuntar := Vector2.ZERO
var apuntando := false
# FUEGO mantenido y petición de disparo que espera a la recarga o a la torreta.
var fuego := false
var tiro := 0.0
var al_soltar := false
var recarga := 1.0
var marcando := false
var marcando_a10 := false
var marcando_geran := false
var marcando_nuke := false
var viendo_mapa := false
# Los botones aparecen cuando ya te enseñaron a usarlos.
var permite := {"canon": true, "artilleria": true, "a10": false, "geran3": false, "nuke": false}
var marca := Vector2.ZERO
var marca_a10 := Vector2.ZERO
var marca_geran := Vector2.ZERO
var marca_nuke := Vector2.ZERO
var carga := 1.0
var carga_a10 := 1.0
var carga_geran := 1.0
var carga_nuke := 1.0
var hay_remolque := false
var remolcando := false
var reversa := false
var apagado := false
var arranque := 1.0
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
var _dedo_a10 := -1
var _dedo_geran := -1
var _dedo_nuke := -1
var _dedo_fuego := -1
var _origen_fuego := Vector2.ZERO

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func soltar() -> void:
	_dedos = [-1, -1]
	_dedo_marca = -1
	_dedo_a10 = -1
	_dedo_geran = -1
	_dedo_nuke = -1
	_dedo_fuego = -1
	marcando = false
	marcando_a10 = false
	marcando_geran = false
	marcando_nuke = false
	marca_a10 = Vector2.ZERO
	marca_geran = Vector2.ZERO
	marca_nuke = Vector2.ZERO
	apuntando = false
	fuego = false
	tiro = 0.0
	mover = Vector2.ZERO
	apuntar = Vector2.ZERO
	queue_redraw()

func _process(_delta: float) -> void:
	var ver_a10 := bool(permite.get("a10", false))
	var ver_geran := bool(permite.get("geran3", false))
	var ver_nuke := bool(permite.get("nuke", false))
	var ahora := [
		_dedos[0], _dedos[1], _punto[0], _punto[1], mover, reversa, fuego,
		marcando, marcando_a10, marcando_geran, marcando_nuke, viendo_mapa,
		bool(permite.get("canon", true)), bool(permite.get("artilleria", true)), ver_a10, ver_geran, ver_nuke,
		hay_remolque, remolcando,
		al_soltar,
		int(recarga * 24.0), int(carga * 24.0), int(carga_a10 * 24.0), int(carga_geran * 24.0), int(carga_nuke * 24.0),
		recarga >= 1.0, carga >= 1.0, carga_a10 >= 1.0, carga_geran >= 1.0, carga_nuke >= 1.0,
		get_viewport_rect().size, aliados, elegido, hash(puestos), etiqueta_mun, etiqueta_mg
	]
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
		"a10": return Vector2(v.x - 112.0, v.y * 0.40 + 136.0)
		"geran3": return Vector2(v.x - 236.0, v.y * 0.40 + 68.0)
		"nuke": return Vector2(v.x - 236.0, v.y * 0.40 - 60.0)
		"mun": return Vector2(v.x - 294.0, v.y - 112.0)
		"mun_mg": return Vector2(v.x - 294.0, v.y - 204.0)
		"cable": return centro("palanca") + Vector2(214.0, 22.0)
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
	if dedo == _dedo_a10:
		marca_a10 = ((donde - centro("a10")) * ESCALA_APUNTADO).limit_length(1150.0)
	if dedo == _dedo_geran:
		marca_geran = ((donde - centro("geran3")) * ESCALA_APUNTADO).limit_length(1150.0)
	if dedo == _dedo_nuke:
		marca_nuke = ((donde - centro("nuke")) * ESCALA_APUNTADO).limit_length(1400.0)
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
	if bool(permite.get("artilleria", true)) and _toca("salva", donde):
		if carga >= 1.0:
			_dedo_marca = dedo
			marcando = true
			marca = Vector2.ZERO
		return
	if bool(permite.get("a10", false)) and _toca("a10", donde):
		if carga_a10 >= 1.0:
			_dedo_a10 = dedo
			marcando_a10 = true
			marca_a10 = Vector2.ZERO
		return
	if bool(permite.get("geran3", false)) and _toca("geran3", donde):
		if carga_geran >= 1.0:
			_dedo_geran = dedo
			marcando_geran = true
			marca_geran = Vector2.ZERO
		return
	if bool(permite.get("nuke", false)) and _toca("nuke", donde):
		if carga_nuke >= 1.0:
			_dedo_nuke = dedo
			marcando_nuke = true
			marca_nuke = Vector2.ZERO
		return
	if bool(permite.get("canon", true)) and not al_soltar and _toca("fuego", donde):
		_dedo_fuego = dedo
		_origen_fuego = donde
		fuego = true
		tiro = 1.3
		return
	if (hay_remolque or remolcando) and _toca("cable", donde):
		cable.emit()
		return
	if bool(permite.get("canon", true)) and _toca("mun", donde):
		cambiar_mun.emit()
		return
	if bool(permite.get("canon", true)) and _toca("mun_mg", donde):
		cambiar_mg.emit()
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
	if dedo == _dedo_a10:
		_dedo_a10 = -1
		marcando_a10 = false
		if marca_a10.length() > 90.0:
			a10.emit(marca_a10)
	if dedo == _dedo_geran:
		_dedo_geran = -1
		marcando_geran = false
		if marca_geran.length() > 90.0:
			geran3.emit(marca_geran)
	if dedo == _dedo_nuke:
		_dedo_nuke = -1
		marcando_nuke = false
		if marca_nuke.length() > 90.0:
			nuke.emit(marca_nuke)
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

# Minimalist translucent tactical button: frosted glass backing, thin outer hairline ring,
# crisp progress arc and clean vector iconography.
func _boton(cual: String, parte: float, pulsado: bool) -> void:
	var p := centro(cual)
	var r := radio(cual) * (0.94 if pulsado else 1.0)
	_alfa = opacidad(cual)
	var lista := parte >= 1.0
	var acento := Color("e6a955")
	if cual == "a10":
		acento = Color("f0be73")
	elif cual == "cable":
		acento = Color("7bc7a4") if remolcando else Color("e0b26c")
	var tinta := Color(1.0, 0.93, 0.80) if pulsado else (acento if lista else Color(0.72, 0.76, 0.78, 0.72))
	var fondo := Color(0.18, 0.14, 0.08, 0.44) if pulsado else (Color(0.05, 0.07, 0.08, 0.30) if lista else Color(0.04, 0.05, 0.06, 0.22))
	# Translucent fill + outer halo hairline
	Trazo.disco(self, p, r, _c(fondo))
	Trazo.arco(self, p, r, 0.0, TAU, _c(Color(1.0, 1.0, 1.0, 0.16 if not pulsado else 0.34)), 1.5)
	# Subtle base progress rail
	Trazo.arco(self, p, r - 5.0, 0.0, TAU, _c(Color(0.85, 0.88, 0.90, 0.12)), 2.2)
	if parte > 0.0:
		var fin := -PI / 2.0 + TAU * clampf(parte, 0.0, 1.0)
		if lista:
			Trazo.arco(self, p, r - 5.0, 0.0, TAU, _c(Color(tinta, 0.82 if pulsado else 0.58)), 2.4)
		else:
			Trazo.arco(self, p, r - 5.0, -PI / 2.0, fin, _c(Color(tinta, 0.65)), 2.4)
	# Minimal cardinal reticle ticks
	var paso := r - (12.0 if pulsado else 9.0)
	for i in 4:
		var d := Vector2.from_angle(i * PI / 2.0 + (PI / 4.0 if cual == "fuego" else 0.0))
		draw_line(p + d * paso, p + d * (r + 1.0), _c(Color(tinta, 0.52 if lista or pulsado else 0.26)), 1.5)
	match cual:
		"fuego":
			_proyectil(p, r * 0.56, tinta)
		"salva":
			for x: float in [-0.28, 0.28, 0.0]:
				_proyectil(p + Vector2(x * r, r * (0.02 if x == 0.0 else 0.12)), r * (0.46 if x == 0.0 else 0.36), tinta)
		"a10":
			_icono_a10(p + Vector2(0, -5), r * 0.64, tinta)
			_micro_rotulo(p + Vector2(0, r * 0.44), "A-10", tinta)
		"geran3":
			_icono_geran(p + Vector2(0, -5), r * 0.56, tinta)
			_micro_rotulo(p + Vector2(0, r * 0.44), "GERAN", tinta)
		"nuke":
			_icono_nuke(p + Vector2(0, -5), r * 0.52, tinta)
			_micro_rotulo(p + Vector2(0, r * 0.44), "NUKE", tinta)
		"cable":
			_icono_cable(p + Vector2(0, -6), r * 0.48, tinta)
			_micro_rotulo(p + Vector2(0, r * 0.44), "SOLTAR" if remolcando else "CABLE", tinta)

# Clean minimalist artillery shell vector silhouette.
func _proyectil(p: Vector2, alto: float, tinta: Color) -> void:
	var a := alto * 0.19
	var arriba := p.y - alto * 0.10
	var abajo := p.y + alto * 0.56
	draw_rect(Rect2(p.x - a, arriba, a * 2.0, abajo - arriba), _c(tinta, 0.90))
	var antes := Vector2(a, arriba)
	for i in 5:
		var u := (i + 1) / 5.0
		var ahora := Vector2(a * (1.0 - u * u), arriba - alto * 0.54 * u)
		Trazo.lamina(self, PackedVector2Array([Vector2(p.x - antes.x, antes.y), Vector2(p.x + antes.x, antes.y), Vector2(p.x + ahora.x, ahora.y), Vector2(p.x - ahora.x, ahora.y)]), _c(tinta, 0.90))
		antes = ahora
	for y: float in [0.06, 0.40]:
		draw_rect(Rect2(p.x - a, p.y + alto * y, a * 2.0, alto * 0.06), _c(Color(0.03, 0.04, 0.05, 0.65)))

# Clean minimalist top-down A-10 silhouette (straight wing + twin rear nacelles).
func _icono_a10(p: Vector2, tam: float, tinta: Color) -> void:
	var col := _c(tinta, 0.92)
	# Straight wing
	draw_line(p + Vector2(-tam * 0.88, -tam * 0.06), p + Vector2(tam * 0.88, -tam * 0.06), col, 5.0)
	# Fuselage
	draw_line(p + Vector2(0.0, -tam * 0.68), p + Vector2(0.0, tam * 0.52), col, 5.0)
	# Tailplane + twin rear engine pods
	draw_line(p + Vector2(-tam * 0.34, tam * 0.46), p + Vector2(tam * 0.34, tam * 0.46), col, 3.2)
	for s: float in [-1.0, 1.0]:
		draw_line(p + Vector2(s * tam * 0.22, tam * 0.14), p + Vector2(s * tam * 0.22, tam * 0.36), col, 4.2)
	# Nose cannon tip
	Trazo.disco(self, p + Vector2(0.0, -tam * 0.72), 2.2, col)

# Clean minimalist steel tow link / hook icon.
func _icono_cable(p: Vector2, tam: float, tinta: Color) -> void:
	var col := _c(tinta, 0.92)
	var d := tam * 0.46
	Trazo.arco(self, p + Vector2(-d, 0), tam * 0.36, 0.45, TAU - 0.45, col, 2.8)
	Trazo.arco(self, p + Vector2(d, 0), tam * 0.36, PI + 0.45, TAU + PI - 0.45, col, 2.8)
	draw_line(p + Vector2(-d * 0.45, 0), p + Vector2(d * 0.45, 0), col, 2.8)

# Clean minimalist top-down Geran-3 delta-wing drone silhouette.
func _icono_geran(p: Vector2, tam: float, tinta: Color) -> void:
	var col := _c(tinta, 0.92)
	var pts := PackedVector2Array([
		p + Vector2(0, -tam * 0.82),
		p + Vector2(tam * 0.72, tam * 0.56),
		p + Vector2(0, tam * 0.34),
		p + Vector2(-tam * 0.72, tam * 0.56)
	])
	draw_colored_polygon(pts, col)

func _icono_nuke(p: Vector2, tam: float, tinta: Color) -> void:
	var col := _c(tinta, 0.94)
	Trazo.disco(self, p, tam * 0.18, col)
	for i in 3:
		var a0: float = -PI * 0.5 + i * TAU / 3.0 - 0.42
		var a1: float = a0 + 0.84
		Trazo.arco(self, p, tam * 0.56, a0, a1, col, tam * 0.36)

# Un compañero: anillo fino de vida; caído, progreso para reanimarlo.
func _companero(cual: String, aliado: Dictionary) -> void:
	var c := centro(cual)
	var r := radio(cual)
	_alfa = opacidad(cual)
	var tinta: Color = Color("e26a5a") if aliado.caido else Color(0.92, 0.92, 0.88)
	Trazo.disco(self, c, r, _c(Color(0.04, 0.05, 0.06, 0.28)))
	Trazo.arco(self, c, r, 0.0, TAU, _c(Color(1.0, 1.0, 1.0, 0.16)), 1.4)
	Trazo.arco(self, c, r - 4.0, 0.0, TAU, _c(Color(0.85, 0.88, 0.90, 0.12)), 2.2)
	var parte: float = aliado.auxilio if aliado.caido else aliado.vida
	if parte > 0.0:
		var color: Color = Color("e6a955") if aliado.caido else Color(0.90, 0.92, 0.88).lerp(Color("e26a5a"), smoothstep(0.55, 0.15, parte))
		Trazo.arco(self, c, r - 4.0, -PI / 2.0, -PI / 2.0 + TAU * parte, _c(Color(color, 0.85)), 2.6)
	var plano := Datos.arte(aliado.plano)
	var t := Vector2(r * 1.32, r * 1.32 * plano.get_height() / plano.get_width())
	draw_texture_rect(plano, Rect2(c - t * 0.5 - Vector2(0, r * 0.10), t), false, _c(tinta, 0.88))
	_micro_rotulo(c + Vector2(0, r * 0.56), "CAÍDO" if aliado.caido else str(aliado.nombre).to_upper(), tinta)

func _micro_rotulo(c: Vector2, letra: String, color: Color) -> void:
	var fuente := ThemeDB.fallback_font
	draw_string_outline(fuente, c + Vector2(-46, 5), letra, HORIZONTAL_ALIGNMENT_CENTER, 92, 11, 3, _c(Color(0, 0, 0, 0.65)))
	draw_string(fuente, c + Vector2(-46, 5), letra, HORIZONTAL_ALIGNMENT_CENTER, 92, 11, _c(Color(color, 0.92)))

func _palanca() -> void:
	var c := centro("palanca")
	var r := radio("palanca")
	_alfa = opacidad("palanca")
	var usada: bool = _dedos[0] != -1
	var fuerza := 1.0 if usada else 0.72
	# Frosted translucent base + double fine hairline rings
	Trazo.disco(self, c, r, _c(Color(0.04, 0.05, 0.06, 0.24 if not usada else 0.32), fuerza))
	Trazo.arco(self, c, r, 0.0, TAU, _c(Color(1.0, 1.0, 1.0, 0.20 if not usada else 0.36), fuerza), 1.6)
	Trazo.arco(self, c, r * 0.68, 0.0, TAU, _c(Color(1.0, 1.0, 1.0, 0.08), fuerza), 1.0)
	# Minimal directional tick marks
	for i in 12:
		var a := i * TAU / 12.0
		var largo := 10.0 if i % 3 == 0 else 5.0
		var d := Vector2.from_angle(a)
		var col := Color("e6a955") if i % 3 == 0 else Color(1.0, 1.0, 1.0, 0.35)
		draw_line(c + d * (r - largo), c + d * (r - 1.5), _c(col, 0.58 * fuerza), 1.6 if i % 3 == 0 else 1.1)
	var perilla: Vector2 = _punto[0] if usada else c
	if mover != Vector2.ZERO:
		var color := Color("df7258") if reversa else Color("e6a955")
		Trazo.arco(self, c, r, mover.angle() - 0.38, mover.angle() + 0.38, _c(Color(color, 0.36 + 0.54 * mover.length())), 3.2)
		draw_line(c, perilla, _c(Color(color, 0.30)), 1.5)
		if reversa:
			draw_string_outline(ThemeDB.fallback_font, c + Vector2(-46, -r - 10.0), "REV", HORIZONTAL_ALIGNMENT_CENTER, 92, 13, 3, _c(Color(0, 0, 0, 0.65)))
			draw_string(ThemeDB.fallback_font, c + Vector2(-46, -r - 10.0), "REV", HORIZONTAL_ALIGNMENT_CENTER, 92, 13, _c(color))
	# Sleek translucent thumb ring
	Trazo.disco(self, perilla, r * 0.33, _c(Color(0.08, 0.10, 0.11, 0.42 if not usada else 0.58), fuerza))
	Trazo.arco(self, perilla, r * 0.33, 0.0, TAU, _c(Color(1.0, 1.0, 1.0, 0.46 if not usada else 0.78), fuerza), 1.8)
	Trazo.arco(self, perilla, r * 0.14, 0.0, TAU, _c(Color("e6a955") if usada else Color(1.0, 1.0, 1.0, 0.32), 0.75 * fuerza), 1.2)
	Trazo.disco(self, perilla, 3.0, _c(Color(1.0, 1.0, 1.0, 0.68), fuerza))

func _draw() -> void:
	if viendo_mapa:
		return
	_palanca()
	for i in mini(aliados.size(), 2):
		_companero("tanque%d" % i, aliados[i])
	_alfa = 1.0
	if _dedos[1] != -1:
		Trazo.arco(self, _origen[1], RADIO_MIRA, 0.0, TAU, Color(1, 1, 1, 0.18), 1.4)
		Trazo.disco(self, _punto[1], 24.0, Color(1, 1, 1, 0.16))
		Trazo.arco(self, _punto[1], 24.0, 0.0, TAU, Color(1, 1, 1, 0.36), 1.2)
	if bool(permite.get("artilleria", true)):
		_boton("salva", carga, marcando)
	if bool(permite.get("a10", false)):
		_boton("a10", carga_a10, marcando_a10)
	if bool(permite.get("geran3", false)):
		_boton("geran3", carga_geran, marcando_geran)
	if bool(permite.get("nuke", false)):
		_boton("nuke", carga_nuke, marcando_nuke)
	if hay_remolque or remolcando or elegido != "":
		_boton("cable", 1.0, remolcando)
	if bool(permite.get("canon", true)) and not al_soltar:
		_boton("fuego", recarga, fuego)
	if bool(permite.get("canon", true)):
		_dibujar_mun("mun", etiqueta_mun, Color("e6a955"))
		_dibujar_mun("mun_mg", "MG " + etiqueta_mg, Color("8fb8d8"))
	_alfa = 1.0
	if elegido != "":
		var r := radio(elegido) + 12.0
		for i in 4:
			var a := i * PI / 2.0
			Trazo.arco(self, centro(elegido), r, a + 0.3, a + PI / 2.0 - 0.3, Color("e6a955"), 2.4)
		return
	var p := _centro_pausa()
	Trazo.disco(self, p, 26.0, Color(0.04, 0.05, 0.06, 0.28))
	Trazo.arco(self, p, 26.0, 0.0, TAU, Color(1.0, 1.0, 1.0, 0.24), 1.5)
	draw_rect(Rect2(p + Vector2(-6.5, -8.5), Vector2(3.5, 17)), Color(0.95, 0.95, 0.92, 0.85))
	draw_rect(Rect2(p + Vector2(3.0, -8.5), Vector2(3.5, 17)), Color(0.95, 0.95, 0.92, 0.85))

func _dibujar_mun(cual: String, texto: String, acento: Color) -> void:
	_alfa = opacidad(cual)
	var c := centro(cual)
	var r := radio(cual)
	Trazo.disco(self, c, r, _c(Color(0.05, 0.06, 0.06, 0.42)))
	Trazo.arco(self, c, r, 0.0, TAU, _c(Color(acento, 0.78)), 2.0)
	draw_string_outline(ThemeDB.fallback_font, c + Vector2(-r, 5.0), texto, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 13, 3, _c(Color(0, 0, 0, 0.78)))
	draw_string(ThemeDB.fallback_font, c + Vector2(-r, 5.0), texto, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 13, _c(Color(0.96, 0.95, 0.92, 0.94)))
