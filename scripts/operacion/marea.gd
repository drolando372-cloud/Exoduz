# Enjambre masivo organizado en manadas: datos en bloque y un solo dibujo.
extends MultiMeshInstance2D

# Dos cañones que apuntan a menos de esto están gastando el tiro en lo mismo.
const REPARTO := 170.0
const MAXIMO := 5000
const CELDA := 32.0
const LADO := 112
const MANADAS := 64
const DATO := 12
enum { DUERME, RODEA, ATACA, VAGA, EMBOSCA }
# Qué le toca a una manada en la caza: llamar tu atención o cerrar por detrás.
enum { NADIE, CEBO, CIERRA }
# La hoja: cuadros del paso, y dónde empiezan ataque, sueño y muerte.
const PASOS := 16
const ZARPA := 16
const SUENO := 20
const CUERPO := 22
const FILAS := 6.0
# Lo que avanza el cuerpo en un ciclo entero: así la mano apoyada no patina.
const ZANCADA := 66.8

var cantidad := 0
var pos := PackedVector2Array()
var vel := PackedVector2Array()
var cara := PackedVector2Array()
var vida := PackedFloat32Array()
var espera := PackedFloat32Array()
var talla := PackedFloat32Array()
# Por dónde va cada una en su paso, de 0 a 1. Avanza con lo que recorre, no con el reloj.
var andar := PackedFloat32Array()
var visto := PackedByteArray()
# Quién salió en pantalla en el último cuadro.
var a_la_vista := PackedByteArray()
var _presentes := PackedInt32Array()
var grupo := PackedInt32Array()
var cabeza := PackedInt32Array()
var sigue := PackedInt32Array()
var memoria := PackedFloat32Array()
var vaiven := PackedFloat32Array()
# Una fila por manada.
var modo := PackedInt32Array()
var papel := PackedInt32Array()
var meta := PackedVector2Array()
var brio := PackedFloat32Array()
var vivos := PackedInt32Array()
var inicial := PackedInt32Array()
var centro := PackedVector2Array()
var origen := Vector2.ZERO
var cuadro := 0
var reloj := 0.0
var caidos: Array[Vector4] = []
var caidos_propio: Array[bool] = []
# Manadas heridas antes de haberte visto.
var provocadas: Array[int] = []
var cuerpos: MultiMeshInstance2D
# La mancha oscura que las pega al suelo. Comparte los datos de la horda: no cuesta cálculo.
var sombras: MultiMeshInstance2D
# Manos que acaban de caer cerca de la cámara: levantan polvo o agua.
var pisadas := PackedVector2Array()
# Las cuencas y las costillas encendidas: van por encima de la niebla.
var ascuas: MultiMeshInstance2D
# Cuánto brilla cada manada: 0 dormida, 0,55 escuchando, 1 al atacar.
var brasa := PackedFloat32Array()
# Grieta de la que salió cada manada; -1 si no depende de ninguna.
var raiz := PackedInt32Array()
# Si la manada sabe dónde estás. Si no, va a `cree`: el sitio donde le pareció oírte.
var sabe := PackedByteArray()
var cree := PackedVector2Array()
# Mayor que cero si alguna de la manada te acaba de tocar.
var toca := PackedFloat32Array()
# Cuánto le dura el susto a cada una, y de dónde vino.
var susto := PackedFloat32Array()
var espanto := Vector2.ZERO
# Las que acechan en el borde de la luz: cuánto les dura la acometida.
var acomete := PackedFloat32Array()
# Lo que le falta para terminar de salir de lo negro: sube desde el fondo, de pequeña a entera.
var crece := PackedFloat32Array()
# A quién sigue cada una: se repasa de tanto en tanto, no en cada cuadro.
var presa := PackedByteArray()
# En El Cerco no hay acecho: allí empujan todas.
var acechan := true
# Cuántas acaban de lanzarse desde el borde: si son muchas, se oye.
var acometidas := 0
# Tras chocar con algo, cuánto sigue bordeándolo.
var bordea := PackedFloat32Array()
# A cielo abierto cargan en tropel: rectas, sin acechar, y chocan con lo que tienen delante.
var tropel := false
# Cuántas empujan ahora mismo cada costado de cada vehículo: frente, derecha, atrás, izquierda.
var roces := PackedInt32Array()
# Las que están pegadas a un casco y buscan por dónde subir.
var trepan := PackedInt32Array()
var _cuerpo := 0
var _tope := 500
var _vuelos: Array[Dictionary] = []
# Blanco prioritario opcional (p. ej. antenas de Goldstone): qué parte de la horda lo prioriza.
var objetivo_prioritario := Vector2.INF
var peso_prioritario := 0.0

