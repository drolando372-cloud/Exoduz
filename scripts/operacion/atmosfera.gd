# Luz, visión y bruma: decide qué se ve, qué se recuerda y qué queda a oscuras.
# Tres imágenes pequeñas (mundo, luz y visión) se unen al final en pantalla.
extends Node

const Brillos := preload("res://scripts/operacion/brillos.gd")
const RAYOS := 180
const PASO := TAU / RAYOS
const CELDA := 50.0
const BORDE := 46.0
# Sin luz no se ve: unos pocos metros alrededor y lo que barren los faros.
const CERCA := 520.0
const FRENTE := 900.0
# Con el tanque apagado solo queda lo que se adivina por las mirillas.
const PENUMBRA := 300.0
const LEJOS := 1.6
# Ver más lejos no te delata desde más lejos: la horda nota el faro a la distancia de siempre.
const DELATA := 1.32
# La imagen de luz guarda hasta 3,4 veces la luz normal sin quemar colores.
const MARGEN := 0.588

var op: Node
var escena: SubViewport
var vision: SubViewport
var luz: SubViewport
var velo: ColorRect
# La mezcla se hace al tamaño del mundo y se amplía al final: el tablero sigue nítido.
var mezcla: SubViewport
var _salida: TextureRect
var zona := Rect2()
var columnas := 0
var filas := 0
# Por celda: explorado, bruma apartada y último contacto con la horda.
var bytes := PackedByteArray()
var memoria: ImageTexture
var focos: Array[Dictionary] = []
var destellos: Array[Dictionary] = []
var _imagen: Image
var _dirs := PackedVector2Array()
var _colores := PackedColorArray()
var _indices := PackedInt32Array()
var _claros := {}
var _contactos := {}
var _tinta: ShaderMaterial
# Los ojos y los faros de cada vehículo: {t, muro, puntos, ojos, faros}.
var _miradas: Array[Dictionary] = []
var _lienzo: Node2D
var _manchas: Node2D
var _redonda: Texture2D
var _reloj := 0.0
# Cuándo se vio por última vez a una criatura.
var visto := 0.0
var _turno := 0
# Lo que la niebla ahoga los faros: 0 nada, 1 llegan a la mitad.
var ahogo := 0.0
var _ahogo := 0.0
# Zonas que se aclaran despacio al cerrar su grieta: lugar, radio y cuánto.
var despejes: Array[Vector4] = []
# Pleno día antes de que llegue la niebla. `muro` es hasta dónde avanzó, de oeste a este.
var dia := 0.0
var muro := -1e6
# Sin niebla ni memoria: se ve todo y solo cambia la hora, de 0 (tarde) a 1 (noche).
var abierto := false
var noche := 0.0
# Adónde va la hora y cuántos segundos tardaría en recorrer un día entero.
var hora := 0.0
var tarda := 5.0
# El sol que asoma sale por el otro lado: 0 atardece, 1 amanece.
var alba := 0.0
var ciega := 0.0

func _ready() -> void:
	_redonda = Datos.arte("luz")
	mezcla = SubViewport.new()
	mezcla.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	mezcla.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	mezcla.gui_disable_input = true
	add_child(mezcla)
	# Cuelgan de la mezcla para que siempre se dibujen antes que ella.
	vision = _marco(true)
	luz = _marco(true)
	escena = _marco(false)
	escena.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	# Con la cámara alta todo se dibuja reducido: sin esto, tejados y orugas parpadean.
	escena.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_manchas = _nodo(vision, _dibujar_manchas)
	_lienzo = _nodo(luz, _dibujar_luces)
	_tinta = ShaderMaterial.new()
	_tinta.shader = load("res://scripts/operacion/%s.gdshader" % ("cielo" if abierto else "atmosfera"))
	_tinta.set_shader_parameter("escena", escena.get_texture())
	_tinta.set_shader_parameter("luz", luz.get_texture())
	_tinta.set_shader_parameter("vision", vision.get_texture())
	_tinta.set_shader_parameter("ruido", Datos.arte("ruido"))
	_tinta.set_shader_parameter("lluvia", Datos.arte("lluvia"))
	_tinta.set_shader_parameter("pantalla", Vector2(1280.0, 720.0))
	_tinta.set_shader_parameter("zoom", 0.5)
	_tinta.set_shader_parameter("brillo", 1.0)
	_tinta.set_shader_parameter("ciega", 0.0)
	var capa := CanvasLayer.new()
	capa.layer = 1
	add_child(capa)
	velo = ColorRect.new()
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	velo.material = _tinta
	mezcla.add_child(velo)
	_salida = TextureRect.new()
	_salida.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_salida.texture = mezcla.get_texture()
	_salida.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_salida.stretch_mode = TextureRect.STRETCH_SCALE
	_salida.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_salida.visible = true
	_salida.modulate = Color.WHITE
	capa.add_child(_salida)
	_salida.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dirs.resize(RAYOS)
	_colores.resize(RAYOS * 2 + 1)
	_colores[0] = Color.WHITE
	for i in RAYOS:
		_dirs[i] = Vector2.from_angle(i * PASO)
		_colores[i + 1] = Color.WHITE
		_colores[i + 1 + RAYOS] = Color(1, 1, 1, 0)
		var j := (i + 1) % RAYOS
		_indices.append_array(PackedInt32Array([0, i + 1, j + 1, i + 1, i + 1 + RAYOS, j + 1, j + 1, i + 1 + RAYOS, j + 1 + RAYOS]))
	get_tree().root.size_changed.connect(medir)
	medir()

