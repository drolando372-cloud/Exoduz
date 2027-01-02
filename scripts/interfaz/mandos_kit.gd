# Los mandos de siempre con la piel metálica del kit (UX-06 y BUG-30): anillo de acero, iconos reales,
# munición de estado cambiante con su contador y el cuarto vehículo de la escuadra. Toda la lógica
# táctil y los puestos guardados siguen en mandos.gd, que no se toca.
extends "res://scripts/interfaz/mandos.gd"

const ANILLO := preload("res://arte/ui/kit_anillo.png")
const ICONOS := preload("res://arte/ui/iconos_hud.png")
const ESTADOS := preload("res://arte/ui/municion_estados.png")
const ACENTO := Color("e6a955")
const CLARO := Color("ece6d4")
const FRIO := Color("8fb8d8")
# Celda de cada munición en la hoja de 4 × 2.
const CELDA := {"APFSDS": 0, "HE": 1, "HEAT": 2, "HUMO": 6, "FMJ": 4, "AP-I": 5, "—": 7}

# Lo que queda del arma principal (−1, sin límite) y de la cinta de la ametralladora.
var cuenta := -1
var cuenta_max := -1
var cuenta_mg := -1
var recarga_mg := false
var arma := "canon"
var _icono_mun := {}
var _visto_kit := []
var _fichas := {}

func _ready() -> void:
	super()
	var suma := CanvasItemMaterial.new()
	suma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for cual: String in ["mun", "mun_mg"]:
		var s := Sprite2D.new()
		s.texture = ESTADOS
		s.region_enabled = true
		s.material = suma
		s.visible = false
		add_child(s)
		_icono_mun[cual] = s

func _process(delta: float) -> void:
	super(delta)
	var ahora := [cuenta, cuenta_max, cuenta_mg, recarga_mg, arma]
	if ahora != _visto_kit:
		_visto_kit = ahora
		queue_redraw()

# --- El cuarto vehículo ---

func nombres() -> Dictionary:
	return NOMBRES.merged({"tanque2": "Cambiar al cuarto tanque"})

func radio_base(cual: String) -> float:
	return float(RADIOS["tanque1" if cual == "tanque2" else cual])

func radio(cual: String) -> float:
	return radio_base(cual) * (float(puestos[cual][2]) if puestos.has(cual) else radio("tanque1") / radio_base("tanque1") if cual == "tanque2" else 1.0)

func opacidad(cual: String) -> float:
	return super("tanque1" if cual == "tanque2" and not puestos.has(cual) else cual)

# Mientras no lo muevan, sigue la fila que formen los otros dos; si se sale, se acomoda debajo.
func _de_fabrica(cual: String) -> Vector2:
	if cual != "tanque2":
		return super(cual)
	var a := centro("tanque0")
	var b := centro("tanque1")
	var v := get_viewport_rect().size
	var r := radio(cual)
	var p := b + (b - a).limit_length(r * 2.5)
	if Rect2(r, r, v.x - r * 2.0, v.y - r * 2.0).has_point(p):
		return p
	return Vector2(clampf(b.x, r, v.x - r), clampf(b.y - r * 2.4, r, v.y - r))

func zona_cambiar() -> Rect2:
	var z: Rect2 = super()
	if aliados.size() > 2:
		z = z.merge(Rect2(centro("tanque2"), Vector2.ZERO).grow(radio("tanque2") + 8.0))
	return z

func _tocar(dedo: int, donde: Vector2) -> void:
	if not viendo_mapa and aliados.size() > 2 and _toca("tanque2", donde):
		cambiar.emit(2)
		return
	super(dedo, donde)

# --- Dibujo ---

func _anillo(c: Vector2, r: float, tinte: Color = Color.WHITE) -> void:
	var lado := r * 2.24
	draw_texture_rect(ANILLO, Rect2(c - Vector2(lado, lado) * 0.5, Vector2(lado, lado)), false, _c(tinte))

func _icono_hud(celda: int, c: Vector2, lado: float, tinte: Color) -> void:
	draw_texture_rect_region(ICONOS, Rect2(c - Vector2(lado, lado) * 0.5, Vector2(lado, lado)), Rect2(128 * (celda % 4), 128 * (celda / 4), 128, 128), _c(tinte))