func _ready() -> void:
	_tope = int(Calidad.v("cuerpos"))
	pos.resize(MAXIMO)
	vel.resize(MAXIMO)
	cara.resize(MAXIMO)
	vida.resize(MAXIMO)
	espera.resize(MAXIMO)
	talla.resize(MAXIMO)
	andar.resize(MAXIMO)
	visto.resize(MAXIMO)
	a_la_vista.resize(MAXIMO)
	grupo.resize(MAXIMO)
	sigue.resize(MAXIMO)
	cabeza.resize(LADO * LADO)
	cabeza.fill(-1)
	memoria.resize(MAXIMO * DATO)
	modo.resize(MANADAS)
	papel.resize(MANADAS)
	meta.resize(MANADAS)
	brio.resize(MANADAS)
	vivos.resize(MANADAS)
	inicial.resize(MANADAS)
	centro.resize(MANADAS)
	brasa.resize(MANADAS)
	raiz.resize(MANADAS)
	raiz.fill(-1)
	sabe.resize(MANADAS)
	sabe.fill(1)
	cree.resize(MANADAS)
	toca.resize(MANADAS)
	susto.resize(MAXIMO)
	bordea.resize(MAXIMO)
	acomete.resize(MAXIMO)
	crece.resize(MAXIMO)
	presa.resize(MAXIMO)
	vaiven.resize(32)
	for i in 32:
		vaiven[i] = sin(TAU * i / 32.0)
	texture = Datos.arte("rastrero_hoja")
	# Algo más oscuras que su dibujo: a plena luz parecían recortes sobre el suelo.
	self_modulate = Color(0.80, 0.79, 0.76)
	material = _pintura()
	multimesh = _malla(MAXIMO)
	sombras = MultiMeshInstance2D.new()
	sombras.multimesh = multimesh
	sombras.texture = texture
	var mancha := ShaderMaterial.new()
	mancha.shader = load("res://scripts/operacion/sombra.gdshader")
	mancha.set_shader_parameter("filas", FILAS)
	sombras.material = mancha
	cuerpos = MultiMeshInstance2D.new()
	cuerpos.texture = texture
	cuerpos.material = _pintura()
	(cuerpos.material as ShaderMaterial).set_shader_parameter("oculta", 0.0)
	cuerpos.multimesh = _malla(_tope)
	cuerpos.modulate = Color(0.30, 0.31, 0.28, 0.94)
	ascuas = MultiMeshInstance2D.new()
	var lumbre := ShaderMaterial.new()
	lumbre.shader = load("res://scripts/operacion/ascua.gdshader")
	ascuas.material = lumbre
	ascuas.texture = Datos.arte("luz")
	ascuas.multimesh = _malla(MAXIMO, _cuencas())

func _pintura() -> ShaderMaterial:
	var pintura := ShaderMaterial.new()
	pintura.shader = load("res://scripts/operacion/criatura.gdshader")
	pintura.set_shader_parameter("filas", FILAS)
	return pintura

# Dos cuencas en la cara, la boca y el costillar. Cuando el dibujo mueve la cabeza, el sombreador las lleva con ella. El color del vértice dice cuál es cuál.
func _cuencas() -> ArrayMesh:
	var puntos := PackedVector2Array()
	var uvs := PackedVector2Array()
	var tintas := PackedColorArray()
	var indices := PackedInt32Array()
	for pieza: Array in [[Vector2(25.6, -2.7), Vector2(2.7, 2.3), Color(1, 0, 0)], [Vector2(25.6, 2.7), Vector2(2.7, 2.3), Color(1, 0, 0)], [Vector2(28.0, 0.0), Vector2(6.0, 4.0), Color(0, 1, 0)], [Vector2(2.0, 0.0), Vector2(19.0, 8.0), Color(0, 0, 1)]]:
		var n := puntos.size()
		for esquina: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			puntos.append(pieza[0] + esquina * pieza[1])
			uvs.append(esquina * 0.5 + Vector2(0.5, 0.5))
			tintas.append(pieza[2])
		indices.append_array(PackedInt32Array([n, n + 1, n + 2, n, n + 2, n + 3]))
	var datos := []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = puntos
	datos[Mesh.ARRAY_TEX_UV] = uvs
	datos[Mesh.ARRAY_COLOR] = tintas
	datos[Mesh.ARRAY_INDEX] = indices
	var forma := ArrayMesh.new()
	forma.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	return forma

