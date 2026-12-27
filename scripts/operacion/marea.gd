# Enjambre masivo organizado en manadas: datos en bloque y un solo dibujo.
extends MultiMeshInstance2D

const MAXIMO := 5000
const CELDA := 32.0
const LADO := 112
const MANADAS := 64
const DATO := 12
enum { DUERME, RODEA, ATACA, VAGA }

var cantidad := 0
var pos := PackedVector2Array()
var vel := PackedVector2Array()
var cara := PackedVector2Array()
var vida := PackedFloat32Array()
var espera := PackedFloat32Array()
var talla := PackedFloat32Array()
var visto := PackedByteArray()
var grupo := PackedInt32Array()
var cabeza := PackedInt32Array()
var sigue := PackedInt32Array()
var memoria := PackedFloat32Array()
var vaiven := PackedFloat32Array()
# Una fila por manada.
var modo := PackedInt32Array()
var meta := PackedVector2Array()
var brio := PackedFloat32Array()
var vivos := PackedInt32Array()
var inicial := PackedInt32Array()
var centro := PackedVector2Array()
var origen := Vector2.ZERO
var cuadro := 0
var reloj := 0.0
var caidos: Array[Vector4] = []
# Manadas heridas antes de haberte visto.
var provocadas: Array[int] = []
var cuerpos: MultiMeshInstance2D
var _cuerpo := 0
var _tope := 500
var _vuelos: Array[Dictionary] = []

func _ready() -> void:
	_tope = int(Calidad.v("cuerpos"))
	pos.resize(MAXIMO)
	vel.resize(MAXIMO)
	cara.resize(MAXIMO)
	vida.resize(MAXIMO)
	espera.resize(MAXIMO)
	talla.resize(MAXIMO)
	visto.resize(MAXIMO)
	grupo.resize(MAXIMO)
	sigue.resize(MAXIMO)
	cabeza.resize(LADO * LADO)
	cabeza.fill(-1)
	memoria.resize(MAXIMO * DATO)
	modo.resize(MANADAS)
	meta.resize(MANADAS)
	brio.resize(MANADAS)
	vivos.resize(MANADAS)
	inicial.resize(MANADAS)
	centro.resize(MANADAS)
	vaiven.resize(32)
	for i in 32:
		vaiven[i] = sin(TAU * i / 32.0)
	texture = Datos.arte("rastrero_hoja")
	self_modulate = Color(0.92, 0.9, 0.88)
	material = _pintura()
	multimesh = _malla(MAXIMO)
	cuerpos = MultiMeshInstance2D.new()
	cuerpos.texture = texture
	cuerpos.material = _pintura()
	(cuerpos.material as ShaderMaterial).set_shader_parameter("oculta", 0.0)
	cuerpos.multimesh = _malla(_tope)
	cuerpos.modulate = Color(0.5, 0.27, 0.27, 0.92)

func _pintura() -> ShaderMaterial:
	var pintura := ShaderMaterial.new()
	pintura.shader = load("res://scripts/operacion/criatura.gdshader")
	return pintura

func _malla(total: int) -> MultiMesh:
	var forma := QuadMesh.new()
	forma.size = Vector2(76, 57)
	var malla := MultiMesh.new()
	malla.transform_format = MultiMesh.TRANSFORM_2D
	malla.use_custom_data = true
	malla.mesh = forma
	malla.instance_count = total
	malla.visible_instance_count = 0
	# Límites fijos para que la horda no se recorte al mover la cámara.
	malla.custom_aabb = AABB(Vector3(-4000, -4000, -10), Vector3(40000, 16000, 20))
	return malla

func nueva_manada(como: int, hacia: Vector2, rapidez: float) -> int:
	for g in MANADAS:
		if vivos[g] <= 0:
			modo[g] = como
			meta[g] = hacia
			brio[g] = rapidez
			vivos[g] = 0
			inicial[g] = 0
			centro[g] = hacia
			return g
	return -1

func nacer(donde: Vector2, aguante: float, g: int) -> void:
	if cantidad >= MAXIMO or g < 0:
		return
	pos[cantidad] = donde
	vel[cantidad] = Vector2.ZERO
	cara[cantidad] = Vector2.from_angle(randf() * TAU)
	vida[cantidad] = aguante
	espera[cantidad] = 0.0
	visto[cantidad] = 0
	talla[cantidad] = randf_range(0.85, 1.2)
	grupo[cantidad] = g
	vivos[g] += 1
	inicial[g] += 1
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
	grupo[i] = grupo[cantidad]

# Criaturas que siguen buscando pelea.
func activas() -> int:
	var total := 0
	for g in MANADAS:
		if vivos[g] > 0 and (modo[g] == RODEA or modo[g] == ATACA):
			total += vivos[g]
	return total