func _letra_hud(c: Vector2, que: String, tam: int, color: Color, ancho: float = 120.0, como: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var fuente := ThemeDB.fallback_font
	var p := c + Vector2(-ancho * 0.5, tam * 0.36)
	draw_string_outline(fuente, p, que, como, ancho, tam, 5, _c(Color(0, 0, 0, 0.8)))
	draw_string(fuente, p, que, como, ancho, tam, _c(color))

func _boton(cual: String, parte: float, pulsado: bool) -> void:
	if not cual in ["fuego", "cable"]:
		super(cual, parte, pulsado)
		return
	var p := centro(cual)
	var r := radio(cual) * (0.95 if pulsado else 1.0)
	_alfa = opacidad(cual)
	var lista := parte >= 1.0
	_anillo(p, r, Color(1.25, 1.05, 0.78) if pulsado else Color.WHITE)
	var tinta := CLARO if pulsado else ACENTO if lista else Color(0.66, 0.68, 0.68, 0.8)
	if cual == "fuego":
		# La recarga corre por dentro del aro de acero.
		Trazo.arco(self, p, r * 0.76, -PI / 2.0, -PI / 2.0 + TAU * clampf(parte, 0.0, 1.0), _c(Color(tinta, 0.95 if lista else 0.7)), 4.0)
		_icono_hud(0, p, r * 1.06, tinta)
		return
	_icono_hud(2, p - Vector2(0, r * 0.08), r * 1.10, Color("7bc7a4") if remolcando else tinta)
	_letra_hud(p + Vector2(0, r * 1.22), "SOLTAR" if remolcando else "CABLE", 13, CLARO)

func _companero(cual: String, aliado: Dictionary) -> void:
	var c := centro(cual)
	var r := radio(cual)
	_alfa = opacidad(cual)
	_anillo(c, r, Color(1.0, 0.62, 0.55) if aliado.caido else Color.WHITE)
	var parte: float = aliado.auxilio if aliado.caido else aliado.vida
	if parte > 0.0:
		var color: Color = ACENTO if aliado.caido else Color(0.90, 0.92, 0.88).lerp(Color("e26a5a"), smoothstep(0.55, 0.15, parte))
		Trazo.arco(self, c, r * 0.78, -PI / 2.0, -PI / 2.0 + TAU * parte, _c(Color(color, 0.9)), 3.0)
	var id: String = aliado.id
	if not _fichas.has(id):
		_fichas[id] = Miniatura.ficha(Datos.vehiculo(id))
	var t := Vector2(r * 1.30, r * 0.80)
	Miniatura.maquina(self, _fichas[id], Rect2(c - t * 0.5, t), _c(Color(0.75, 0.36, 0.30) if aliado.caido else Color.WHITE))
	_letra_hud(c + Vector2(0, r * 1.14), "CAÍDO" if aliado.caido else str(aliado.nombre).to_upper(), 12, Color("e26a5a") if aliado.caido else CLARO)

# Los lanzadores y los misiles no cambian de munición: enseñan siempre la suya.
func _que_lleva() -> Array:
	match arma:
		"atgm": return [2, "ATGM"]
		"mlrs": return [3, "COHETE"]
	return [int(CELDA.get(etiqueta_mun, 0)), etiqueta_mun]

func _dibujar_mun(cual: String, _texto: String, _acento: Color) -> void:
	_alfa = opacidad(cual)
	var c := centro(cual)
	var r := radio(cual)
	var es_mg := cual == "mun_mg"
	var bloqueada := es_mg and etiqueta_mg == "—"
	var lleva: Array = [int(CELDA.get(etiqueta_mg, 4)), etiqueta_mg] if es_mg else _que_lleva()
	var queda := cuenta_mg if es_mg else cuenta
	var vacia := queda == 0 or es_mg and recarga_mg
	_anillo(c, r, Color(0.62, 0.62, 0.62) if bloqueada else Color.WHITE)
	var s: Sprite2D = _icono_mun[cual]
	s.visible = true
	s.position = c - Vector2(0, r * 0.10)
	s.scale = Vector2.ONE * r * 1.22 / 128.0
	s.region_rect = Rect2(128 * (int(lleva[0]) % 4), 128 * (int(lleva[0]) / 4), 128, 128)
	s.modulate = Color(Color(0.5, 0.5, 0.5) if bloqueada or vacia else Color(1.15, 1.15, 1.15), _alfa)
	_letra_hud(c + Vector2(0, r * 0.62), str(lleva[1]), 13, Color(CLARO, 0.55) if bloqueada else FRIO.lightened(0.35) if es_mg else CLARO)
	if bloqueada or queda < 0:
		return
	# El número grande va por fuera, hacia el centro de la pantalla.
	var lado := -1.0 if c.x > get_viewport_rect().size.x * 0.5 else 1.0
	var poca := cuenta_max > 0 and float(cuenta) / float(cuenta_max) < 0.2
	var color := Color("e26a5a") if vacia or poca and not es_mg else CLARO
	_letra_hud(c + Vector2(lado * (r + 62.0), 0), str(queda), 24 if es_mg else 34, color, 100.0, HORIZONTAL_ALIGNMENT_RIGHT if lado < 0.0 else HORIZONTAL_ALIGNMENT_LEFT)

func _draw() -> void:
	for cual: String in _icono_mun:
		_icono_mun[cual].visible = false
	if viendo_mapa:
		return
	_palanca()
	for i in mini(aliados.size(), 3):
		_companero("tanque%d" % i, aliados[i])
	_alfa = 1.0
	if _dedos[1] != -1:
		Trazo.arco(self, _origen[1], RADIO_MIRA, 0.0, TAU, Color(1, 1, 1, 0.18), 1.4)
		Trazo.disco(self, _punto[1], 24.0, Color(1, 1, 1, 0.16))
		Trazo.arco(self, _punto[1], 24.0, 0.0, TAU, Color(1, 1, 1, 0.36), 1.2)
	if hay_remolque or remolcando or elegido != "":
		_boton("cable", 1.0, remolcando)
	if bool(permite.get("canon", true)):
		if not al_soltar:
			_boton("fuego", recarga, fuego)
		_dibujar_mun("mun", etiqueta_mun, ACENTO)
		_dibujar_mun("mun_mg", etiqueta_mg, FRIO)
	_alfa = 1.0
	if elegido != "":
		var r := radio(elegido) + 14.0
		for i in 4:
			var a := i * PI / 2.0
			Trazo.arco(self, centro(elegido), r, a + 0.3, a + PI / 2.0 - 0.3, ACENTO, 2.4)
		return
	var p := _centro_pausa()
	_anillo(p, 32.0)
	_icono_hud(4, p, 38.0, CLARO)
