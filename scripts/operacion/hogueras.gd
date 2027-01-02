# Lo que arde de verdad: un vehículo destruido sigue en llamas unos cinco minutos y su humo se
# ve desde lejos. Cada fuego son dos dibujos, la llama y la columna; el sombreador hace el resto.
extends Node2D

# PERF-01: cada columna de humo cubre media pantalla del teléfono. Con más de AFORO fuegos, los viejos
# se consumen antes.
const CUPO := 20
const AFORO := 9
# Dónde nace cada lengua, en radios del fuego, y su tamaño.
const LENGUAS := [Vector3(-0.30, -0.42, 0.74), Vector3(0.26, 0.36, 0.86), Vector3(0.02, -0.10, 1.0)]
var op: Node
var lista: Array[Dictionary] = []
var _llamas: MultiMeshInstance2D
var _humos: MultiMeshInstance2D
var _quema := 0.0

func _ready() -> void:
	_llamas = _capa("llama", Vector2(0.5, 0.62))
	_humos = _capa("columna", Vector2(0.5, 1.0))

func _capa(sombreador: String, ancla: Vector2) -> MultiMeshInstance2D:
	var nodo := MultiMeshInstance2D.new()
	var tinta := ShaderMaterial.new()
	tinta.shader = load("res://scripts/operacion/%s.gdshader" % sombreador)
	tinta.set_shader_parameter("ruido", Datos.arte("ruido"))
	nodo.material = tinta
	nodo.texture = Datos.arte("fuego_real" if sombreador == "llama" else "luz")
	# Mide 1 por 1 con el pie en el origen; el tamaño va en la posición de cada uno.
	var datos := []
	datos.resize(Mesh.ARRAY_MAX)
	var puntos := PackedVector2Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for y in 9:
		for x in 2:
			puntos.append(Vector2(x, y / 8.0) - ancla)
			uvs.append(Vector2(x, y / 8.0))
		if y > 0:
			var n := y * 2
			indices.append_array(PackedInt32Array([n - 2, n - 1, n, n - 1, n + 1, n]))
	datos[Mesh.ARRAY_VERTEX] = puntos
	datos[Mesh.ARRAY_TEX_UV] = uvs
	datos[Mesh.ARRAY_INDEX] = indices
	var forma := ArrayMesh.new()
	forma.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	var malla := MultiMesh.new()
	malla.transform_format = MultiMesh.TRANSFORM_2D
	malla.use_custom_data = true
	malla.mesh = forma
	malla.instance_count = CUPO * 3
	malla.visible_instance_count = 0
	malla.custom_aabb = AABB(Vector3(-8000, -8000, -10), Vector3(96000, 80000, 20))
	nodo.multimesh = malla
	add_child(nodo)
	return nodo

# `radio` es el del charco de fuego en el suelo; `dura`, en segundos.
func prender(p: Vector2, radio: float, dura: float = 300.0) -> void:
	for f in lista:
		# Dos fuegos pegados son uno: se dibuja la mitad y se ve igual.
		if f.p.distance_to(p) < 60.0 + f.r * 0.5:
			f.r = maxf(f.r, radio)
			f.t = maxf(f.t, dura)
			f.dura = maxf(f.dura, dura)
			return
	if lista.size() >= CUPO:
		_apagar(0)
	op.atmosfera._foco(p + Vector2(0, -30), 430.0 + radio * 4.5, Color(1.0, 0.60, 0.28), 0.44, 0.65, "fuego")
	op.mundo.marcar("quemado_suelo", p, radio * randf_range(4.0, 5.2), false, randf() * TAU, Rect2(), Color(1, 1, 1, 0.9))
	var foco: Dictionary = op.atmosfera.focos[-1]
	foco.hecha = true
	if lista.size() >= AFORO and dura > 24.0:
		var viejo: Dictionary = lista[0]
		for f in lista:
			if f.dura - f.t > viejo.dura - viejo.t:
				viejo = f
		viejo.t = minf(viejo.t, 8.0)
	lista.append({"p": p, "r": radio, "t": dura, "dura": dura, "s": randf(), "k": 0.0, "foco": foco})
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.p.y < b.p.y)

func _apagar(i: int) -> void:
	op.atmosfera.focos.erase(lista[i].foco)
	lista.remove_at(i)

func avanzar(delta: float) -> void:
	var n := 0
	var m := 0
	var columnas := int([4, 7, 11][Calidad.nivel])
	var cerca := INF
	_quema -= delta
	var toca := _quema <= 0.0
	if toca:
		_quema = 0.4
	for i in range(lista.size() - 1, -1, -1):
		lista[i].t -= delta
		if lista[i].t <= 0.0:
			_apagar(i)
	for f in lista:
		# Prende en un momento, arde casi todo el tiempo y el último minuto se consume.
		f.k = minf(f.k + delta / 1.3, 1.0)
		var vivo: float = f.k * clampf(f.t / minf(45.0, f.dura * 0.45), 0.0, 1.0)
		f.foco.base = 0.34 * vivo
		if toca:
			op.marea.golpear(f.p, f.p, f.r * 0.75, 7.0 * vivo, 16)
		cerca = minf(cerca, op.tanque.position.distance_to(f.p))
		if not op.vista.grow(900.0).has_point(f.p):
			continue
		var ancho: float = f.r * 1.90 * (0.35 + 0.65 * vivo)
		var alto: float = f.r * 2.15 * (0.35 + 0.65 * vivo)
		# Varias lenguas repartidas por el casco, moderadas según la clase del vehículo.
		for l in LENGUAS:
			var talla: float = l.z * (0.92 + 0.08 * sin(op.tiempo * 1.7 + l.x * 9.0 + f.s * 20.0))
			_llamas.multimesh.set_instance_transform_2d(m, Transform2D(Vector2(ancho * talla, 0), Vector2(0, alto * talla), f.p + Vector2(l.x, l.y) * f.r * 0.85))
			_llamas.multimesh.set_instance_custom_data(m, Color(fposmod(f.s + l.x * 0.37 + l.y, 1.0), vivo * 0.78, 0, 0))
			m += 1
		for q in op.tantas(delta * 2.6 * vivo):
			op.fuego.soltar(f.p + Vector2(randf_range(-0.45, 0.45) * f.r, -f.r * 0.8), Vector2(randf_range(-24, 96), -randf_range(70, 210)), randf_range(1.6, 3.2), -0.8, randf_range(0.9, 1.9), Color(1.0, 0.56, 0.22), op.fuego.BRILLO)
		if f.r < 22.0 or n >= columnas:
			continue
		_humos.multimesh.set_instance_transform_2d(n, Transform2D(Vector2(f.r * 5.2, 0), Vector2(0, f.r * 9.5), f.p + Vector2(0, -f.r * 0.45)))
		# Con poca llama el humo sigue: se consume después que el fuego.
		_humos.multimesh.set_instance_custom_data(n, Color(fposmod(f.s * 7.0, 1.0), minf(0.85, f.k * f.t / 25.0), 0, 0))
		n += 1
	_llamas.multimesh.visible_instance_count = m
	_humos.multimesh.visible_instance_count = n
	for capa: MultiMeshInstance2D in [_llamas, _humos]:
		(capa.material as ShaderMaterial).set_shader_parameter("ahora", op.tiempo)
	op.principal.sonido.lazo("b_fuego_vivo", clampf(1.0 - cerca / 1100.0, 0.0, 1.0), delta)
