# Los mismos ajustes en la portada y en la pausa. Cada toque se aplica al instante.
class_name Ajustes

const VOLUMEN := ["no", "alto", "medio", "bajo"]

static func rejilla(principal: Node, ancho: float, al_cambiar: Callable) -> GridContainer:
	var caja := GridContainer.new()
	caja.columns = 2
	caja.add_theme_constant_override("h_separation", 14)
	caja.add_theme_constant_override("v_separation", 14)
	var datos: Dictionary = principal.datos
	for ajuste: Array in [
			["Calidad: %s" % Calidad.nombre(datos), "calidad", 4],
			["Brillo: %s" % ("alto" if int(datos.luz) == 1 else "normal"), "luz", 2],
			["Sonido: %s" % VOLUMEN[int(datos.sonido)], "sonido", 4],
			["Disparo: %s" % ("al soltar la mira" if int(datos.disparo) == 1 else "con botón"), "disparo", 2],
			["Tutorial: %s" % ("sí" if int(datos.tutorial) == 1 else "no"), "tutorial", 2]]:
		var boton := Estilo.boton(ajuste[0], _pasar.bind(principal, ajuste[1], ajuste[2], al_cambiar))
		boton.custom_minimum_size.x = ancho
		boton.add_theme_font_size_override("font_size", 22)
		caja.add_child(boton)
	return caja

static func _pasar(principal: Node, clave: String, cuantos: int, al_cambiar: Callable) -> void:
	var datos: Dictionary = principal.datos
	datos[clave] = (int(datos[clave]) + 1) % cuantos
	if clave == "calidad":
		# Automática vuelve a medir el teléfono en la siguiente operación.
		if int(datos.calidad) == Calidad.AUTOMATICA:
			datos.medida = -1
		Calidad.aplicar(datos)
	elif clave == "sonido":
		principal.sonido.activar(int(datos.sonido))
	Guardado.guardar(datos)
	al_cambiar.call()