func _malla(total: int, forma: Mesh = null) -> MultiMesh:
	if forma == null:
		var cuadro_base := QuadMesh.new()
		cuadro_base.size = Vector2(76, 57)
		forma = cuadro_base
	var malla := MultiMesh.new()
	malla.transform_format = MultiMesh.TRANSFORM_2D
	malla.use_custom_data = true
	malla.mesh = forma
	malla.instance_count = total
	malla.visible_instance_count = 0
	# Límites fijos para que la horda no se recorte al mover la cámara.
	malla.custom_aabb = AABB(Vector3(-8000, -8000, -10), Vector3(96000, 80000, 20))
	return malla

func nueva_manada(como: int, hacia: Vector2, rapidez: float) -> int:
	for g in MANADAS:
		if vivos[g] <= 0:
			modo[g] = como
			papel[g] = NADIE
			meta[g] = hacia
			brio[g] = rapidez
			vivos[g] = 0
			inicial[g] = 0
			centro[g] = hacia
			raiz[g] = -1
			sabe[g] = 1
			cree[g] = hacia
			toca[g] = 0.0
			brasa[g] = 0.0
			return g
	return -1

func nacer(donde: Vector2, aguante: float, g: int, sube: float = 0.0) -> void:
	if cantidad >= MAXIMO or g < 0:
		return
	pos[cantidad] = donde
	vel[cantidad] = Vector2.ZERO
	cara[cantidad] = Vector2.from_angle(randf() * TAU)
	vida[cantidad] = aguante
	espera[cantidad] = 0.0
	susto[cantidad] = 0.0
	bordea[cantidad] = 0.0
	acomete[cantidad] = 0.0
	crece[cantidad] = sube
	presa[cantidad] = 255
	visto[cantidad] = 0
	a_la_vista[cantidad] = 0
	talla[cantidad] = randf_range(0.85, 1.2)
	andar[cantidad] = randf()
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
	susto[i] = susto[cantidad]
	bordea[i] = bordea[cantidad]
	acomete[i] = acomete[cantidad]
	crece[i] = crece[cantidad]
	presa[i] = presa[cantidad]
	visto[i] = visto[cantidad]
	a_la_vista[i] = a_la_vista[cantidad]
	talla[i] = talla[cantidad]
	andar[i] = andar[cantidad]
	grupo[i] = grupo[cantidad]

# Criaturas que siguen buscando pelea.
func activas() -> int:
	var total := 0
	for g in MANADAS:
		if vivos[g] > 0 and (modo[g] == RODEA or modo[g] == ATACA):
			total += vivos[g]
	return total

