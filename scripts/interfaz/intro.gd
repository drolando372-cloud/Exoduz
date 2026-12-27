# La introducción: siete escenas con su texto tecleado. Se puede saltar.
extends CanvasLayer

const ESCENAS := [
	["Proyecto Umbral. Nos dijeron que era un escudo.", ""],
	["Doblaba la luz. Kern advirtió que también rasgaba el espacio.", "radio"],
	["03:12. No escondió nada. Abrió una Herida.", "explosion"],
	["De la Neblina salieron los Huecos. No ven. Escuchan.", "chillido"],
	["El ejército entró al amanecer. Nadie volvió.", "aullido"],
	["Día 9. Quedábamos los del taller. Y dos monumentos.", "recarga"],
	["", "arranque"]]
const DURA := 6.6
var principal: Node
var _actual := -1
var _t := 0.0
var _imagen: TextureRect
var _antes: TextureRect
var _texto: Label

func _ready() -> void:
	var negro := ColorRect.new()
	negro.color = Color(0.01, 0.012, 0.014)
	add_child(negro)
	negro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_antes = _lamina()
	_imagen = _lamina()
	# Sombra al pie para que el texto se lea sobre cualquier escena.
	var tonos := Gradient.new()
	tonos.set_color(0, Color(0, 0, 0, 0))
	tonos.set_color(1, Color(0, 0, 0, 0.92))
	var franja := GradientTexture2D.new()
	franja.gradient = tonos
	franja.width = 4
	franja.height = 64
	franja.fill_to = Vector2(0, 1)
	var pie := TextureRect.new()
	pie.texture = franja
	pie.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pie.stretch_mode = TextureRect.STRETCH_SCALE
	pie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pie)
	pie.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	pie.offset_top = -270.0
	_texto = Estilo.texto("", 34)
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_texto)
	_texto.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_texto.offset_left = 120.0
	_texto.offset_right = -120.0
	_texto.offset_top = -140.0
	_texto.offset_bottom = -30.0
	var saltar := Estilo.boton("SALTAR", principal.desplegar.bind(false))
	saltar.custom_minimum_size = Vector2(170, 64)
	add_child(saltar)
	saltar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	saltar.offset_left = -210.0
	saltar.offset_right = -36.0
	saltar.offset_top = 24.0
	saltar.offset_bottom = 88.0
	principal.sonido.musica(0.2)
	_pasar()

func _lamina() -> TextureRect:
	var nodo := TextureRect.new()
	nodo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	nodo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	nodo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(nodo)
	nodo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return nodo

func _pasar() -> void:
	_actual += 1
	if _actual >= ESCENAS.size():
		principal.desplegar(false)
		set_process(false)
		return
	_t = 0.0
	_antes.texture = _imagen.texture
	_antes.scale = _imagen.scale
	_antes.pivot_offset = _imagen.pivot_offset
	_imagen.texture = load("res://arte/intro_%d.jpg" % (_actual + 1))
	_texto.text = ESCENAS[_actual][0]
	_texto.visible_ratio = 0.0
	if ESCENAS[_actual][1] != "":
		principal.sonido.tocar(ESCENAS[_actual][1], -5.0, 0.85)

func _process(delta: float) -> void:
	_t += delta
	_imagen.modulate.a = clampf(_t / 0.9, 0.0, 1.0)
	# Acercamiento lento, y en la última la cámara entra hacia el tanque.
	_imagen.pivot_offset = _imagen.size * 0.5
	_imagen.scale = Vector2.ONE * (1.0 + (0.16 if _actual == ESCENAS.size() - 1 else 0.055) * _t / DURA)
	_texto.visible_ratio = clampf((_t - 0.7) * 26.0 / maxf(1.0, _texto.text.length()), 0.0, 1.0)
	if _t > DURA * (0.72 if _actual == ESCENAS.size() - 1 else 1.0):
		_pasar()

# Un toque completa el texto y otro pasa a la escena siguiente.
func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventScreenTouch and evento.pressed and is_processing():
		if _texto.visible_ratio < 1.0 and _texto.text != "":
			_t = maxf(_t, 0.7 + _texto.text.length() / 26.0)
		else:
			_pasar()
