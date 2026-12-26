# Enjambre masivo: datos en bloque, cuadrícula local y un solo MultiMesh.
extends MultiMeshInstance2D

const MAXIMO := 5000
const CELDA := 32.0
const LADO := 112
const CUERPOS := 700

var cantidad := 0
var devueltos := 0
var pos := PackedVector2Array()
var vel := PackedVector2Array()
var cara := PackedVector2Array()
var vida := PackedFloat32Array()
var espera := PackedFloat32Array()
var talla := PackedFloat32Array()
var visto := PackedByteArray()
var cabeza := PackedInt32Array()
var sigue := PackedInt32Array()
var memoria := PackedFloat32Array()
var vaiven := PackedFloat32Array()
var origen := Vector2.ZERO
var cuadro := 0
var caidos: Array[Vector4] = []
var cuerpos: MultiMeshInstance2D
var _cuerpo := 0

func _ready() -> void:
	pos.resize(MAXIMO)
	vel.resize(MAXIMO)
	cara.resize(MAXIMO)
	vida.resize(MAXIMO)
	espera.resize(MAXIMO)
	talla.resize(MAXIMO)
	visto.resize(MAXIMO)
	sigue.resize(MAXIMO)
	cabeza.resize(LADO * LADO)
	cabeza.fill(-1)
	memoria.resize(MAXIMO * 8)
	vaiven.resize(32)
	for i in 32:
		vaiven[i] = sin(TAU * i / 32.0)
	texture = Datos.arte("rastrero")
	self_modulate = Color(0.9, 0.88, 0.86)
	multimesh = _malla(MAXIMO, Vector2(62, 36))
	cuerpos = MultiMeshInstance2D.new()
	cuerpos.texture = texture
	cuerpos.multimesh = _malla(CUERPOS, Vector2(60, 40))
	cuerpos.modulate = Color(0.42, 0.24, 0.25, 0.9)

func _malla(total: int, tamano: Vector2) -> MultiMesh:
	var forma := QuadMesh.new()
	forma.size = tamano
	var malla := MultiMesh.new()
	malla.transform_format = MultiMesh.TRANSFORM_2D
	malla.mesh = forma
	malla.instance_count = total
	malla.visible_instance_count = 0
	# Límites fijos para que la horda no se recorte al mover la cámara.
	malla.custom_aabb = AABB(Vector3(-4000, -4000, -10), Vector3(40000, 16000, 20))
	return malla

func nacer(donde: Vector2, aguante: float) -> void:
	if cantidad >= MAXIMO:
		return
	pos[cantidad] = donde
	vel[cantidad] = Vector2.ZERO
	cara[cantidad] = Vector2.RIGHT
	vida[cantidad] = aguante
	espera[cantidad] = 0.0
	visto[cantidad] = 0
	talla[cantidad] = randf_range(0.85, 1.2)
	cantidad += 1

func _quitar(i: int) -> void:
	cantidad -= 1
	pos[i] = pos[cantidad]
	vel[i] = vel[cantidad]
	cara[i] = cara[cantidad]
	vida[i] = vida[cantidad]
	espera[i] = espera[cantidad]
	visto[i] = visto[cantidad]
	talla[i] = talla[cantidad]

