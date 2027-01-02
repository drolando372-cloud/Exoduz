# El menú de opciones: el mismo en la portada y en la pausa. Todo se aplica al instante.
class_name Ajustes
extends Papel

const VOLUMENES := [
	["General", "vol_general", ""],
	["Explosiones y disparos", "vol_armas", "estalla_cerca"],
	["Motores y hélices", "vol_motores", "arranque"],
	["Radio y voces", "vol_voces", "radio"],
	["Ambiente", "vol_ambiente", "arbol"],
	["Música", "vol_musica", ""]]
const ELECCIONES := [
	["Calidad gráfica", "calidad", ["Auto", "Baja", "Media", "Alta"], [3, 0, 1, 2]],
	["Disparo del cañón", "disparo", ["Con botón", "Al soltar"], [0, 1]],
	["Lecciones", "tutorial", ["Sí", "No"], [1, 0]],
	["Vibración", "vibracion", ["Sí", "No"], [1, 0]],
	["Texto de la radio", "letra", ["Normal", "Grande"], [0, 1]],
	["Subtítulos GEM-1", "subtitulos", ["Sí", "No"], [1, 0]],
	["Mira", "mira", ["Mil-dot", "Galón", "Estadia", "Térmica"], [0, 1, 2, 3]]]
var principal: Node
var al_cambiar: Callable
var _pestanas := []

# Con pestañas es una hoja del taller; sin ellas, una hoja suelta que se cierra.
static func abrir(de: Node, cambia: Callable = Callable(), pestanas: Array = []) -> Ajustes:
	var a := Ajustes.new()
	a.principal = de
	a.al_cambiar = cambia
	a._pestanas = pestanas if not pestanas.is_empty() else [["AJUSTES", a.queue_redraw], ["VOLVER", a.cerrado.emit]]
	return a

func _empieza() -> void:
	for i in VOLUMENES.size():
		_deslizar(Vector2(32, 104 + i * 54), VOLUMENES[i][1], VOLUMENES[i][2])
	_deslizar(Vector2(626, 52), "brillo")
	_deslizar(Vector2(626, 98), "sacudida")

func _draw() -> void:
	_libro("AJUSTES", _pestanas)
	_titulo("Ajustes")
	_texto(Vector2(32, 78), 300, "SONIDO", 19, ROJA, _letra)
	for i in VOLUMENES.size():
		_texto(Vector2(32, 114 + i * 54), 240, VOLUMENES[i][0], 16, TINTA, _gruesa)
	_texto(Vector2(626, 26), 500, "IMAGEN Y JUEGO", 19, ROJA, _letra)
	_texto(Vector2(626, 63), 260, "Brillo", 16, TINTA, _gruesa)
	_texto(Vector2(626, 109), 260, "Sacudida de cámara", 16, TINTA, _gruesa)
	for i in ELECCIONES.size():
		var e: Array = ELECCIONES[i]
		var y := 146.0 + i * 47.0
		_texto(Vector2(626, y + 9), 240, e[0], 16, TINTA, _gruesa)
		var w := 296.0 / (e[2] as Array).size()
		for k in (e[2] as Array).size():
			var suya: bool = int(principal.datos[e[1]]) == int(e[3][k])
			var r := Rect2(866 + k * w, y, w - 6, 40)
			_zona(r, _elegir.bind(e[1], e[3][k]))
			_marco(r, TINTA if suya else Color(FICHA, 0.35), TINTA)
			_centro(r, e[2][k], 17, ROJA if suya else TINTA, _letra)
	_boton(Rect2(626, 480, 346, 54), "MOVER Y ACHICAR LOS BOTONES", func() -> void: Botones.abrir(principal, al_cambiar), LLENO, 18)
	_boton(Rect2(986, 480, 170, 54), "Valores iniciales", de_fabrica, TRAZO, 16)
	_boton(Rect2(32, 500, 170, 46), "Portada" if _pestanas.size() > 2 else "Volver", cerrado.emit, TRAZO, 21)