func avanzar(delta: float, objetivo: Vector2, rapidez: float, faros: Vector2, alcance: float, vista: Rect2, rutas: RefCounted) -> void:
	cuadro += 1
	reloj += delta
	var i := 0
	while i < cantidad:
		if vida[i] <= 0.0:
			_quitar(i)
		else:
			i += 1
	cabeza.fill(-1)
	vivos.fill(0)
	centro.fill(Vector2.ZERO)
	origen = objetivo - Vector2.ONE * CELDA * LADO * 0.5
	var cerca := vista.grow(60.0)
	var fase := cuadro % 3
	var ro: Vector2 = rutas.origen
	# La animación depende del tiempo, no de los cuadros por segundo.
	var paso := int(reloj * 14.0)
	var dibujados := 0
	for k in cantidad:
		var p := pos[k]
		var g := grupo[k]
		var m := modo[g]
		vivos[g] += 1
		centro[g] += p
		if k % 3 == fase:
			var hacia := objetivo - p
			var lejos := hacia.length()
			if lejos > 2500.0:
				# Se pierde en la niebla sin contar como baja.
				vida[k] = 0.0
				vivos[g] -= 1
				continue
			var dir := hacia / maxf(lejos, 0.001)
			if m == DUERME:
				vel[k] = Vector2.ZERO
			elif espera[k] > 0.0:
				espera[k] -= delta * 3.0
				vel[k] = Vector2.ZERO
				cara[k] = dir
			elif m == VAGA:
				# Merodean por su zona o van despacio hacia un ruido.
				var ruta := meta[g] + Vector2(float((k * 37) % 23 - 11) * 17.0, float((k * 53) % 19 - 9) * 17.0) - p
				if ruta.length_squared() < 3000.0:
					vel[k] = Vector2.ZERO
				else:
					var giro := cara[k].lerp(ruta.normalized(), 0.14)
					cara[k] = giro.normalized() if giro.length_squared() > 0.01 else dir
					vel[k] = cara[k] * rapidez * 0.34 * brio[g]
			elif m == ATACA and visto[k] == 0 and lejos < alcance and lejos > 260.0 and -dir.dot(faros) > 0.93:
				# La luz las paraliza un instante antes de lanzarse.
				visto[k] = 1
				espera[k] = randf_range(0.2, 0.65)
				vel[k] = Vector2.ZERO
			else:
				if lejos > 90.0:
					dir = rutas.rumbo(p, dir)
				var tiron := 0.8 + 0.4 * vaiven[(paso + k * 7) & 31]
				if m == RODEA and lejos > 230.0:
					var ruta := meta[g] - p
					if ruta.length_squared() > 8100.0:
						dir = ruta.normalized()
						tiron *= 1.2
				elif visto[k] == 1:
					tiron *= 1.2
				var rumbo := dir + dir.orthogonal() * vaiven[((paso >> 2) + k * 5) & 31] * 0.45
				if lejos < 60.0:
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
						if hueco < 760.0 and hueco > 0.01:
							rumbo += aparte / sqrt(hueco) * 0.8
						otro = sigue[otro]
						vistos += 1
				vel[k] = rumbo.limit_length(1.25) * rapidez * brio[g] * tiron
				# El cuerpo gira poco a poco: así se ven las curvas.
				var mira := cara[k].lerp(dir, 0.3)
				cara[k] = mira.normalized() if mira.length_squared() > 0.01 else dir
		var sigue_en: Vector2 = p + vel[k] * delta
		var antes_x := int((p.x - ro.x) / 50.0)
		var antes_y := int((p.y - ro.y) / 50.0)
		if int((sigue_en.x - ro.x) / 50.0) != antes_x or int((sigue_en.y - ro.y) / 50.0) != antes_y:
			sigue_en = rutas.deslizar(p, sigue_en)
		p = sigue_en
		pos[k] = p
		var q := p - origen
		var gx := int(q.x / CELDA)
		var gy := int(q.y / CELDA)
		if q.x >= 0.0 and q.y >= 0.0 and gx < LADO and gy < LADO:
			var celda := gy * LADO + gx
			sigue[k] = cabeza[celda]
			cabeza[celda] = k
		if cerca.has_point(p):
			var f := cara[k] * talla[k]
			var dibujo := (paso + k * 3) & 7
			if m == DUERME:
				dibujo = 12 + (((paso >> 4) + k) & 1)
			elif espera[k] > 0.0 or vel[k] == Vector2.ZERO and m == VAGA:
				dibujo = 0
			elif m == VAGA:
				dibujo = ((paso >> 1) + k * 3) & 7
			elif p.distance_squared_to(objetivo) < 7800.0:
				dibujo = 8 + (((paso >> 1) + k) & 3)
			var o := dibujados * DATO
			memoria[o] = f.x
			memoria[o + 1] = -f.y
			memoria[o + 3] = p.x
			memoria[o + 4] = f.y
			memoria[o + 5] = f.x
			memoria[o + 7] = p.y
			memoria[o + 8] = float(dibujo)
			memoria[o + 9] = 0.86 + 0.05 * float(k & 7)
			dibujados += 1
	for g in MANADAS:
		if vivos[g] > 0:
			centro[g] /= vivos[g]
	multimesh.buffer = memoria
	multimesh.visible_instance_count = dibujados
	_volar(delta)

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
						var suya := grupo[k]
						if (modo[suya] == DUERME or modo[suya] == VAGA) and not provocadas.has(suya):
							provocadas.append(suya)
						if vida[k] <= 0.0:
							bajas += 1
							caidos.append(Vector4(pos[k].x, pos[k].y, cara[k].angle(), talla[k]))
					if golpes >= limite:
						return Vector2i(golpes, bajas)
				k = sigue[k]
	return Vector2i(golpes, bajas)

