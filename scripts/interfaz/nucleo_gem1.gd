# Núcleo holográfico de GEM-1: la esfera respira en silencio y, cuando habla, late con cada sílaba.
# Todo sale del pico real del bus SFX_GEM1, sin hojas de animación.
extends Control

const ESFERA := preload("res://arte/ui/gem1_nucleo.png")
const AMBAR := Color("d99b38")
const CLARO := Color("f0c46c")
# Pico del bus, en dB, que cuenta como silencio y como plena voz.
const CALLA := -34.0
const PLENA := -5.0
const PUNTOS := 41

var sonido: Node
var _bus := -1
var _nivel := 0.0
var _t := 0.0
var _giro := 0.0
var _esfera: Sprite2D
var _globo: ShaderMaterial
var _onda: Line2D
var _rayas: Control

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var suma := CanvasItemMaterial.new()
	suma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_esfera = Sprite2D.new()
	_esfera.texture = ESFERA
	_globo = ShaderMaterial.new()
	_globo.shader = preload("res://scripts/interfaz/nucleo_gem1.gdshader")
	_esfera.material = _globo
	add_child(_esfera)
	_onda = Line2D.new()
	_onda.material = suma
	_onda.width = 1.6
	_onda.default_color = CLARO
	_onda.joint_mode = Line2D.LINE_JOINT_ROUND
	add_child(_onda)
	_rayas = Control.new()
	_rayas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rayas.draw.connect(_dibujar_rayas)
	add_child(_rayas)
	_bus = AudioServer.get_bus_index("SFX_GEM1")
	_process(0.0)

func _process(delta: float) -> void:
	_t += delta
	var pico := CALLA
	if _bus >= 0:
		pico = AudioServer.get_bus_peak_volume_left_db(_bus, 0)
	var meta := clampf(inverse_lerp(CALLA, PLENA, pico), 0.0, 1.0)
	# Sube con la sílaba y cae algo más despacio, para que se lea el pulso.
	_nivel = lerpf(_nivel, meta, 1.0 - exp(-(34.0 if meta > _nivel else 13.0) * delta))
	var lado := minf(size.x, size.y)
	var c := size * 0.5
	var respira := 0.5 + 0.5 * sin(_t * 1.5)
	_esfera.position = c
	# Gira sobre su eje, despacio en reposo y algo más al hablar.
	_giro += delta * lerpf(0.045, 0.11, _nivel)
	_globo.set_shader_parameter("giro", _giro)
	_globo.set_shader_parameter("deriva", _t * 0.35)
	_esfera.scale = Vector2.ONE * lado / float(ESFERA.get_width()) * lerpf(1.0, 1.07, _nivel)
	var brillo := lerpf(0.60 + 0.12 * respira, 1.35, _nivel)
	if sonido != null and sonido.gem1_chasquea():
		# Micro-parpadeo al abrir y al cerrar la transmisión.
		brillo *= 0.45 if fposmod(_t, 0.05) < 0.025 else 1.25
	_esfera.modulate = Color(brillo, brillo, brillo)
	var largo := lado * 0.40
	var p := PackedVector2Array()
	for i in PUNTOS:
		var u := float(i) / float(PUNTOS - 1) * 2.0 - 1.0
		var onda := sin(u * 15.0 + _t * 31.0) * 0.55 + sin(u * 27.0 - _t * 47.0) * 0.30 + sin(u * 6.0 + _t * 19.0) * 0.15
		p.append(c + Vector2(u * largo, onda * (1.0 - u * u) * lado * (0.006 + 0.15 * _nivel)))
	_onda.points = p
	_onda.default_color = Color(CLARO, 0.30 + 0.65 * _nivel)
	_rayas.size = size
	_rayas.queue_redraw()

func nivel() -> float:
	return _nivel

func _dibujar_rayas() -> void:
	var r := minf(size.x, size.y) * 0.44
	var c := size * 0.5
	var paso := maxf(3.0, r / 22.0)
	var y := -r + fposmod(_t * 7.0, paso)
	while y < r:
		var x := sqrt(maxf(0.0, r * r - y * y))
		_rayas.draw_line(c + Vector2(-x, y), c + Vector2(x, y), Color(0.0, 0.0, 0.0, 0.20), 1.0)
		y += paso