func _marco(limpio: bool) -> SubViewport:
	var marco := SubViewport.new()
	marco.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	marco.gui_disable_input = true
	marco.transparent_bg = limpio
	marco.world_2d = World2D.new()
	mezcla.add_child(marco)
	return marco

func _nodo(marco: SubViewport, dibujo: Callable, sombreado: String = "") -> Node2D:
	var nodo := Node2D.new()
	if sombreado != "":
		var tinte := ShaderMaterial.new()
		tinte.shader = load("res://scripts/operacion/%s.gdshader" % sombreado)
		nodo.material = tinte
	else:
		var suma := CanvasItemMaterial.new()
		suma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		nodo.material = suma
	nodo.draw.connect(dibujo)
	marco.add_child(nodo)
	return nodo

# Se llama con el mundo ya creado.
func preparar() -> void:
	zona = op.mundo.zona
	columnas = int(zona.size.x / CELDA)
	filas = int(zona.size.y / CELDA)
	bytes.resize(columnas * filas * 3)
	_imagen = Image.create_from_data(columnas, filas, false, Image.FORMAT_RGB8, bytes)
	memoria = ImageTexture.create_from_image(_imagen)
	_tinta.set_shader_parameter("memoria", memoria)
	medir()
	_tinta.set_shader_parameter("zona_origen", zona.position)
	_tinta.set_shader_parameter("zona_tamano", Vector2(columnas, filas) * CELDA)
	for l: Array in op.mundo.luces():
		_foco(l[0], l[1], l[2], l[3], l[4], l[5])
	for o: Dictionary in op.mundo.objetos:
		if o.tipo == "estacion":
			_foco(o.p, 620.0, Color(1.0, 0.82, 0.62), 0.24, 0.8, "estacion", o)
	for t: Node2D in op.escuadra:
		mirar_por(t)
	if abierto:
		# Nadie necesita calcular qué se ve: se ahorra una imagen entera por cuadro.
		vision.render_target_update_mode = SubViewport.UPDATE_DISABLED
		for o in range(0, bytes.size(), 3):
			bytes[o] = 255

# Un vehículo se suma: desde ahora también se ve lo que él ve.
func mirar_por(t: Node2D) -> void:
	var m := {"t": t, "muro": PackedFloat32Array(), "puntos": PackedVector2Array()}
	m.ojos = _nodo(vision, _dibujar_mirada.bind(m, true), "mirada")
	m.faros = _nodo(luz, _dibujar_mirada.bind(m, false), "faros")
	(m.ojos.material as ShaderMaterial).set_shader_parameter("cerca", CERCA)
	(m.faros.material as ShaderMaterial).set_shader_parameter("ruido", Datos.arte("ruido"))
	m.puntos.resize(RAYOS * 2 + 1)
	t.libre = rayos(t.position, _alcance(t), true)
	m.muro = t.libre.duplicate()
	_miradas.append(m)
	revelar(t.position, 900.0)

# Dejó de ser de los tuyos: ni alumbra ni se ve por sus ojos.
func olvidar(t: Node2D) -> void:
	for i in range(_miradas.size() - 1, -1, -1):
		if _miradas[i].t == t:
			_miradas[i].ojos.queue_free()
			_miradas[i].faros.queue_free()
			_miradas.remove_at(i)

func _alcance(t: Node2D) -> float:
	return lerpf(PENUMBRA, float(t.v.vision) * LEJOS * (1.0 - 0.45 * _ahogo), t.corriente)

func _cerca(t: Node2D) -> float:
	return lerpf(PENUMBRA, CERCA, t.corriente)

func _frente(t: Node2D) -> float:
	return FRENTE * t.corriente * (1.0 - 0.4 * _ahogo)

