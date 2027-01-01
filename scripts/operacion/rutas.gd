# Campo de flujo: cada celda sabe hacia dónde ir para llegar al vehículo más próximo
# rodeando edificios y muros. Así la horda se canaliza por puertas y callejones.
extends RefCounted

const CELDA := 50.0
const NADA := 255
# Desde aquí ya se ve a uno: 8 el primero, 9 el segundo, 10 el tercero.
const DIRECTO := 8
const PASOS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(1, -1)]
const VUELTA: Array[int] = [2, 3, 0, 1, 6, 7, 4, 5]
var alcance := 40
# Holgura alrededor de lo sólido: poca para una criatura, mucha para un tanque.
var margen := 14.0
var por_cuadro := 420
# Un tanque también rodea zanjas y bloques que la horda salta.
var para_tanque := false
var origen := Vector2.ZERO
var columnas := 0
var filas := 0
var solido := PackedByteArray()
var _base_solido := PackedByteArray()
var _propio_solido := true
var campo := PackedByteArray()
var rumbos := PackedVector2Array()
var _nuevo := PackedByteArray()
var _cola := PackedInt32Array()
var _cabeza := 0
var _base := Rect2i()
# De qué vehículo es cada celda, y cuáles son.
var _de := PackedByteArray()
var _quienes: Array[Node2D] = []
var _metas := PackedVector2Array()

func preparar(mundo: Node2D) -> void:
	origen = mundo.zona.position
	columnas = int(mundo.zona.size.x / CELDA)
	filas = int(mundo.zona.size.y / CELDA)
	solido.resize(columnas * filas)
	campo.resize(columnas * filas)
	campo.fill(NADA)
	for paso in PASOS:
		rumbos.append(Vector2(paso).normalized())
	var hecha: PackedByteArray = mundo.reja(margen)
	if not hecha.is_empty():
		solido = hecha
	for y in (filas if hecha.is_empty() else 0):
		for x in columnas:
			if not mundo.dentro(origen + Vector2(x + 0.5, y + 0.5) * CELDA):
				solido[y * columnas + x] = 1
	_base_solido = solido.duplicate()
	_propio_solido = true
	for o: Dictionary in mundo.objetos:
		if mundo.frena(o) if para_tanque else mundo.corta_paso(o):
			pintar(mundo, o, 1)

# Otro campo sobre el mismo plano: lo sólido no se vuelve a calcular.
func compartir(otro: RefCounted) -> void:
	margen = otro.margen
	origen = otro.origen
	columnas = otro.columnas
	filas = otro.filas
	solido = otro.solido
	_base_solido = otro._base_solido
	_propio_solido = false
	rumbos = otro.rumbos
	campo.resize(columnas * filas)
	campo.fill(NADA)

# Suma o resta un objeto alto en la rejilla.
func pintar(mundo: Node2D, o: Dictionary, valor: int) -> void:
	var r: float = Vector2(o.m).length() + CELDA + margen
	var a := Vector2i((o.p - Vector2(r, r) - origen) / CELDA)
	var b := Vector2i((o.p + Vector2(r, r) - origen) / CELDA)
	var x0 := maxi(0, a.x)
	var y0 := maxi(0, a.y)
	var x1 := mini(columnas - 1, b.x)
	var y1 := mini(filas - 1, b.y)
	if valor < 0 and not _base_solido.is_empty():
		# Recalcula las celdas tocadas desde la reja base y los objetos aún activos: evita huecos o bloqueos fantasma.
		var area := Rect2(origen + Vector2(x0, y0) * CELDA, Vector2(x1 - x0 + 1, y1 - y0 + 1) * CELDA).grow(CELDA + margen)
		var centro := area.get_center()
		var radio_area := area.size.length() * 0.5 + 160.0
		var activos: Array[Dictionary] = []
		for otro: Dictionary in mundo.cercanos(centro, radio_area):
			if otro == o or not otro.vivo or not otro.solido:
				continue
			if mundo.frena(otro) if para_tanque else (mundo.corta_paso(otro) or otro.tipo == "bulto"):
				activos.append(otro)
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				var p := origen + Vector2(x + 0.5, y + 0.5) * CELDA
				if not mundo.toca(o, p, margen):
					continue
				var i := y * columnas + x
				var v := int(_base_solido[i])
				for otro: Dictionary in activos:
					if mundo.toca(otro, p, margen):
						v += 1
				solido[i] = clampi(v, 0, 250)
		return
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if mundo.toca(o, origen + Vector2(x + 0.5, y + 0.5) * CELDA, margen):
				var i := y * columnas + x
				solido[i] = clampi(solido[i] + valor, 0, 250)

func libre(p: Vector2) -> bool:
	var c := Vector2i((p - origen) / CELDA)
	return c.x >= 0 and c.y >= 0 and c.x < columnas and c.y < filas and solido[c.y * columnas + c.x] == 0

# Un hueco entre casas al que no llega el campo, estando cerca, no tiene salida.
func encerrado(p: Vector2) -> bool:
	var c := _celda(p)
	return c.x < 0 or c.y < 0 or c.x >= columnas or c.y >= filas or campo[c.y * columnas + c.x] == NADA

# `cual` es el vehículo al que apunta `directo`: si desde aquí se ve a otro, va por ese.
func rumbo(p: Vector2, directo: Vector2, cual: int = -1) -> Vector2:
	var c := Vector2i((p - origen) / CELDA)
	if c.x < 0 or c.y < 0 or c.x >= columnas or c.y >= filas:
		return directo
	var f := campo[c.y * columnas + c.x]
	if f < DIRECTO:
		return rumbos[f]
	if cual < 0 or f == NADA or f - DIRECTO == cual or f - DIRECTO >= _metas.size():
		return directo
	return (_metas[f - DIRECTO] - p).normalized()