# Cada criatura va por el vehículo que tiene más cerca.
func avanzar(delta: float, vehiculos: Array[Node2D], rapidez: float, vista: Rect2, rutas: RefCounted, tuyos: int = 1, congelada: bool = false) -> void:
	var dt := 0.0 if congelada else delta
	var lugares := PackedVector2Array()
	var medio := Vector2.ZERO
	var miras := PackedVector2Array()
	var andan := PackedVector2Array()
	var listos := PackedByteArray()
	for t in vehiculos:
		lugares.append(t.position)
		miras.append(t.mira())
		andan.append(t.impulso)
		listos.append(1 if t.recarga <= 0.05 else 0)
		if lugares.size() <= tuyos:
			medio += t.position / mini(tuyos, vehiculos.size())
	var varios := vehiculos.size()
	var ejes := PackedVector2Array()
	var cascos := PackedVector2Array()
	if tropel:
		roces.resize(varios * 4)
		roces.fill(0)
		trepan.clear()
		for t in vehiculos:
			ejes.append(t.frente())
			cascos.append(t.casco() + Vector2(15.0, 13.0) if t.casco() != Vector2.ZERO else Vector2.ZERO)
	cuadro += 1
	reloj += dt
	# Un cuadro de cada dos se repasa la horda entera; en el otro, solo la que se ve.
	var entera := cuadro % 2 == 0 or _presentes.is_empty()
	if entera:
		var i := 0
		while i < cantidad:
			if vida[i] <= 0.0:
				_quitar(i)
			else:
				i += 1
		cabeza.fill(-1)
		vivos.fill(0)
		centro.fill(Vector2.ZERO)
		origen = medio - Vector2.ONE * CELDA * LADO * 0.5
	var cerca := vista.grow(60.0)
	var fase := cuadro % 3
	var ro: Vector2 = rutas.origen
	# La animación depende del tiempo, no de los cuadros por segundo.
	var paso := int(reloj * 14.0)
	var dibujados := 0
	for g in MANADAS:
		toca[g] -= dt
		# Las que esperan o dan la vuelta van a oscuras.
		var ardor: float = 0.0 if modo[g] == DUERME or modo[g] == EMBOSCA or papel[g] == CIERRA else (0.55 if modo[g] == VAGA else 1.0)
		brasa[g] = move_toward(brasa[g], ardor, dt * (2.4 if ardor > brasa[g] else 0.5))
	var lista: Variant = cantidad if entera else _presentes
	var nuevos := PackedInt32Array()
	for k: int in lista:
		if not entera and (k >= cantidad or vida[k] <= 0.0):
			continue
		var p := pos[k]
		var g := grupo[k]
		var cual := presa[k]
		if varios == 1:
			cual = 0
		elif cual >= varios or (k + cuadro) % 9 == 0:
			cual = 0
			for j in range(1, varios):
				if p.distance_squared_to(lugares[j]) < p.distance_squared_to(lugares[cual]):
					cual = j
			presa[k] = cual
		var objetivo := lugares[cual]
		if objetivo_prioritario.is_finite() and peso_prioritario > 0.0 and (k % 10) < roundi(peso_prioritario * 10.0):
			objetivo = objetivo_prioritario
		var m := modo[g]
		# La que estaba fuera de la vista recupera el cuadro que se saltó.
		var tramo := dt if a_la_vista[k] == 1 else dt * 2.0
		if entera:
			vivos[g] += 1
			centro[g] += p
			if tropel and a_la_vista[k] == 0:
				# Las que nadie ve se mueven a zancadas dobles: así caben miles.
				if ((k + (cuadro >> 1)) & 1) == 1:
					var qq := p - origen
					if qq.x >= 0.0 and qq.y >= 0.0 and int(qq.x / CELDA) < LADO and int(qq.y / CELDA) < LADO:
						var suya := int(qq.y / CELDA) * LADO + int(qq.x / CELDA)
						sigue[k] = cabeza[suya]
						cabeza[suya] = k
					continue
				tramo = dt * 4.0
		if not congelada and k % 3 == fase:
			var hacia := objetivo - p
			var lejos := hacia.length()
			if lejos < (105.0 if sabe[g] == 1 else 72.0):
				toca[g] = 0.6
			if lejos > (4600.0 if tropel else 2500.0):
				# Se pierde en la niebla sin contar como baja.
				vida[k] = 0.0
				continue
			var dir := hacia / maxf(lejos, 0.001)
			var recto_a_ti := dir
			var borde := 0.0
			if bordea[k] > 0.0:
				bordea[k] -= delta * 3.0
				borde = 1.35 if k & 1 else -1.35
			if m == DUERME:
				vel[k] = Vector2.ZERO
			elif m == EMBOSCA:
				# Ni un movimiento: solo la cabeza te sigue.
				vel[k] = Vector2.ZERO
				var gira := cara[k].lerp(dir, 0.05)
				cara[k] = gira.normalized() if gira.length_squared() > 0.01 else dir
			elif susto[k] > 0.0:
				# La explosión cayó al lado: salen disparadas hacia fuera antes de volver.
				susto[k] -= delta * 3.0
				var huye := cara[k].lerp((p - espanto).normalized().rotated(0.5 * vaiven[(k * 7) & 31]), 0.55)
				cara[k] = huye.normalized() if huye.length_squared() > 0.01 else -dir
				vel[k] = cara[k] * rapidez * 1.25
			elif espera[k] > 0.0:
				espera[k] -= delta * 3.0
				vel[k] = Vector2.ZERO
				# Se vuelve hacia ti, no aparece ya mirándote.
				var vuelta := cara[k].lerp(dir, 0.3)
				cara[k] = vuelta.normalized() if vuelta.length_squared() > 0.01 else dir
			elif m == VAGA:
				# Merodean por su zona o van despacio hacia un ruido. Cada una cambia de sitio a su
				# hora, así la manada husmea en vez de quedarse plantada.
				var vez := k + int(reloj * 0.22 + float(k % 11) * 0.31) * 13
				var ruta := meta[g] + Vector2(float((vez * 37) % 23 - 11) * 17.0, float((vez * 53) % 19 - 9) * 17.0) - p
				if borde != 0.0:
					ruta = ruta.rotated(borde)
				if ruta.length_squared() < 3000.0:
					vel[k] = Vector2.ZERO
				else:
					var giro := cara[k].lerp(ruta.normalized(), 0.14)
					cara[k] = giro.normalized() if giro.length_squared() > 0.01 else dir
					vel[k] = cara[k] * rapidez * 0.34 * brio[g]
			elif tropel and m == ATACA:
				# Estampida: cada una por su carril, a la carrera, hasta dar con el blindaje.
				if lejos > 170.0:
					dir = rutas.rumbo(p, dir, cual)
				if borde != 0.0:
					dir = dir.rotated(borde)
				var corre := dir + dir.orthogonal() * vaiven[(int(reloj * 1.7) + k * 7) & 31] * (0.34 if lejos > 150.0 else 0.10)
				var u := p - origen
				if u.x >= 0.0 and u.y >= 0.0 and int(u.x / CELDA) < LADO and int(u.y / CELDA) < LADO:
					var otro := cabeza[int(u.y / CELDA) * LADO + int(u.x / CELDA)]
					var vistos := 0
					while otro >= 0 and vistos < 3:
						var aparte := p - pos[otro]
						var hueco := aparte.length_squared()
						if hueco < 700.0 and hueco > 0.01:
							corre += aparte / sqrt(hueco) * 0.62
						otro = sigue[otro]
						vistos += 1
				var giro := cara[k].lerp(corre, 0.30)
				cara[k] = giro.normalized() if giro.length_squared() > 0.01 else dir
				vel[k] = cara[k] * rapidez * brio[g] * (1.12 + 0.07 * float(k % 7)) * (0.94 + 0.20 * vaiven[int(andar[k] * 64.0) & 31])
			elif m == ATACA and sabe[g] == 1 and visto[k] == 0 and lejos > 260.0 and lejos < float(vehiculos[cual].v.vision) and -dir.dot(vehiculos[cual].mira()) > 0.93:
				# La luz las paraliza un instante antes de lanzarse.
				visto[k] = 1
				espera[k] = randf_range(0.2, 0.65)
				vel[k] = Vector2.ZERO
			else:
				var prisa := 1.0
				if sabe[g] == 0:
					# Te perdió: va a donde le pareció oírte y se reparte por allí.
					hacia = cree[g] + Vector2(float((k * 37) % 23 - 11) * 14.0, float((k * 53) % 19 - 9) * 14.0) - p
					dir = hacia.normalized()
					# Pasan rozándote sin saber que ese bulto oscuro eres tú.
					if lejos < 250.0:
						var aparte := (p - objetivo) / maxf(lejos, 1.0)
						dir = (dir - aparte * minf(0.0, dir.dot(aparte)) + aparte * (250.0 - lejos) / 170.0).normalized()
					if hacia.length_squared() < 4000.0:
						lejos = 0.0
				elif lejos > 90.0:
					var recto := dir
					dir = rutas.rumbo(p, dir, cual)
					if dir == recto and m == ATACA and lejos < 900.0:
						var lado := 1.0 if (k * 11) % 23 < 12 else -1.0
						var anda := andan[cual].length()
						var delante := andan[cual] / maxf(anda, 1.0)
						var huyes := recto.dot(delante) * smoothstep(50.0, 130.0, anda)
						if papel[g] == CEBO and acomete[k] <= 0.0 and huyes < 0.5:
							# Se dejan ver delante del cañón: amagan, se retiran y vuelven a amagar.
							var finta := 400.0 + 130.0 * vaiven[int(reloj * 6.0 + float((k % 4) * 8)) & 31]
							var puesto := objetivo + miras[cual].rotated(float(k % 9 - 4) * 0.13) * finta - p
							dir = puesto.normalized() if puesto.length_squared() > 900.0 else recto.orthogonal() * lado
							prisa = 1.35
						elif acechan and k % 5 > 1 and acomete[k] <= 0.0 and huyes < 0.35 and lejos < 640.0:
							# Dos de cada cinco no se lanzan: dan vueltas en el borde de la luz, con los ojos
							# puestos en ti, y entran a la vez cuando disparas o les das la espalda.
							var ronda := 1.0 if g & 1 else -1.0
							dir = (recto.orthogonal() * ronda + recto * clampf((lejos - 400.0 - float(k % 7) * 14.0) / 90.0, -1.2, 1.2)).normalized()
							prisa = 0.95
							var espalda := -recto.dot(miras[cual]) < -0.35
							if listos[cual] == 0 or espalda and randf() < 0.03:
								acomete[k] = randf_range(2.2, 3.4)
								acometidas += 1
						elif acomete[k] > 0.0 and lejos > 100.0:
							acomete[k] -= delta * 3.0
							dir = (hacia + andan[cual] * minf(lejos / rapidez, 1.2) * 0.8).normalized()
							prisa = 1.45
						elif huyes > 0.1 and (k % 5 < 2 or acechan and k % 5 > 1):
							# Si te vas, las más rápidas te adelantan por los lados y se cruzan delante.
							dir = (hacia + delante * 330.0 + delante.orthogonal() * lado * 190.0).normalized()
							prisa = 1.55
						else:
							# Con el camino libre no te persiguen en fila: corren a donde vas a estar...
							dir = (hacia + andan[cual] * minf(lejos / rapidez, 1.6) * 0.75).normalized()
							# ...y se abren, unas por cada lado, para cerrarte la vuelta.
							var abre := float((k * 7) % 5) * 0.45 * (1.0 - maxf(0.0, huyes))
							dir += dir.orthogonal() * lado * abre * smoothstep(80.0, 260.0, lejos)
						if listos[cual] == 1 and lejos > 150.0 and k % 3 != 0:
							# Con el cañón cargado se apartan de su línea; en cuanto disparas, entran.
							var fuera := miras[cual].orthogonal()
							if -recto.dot(miras[cual]) > 0.955:
								dir += fuera * (1.5 if fuera.dot(recto) < 0.0 else -1.5)
						dir = dir.normalized()
				elif acechan and k % 5 > 1 and acomete[k] > 0.0 and m == ATACA:
					# Muerde un momento y vuelve al borde.
					acomete[k] -= delta * 3.0
					if acomete[k] <= 0.0:
						susto[k] = 0.55
						espanto = objetivo
				if borde != 0.0:
					dir = dir.rotated(borde)
				# Dos empujones por ciclo, uno con cada par de patas.
				var tiron := (0.94 + 0.20 * vaiven[int(andar[k] * 64.0) & 31]) * prisa
				if m == RODEA and lejos > 230.0 and sabe[g] == 1:
					var ruta := meta[g] - p
					if papel[g] == CIERRA:
						ruta += Vector2(float((k * 37) % 23 - 11) * 9.0, float((k * 53) % 19 - 9) * 11.0)
						dir = ruta.normalized().rotated(borde) if ruta.length_squared() > 1600.0 else recto_a_ti
						tiron *= 1.35 if ruta.length_squared() > 1600.0 else 0.0
					elif ruta.length_squared() > 8100.0:
						dir = ruta.normalized().rotated(borde)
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
				rumbo = rumbo.limit_length(1.25)
				# Primero gira el cuerpo y luego corre hacia donde mira: de lado casi no avanza.
				var mira := cara[k].lerp(dir if rumbo == Vector2.ZERO else rumbo.normalized(), 0.26)
				cara[k] = mira.normalized() if mira.length_squared() > 0.01 else dir
				var de_frente := cara[k] * maxf(0.0, cara[k].dot(rumbo))
				vel[k] = de_frente.lerp(rumbo, 0.22) * rapidez * brio[g] * tiron
		var sigue_en: Vector2 = p + vel[k] * tramo
		var antes_x := int((p.x - ro.x) / 50.0)
		var antes_y := int((p.y - ro.y) / 50.0)
		if int((sigue_en.x - ro.x) / 50.0) != antes_x or int((sigue_en.y - ro.y) / 50.0) != antes_y:
			var pasa: Vector2 = rutas.deslizar(p, sigue_en)
			if pasa != sigue_en and bordea[k] <= 0.0:
				# Choca: en vez de empujar la pared, la bordea un momento.
				bordea[k] = 0.5
			sigue_en = pasa
		p = sigue_en
		if not congelada and tropel and m == ATACA:
			var h := p - objetivo
			var tope := cascos[cual]
			if tope.x > 0.0 and h.length_squared() < 22000.0:
				# El casco es sólido: se apilan contra él, no se meten debajo.
				var e := ejes[cual]
				var n := Vector2(-e.y, e.x)
				var lx := h.dot(e)
				var ly := h.dot(n)
				if absf(lx) < tope.x and absf(ly) < tope.y:
					var cara_golpe := 0
					if tope.x - absf(lx) < tope.y - absf(ly):
						cara_golpe = 0 if lx > 0.0 else 2
						lx = tope.x if lx > 0.0 else -tope.x
					else:
						cara_golpe = 1 if ly > 0.0 else 3
						ly = tope.y if ly > 0.0 else -tope.y
					p = objetivo + e * lx + n * ly
					roces[cual * 4 + cara_golpe] += 1
					if trepan.size() < 24 and randi() % 46 == 0:
						trepan.append(k)
		pos[k] = p
		if entera:
			var q := p - origen
			var gx := int(q.x / CELDA)
			var gy := int(q.y / CELDA)
			if q.x >= 0.0 and q.y >= 0.0 and gx < LADO and gy < LADO:
				var celda := gy * LADO + gx
				sigue[k] = cabeza[celda]
				cabeza[celda] = k
		a_la_vista[k] = 0
		if cerca.has_point(p):
			a_la_vista[k] = 1
			nuevos.append(k)
			var f := cara[k] * talla[k]
			if crece[k] > 0.0:
				crece[k] -= tramo
				f *= lerpf(1.0, 0.18, clampf(crece[k], 0.0, 1.0))
			var antes := andar[k]
			var va := fposmod(antes + vel[k].length() * tramo / (ZANCADA * talla[k]), 1.0)
			andar[k] = va
			# Medio ciclo: acaba de caer una mano.
			if (va < antes or antes < 0.5 and va >= 0.5) and pisadas.size() < 24 and k % 5 == 0:
				pisadas.append(p + cara[k] * 24.0 + cara[k].orthogonal() * (12.0 if va < 0.5 else -12.0))
			var dibujo := int(va * PASOS)
			if m == DUERME:
				dibujo = SUENO + (((paso >> 4) + k) & 1)
			elif p.distance_squared_to(objetivo) < (15500.0 if tropel else 7800.0) and (m == ATACA or m == RODEA) and espera[k] <= 0.0:
				dibujo = ZARPA + (((paso >> 1) + k) & 3)
			var o := dibujados * DATO
			memoria[o] = f.x
			memoria[o + 1] = -f.y
			memoria[o + 3] = p.x
			memoria[o + 4] = f.y
			memoria[o + 5] = f.x
			memoria[o + 7] = p.y
			memoria[o + 8] = float(dibujo)
			memoria[o + 9] = 0.86 + 0.05 * float(k & 7)
			# De lejos, apenas una brasa: de dónde vienen no se sabe. Se encienden al saltar.
			var alcance := 330.0 if acomete[k] > 0.0 else 210.0
			var salta := clampf((alcance - p.distance_to(objetivo)) / 90.0, 0.0, 1.0)
			memoria[o + 10] = brasa[g] * (0.6 + 0.4 * salta if m == ATACA or m == RODEA else 0.6)
			memoria[o + 11] = float(k & 63) * 0.1
			dibujados += 1
	_presentes = nuevos
	if entera:
		for g in MANADAS:
			if vivos[g] > 0:
				centro[g] /= vivos[g]
	multimesh.buffer = memoria
	multimesh.visible_instance_count = dibujados
	ascuas.multimesh.buffer = memoria
	ascuas.multimesh.visible_instance_count = dibujados
	_volar(delta)