func _foco(p: Vector2, r: float, color: Color, fuerza: float, ve: float, clave: String, objeto: Dictionary = {}) -> void:
	focos.append({"p": p, "r": r, "c": color, "e": fuerza, "base": fuerza, "ve": ve, "ve0": ve, "clave": clave, "o": objeto, "malla": {}, "hecha": false})

# Ajusta el tamaño de las imágenes a la ventana y a la calidad.
func medir() -> void:
	var ventana := Vector2(get_tree().root.size).max(Vector2(64, 64))
	escena.size = Vector2i((ventana * Calidad.mundo()).max(Vector2(64, 64)))
	mezcla.size = escena.size
	velo.size = Vector2(escena.size)
	luz.size = Vector2i((ventana * Calidad.v("luz")).max(Vector2(64, 64)))
	vision.size = Vector2i((ventana * 0.22).max(Vector2(64, 64)))
	if _salida != null:
		_salida.visible = true
		_salida.modulate = Color.WHITE
		_salida.texture = mezcla.get_texture()
	_tinta.set_shader_parameter("agua", 0.0 if op.mundo != null and op.mundo.con_relieve() else Calidad.v("agua"))

func medir_por_partes() -> void:
	var medida := Vector2i((Vector2(get_tree().root.size) * Calidad.mundo()).max(Vector2(64, 64)))
	escena.size = medida
	for i in 6:
		await get_tree().process_frame
	mezcla.size = medida
	velo.size = Vector2(medida)

# Un ajuste cambió en la pausa: tamaños nuevos y sombras otra vez.
func reajustar() -> void:
	medir()
	for f in focos:
		f.hecha = f.clave == "roja"
		if Calidad.v("sombras") < 1.0:
			f.malla = {}

func encuadrar(centro: Vector2, zoom: float) -> void:
	var pantalla := _salida.get_viewport_rect().size
	if pantalla.x <= 1.0 or pantalla.y <= 1.0:
		pantalla = Vector2(get_tree().root.size)
	if pantalla.x <= 1.0 or pantalla.y <= 1.0:
		return
	var z := zoom if is_finite(zoom) and zoom > 0.001 else 0.5
	var c := centro if centro.is_finite() else Vector2.ZERO
	for marco: SubViewport in [escena, luz, vision]:
		var m_size := Vector2(marco.size)
		if m_size.x <= 1.0 or m_size.y <= 1.0:
			continue
		var medio := m_size * 0.5
		var escala := m_size / pantalla * z
		marco.canvas_transform = Transform2D(0.0, escala, 0.0, medio - c * escala)
	_tinta.set_shader_parameter("pantalla", pantalla)
	_tinta.set_shader_parameter("camara", c)
	_tinta.set_shader_parameter("zoom", z)

# --- Visión ---

# Distancia libre en cada dirección. Solo tapan las caras traseras de los objetos,
# así se ve entero el contenedor y la sombra empieza detrás.
func rayos(desde: Vector2, lejos: float, inclina: bool = false, alto: float = 0.0) -> PackedFloat32Array:
	var libre := PackedFloat32Array()
	libre.resize(RAYOS)
	libre.fill(lejos)
	var tramos: PackedVector2Array = op.mundo.tapias(desde, lejos, inclina, alto)
	for i in range(0, tramos.size(), 2):
		var a := tramos[i] - desde
		var b := tramos[i + 1] - desde
		var giro := a.cross(b)
		if absf(giro) < 1.0:
			continue
		if giro < 0.0:
			var c := a
			a = b
			b = c
			giro = -giro
		var lado := b - a
		var inicio := a.angle()
		var ancho := fposmod(b.angle() - inicio, TAU)
		for k in range(ceili(inicio / PASO), floori((inicio + ancho) / PASO) + 1):
			var r := posmod(k, RAYOS)
			var den := _dirs[r].cross(lado)
			if den > 0.0001:
				libre[r] = minf(libre[r], giro / den)
	if op.mundo.roca(desde) < lejos:
		# La ladera se alcanza a ver un poco por dentro: es lo que se reconoce como pared.
		for r in range(0, RAYOS, 3):
			var tope: float = op.mundo.hasta_roca(desde, _dirs[r], lejos)
			if tope < lejos:
				for k in [RAYOS - 1, 0, 1]:
					var i: int = (r + k) % RAYOS
					libre[i] = minf(libre[i], tope + 110.0)
	return libre

