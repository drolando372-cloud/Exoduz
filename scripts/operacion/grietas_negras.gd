# Las grietas a cielo abierto: un agujero que curva el suelo de verdad que tiene debajo. Cada una
# lleva su copia de la pantalla, solo del trozo que ocupa, así no cuesta una imagen entera.
extends Node2D

# El agujero ocupa el 60 % del dibujo de antes; el cuadro del sombreador, bastante más.
const LADO := 1.875
const CIEGA := 0.8
var op: Node
var _cuadros: Array[Dictionary] = []

static func puede() -> bool:
	return Calidad.nivel > 0

func _cuadro(i: int) -> Dictionary:
	while _cuadros.size() <= i:
		var copia := BackBufferCopy.new()
		copia.copy_mode = BackBufferCopy.COPY_MODE_RECT
		add_child(copia)
		var tela := Sprite2D.new()
		tela.texture = Datos.arte("luz")
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/operacion/grieta.gdshader")
		tela.material = m
		add_child(tela)
		_cuadros.append({"copia": copia, "tela": tela})
	return _cuadros[i]

# Cuánto tira ahora mismo: se abre, late al soltar criaturas y se desboca antes de reventar.
func fuerza(o: Dictionary) -> float:
	var hace: float = op.tiempo - float(o.get("sello", -9.0))
	if not o.vivo:
		return 1.6 * pow(1.0 - hace / CIEGA, 2.0) if hace < CIEGA else 0.0
	var pulso := maxf(0.0, 1.0 - (op.tiempo - float(o.get("suelta", -9.0))) / 0.7)
	return minf(1.0, float(o.abre) * 1.6) + 0.35 * pulso + 0.6 * float(o.get("carga", 0.0)) + 0.04 * sin(op.tiempo * 1.9)

func avanzar() -> void:
	var usados := 0
	var ventana := get_viewport_rect().size
	var escala: float = get_global_transform_with_canvas().get_scale().x
	if puede():
		for o: Dictionary in op.especiales:
			if o.tipo != "grieta":
				continue
			var f := fuerza(o)
			var mide: float = float(o.t.x) * LADO * maxf(0.05, float(o.abre)) * op.mundo.entereza(o)
			if f <= 0.01 or not op.vista.grow(mide * 0.5).has_point(o.p):
				continue
			var c := _cuadro(usados)
			usados += 1
			var tela: Sprite2D = c.tela
			tela.position = o.p
			tela.scale = Vector2.ONE * mide / tela.texture.get_width()
			tela.material.set_shader_parameter("fuerza", f)
			tela.material.set_shader_parameter("lado", Vector2.ONE * mide * escala / ventana)
			c.copia.position = o.p
			c.copia.rect = Rect2(-Vector2.ONE * mide * 0.75, Vector2.ONE * mide * 1.5)
	for i in _cuadros.size():
		_cuadros[i].tela.visible = i < usados
		_cuadros[i].copia.visible = i < usados