# Daña hasta `limite` criaturas junto a un segmento. Devuelve [golpes, bajas].
func golpear(a: Vector2, b: Vector2, radio: float, dano: float, limite: int, propio: bool = false) -> Vector2i:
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
						if (modo[suya] == DUERME or modo[suya] == VAGA or modo[suya] == EMBOSCA or sabe[suya] == 0) and not provocadas.has(suya):
							provocadas.append(suya)
						if vida[k] <= 0.0:
							bajas += 1
							caidos.append(Vector4(pos[k].x, pos[k].y, cara[k].angle(), talla[k]))
							caidos_propio.append(propio)
					if golpes >= limite:
						return Vector2i(golpes, bajas)
				k = sigue[k]
	return Vector2i(golpes, bajas)

# Las que se libran de una explosión cercana salen corriendo de ella.
func espantar(donde: Vector2, dentro: float, fuera: float) -> void:
	espanto = donde
	var x0 := clampi(int((donde.x - fuera - origen.x) / CELDA), 0, LADO - 1)
	var x1 := clampi(int((donde.x + fuera - origen.x) / CELDA), 0, LADO - 1)
	var y0 := clampi(int((donde.y - fuera - origen.y) / CELDA), 0, LADO - 1)
	var y1 := clampi(int((donde.y + fuera - origen.y) / CELDA), 0, LADO - 1)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var k := cabeza[y * LADO + x]
			while k >= 0:
				if vida[k] > 0.0 and susto[k] <= 0.0 and k % 4 != 0:
					var lejos := pos[k].distance_to(donde)
					if lejos < fuera:
						susto[k] = lerpf(0.65, 0.2, clampf((lejos - dentro) / maxf(1.0, fuera - dentro), 0.0, 1.0)) * randf_range(0.7, 1.2)
				k = sigue[k]