func avanzar(delta: float, objetivo: Vector2, rapidez: float, faros: Vector2, alcance: float, vista: Rect2) -> void:
	cuadro += 1
	var i := 0
	while i < cantidad:
		if vida[i] <= 0.0:
			_quitar(i)
		else:
			i += 1
	cabeza.fill(-1)
	origen = objetivo - Vector2.ONE * CELDA * LADO * 0.5
	var cerca := vista.grow(60.0)
	var fase := cuadro % 3
	var paso := cuadro >> 2
	var dibujados := 0
	for k in cantidad:
		var p := pos[k]
		if k % 3 == fase:
			var hacia := objetivo - p
			var lejos := hacia.length()
			var dir := hacia / maxf(lejos, 0.001)
			cara[k] = dir
			if lejos > 2300.0:
				# Muy lejos: vuelve a la reserva sin contar como baja.
				vida[k] = 0.0
				devueltos += 1
				continue
			if espera[k] > 0.0:
				espera[k] -= delta * 3.0
				vel[k] = Vector2.ZERO
			elif visto[k] == 0 and lejos < alcance and lejos > 260.0 and -dir.dot(faros) > 0.93:
				# La luz las paraliza un instante antes de lanzarse.
				visto[k] = 1
				espera[k] = randf_range(0.2, 0.65)
				vel[k] = Vector2.ZERO
			else:
				var tiron := 0.72 + 0.5 * vaiven[(paso * 3 + k * 7) & 31]
				if visto[k] == 1:
					tiron *= 1.25
				var rumbo := dir + dir.orthogonal() * vaiven[(paso + k * 5) & 31] * 0.55
				if lejos < 58.0:
					rumbo = Vector2.ZERO
				var c := p - origen
				var cx := int(c.x / CELDA)
				var cy := int(c.y / CELDA)
				if cx >= 0 and cy >= 0 and cx < LADO and cy < LADO:
					var otro := cabeza[cy * LADO + cx]
					var vistos := 0
					while otro >= 0 and vistos < 3:
						var aparte := p - pos[otro]
						var hueco := aparte.length_squared()
						if hueco < 700.0 and hueco > 0.01:
							rumbo += aparte / sqrt(hueco) * 0.8
						otro = sigue[otro]
						vistos += 1
				vel[k] = rumbo.limit_length(1.25) * rapidez * tiron
		p += vel[k] * delta
		pos[k] = p
		var g := p - origen
		var gx := int(g.x / CELDA)
		var gy := int(g.y / CELDA)
		if g.x >= 0.0 and g.y >= 0.0 and gx < LADO and gy < LADO:
			var celda := gy * LADO + gx
			sigue[k] = cabeza[celda]
			cabeza[celda] = k
		if cerca.has_point(p):
			var f := cara[k] * talla[k]
			# Invertir el dibujo alterna las patas y simula la carrera.
			var s := 1.0 if ((paso + k) & 2) == 0 or espera[k] > 0.0 else -1.0
			var o := dibujados * 8
			memoria[o] = f.x
			memoria[o + 1] = -f.y * s
			memoria[o + 3] = p.x
			memoria[o + 4] = f.y
			memoria[o + 5] = f.x * s
			memoria[o + 7] = p.y
			dibujados += 1
	multimesh.buffer = memoria
	multimesh.visible_instance_count = dibujados

# Daña hasta `limite` criaturas junto a un segmento. Devuelve [golpes, bajas].
func golpear(a: Vector2, b: Vector2, radio: float, dano: float, limite: int) -> Vector2i:
	var golpes := 0
	var bajas := 0
	var r2 := radio * radio
	var x0 := clampi(int((minf(a.x, b.x) - radio - origen.x) / CELDA), 0, LADO - 1)
	var x1 := clampi(int((maxf(a.x, b.x) + radio - origen.x) / CELDA), 0, LADO - 1)
	var y0 := clampi(int((minf(a.y, b.y) - radio - origen.y) / CELDA), 0, LADO - 1)
	var y1 := clampi(int((maxf(a.y, b.y) + radio - origen.y) / CELDA), 0, LADO - 1)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var k := cabeza[y * LADO + x]
			while k >= 0:
				if vida[k] > 0.0 and Geometry2D.get_closest_point_to_segment(pos[k], a, b).distance_squared_to(pos[k]) <= r2:
					golpes += 1
					if dano > 0.0:
						vida[k] -= dano
						if vida[k] <= 0.0:
							bajas += 1
							caidos.append(Vector4(pos[k].x, pos[k].y, cara[k].angle(), talla[k]))
					if golpes >= limite:
						return Vector2i(golpes, bajas)
				k = sigue[k]
	return Vector2i(golpes, bajas)

func cercana(donde: Vector2, radio: float) -> Vector2:
	var mejor := Vector2.INF
	var minimo := radio * radio
	var x0 := clampi(int((donde.x - radio - origen.x) / CELDA), 0, LADO - 1)
	var x1 := clampi(int((donde.x + radio - origen.x) / CELDA), 0, LADO - 1)
	var y0 := clampi(int((donde.y - radio - origen.y) / CELDA), 0, LADO - 1)
	var y1 := clampi(int((donde.y + radio - origen.y) / CELDA), 0, LADO - 1)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var k := cabeza[y * LADO + x]
			while k >= 0:
				var d := donde.distance_squared_to(pos[k])
				if vida[k] > 0.0 and d < minimo:
					minimo = d
					mejor = pos[k]
				k = sigue[k]
	return mejor

# Deja un cadáver en el suelo; los más viejos se reemplazan.
func dejar_cuerpo(c: Vector4, empuje: Vector2) -> void:
	var giro := c.z + randf_range(-0.9, 0.9)
	cuerpos.multimesh.set_instance_transform_2d(_cuerpo, Transform2D(giro, Vector2.ONE * c.w, 0.0, Vector2(c.x, c.y) + empuje))
	_cuerpo = (_cuerpo + 1) % CUERPOS
	cuerpos.multimesh.visible_instance_count = mini(CUERPOS, maxi(cuerpos.multimesh.visible_instance_count, _cuerpo))
	if _cuerpo == 0:
		cuerpos.multimesh.visible_instance_count = CUERPOS