# Lo que ve un vehículo lo ve toda la escuadra.
func ve(p: Vector2) -> bool:
	if abierto:
		return true
	if dia > 0.5 and p.x > muro:
		return true
	for t: Node2D in op.en_pie:
		var h: Vector2 = p - t.position
		var d := h.length()
		if d <= t.libre[posmod(roundi(h.angle() / PASO), RAYOS)]:
			if d < _cerca(t) * 0.82 or (d < _alcance(t) * 0.88 and h.dot(t.mira()) > d * 0.86) or (d < _frente(t) and h.dot(t.frente()) > d * 0.76):
				return true
	for f in focos:
		if f.ve > 0.0 and f.e > 0.0 and p.distance_squared_to(f.p) < f.r * f.r * 0.45:
			return true
	for f in destellos:
		if f.ve > 0.4 and p.distance_squared_to(f.p) < f.r * f.r * 0.3:
			return true
	return false

# Línea recta despejada desde un vehículo, sin importar la luz.
func sin_muros(p: Vector2, t: Node2D) -> bool:
	var h: Vector2 = p - t.position
	return h.length() < t.libre[posmod(roundi(h.angle() / PASO), RAYOS)] - 20.0

# ¿Alguno de la escuadra lo tiene en línea recta?
func a_la_vista(p: Vector2) -> bool:
	for t: Node2D in op.en_pie:
		if sin_muros(p, t):
			return true
	return false

# 0: no hay línea de vista. 1: podría verlo. 2: su faro le da de lleno.
func alumbra(p: Vector2, t: Node2D) -> int:
	var h: Vector2 = p - t.position
	var d := h.length()
	if d > t.libre[posmod(roundi(h.angle() / PASO), RAYOS)] + 60.0:
		return 0
	return 2 if d < float(t.v.vision) * DELATA and h.dot(t.mira()) > d * 0.94 else 1

# Cerrada la grieta, el aire se va limpiando alrededor.
func despejar(p: Vector2, radio: float = 1536.0) -> void:
	despejes.append(Vector4(p.x, p.y, radio, 0.0))

# La lámpara de una unidad: el que la crea la va moviendo.
func acompanar(p: Vector2, radio: float) -> Dictionary:
	_foco(p, radio, Color(1.0, 0.93, 0.80), 0.30, 0.9, "unidad")
	focos[-1].hecha = true
	return focos[-1]

func revelar(donde: Vector2, radio: float) -> void:
	_circulo(donde, radio, func(o: int, k: float) -> void:
		bytes[o] = maxi(bytes[o], int(255.0 * minf(1.0, k * 2.5))))

func apartar(donde: Vector2, radio: float) -> void:
	if abierto or Calidad.v("bruma") < 1.0 or Calidad.recorte >= 4:
		return
	_circulo(donde, radio, func(o: int, k: float) -> void:
		var fuerza := int(255.0 * minf(1.0, k * 1.8))
		if fuerza > bytes[o + 1]:
			bytes[o + 1] = fuerza
			_claros[o] = fuerza)

func _circulo(donde: Vector2, radio: float, hacer: Callable) -> void:
	var c := (donde - zona.position) / CELDA
	var r := radio / CELDA
	for y in range(maxi(0, int(c.y - r)), mini(filas, int(c.y + r) + 1)):
		for x in range(maxi(0, int(c.x - r)), mini(columnas, int(c.x + r) + 1)):
			var d := Vector2(x + 0.5 - c.x, y + 0.5 - c.y).length() / r
			if d < 1.0:
				hacer.call((y * columnas + x) * 3, 1.0 - d)

func _recordar(t: Node2D, fila_par: int) -> void:
	var desde := t.position
	var alcance := _alcance(t)
	var cerca := _cerca(t)
	var frontal := _frente(t)
	var mira: Vector2 = t.mira()
	var frente: Vector2 = t.frente()
	var libre: PackedFloat32Array = t.libre
	var x0 := maxi(0, int((desde.x - alcance - zona.position.x) / CELDA))
	var x1 := mini(columnas, int((desde.x + alcance - zona.position.x) / CELDA) + 1)
	var y0 := maxi(0, int((desde.y - alcance - zona.position.y) / CELDA))
	var y1 := mini(filas, int((desde.y + alcance - zona.position.y) / CELDA) + 1)
	var esquina := zona.position + Vector2(CELDA, CELDA) * 0.5 - desde
	for y in range(y0 + fila_par, y1, 2):
		var fila := y * columnas
		for x in range(x0, x1):
			var o := (fila + x) * 3
			if bytes[o] == 255:
				continue
			var h := esquina + Vector2(x, y) * CELDA
			var d := h.length()
			if d > cerca * 0.86 and (d > alcance * 0.9 or h.dot(mira) < d * 0.87) and (d > frontal or h.dot(frente) < d * 0.76):
				continue
			if d < libre[posmod(roundi(h.angle() / PASO), RAYOS)] + 40.0:
				bytes[o] = mini(255, bytes[o] + 110)

