# Las grietas a cielo abierto: aquí se pone lo negro, debajo de criaturas y vehículos, y se le dice
# al sombreador del cielo dónde doblar el espacio. Igual en todas las calidades.
extends Node2D

# El agujero ocupa el 60 % del dibujo de antes; el cuadro del sombreador, bastante más.
const LADO := 1.875
const CIEGA := 0.8
const MAXIMO := 6
var op: Node
# Lugar, radio y fuerza de las que se ven, para cielo.gdshader.
var agujeros := PackedVector4Array([Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])
var _telas: Array[Sprite2D] = []

func _ready() -> void:
	for i in MAXIMO:
		var tela := Sprite2D.new()
		tela.texture = Datos.arte("luz")
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/operacion/grieta.gdshader")
		tela.material = m
		add_child(tela)
		_telas.append(tela)

# Cuánto tira ahora mismo: se abre, late al soltar criaturas y se desboca antes de reventar.
func fuerza(o: Dictionary) -> float:
	var hace: float = op.tiempo - float(o.get("sello", -9.0))
	if not o.vivo:
		return 1.6 * pow(1.0 - hace / CIEGA, 2.0) if hace < CIEGA else 0.0
	var pulso := maxf(0.0, 1.0 - (op.tiempo - float(o.get("suelta", -9.0))) / 0.7)
	return minf(1.0, float(o.abre) * 1.6) + 0.35 * pulso + 0.6 * float(o.get("carga", 0.0)) + 0.04 * sin(op.tiempo * 1.9)

func avanzar() -> void:
	var usados := 0
	for i in MAXIMO:
		agujeros[i] = Vector4.ZERO
	for o: Dictionary in op.especiales:
		if o.tipo != "grieta" or usados >= MAXIMO:
			continue
		var f := clampf(fuerza(o), 0.0, 1.35)
		var mide: float = float(o.t.x) * LADO * maxf(0.18, float(o.abre)) * op.mundo.entereza(o)
		if f <= 0.01 or not op.vista.grow(mide * 0.8).has_point(o.p):
			continue
		var tela := _telas[usados]
		tela.position = o.p
		tela.scale = Vector2.ONE * mide / tela.texture.get_width()
		tela.material.set_shader_parameter("fuerza", f)
		agujeros[usados] = Vector4(o.p.x, o.p.y, mide * 0.16, minf(f, 1.35))
		usados += 1
	for i in MAXIMO:
		_telas[i].visible = i < usados
