# Lo que se arma antes de una batalla de prueba: una fila por cada cosa que se puede cambiar.
class_name Laboratorio
extends GridContainer

static func panel() -> Laboratorio:
	var l := Laboratorio.new()
	l.columns = 2
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l.add_theme_constant_override("h_separation", 44)
	l.add_theme_constant_override("v_separation", 8)
	for fila: Array in Misiones.LAB:
		l._fila(fila)
	return l

static func salir(principal: Node) -> void:
	principal.desplegar("prueba_noche" if int(Misiones.ajuste("hora")) == 1 else "prueba_tarde", false)

static func _lee(fila: Array) -> String:
	var i: int = Misiones.lab.get(fila[0], fila[3])
	return Datos.vehiculo(fila[2][i]).nombre if fila[0] == "tanque" else str(fila[2][i])

func _fila(fila: Array) -> void:
	var f := HBoxContainer.new()
	f.add_theme_constant_override("separation", 10)
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(f)
	var rotulo := Estilo.texto(fila[1], 20)
	rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f.add_child(rotulo)
	var valor := Estilo.texto(_lee(fila), 20, Estilo.SODIO)
	valor.custom_minimum_size.x = 170
	valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for paso: int in [-1, 1]:
		var b := Estilo.boton("−" if paso < 0 else "+", func() -> void:
			var i: int = Misiones.lab.get(fila[0], fila[3])
			Misiones.lab[fila[0]] = posmod(i + paso, (fila[2] as Array).size())
			valor.text = _lee(fila))
		b.custom_minimum_size = Vector2(60, 48)
		for estado: String in ["normal", "hover", "pressed"]:
			(b.get_theme_stylebox(estado) as StyleBoxFlat).set_content_margin_all(4)
		if paso > 0:
			f.add_child(valor)
		f.add_child(b)