# Anota en el mapa dónde se ve a la horda ahora mismo; lo demás se va borrando.
func _anotar() -> void:
	for o: int in _contactos.keys():
		var queda: int = _contactos[o] - 5
		bytes[o + 2] = maxi(0, queda)
		if queda <= 0:
			_contactos.erase(o)
		else:
			_contactos[o] = queda
	var marea: Node = op.marea
	var paso := 4 if abierto else 7
	var pulso := 160 if abierto else 90
	for k in range(_turno % paso, marea.cantidad, paso):
		var p: Vector2 = marea.pos[k]
		# Las que esperan escondidas no salen en el mapa.
		if marea.modo[marea.grupo[k]] != marea.EMBOSCA and ve(p):
			contacto(p, pulso)
			visto = op.tiempo
	for c: Dictionary in op.colosos.lista:
		if ve(c.p):
			contacto(c.p, 255)
			visto = op.tiempo

# Sin niebla el plano no cambia: subirlo entero a la tarjeta (3 MB) varias veces por segundo
# era puro gasto. Solo hace falta saber cuándo se vio al último enemigo.
func _avistar() -> void:
	var marea: Node = op.marea
	for c: Dictionary in op.colosos.lista:
		if ve(c.p):
			visto = op.tiempo
			return
	for k in range(_turno % 9, marea.cantidad, 9):
		if marea.modo[marea.grupo[k]] != marea.EMBOSCA and ve(marea.pos[k]):
			visto = op.tiempo
			return

func contacto(p: Vector2, fuerza: int) -> void:
	var c := (p - zona.position) / CELDA
	if c.x < 0.0 or c.y < 0.0 or int(c.x) >= columnas or int(c.y) >= filas:
		return
	var o := (int(c.y) * columnas + int(c.x)) * 3
	bytes[o + 2] = mini(255, bytes[o + 2] + fuerza)
	_contactos[o] = bytes[o + 2]

# --- Luces ---

func destello(donde: Vector2, radio: float, color: Color, dura: float, descubre: float = 1.0) -> void:
	var f := {"p": donde, "r": radio, "c": color, "e": 0.0, "ve": 0.0, "t": dura, "dura": dura, "descubre": descubre, "malla": {}}
	if Calidad.v("sombras") >= 2.0 and radio > 300.0:
		f.malla = _recortar(donde, radio)
	destellos.append(f)
	if descubre >= 1.0:
		revelar(donde, radio * 0.6)

# Silueta de la luz recortada por los muros.
func _recortar(p: Vector2, r: float, alto: float = 0.0) -> Dictionary:
	var libre := rayos(p, r, false, alto)
	var puntos := PackedVector2Array([p])
	var uvs := PackedVector2Array([Vector2(0.5, 0.5)])
	var indices := PackedInt32Array()
	for i in range(0, RAYOS, 2):
		var h := _dirs[i] * minf(r, libre[i] + 30.0)
		puntos.append(p + h)
		uvs.append(Vector2(0.5, 0.5) + h / (r * 2.0))
		var n := i / 2
		indices.append_array(PackedInt32Array([0, n + 1, (n + 1) % (RAYOS / 2) + 1]))
	return {"p": puntos, "u": uvs, "i": indices}

# Algo se rompió: las luces cercanas vuelven a calcular sus sombras.
func cambio(donde: Vector2) -> void:
	for f in focos:
		if f.p.distance_to(donde) < f.r + 300.0:
			f.hecha = false

func _pintar(lienzo: Node2D, f: Dictionary, color: Color) -> void:
	if f.malla.is_empty():
		var r: float = f.r
		lienzo.draw_texture_rect(_redonda, Rect2(f.p - Vector2(r, r), Vector2(r, r) * 2.0), false, color)
	else:
		RenderingServer.canvas_item_add_triangle_array(lienzo.get_canvas_item(), f.malla.i, f.malla.p, PackedColorArray([color]), f.malla.u, PackedInt32Array(), PackedFloat32Array(), _redonda.get_rid())

func _visible(f: Dictionary) -> bool:
	return op.vista.grow(f.r).has_point(f.p)

# La hora corre sola hacia donde pide el guion. Las sombras se alargan al bajar el sol, se
# disuelven en el crepúsculo y vuelven cortas con la luna.
func _correr_hora(delta: float) -> void:
	noche = move_toward(noche, hora, delta / maxf(tarda, 0.01))
	var lado := 1.0 if alba < 0.5 else -1.0
	var bajo := smoothstep(0.0, 0.42, noche)
	var luna := smoothstep(0.62, 0.95, noche)
	Trazo.sol = (Vector2(0.84 * lado, 0.54) * lerpf(1.25, 2.3, bajo)).lerp(Vector2(0.38, 0.24), smoothstep(0.52, 0.66, noche))
	Trazo.fuerza = maxf((1.0 - smoothstep(0.34, 0.54, noche)), luna * 0.62)