# Una raya de lápiz con su punto de tinta.
func _deslizar(p: Vector2, clave: String, prueba: String = "") -> void:
	var s := HSlider.new()
	s.min_value = 0
	s.max_value = 100
	s.step = 5
	s.value = int(principal.datos[clave])
	s.focus_mode = Control.FOCUS_NONE
	s.position = HOJA + p + Vector2(244, 0)
	s.size = Vector2(264, 46)
	var riel := StyleBoxFlat.new()
	riel.bg_color = Color(TINTA, 0.3)
	riel.set_corner_radius_all(3)
	riel.set_content_margin_all(2.5)
	var lleno := riel.duplicate()
	lleno.bg_color = ROJA
	lleno.set_content_margin_all(3.5)
	s.add_theme_stylebox_override("slider", riel)
	s.add_theme_stylebox_override("grabber_area", lleno)
	s.add_theme_stylebox_override("grabber_area_highlight", lleno)
	for icono: String in ["grabber", "grabber_highlight"]:
		s.add_theme_icon_override(icono, _perilla(TINTA, TINTA))
	_encima.add_child(s)
	s.value_changed.connect(func(v: float) -> void:
		principal.datos[clave] = int(v)
		_aplicar())
	# Al soltar se oye cómo queda.
	s.drag_ended.connect(func(_cambio: bool) -> void:
		Guardado.guardar(principal.datos)
		if prueba != "":
			principal.sonido.tocar(prueba))

func _elegir(clave: String, valor: int) -> void:
	principal.datos[clave] = valor
	if clave == "calidad" and valor == Calidad.AUTOMATICA:
		# Vuelve a medir el teléfono en la siguiente operación.
		principal.datos.medida = -1
	_aplicar()
	Guardado.guardar(principal.datos)
	queue_redraw()

static func _fila(c: VBoxContainer, nombre: String) -> HBoxContainer:
	var f := HBoxContainer.new()
	f.custom_minimum_size.y = 52
	f.add_theme_constant_override("separation", 12)
	var t := Estilo.texto(nombre, 20)
	t.custom_minimum_size.x = 252
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	f.add_child(t)
	c.add_child(f)
	return f

# La barra con su cifra al lado, sin guardar nada.
static func deslizador(c: VBoxContainer, nombre: String, menor: int, mayor: int, va: int = 100) -> HSlider:
	var f := _fila(c, nombre)
	var s := HSlider.new()
	s.min_value = menor
	s.max_value = mayor
	s.step = 5
	s.value = va
	s.focus_mode = Control.FOCUS_NONE
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_FILL
	var riel := Estilo.caja(Color(0.03, 0.04, 0.04, 0.95), Color(Estilo.GRIS, 0.5), 1)
	riel.set_content_margin_all(5)
	var lleno := Estilo.caja(Estilo.SODIO.darkened(0.15), Estilo.SODIO, 1)
	lleno.set_content_margin_all(5)
	s.add_theme_stylebox_override("slider", riel)
	s.add_theme_stylebox_override("grabber_area", lleno)
	s.add_theme_stylebox_override("grabber_area_highlight", lleno)
	for icono: String in ["grabber", "grabber_highlight"]:
		s.add_theme_icon_override(icono, _perilla())
	f.add_child(s)
	var dice := Estilo.texto(str(int(s.value)), 20, Estilo.HUESO)
	dice.custom_minimum_size.x = 44
	dice.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dice.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	f.add_child(dice)
	s.value_changed.connect(func(v: float) -> void: dice.text = str(int(v)))
	return s

static var _perillas := {}
static func _perilla(centro: Color = Estilo.HUESO, borde: Color = Color("14100a")) -> ImageTexture:
	if not _perillas.has(centro):
		var n := 34
		var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2(x + 0.5 - n * 0.5, y + 0.5 - n * 0.5).length()
				var tinta := centro if d < 11.0 else borde
				im.set_pixel(x, y, Color(tinta, clampf(15.5 - d, 0.0, 1.0)))
		_perillas[centro] = ImageTexture.create_from_image(im)
	return _perillas[centro]

func _aplicar() -> void:
	principal.sonido.activar(principal.datos)
	Calidad.aplicar(principal.datos)
	if al_cambiar.is_valid():
		al_cambiar.call()

func de_fabrica() -> void:
	principal.datos.merge(Guardado.OPCIONES, true)
	principal.datos.botones = {}
	principal.datos.medida = -1
	_aplicar()
	Guardado.guardar(principal.datos)
	for hijo in _encima.get_children():
		hijo.queue_free()
	_empieza()
	queue_redraw()