# Se giran todas hacia ti, cada una a su tiempo, y después se lanzan.
func alertar(g: int, minimo: float, maximo: float) -> void:
	for k in cantidad:
		if grupo[k] == g:
			espera[k] = randf_range(minimo, maximo)
			visto[k] = 1

# Desaparece en la niebla sin contar como baja.
func olvidar(g: int) -> void:
	for k in cantidad:
		if grupo[k] == g:
			vida[k] = 0.0

func miembros(g: int, cuantos: int) -> PackedVector2Array:
	var lista := PackedVector2Array()
	for k in cantidad:
		if grupo[k] == g and vida[k] > 0.0:
			lista.append(pos[k])
			lista.append(cara[k])
			if lista.size() >= cuantos * 2:
				break
	return lista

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

# Dirección donde se amontonan más criaturas, con preferencia por la que ya mira el cañón.
func sector(donde: Vector2, radio: float, mira: Vector2) -> Vector2:
	var peso := PackedFloat32Array()
	var lejos := PackedFloat32Array()
	peso.resize(16)
	lejos.resize(16)
	var salto := maxi(1, cantidad / 700)
	for k in range(0, cantidad, salto):
		if vida[k] <= 0.0:
			continue
		var h := pos[k] - donde
		var d := h.length()
		if d < radio:
			var i := posmod(roundi(h.angle() / TAU * 16.0), 16)
			var w := 2.0 if d < 240.0 else 1.0
			peso[i] += w
			lejos[i] += d * w
	var mejor := -1
	var nota := 0.0
	for i in 16:
		var suma := peso[i] + 0.5 * (peso[(i + 1) % 16] + peso[(i + 15) % 16])
		suma *= 0.62 + 0.38 * mira.dot(Vector2.from_angle(i * TAU / 16.0))
		if peso[i] > 0.0 and suma > nota:
			nota = suma
			mejor = i
	if mejor < 0:
		return Vector2.INF
	return donde + Vector2.from_angle(mejor * TAU / 16.0) * lejos[mejor] / peso[mejor]

# Deja un cadáver; con empuje sale volando antes de quedar en el suelo.
func dejar_cuerpo(c: Vector4, empuje: Vector2) -> void:
	var indice := _cuerpo
	_cuerpo += 1
	cuerpos.multimesh.visible_instance_count = maxi(cuerpos.multimesh.visible_instance_count, _cuerpo)
	_cuerpo %= _tope
	cuerpos.multimesh.set_instance_custom_data(indice, Color(14.0 + float(randi() & 1), randf_range(0.8, 1.05), 0, 0))
	var donde := Vector2(c.x, c.y)
	_posar(indice, donde, c.z, c.w)
	if empuje.length() > 40.0 and _vuelos.size() < 90:
		_vuelos.append({"i": indice, "p": donde, "v": empuje * 3.2, "a": c.z, "w": randf_range(-9.0, 9.0), "s": c.w, "t": 0.0, "d": randf_range(0.28, 0.5)})
	else:
		_posar(indice, donde + empuje, c.z + randf_range(-0.6, 0.6), c.w)

func _posar(indice: int, donde: Vector2, giro: float, escala: float) -> void:
	cuerpos.multimesh.set_instance_transform_2d(indice, Transform2D(giro, Vector2.ONE * escala, 0.0, donde))

func _volar(delta: float) -> void:
	for i in range(_vuelos.size() - 1, -1, -1):
		var v := _vuelos[i]
		v.t += delta
		v.p += v.v * delta
		v.a += v.w * delta
		var alto := sin(PI * minf(1.0, v.t / v.d))
		_posar(v.i, v.p + Vector2(0, -26.0 * alto), v.a, v.s * (1.0 + 0.35 * alto))
		if v.t >= v.d:
			_vuelos.remove_at(i)
