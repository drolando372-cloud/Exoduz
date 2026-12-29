# El menú de opciones: el mismo en la portada y en la pausa. Todo se aplica al instante.
class_name Ajustes
extends HBoxContainer

const VOLUMENES := [
	["General", "vol_general", ""],
	["Explosiones y disparos", "vol_armas", "estalla_cerca"],
	["Motores y hélices", "vol_motores", "arranque"],
	["La Horda", "vol_criaturas", "rugido"],
	["Radio y voces", "vol_voces", "radio"],
	["Ambiente", "vol_ambiente", "arbol"],
	["Música", "vol_musica", ""]]
const ELECCIONES := [
	["Calidad gráfica", "calidad", ["Auto", "Baja", "Media", "Alta"], [3, 0, 1, 2]],
	["Disparo del cañón", "disparo", ["Con botón", "Al soltar"], [0, 1]],
	["Lecciones", "tutorial", ["Sí", "No"], [1, 0]],
	["Vibración", "vibracion", ["Sí", "No"], [1, 0]],
	["Texto de la radio", "letra", ["Normal", "Grande"], [0, 1]]]
var principal: Node
var al_cambiar: Callable

static func panel(de: Node, cambia: Callable = Callable()) -> Ajustes:
	var a := Ajustes.new()
	a.principal = de
	a.al_cambiar = cambia
	a.add_theme_constant_override("separation", 44)
	a._armar()
	return a

func _armar() -> void:
	for hijo in get_children():
		remove_child(hijo)
		hijo.queue_free()
	var suena := _columna("SONIDO")
	for v: Array in VOLUMENES:
		_deslizador(suena, v[0], v[1], 0, 100, v[2])
	var juego := _columna("IMAGEN Y JUEGO")
	_deslizador(juego, "Brillo", "brillo", 0, 100)
	_deslizador(juego, "Sacudida de la cámara", "sacudida", 0, 100)
	for e: Array in ELECCIONES:
		_eleccion(juego, e)
	var mueve := Estilo.boton("Mover y agrandar los botones", func() -> void: Botones.abrir(principal, al_cambiar))
	mueve.custom_minimum_size.y = 52
	mueve.add_theme_font_size_override("font_size", 20)
	juego.add_child(mueve)

func _columna(titulo: String) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.custom_minimum_size.x = 520
	c.add_theme_constant_override("separation", 8)
	c.add_child(Estilo.texto(titulo, 22, Estilo.SODIO))
	add_child(c)
	return c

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

func _deslizador(c: VBoxContainer, nombre: String, clave: String, menor: int, mayor: int, prueba: String = "") -> void:
	var s := deslizador(c, nombre, menor, mayor, int(principal.datos[clave]))
	s.value_changed.connect(func(v: float) -> void:
		principal.datos[clave] = int(v)
		_aplicar())
	# Al soltar se oye cómo queda.
	s.drag_ended.connect(func(_cambio: bool) -> void:
		Guardado.guardar(principal.datos)
		if prueba != "":
			principal.sonido.tocar(prueba))

static var _boton: ImageTexture
static func _perilla() -> ImageTexture:
	if _boton == null:
		var n := 34
		var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2(x + 0.5 - n * 0.5, y + 0.5 - n * 0.5).length()
				var tinta := Estilo.HUESO if d < 11.0 else Color("14100a")
				im.set_pixel(x, y, Color(tinta, clampf(15.5 - d, 0.0, 1.0)))
		_boton = ImageTexture.create_from_image(im)
	return _boton

func _eleccion(c: VBoxContainer, e: Array) -> void:
	var f := _fila(c, e[0])
	f.add_theme_constant_override("separation", 6)
	for i in (e[2] as Array).size():
		var valor: int = e[3][i]
		var b := Estilo.boton(e[2][i], func() -> void:
			principal.datos[e[1]] = valor
			if e[1] == "calidad" and valor == Calidad.AUTOMATICA:
				# Vuelve a medir el teléfono en la siguiente operación.
				principal.datos.medida = -1
			_aplicar()
			Guardado.guardar(principal.datos)
			_armar.call_deferred(), int(principal.datos[e[1]]) == valor)
		b.custom_minimum_size.y = 48
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 19)
		for estado: String in ["normal", "hover", "pressed"]:
			(b.get_theme_stylebox(estado) as StyleBoxFlat).set_content_margin_all(6)
		f.add_child(b)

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
	_armar()