# Se giran todas hacia ti, cada una a su tiempo, y después se lanzan.
func alertar(g: int, minimo: float, maximo: float) -> void:
	for k in cantidad:
		if grupo[k] == g:
			espera[k] = randf_range(minimo, maximo)
			visto[k] = 1

# Se lanzan todas a la vez, sin pararse a mirar.
func acometer(g: int, dura: float) -> void:
	for k in cantidad:
		if grupo[k] == g:
			acomete[k] = dura * randf_range(0.85, 1.1)
			espera[k] = randf_range(0.0, 0.25)
			visto[k] = 1

# Sin su grieta se apagan: caen todos los de esas manadas dentro del círculo.
func apagar(centro_onda: Vector2, radio: float, clave: int) -> void:
	var r2 := radio * radio
	for k in cantidad:
		if vida[k] > 0.0 and raiz[grupo[k]] == clave and pos[k].distance_squared_to(centro_onda) < r2:
			vida[k] = 0.0
			caidos.append(Vector4(pos[k].x, pos[k].y, cara[k].angle(), talla[k]))
			caidos_propio.append(false)

# Desaparece en la niebla sin contar como baja.
func olvidar(g: int) -> void:
	for k in cantidad:
		if grupo[k] == g:
			vida[k] = 0.0

# Purga total dentro de un rectángulo (sin dejar cuerpos ni enemigos estáticos dentro de muros).
func limpiar_rect(rect: Rect2) -> void:
	var i := 0
	while i < cantidad:
		if rect.has_point(pos[i]):
			_quitar(i)
		else:
			i += 1