# Mueve sin atravesar paredes: si el paso choca, resbala por un eje.
func deslizar(antes: Vector2, despues: Vector2) -> Vector2:
	if libre(despues) or not libre(antes):
		return despues
	var solo_x := Vector2(despues.x, antes.y)
	if libre(solo_x):
		return solo_x
	var solo_y := Vector2(antes.x, despues.y)
	return solo_y if libre(solo_y) else antes

# Reparte el cálculo entre varios cuadros y publica el campo cuando está completo.
func avanzar(vehiculos: Array[Node2D], atmosfera: Node) -> void:
	if _metas.size() != vehiculos.size():
		_metas.resize(vehiculos.size())
	for i in vehiculos.size():
		_metas[i] = vehiculos[i].position
	if _cabeza >= _cola.size():
		if not _cola.is_empty():
			var viejo := campo
			campo = _nuevo
			_nuevo = viejo
		_quienes = vehiculos.duplicate()
		_empezar(_metas)
	_expandir(atmosfera)

# Cálculo único: `repartir` devuelve verdadero cuando el campo ya está publicado.
func empezar(objetivo: Vector2) -> void:
	_quienes = [null]
	_empezar([objetivo])

func repartir(vista: Node) -> bool:
	_expandir(vista)
	if _cabeza < _cola.size():
		return false
	var viejo := campo
	campo = _nuevo
	_nuevo = viejo
	return true

# Con el cálculo a medias ya sirve si llegó hasta aquí: se usa mientras termina lo demás.
func adelantar(p: Vector2) -> bool:
	var c := _celda(p)
	# Pegado a un muro tu celda está cerrada: vale con que el cálculo llegue a la de al lado.
	for y in range(maxi(0, c.y - 2), mini(filas, c.y + 3)):
		for x in range(maxi(0, c.x - 2), mini(columnas, c.x + 3)):
			if _nuevo[y * columnas + x] != NADA and despejado(p, origen + Vector2(x + 0.5, y + 0.5) * CELDA):
				campo = _nuevo.duplicate()
				return true
	return false

# Lo calculado hasta ahora pasa a ser el plano en uso, aunque falte mapa.
func publicar() -> void:
	campo = _nuevo.duplicate()

# ¿Hay ruta en la celda o en las de al lado, sin una pared de por medio?
func conoce(p: Vector2) -> bool:
	var q := cercana_con_ruta(p)
	return q != Vector2.INF and despejado(p.move_toward(q, 45.0), q)

func _celda(p: Vector2) -> Vector2i:
	return Vector2i(((p - origen) / CELDA).floor())

# Centro de la celda con ruta más próxima; un tanque pegado al muro queda en celda cerrada.
func cercana_con_ruta(p: Vector2) -> Vector2:
	var c := _celda(p)
	var mejor := Vector2.INF
	var minimo := INF
	for y in range(maxi(0, c.y - 3), mini(filas, c.y + 4)):
		for x in range(maxi(0, c.x - 3), mini(columnas, c.x + 4)):
			if campo[y * columnas + x] != NADA:
				var centro := origen + Vector2(x + 0.5, y + 0.5) * CELDA
				var d := centro.distance_squared_to(p)
				# La del otro lado de una pared solo sirve si no hay otra.
				if d < minimo and d > 2500.0 and not despejado(p.move_toward(centro, 45.0), centro):
					d += 1.0e7
				if d < minimo:
					minimo = d
					mejor = centro
	return mejor

func despejado(a: Vector2, b: Vector2) -> bool:
	var pasos := ceili(a.distance_to(b) / 26.0)
	for i in range(1, pasos):
		if not libre(a.lerp(b, float(i) / pasos)):
			return false
	return true

func _expandir(atmosfera: Node) -> void:
	var hechos := 0
	var x0 := _base.position.x
	var y0 := _base.position.y
	var x1 := _base.end.x
	var y1 := _base.end.y
	while _cabeza < _cola.size() and hechos < por_cuadro:
		var c := _cola[_cabeza]
		_cabeza += 1
		hechos += 1
		var x := c % columnas
		var y := c / columnas
		var de := _de[c]
		for d in 8:
			var nx := x + PASOS[d].x
			var ny := y + PASOS[d].y
			if nx < x0 or ny < y0 or nx >= x1 or ny >= y1:
				continue
			var n := ny * columnas + nx
			if _nuevo[n] != NADA or solido[n] != 0:
				continue
			# En diagonal no se recorta la esquina de un muro.
			if d > 3 and (solido[y * columnas + nx] != 0 or solido[ny * columnas + x] != 0):
				continue
			_nuevo[n] = DIRECTO + de if is_instance_valid(_quienes[de]) and atmosfera.sin_muros(origen + Vector2(nx + 0.5, ny + 0.5) * CELDA, _quienes[de]) else VUELTA[d]
			_de[n] = de
			_cola.append(n)

func _empezar(objetivos: PackedVector2Array) -> void:
	_nuevo.resize(columnas * filas)
	_de.resize(columnas * filas)
	_nuevo.fill(NADA)
	_cola.clear()
	_cabeza = 0
	var mapa := Rect2i(0, 0, columnas, filas)
	for de in objetivos.size():
		var c := Vector2i((objetivos[de] - origen) / CELDA).clamp(Vector2i.ZERO, mapa.size - Vector2i.ONE)
		var cerco := Rect2i(c, Vector2i.ONE).grow(alcance).intersection(mapa)
		_base = cerco if de == 0 else _base.merge(cerco)
		var i := c.y * columnas + c.x
		if _nuevo[i] == NADA:
			_nuevo[i] = DIRECTO + de
			_de[i] = de
			_cola.append(i)