func pasar_a(hacia: float, segundos: float, amanece: bool = false) -> void:
	hora = hacia
	alba = 1.0 if amanece else 0.0
	tarda = segundos / maxf(absf(hacia - noche), 0.01)

# Un cupo de luces por cuadro: entran las que más alumbran lo que se ve, y ninguna aparece ni se
# va de golpe. Antes, al pasar del cupo, unas y otras se turnaban en cada cuadro y parpadeaban.
func _luces_del_cielo() -> void:
	var cupo := int(Calidad.v("luces") * (0.6 if Calidad.recorte >= 3 else 1.0))
	var centro: Vector2 = op.vista.get_center()
	var medio: float = op.vista.size.length() * 0.5
	var delta := get_process_delta_time()
	var a_la_vista: Array[Dictionary] = []
	for f in focos:
		if (f.e > 0.01 or float(f.get("va", 0.0)) > 0.0) and _visible(f):
			f["peso"] = f.e * f.r / (medio * 0.35 + centro.distance_to(f.p)) * (1.25 if float(f.get("va", 0.0)) > 0.5 else 1.0)
			a_la_vista.append(f)
		elif f.has("va"):
			f.va = 0.0
	if a_la_vista.size() > cupo:
		a_la_vista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.peso > b.peso)
	for i in a_la_vista.size():
		var f := a_la_vista[i]
		f["va"] = move_toward(float(f.get("va", 1.0 if op.tiempo < 0.5 else 0.0)), 1.0 if i < cupo else 0.0, delta * 1.8)
		if f.va > 0.01:
			var c: Color = f.c
			_pintar(_lienzo, f, Color(c.r, c.g, c.b, f.e * MARGEN * f.va))
	# Los fogonazos chicos se reparten: veinte ametralladoras a la vez eran una luz estroboscópica.
	var chicos := 0
	for i in range(destellos.size() - 1, -1, -1):
		var f := destellos[i]
		if f.e <= 0.01 or not _visible(f):
			continue
		var fuerza: float = f.e
		if f.r < 520.0:
			chicos += 1
			if chicos > 5:
				continue
			fuerza *= 0.62
		var c: Color = f.c
		_pintar(_lienzo, f, Color(c.r, c.g, c.b, fuerza * MARGEN * lerpf(0.35, 1.0, noche)))

func _dibujar_luces() -> void:
	if abierto:
		_luces_del_cielo()
		return
	var quedan := int(Calidad.v("luces") * (0.5 if Calidad.recorte >= 3 else 1.0))
	for lista: Array[Dictionary] in [focos, destellos]:
		for i in range(lista.size() - 1, -1, -1):
			var f := lista[i]
			if quedan <= 0:
				return
			if f.e > 0.01 and _visible(f):
				quedan -= 1
				var c: Color = f.c
				_pintar(_lienzo, f, Color(c.r, c.g, c.b, f.e * MARGEN))

func _dibujar_manchas() -> void:
	for lista: Array[Dictionary] in [focos, destellos]:
		for f in lista:
			if f.ve > 0.01 and f.e > 0.0 and _visible(f):
				_pintar(_manchas, f, Color(1, 1, 1, minf(1.0, f.ve * 1.6)))

func _dibujar_mirada(m: Dictionary, ojos: bool) -> void:
	if m.puntos[1] == m.puntos[2]:
		return
	var nodo: Node2D = m.ojos if ojos else m.faros
	RenderingServer.canvas_item_add_triangle_array(nodo.get_canvas_item(), _indices, m.puntos, _colores)