# Separa una partida de la manada y la manda a mirar a otro sitio.
func apartar(g: int, cuantos: int, hacia: Vector2) -> int:
	var nueva := nueva_manada(VAGA, hacia, 1.9)
	if nueva < 0:
		return -1
	raiz[nueva] = raiz[g]
	centro[nueva] = centro[g]
	for k in cantidad:
		if cuantos <= 0:
			break
		if grupo[k] == g and vida[k] > 0.0:
			grupo[k] = nueva
			vivos[g] -= 1
			vivos[nueva] += 1
			cuantos -= 1
	inicial[nueva] = vivos[nueva]
	# Los que se fueron no cuentan como bajas.
	inicial[g] -= vivos[nueva]
	return nueva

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
# Con `despiertas` no cuenta a las que duermen o merodean.
# `ajenos`: a qué apuntan los demás; lo que ya tiene un cañón encima pesa menos.
func sector(donde: Vector2, radio: float, mira: Vector2, despiertas: bool = false, ajenos: PackedVector2Array = []) -> Vector2:
	var peso := PackedFloat32Array()
	var lejos := PackedFloat32Array()
	peso.resize(16)
	lejos.resize(16)
	var salto := maxi(1, cantidad / 700)
	for k in range(0, cantidad, salto):
		if vida[k] <= 0.0 or (despiertas and (modo[grupo[k]] == DUERME or modo[grupo[k]] == VAGA or modo[grupo[k]] == EMBOSCA)):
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
		if peso[i] > 0.0:
			var monton := donde + Vector2.from_angle(i * TAU / 16.0) * lejos[i] / peso[i]
			for ajeno in ajenos:
				if ajeno.distance_squared_to(monton) < REPARTO * REPARTO:
					suma *= 0.3
		if peso[i] > 0.0 and suma > nota:
			nota = suma
			mejor = i
	if mejor < 0:
		return Vector2.INF
	return donde + Vector2.from_angle(mejor * TAU / 16.0) * lejos[mejor] / peso[mejor]

