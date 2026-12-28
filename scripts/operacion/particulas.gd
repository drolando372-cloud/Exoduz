# Humo, fuego, chispas y casquillos en un solo dibujo. Escribir una partícula cuesta
# casi nada: el movimiento lo calcula el shader.
extends MultiMeshInstance2D

enum { HUMO, HUMO_DENSO, BRILLO, LLAMA, CHISPA, CASQUILLO, TERRON, ONDA }
var aditivo := false
var capacidad := 300
# La hoja de dibujos y el sombreador que la mueve.
var hoja := "particulas"
var sombreador := "particula"
var ahora := 0.0
var _turno := 0
var _pintura: ShaderMaterial
var _malla: RID

func _ready() -> void:
	texture = Datos.arte(hoja)
	var base: Shader = load("res://scripts/operacion/%s.gdshader" % sombreador)
	if aditivo:
		var propio := Shader.new()
		propio.code = base.code.replace("blend_mix", "blend_add")
		base = propio
	_pintura = ShaderMaterial.new()
	_pintura.shader = base
	material = _pintura
	var forma := QuadMesh.new()
	forma.size = Vector2(2, 2)
	var malla := MultiMesh.new()
	malla.transform_format = MultiMesh.TRANSFORM_2D
	malla.use_colors = true
	malla.use_custom_data = true
	malla.mesh = forma
	malla.instance_count = capacidad
	malla.visible_instance_count = 0
	malla.custom_aabb = AABB(Vector3(-8000, -8000, -10), Vector3(96000, 80000, 20))
	multimesh = malla
	_malla = malla.get_rid()

func reloj(valor: float) -> void:
	ahora = valor
	_pintura.set_shader_parameter("ahora", valor)

func soltar(donde: Vector2, velocidad: Vector2, tamano: float, crece: float, dura: float, color: Color, dibujo: int = -1) -> void:
	if dibujo < 0:
		dibujo = LLAMA if aditivo else (randi() & 1)
	poner(donde, velocidad, Vector2(ahora, dura), color, Color(tamano, crece, randf() * TAU, float(dibujo)))

func poner(donde: Vector2, velocidad: Vector2, tiempo: Vector2, color: Color, datos: Color) -> void:
	RenderingServer.multimesh_instance_set_transform_2d(_malla, _turno, Transform2D(velocidad, tiempo, donde))
	RenderingServer.multimesh_instance_set_color(_malla, _turno, color)
	RenderingServer.multimesh_instance_set_custom_data(_malla, _turno, datos)
	_turno += 1
	if _turno > multimesh.visible_instance_count:
		multimesh.visible_instance_count = _turno
	if _turno >= capacidad:
		_turno = 0

# Bala trazadora: una chispa muy rápida que recorre el tramo.
func trazo(a: Vector2, b: Vector2, ancho: float, dura: float, color: Color) -> void:
	soltar(a, (b - a) / dura, ancho, 0.0, dura, color, CHISPA)

# Copia que comparte los mismos datos, para que el fuego también alumbre.
func gemela() -> MultiMeshInstance2D:
	var otra := MultiMeshInstance2D.new()
	otra.multimesh = multimesh
	otra.texture = texture
	otra.material = material
	otra.modulate = Color(1, 1, 1, 0.16)
	return otra
