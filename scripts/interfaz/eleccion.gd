# En el museo: qué tanque viejo sacar. Dos ramas y tres clases; el juego espera.
extends Control

signal elegido(id: String)
const RAMAS := [["Estados Unidos", "b_eeuu", ["", "m4a3e8", "m26"]], ["Rusia", "b_rusia", ["brdm1", "t34_85m", ""]]]
const CLASES := ["LIGERO", "MEDIO", "PESADO"]
const DICE := ["Rápido y frágil. Ve primero y se va antes.", "Equilibrado: el de siempre.", "Lento. Aguanta y pega como ninguno."]
var cual := "m4a3e8"
var _fichas := {}
var _dato: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fondo := ColorRect.new()
	fondo.color = Color(0.02, 0.025, 0.025, 0.93)
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 10)
	add_child(columna)
	columna.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	columna.offset_left = 80.0
	columna.offset_right = -80.0
	columna.offset_top = 18.0
	columna.offset_bottom = -18.0
	columna.add_child(Estilo.texto("«No son los mejores. Son los que quedan.»", 30))
	for rama: Array in RAMAS:
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 14)
		fila.size_flags_vertical = Control.SIZE_EXPAND_FILL
		columna.add_child(fila)
		var bandera := TextureRect.new()
		bandera.texture = Datos.arte(rama[1])
		bandera.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bandera.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bandera.custom_minimum_size = Vector2(66, 44)
		fila.add_child(bandera)
		for i in 3:
			_ficha(fila, rama[2][i], i)
	var pie := HBoxContainer.new()
	pie.add_theme_constant_override("separation", 20)
	columna.add_child(pie)
	_dato = Estilo.texto("", 21, Estilo.GRIS)
	_dato.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dato.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pie.add_child(_dato)
	var boton := Estilo.boton("QUITARLE LA LONA", confirmar, true)
	boton.custom_minimum_size = Vector2(380, 76)
	pie.add_child(boton)
	_marcar(cual)

func confirmar() -> void:
	elegido.emit(cual)

func _ficha(fila: Container, id: String, clase: int) -> void:
	var ficha := PanelContainer.new()
	ficha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(ficha)
	var columna := VBoxContainer.new()
	columna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna.add_theme_constant_override("separation", 2)
	ficha.add_child(columna)
	columna.add_child(Estilo.texto(CLASES[clase], 17, Estilo.SODIO if id != "" else Estilo.GRIS))
	if id == "":
		ficha.add_theme_stylebox_override("panel", Estilo.caja(Color(0.04, 0.05, 0.05, 0.6), Color(Estilo.GRIS, 0.15), 1))
		columna.add_child(Estilo.texto("Pedestal vacío", 24, Color(Estilo.GRIS, 0.6)))
		return
	var v := Datos.vehiculo(id)
	columna.add_child(Estilo.texto(v.nombre, 26))
	var plano := TextureRect.new()
	plano.texture = Datos.arte(v.plano)
	plano.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plano.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	plano.size_flags_vertical = Control.SIZE_EXPAND_FILL
	plano.custom_minimum_size.y = 80
	plano.modulate = Estilo.HUESO
	plano.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna.add_child(plano)
	_fichas[id] = [ficha, clase]
	ficha.gui_input.connect(func(evento: InputEvent) -> void:
		if evento is InputEventMouseButton and evento.pressed:
			_marcar(id))

func _marcar(id: String) -> void:
	cual = id
	for otro: String in _fichas:
		_fichas[otro][0].add_theme_stylebox_override("panel", Estilo.caja(Color(0.05, 0.065, 0.065, 0.95), Estilo.SODIO if otro == id else Color(Estilo.GRIS, 0.35), 3 if otro == id else 1))
	var v := Datos.vehiculo(id)
	_dato.text = "%s\nIntegridad %d · velocidad %d · cañón %s, %.1f s de recarga" % [DICE[_fichas[id][1]], int(v.integridad), int(v.velocidad), v.calibre, v.recarga]