# Dónde hay más criaturas juntas a esa distancia, sin contar lo que está encima de los nuestros.
func monton(donde: Vector2, radio: float, libra: float = 0.0, nuestros: Array[Node2D] = []) -> Vector2:
	var cuenta := {}
	for k in range(0, cantidad, maxi(1, cantidad / 900)):
		if vida[k] > 0.0 and pos[k].distance_squared_to(donde) < radio * radio:
			var c := Vector2i((pos[k] / 260.0).floor())
			var va: Array = cuenta.get(c, [0, Vector2.ZERO])
			cuenta[c] = [va[0] + 1, va[1] + pos[k]]
	var mejor := Vector2.INF
	var nota := 2
	for c: Vector2i in cuenta:
		if cuenta[c][0] <= nota:
			continue
		var p: Vector2 = cuenta[c][1] / float(cuenta[c][0])
		if nuestros.any(func(t: Node2D) -> bool: return t.position.distance_to(p) < libra):
			continue
		nota = cuenta[c][0]
		mejor = p
	return mejor

# Deja un cadáver; con empuje sale volando antes de quedar en el suelo.
func dejar_cuerpo(c: Vector4, empuje: Vector2) -> void:
	var indice := _cuerpo
	_cuerpo += 1
	cuerpos.multimesh.visible_instance_count = maxi(cuerpos.multimesh.visible_instance_count, _cuerpo)
	_cuerpo %= _tope
	cuerpos.multimesh.set_instance_custom_data(indice, Color(CUERPO + float(randi() & 1), randf_range(0.8, 1.05), 0, 0))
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
