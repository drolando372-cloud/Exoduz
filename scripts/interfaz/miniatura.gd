# Miniaturas ensambladas: casco con su torreta o sus patas, nunca la hoja de piezas sueltas.
class_name Miniatura

const Maquina := preload("res://scripts/operacion/horda/maquina.gd")

# Una ficha de unidad (humana o de La Horda) dentro de `r`, mirando a la derecha.
static func maquina(l: CanvasItem, ficha: Dictionary, r: Rect2, tinte: Color = Color.WHITE, base: Transform2D = Transform2D.IDENTITY) -> void:
	var largo := float(ficha.largo)
	var casco := Datos.arte(str(ficha.arte))
	var caja := Rect2(Vector2(-largo, -largo * casco.get_height() / casco.get_width()) * 0.5, Vector2(largo, largo * casco.get_height() / casco.get_width()))
	var patas: Array = []
	var prefijo := ""
	var encima := false
	match str(ficha.arte):
		"horda/titan_casco":
			patas = Maquina.PATAS_TITAN
			prefijo = "horda/titan_pata_"
			encima = true
		"horda/stalker_torax":
			patas = Maquina.PATAS_STALKER
			prefijo = "horda/stalker_pata_"
	for q: Array in patas:
		caja = caja.merge(Rect2((q[1] as Vector2) - (q[2] as Vector2) * 0.5 - (q[3] as Vector2), q[2]))
	var torre := Rect2()
	if ficha.has("torreta"):
		var dibujo := Datos.arte(str(ficha.torreta))
		var t := Vector2(float(ficha.largo_torreta), float(ficha.largo_torreta) * dibujo.get_height() / dibujo.get_width())
		var piv: Vector2 = ficha.get("pivote", Vector2(0.5, 0.5))
		torre = Rect2(Vector2(float(ficha.get("aro", 0.0)), 0.0) - piv * t, t)
		caja = caja.merge(torre)
	var k := minf(r.size.x / caja.size.x, r.size.y / caja.size.y)
	l.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(k, k), 0.0, r.get_center() - caja.get_center() * k))
	if not encima:
		_patas(l, patas, prefijo, tinte)
	l.draw_texture_rect(casco, Rect2(-Vector2(largo, largo * casco.get_height() / casco.get_width()) * 0.5, Vector2(largo, largo * casco.get_height() / casco.get_width())), false, tinte)
	if encima:
		_patas(l, patas, prefijo, tinte)
	if torre.has_area():
		l.draw_texture_rect(Datos.arte(str(ficha.torreta)), Rect2(torre.position + Vector2(5, 7), torre.size), false, Color(0, 0, 0, 0.5 * tinte.a))
		l.draw_texture_rect(Datos.arte(str(ficha.torreta)), torre, false, tinte)
	l.draw_set_transform_matrix(base)

static func _patas(l: CanvasItem, patas: Array, prefijo: String, tinte: Color) -> void:
	for q: Array in patas:
		var t: Vector2 = q[2]
		l.draw_texture_rect(Datos.arte(prefijo + str(q[0])), Rect2((q[1] as Vector2) - t * 0.5 - (q[3] as Vector2), t), false, tinte)

# La misma ficha, sacada del catálogo de un vehículo.
static func ficha(v: Dictionary) -> Dictionary:
	var torreta := Datos.arte(str(v.torreta))
	var k := float(v.get("torre_escala", 0.9))
	var piv: Array = v.get("pivote", [0.0, 0.0])
	return {"arte": str(v.casco), "largo": float(Datos.arte(str(v.casco)).get_width()), "torreta": str(v.torreta), "largo_torreta": torreta.get_width() * k,
		"pivote": Vector2(0.5 + float(piv[0]) / torreta.get_width(), 0.5 + float(piv[1]) / torreta.get_height()), "aro": float((v.get("anillo", [0.0, 0.0]) as Array)[0])}

# Por nombre: las máquinas de La Horda, el ARCA y el LEVIATHAN.
static func horda(cual: String) -> Dictionary:
	match cual:
		"arca": return {"arte": "horda/arca_casco", "largo": 1084.4}
		"leviathan": return {"arte": "horda/leviathan", "largo": 2323.6}
	return Maquina.TIPOS[cual]
