# Campo de flujo: cada celda sabe hacia dónde ir para llegar al tanque rodeando
# edificios y muros. Así la horda se canaliza por puertas y callejones.
extends RefCounted

const CELDA := 50.0
const NADA := 255
const DIRECTO := 8
const PASOS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(1, -1)]
const VUELTA: Array[int] = [2, 3, 0, 1, 6, 7, 4, 5]
var alcance := 40
var por_cuadro := 420
var origen := Vector2.ZERO
var columnas := 0
var filas := 0
var solido := PackedByteArray()
var campo := PackedByteArray()
var rumbos := PackedVector2Array()
var _nuevo := PackedByteArray()
var _cola := PackedInt32Array()
var _cabeza := 0
var _base := Vector2i.ZERO

func preparar(mundo: Node2D) -> void:
	origen = mundo.zona.position
	columnas = int(mundo.zona.size.x / CELDA)
	filas = int(mundo.zona.size.y / CELDA)
	solido.resize(columnas * filas)
	campo.resize(columnas * filas)
	campo.fill(NADA)
	for paso in PASOS:
		rumbos.append(Vector2(paso).normalized())
	for y in filas:
		for x in columnas:
			if not mundo.dentro(origen + Vector2(x + 0.5, y + 0.5) * CELDA):
				solido[y * columnas + x] = 1
	for o: Dictionary in mundo.objetos:
		if mundo.corta_paso(o):
			pintar(mundo, o, 1)

# Suma o resta un objeto alto en la rejilla.
func pintar(mundo: Node2D, o: Dictionary, valor: int) -> void:
	var r: float = Vector2(o.m).length() + CELDA
	var a := Vector2i((o.p - Vector2(r, r) - origen) / CELDA)
	var b := Vector2i((o.p + Vector2(r, r) - origen) / CELDA)
	for y in range(maxi(0, a.y), mini(filas, b.y + 1)):
		for x in range(maxi(0, a.x), mini(columnas, b.x + 1)):
			if mundo.toca(o, origen + Vector2(x + 0.5, y + 0.5) * CELDA, 14.0):
				var i := y * columnas + x
				solido[i] = clampi(solido[i] + valor, 0, 250)

func libre(p: Vector2) -> bool:
	var c := Vector2i((p - origen) / CELDA)
	return c.x >= 0 and c.y >= 0 and c.x < columnas and c.y < filas and solido[c.y * columnas + c.x] == 0

func rumbo(p: Vector2, directo: Vector2) -> Vector2:
	var c := Vector2i((p - origen) / CELDA)
	if c.x < 0 or c.y < 0 or c.x >= columnas or c.y >= filas:
		return directo
	var f := campo[c.y * columnas + c.x]
	return rumbos[f] if f < DIRECTO else directo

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
func avanzar(objetivo: Vector2, atmosfera: Node) -> void:
	if _cabeza >= _cola.size():
		if not _cola.is_empty():
			var viejo := campo
			campo = _nuevo
			_nuevo = viejo
		_empezar(objetivo)
	var hechos := 0
	while _cabeza < _cola.size() and hechos < por_cuadro:
		var c := _cola[_cabeza]
		_cabeza += 1
		hechos += 1
		var x := c % columnas
		var y := c / columnas
		for d in 8:
			var nx := x + PASOS[d].x
			var ny := y + PASOS[d].y
			if nx < 0 or ny < 0 or nx >= columnas or ny >= filas or absi(nx - _base.x) > alcance or absi(ny - _base.y) > alcance:
				continue
			var n := ny * columnas + nx
			if _nuevo[n] != NADA or solido[n] != 0:
				continue
			# En diagonal no se recorta la esquina de un muro.
			if d > 3 and (solido[y * columnas + nx] != 0 or solido[ny * columnas + x] != 0):
				continue
			_nuevo[n] = DIRECTO if atmosfera.sin_muros(origen + Vector2(nx + 0.5, ny + 0.5) * CELDA) else VUELTA[d]
			_cola.append(n)

func _empezar(objetivo: Vector2) -> void:
	_nuevo.resize(columnas * filas)
	_nuevo.fill(NADA)
	_cola.clear()
	_cabeza = 0
	_base = Vector2i((objetivo - origen) / CELDA).clamp(Vector2i.ZERO, Vector2i(columnas - 1, filas - 1))
	var i := _base.y * columnas + _base.x
	_nuevo[i] = DIRECTO
	_cola.append(i)