func _alumbrar(delta: float) -> void:
	var t: float = op.tiempo
	for f in focos:
		match f.clave:
			"estacion" when not abierto:
				f.e = f.base * Brillos.energia(f.o.reserva, t)
			"puesto":
				# Nadie lo encendió por ti: se ilumina cuando tu escuadra lo asegura.
				var puesto: float = op.energia_puesto()
				f.e = f.base * puesto
				f.ve = puesto
			"fuego":
				f.e = f.base * 0.70 * (0.82 + 0.10 * sin(t * 9.0 + f.p.x) + 0.08 * sin(t * 23.0 + f.p.y))
				if abierto:
					f.e *= lerpf(0.32, 0.95, noche)
			"unidad" when abierto:
				# Faros de vehículos: totalmente apagados de día y al 70% máximo de noche.
				f.e = f.base * smoothstep(0.30, 0.72, noche) * 0.70
			"farola", "casa", "taller", "estacion" when abierto:
				# Lámparas firmes: se encienden al caer la tarde y tope 72%.
				var prende := 0.40 + 0.16 * fposmod(f.p.x * 0.0137 + f.p.y * 0.0071, 1.0)
				f.e = f.base * smoothstep(prende, prende + 0.12, noche) * 0.72
			_:
				# Algún reflector falla de vez en cuando.
				var falla := 0.30 if f.clave == "farola" and sin(t * 1.7 + f.p.x) > 0.88 and fmod(t * 13.0, 1.0) > 0.5 else 1.0
				f.e = f.base * 0.72 * falla * (0.96 + 0.04 * sin(t * 17.0 + f.p.x))
		if not f.hecha and Calidad.v("sombras") >= 1.0 and _visible(f):
			f.hecha = true
			f.malla = _recortar(f.p, f.r, 60.0 if f.clave == "farola" else 0.0)
	for i in range(destellos.size() - 1, -1, -1):
		var f := destellos[i]
		f.t -= delta
		if f.t <= 0.0:
			destellos.remove_at(i)
			continue
		var queda: float = f.t / f.dura
		f.e = f.c.a * minf(1.0, queda * 1.5)
		f.ve = f.descubre * minf(1.0, queda * 1.5)

func avanzar(delta: float) -> void:
	var t: Node2D = op.tanque
	_reloj -= delta
	if _reloj <= 0.0:
		_reloj = Calidad.v("tic")
		_turno += 1
		for m in _miradas:
			# Los aliados se turnan con un cuadro de descanso: su vista se nota menos.
			if not m.t.caido and (m.t == t or _turno % 2 == 1):
				m.t.libre = rayos(m.t.position, _alcance(m.t), true)
				if abierto:
					continue
				_recordar(m.t, (_turno if m.t == t else _turno >> 1) & 1)
		if abierto:
			_avistar()
		else:
			_disipar()
			if _turno % 2 == 0:
				_anotar()
			_imagen.set_data(columnas, filas, false, Image.FORMAT_RGB8, bytes)
			memoria.update(_imagen)
	var k := 1.0 - exp(-15.0 * delta)
	_alumbrar(delta)
	_titilar(delta)
	_ahogo = move_toward(_ahogo, maxf(ahogo, _cerca_de_grieta()), delta * 0.5)
	var claras := PackedVector4Array()
	for i in despejes.size():
		despejes[i].w = minf(1.0, despejes[i].w + delta / 20.0)
		if op.vista.grow(despejes[i].z).has_point(Vector2(despejes[i].x, despejes[i].y)) and claras.size() < 4:
			claras.append(despejes[i])
	while claras.size() < 4:
		claras.append(Vector4.ZERO)
	if abierto:
		ciega = move_toward(ciega, 0.0, delta / maxf(op.ritmo, 0.1) * 1.5)
		for m in _miradas:
			_abrir_ojos(m, k)
			# De día los faros van completamente apagados; de noche al 70% máximo.
			m.faros.modulate.a = smoothstep(0.30, 0.72, noche) * 0.70
			m.ojos.visible = false
		_correr_hora(delta)
		(op.marea.sombras.material as ShaderMaterial).set_shader_parameter("cae", Trazo.sol * 20.0 / 1.25 * Vector2(1.0, 1.0))
		_lienzo.queue_redraw()
		_tinta.set_shader_parameter("noche", noche)
		_tinta.set_shader_parameter("alba", alba)
		_tinta.set_shader_parameter("ciega", ciega)
		_tinta.set_shader_parameter("agujeros", op.negras.agujeros)
		_tinta.set_shader_parameter("vehiculos", op.lugares)
		_tinta.set_shader_parameter("aire", 1.0 if Calidad.nivel > 0 and Calidad.recorte < 3 else 0.0)
		_tinta.set_shader_parameter("tiempo", op.tiempo)
		_tinta.set_shader_parameter("pulsos", op.estallido.pulsos)
		_tinta.set_shader_parameter("tragos", op.estallido.tragos)
		_tinta.set_shader_parameter("brillo", lerpf(0.70, 1.30, op.principal.datos.brillo / 100.0))
		return
	_tinta.set_shader_parameter("despejes", claras)
	_tinta.set_shader_parameter("dia", dia)
	_tinta.set_shader_parameter("muro", muro)
	for m in _miradas:
		_abrir_ojos(m, k)
	_lienzo.queue_redraw()
	_manchas.queue_redraw()
	_tinta.set_shader_parameter("tiempo", op.tiempo)
	_tinta.set_shader_parameter("bocas", op.manadas.bancos(delta))
	_tinta.set_shader_parameter("pulsos", op.estallido.pulsos)
	_tinta.set_shader_parameter("tragos", op.estallido.tragos)
	_tinta.set_shader_parameter("vehiculos", op.lugares)
	_tinta.set_shader_parameter("espesor", op.espesor)
	_tinta.set_shader_parameter("brillo", lerpf(0.65, 1.35, op.principal.datos.brillo / 100.0))
	_tinta.set_shader_parameter("ambiente", Vector3(0.090, 0.104, 0.112).lerp(Vector3(0.20, 0.225, 0.235), clampf(op.principal.datos.brillo / 50.0 - 1.0, 0.0, 1.0)))

