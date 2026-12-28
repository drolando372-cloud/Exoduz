# Misión 2, El peaje. Por ahora solo el recorrido: pueblo, granja y peaje.
extends "res://scripts/operacion/mision.gd"

func empezar(_desde_puesto: bool) -> void:
	for clave: String in ["plaza", "granja", "barrera", "m7"] if OS.get_cmdline_user_args().has("--recorrido") else []:
		orden = "LLEGA: " + clave.to_upper()
		destino = _p(clave)
		if clave == "m7":
			# Los carriles están tapados: hay que abrirse paso a cañonazos.
			var tapon: Dictionary = op.mundo.cercanos(Vector2(18150.0, 8165.0), 90.0).filter(func(o: Dictionary) -> bool: return o.tipo == "bloque_roto")[0]
			op.marca = tapon.p
			await hasta(func() -> bool: return not tapon.vivo)
			op.marca = Vector2.INF
		await hasta_cerca(destino, 260.0)
	if orden != "":
		print("RESULTADO recorrido a los %d s" % int(op.tiempo))
		get_tree().quit()
