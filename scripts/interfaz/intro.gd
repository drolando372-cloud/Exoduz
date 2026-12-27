# La introducción: siete escenas que cuenta Kern. Cada toque adelanta una frase y se puede saltar.
extends CanvasLayer

const ESCENAS := [
	["Me llamo Elena Kern. Bajo esta subestación hay un túnel de seis kilómetros que no sale en ningún mapa: el Anillo. Yo ayudé a diseñarlo.", "Nos dijeron que era un escudo. Doblaría la luz para que nadie pudiera encontrarnos.", ""],
	["En las pruebas vi algo más. Donde se doblaba la luz, el espacio empezaba a rasgarse.", "Pedí que pararan. Archivaron mi informe y me sacaron del valle.", "radio"],
	["A las 03:12 de la madrugada lo encendieron al máximo. Duró once segundos.", "No hubo explosión: todo cayó hacia dentro, con 312 personas. Quedó un agujero sin fondo. Lo llamamos la Herida.", "explosion"],
	["De ahí salió la Neblina. Apaga los motores modernos y corta la radio.", "Y dentro de ella venían ellos. Tienen forma de persona, pero no tienen ojos. Cazan lo que oyen. Los llamamos los Huecos.", "chillido"],
	["Al amanecer entró una columna del ejército a buscar supervivientes. La Neblina les apagó los motores en plena autopista.", "Dispararon, y el ruido atrajo a todos los demás. Nadie volvió.", "aullido"],
	["Han pasado nueve días. En la base solo quedan ustedes, los mecánicos del taller.", "Y dos tanques de monumento, tan viejos que no tienen un solo circuito que la Neblina pueda pudrir.", "recarga"],
	["Es lo único que todavía puede sacarlos de ahí.", "Los oirán en cuanto arranque. Yo los guío por radio.", "arranque"]]
const LETRAS := 27.0
var principal: Node
var _actual := -1
var _t := 0.0
var _imagen: TextureRect
var _antes: TextureRect
var _texto: Label
var _frase := 0
var _desde := 0.0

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
	pie.offset_left = 0.0
	pie.offset_right = 0.0
	pie.offset_top = -300.0
	pie.offset_bottom = 0.0
	_texto = Estilo.texto("", 31)
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_texto)
	_texto.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_texto.offset_left = 150.0
	_texto.offset_right = -150.0
	_texto.offset_top = -140.0
	_texto.offset_bottom = -30.0
	var saltar := Estilo.boton("SALTAR", _empezar)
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
		_empezar()
		return
	_t = 0.0
	_antes.texture = _imagen.texture
	_antes.scale = _imagen.scale
	_antes.pivot_offset = _imagen.pivot_offset
	_imagen.texture = load("res://arte/intro_%d.jpg" % (_actual + 1))
	_decir(0)
	if ESCENAS[_actual][2] != "":
		principal.sonido.tocar(ESCENAS[_actual][2], -7.0, 0.85)

func _decir(cual: int) -> void:
	_frase = cual
	_desde = _t
	_texto.text = ESCENAS[_actual][cual]
	_texto.visible_ratio = 0.0

func _empezar() -> void:
	set_process(false)
	principal.desplegar("prologo")

# Lo que tarda en escribirse y en leerse con calma.
func _dura() -> float:
	return 0.5 + _texto.text.length() / LETRAS + 1.6 + _texto.text.length() * 0.022

func _process(delta: float) -> void:
	_t += delta
	_imagen.modulate.a = clampf(_t / 1.1, 0.0, 1.0)
	# Acercamiento lento, y en la última la cámara entra hacia el tanque.
	_imagen.pivot_offset = _imagen.size * 0.5
	_imagen.scale = Vector2.ONE * (1.0 + (0.024 if _actual == ESCENAS.size() - 1 else 0.0062) * _t)
	var va := _t - _desde
	_texto.visible_ratio = clampf((va - 0.5) * LETRAS / _texto.text.length(), 0.0, 1.0)
	_texto.modulate.a = clampf((_dura() - va) * 3.0, 0.0, 1.0)
	if va > _dura():
		_seguir()

func _seguir() -> void:
	if _frase == 0:
		_decir(1)
	else:
		_pasar()

# Un toque completa la frase y otro pasa a la siguiente.
func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventScreenTouch and evento.pressed and is_processing():
		if _texto.visible_ratio < 1.0:
			_desde = _t - 0.5 - _texto.text.length() / LETRAS
		else:
			_seguir()