func _abrir_ojos(m: Dictionary, k: float) -> void:
	var t: Node2D = m.t
	m.ojos.visible = not t.caido
	m.faros.visible = not t.caido
	if t.caido:
		return
	t.corriente = lerpf(t.corriente, 0.0 if op.motor_parado else 1.0, k * 0.5)
	var libre: PackedFloat32Array = t.libre
	var muro: PackedFloat32Array = m.muro
	var puntos: PackedVector2Array = m.puntos
	for i in RAYOS:
		var hasta := lerpf(muro[i], libre[i], k)
		muro[i] = hasta
		puntos[i + 1] = _dirs[i] * hasta
		puntos[i + 1 + RAYOS] = _dirs[i] * (hasta + BORDE)
	m.muro = muro
	m.puntos = puntos
	for nodo: Node2D in [m.ojos, m.faros]:
		nodo.position = t.position
		var tinte: ShaderMaterial = nodo.material
		tinte.set_shader_parameter("rumbo", t.mira())
		tinte.set_shader_parameter("frente", t.frente())
		tinte.set_shader_parameter("alcance", _alcance(t))
		tinte.set_shader_parameter("corriente", t.corriente)
		tinte.set_shader_parameter("cerca", _cerca(t))
		nodo.queue_redraw()
	var haz: ShaderMaterial = m.faros.material
	haz.set_shader_parameter("lugar", t.position)
	haz.set_shader_parameter("faro", _girar(t.lamparas, t.rumbo))
	haz.set_shader_parameter("piloto", _girar(t.pilotos, t.rumbo))
	haz.set_shader_parameter("tras", Vector3(0.9, 0.85, 0.75) if t.reversa else Vector3(1.0, 0.10, 0.05))
	haz.set_shader_parameter("tiempo", op.tiempo)
	haz.set_shader_parameter("pulso", _pulso)

func _girar(puntos: PackedVector2Array, rumbo: float) -> PackedVector2Array:
	return PackedVector2Array([puntos[0].rotated(rumbo), puntos[1].rotated(rumbo)])

# La Neblina ahoga la corriente: los faros tiemblan siempre un poco y, cerca de una
# grieta, se quedan casi apagados por un instante.
var _pulso := 1.0
var _bajon := 0.0
var _calma := 2.0

func _cerca_de_grieta() -> float:
	var k := 0.0
	for g: Dictionary in op.grietas(0):
		k = maxf(k, float(g.abre) * smoothstep(2600.0, 1100.0, op.tanque.position.distance_to(g.p)))
	return k

func _titilar(delta: float) -> void:
	var cerca := 0.0
	for g: Dictionary in op.grietas(0):
		if float(g.abre) > 0.0:
			cerca = maxf(cerca, 1.0 - op.tanque.position.distance_to(g.p) / 1500.0)
	_calma -= delta
	_bajon -= delta
	if _calma <= 0.0:
		_bajon = randf_range(0.05, 0.13)
		# A veces falla dos o tres veces seguidas y luego aguanta un buen rato.
		_calma = randf_range(0.18, 0.30) if randf() < 0.45 else randf_range(3.5, 8.0) * (1.0 - 0.65 * cerca)
	var t: float = op.tiempo
	var meta := 0.93 + 0.07 * sin(t * 2.3) * sin(t * 5.1 + 1.0)
	if _bajon > 0.0:
		meta = lerpf(0.55, 0.28, cerca)
	_pulso = lerpf(_pulso, meta, 1.0 - exp(-32.0 * delta)) if not abierto else 1.0

# La bruma vuelve a cerrarse poco a poco sobre lo que se apartó.
func _disipar() -> void:
	if abierto or Calidad.v("bruma") < 1.0:
		return
	for o: int in _claros.keys():
		var queda: int = _claros[o] - 5
		bytes[o + 1] = maxi(0, queda)
		if queda <= 0:
			_claros.erase(o)
		else:
			_claros[o] = queda
	for t: Node2D in op.en_pie:
		apartar(t.position, 190.0)
	if Calidad.v("bruma") >= 2.0:
		for c: Dictionary in op.colosos.lista:
			apartar(c.p, 150.0)
