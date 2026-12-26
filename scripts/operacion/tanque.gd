# Blindado del jugador: casco con orugas y torreta independiente.
extends Node2D

const LARGO := 0.31
var v: Dictionary
var maxima := 1.0
var integridad := 1.0
var marcha := 0.0
var rumbo := 0.0
var torre := 0.0
var recarga := 0.0
var culatazo := 0.0
var fogonazo := 0.0
var radio := 50.0
var reversa := false
var rodado := 0.0
var giro_oruga := 0.0
var cinta := 0
var recarga_mg := 0.0
var _casco: Texture2D
var _torreta: Texture2D

func preparar(datos: Dictionary) -> void:
	v = datos
	maxima = float(v.integridad)
	integridad = maxima
	cinta = int(v.mg_cinta)
	_casco = Datos.arte(v.casco)
	_torreta = Datos.arte(v.torreta)

func frente() -> Vector2:
	return Vector2.from_angle(rumbo)

func mira() -> Vector2:
	return Vector2.from_angle(torre)

func anillo() -> Vector2:
	return position + (Vector2(v.anillo[0], v.anillo[1]) * LARGO).rotated(rumbo)

func boca() -> Vector2:
	return anillo() + mira() * float(v.boca) * LARGO * 0.9

# Conducción directa: el casco busca hacia donde empujas y retrocede si empujas atrás.
func conducir(delta: float, mando: Vector2, apunta: Vector2) -> Vector2:
	recarga = maxf(0.0, recarga - delta)
	culatazo = lerpf(culatazo, 0.0, minf(1.0, 9.0 * delta))
	fogonazo -= delta
	var deseada := 0.0
	if mando != Vector2.ZERO:
		var desvio := angle_difference(rumbo, mando.angle())
		# Margen distinto para entrar y salir de la marcha atrás: así no titubea.
		reversa = absf(desvio) > (1.65 if reversa else 2.0)
		if reversa:
			desvio = angle_difference(rumbo, mando.angle() + PI)
		var ligereza := lerpf(1.25, 0.9, clampf(absf(marcha) / float(v.velocidad), 0.0, 1.0))
		var paso := float(v.giro) * ligereza * delta
		var antes := rumbo
		rumbo += clampf(desvio, -paso, paso)
		giro_oruga = angle_difference(antes, rumbo) / maxf(delta, 0.001)
		deseada = float(v.velocidad) * pow(mando.length(), 1.2) * clampf(cos(desvio) * 1.25, 0.3, 1.0)
		if reversa:
			deseada *= -0.8
	else:
		giro_oruga = 0.0
	var fuerza := 1.0
	if deseada == 0.0 or signf(deseada) != signf(marcha):
		fuerza = 2.2
	marcha = move_toward(marcha, deseada, float(v.aceleracion) * fuerza * delta)
	rodado += marcha * delta
	var destino := torre
	if apunta != Vector2.ZERO:
		destino = apunta.angle()
	elif mando != Vector2.ZERO:
		destino = rumbo
	torre = rotate_toward(torre, destino, float(v.giro_torreta) * delta)
	queue_redraw()
	return position + frente() * marcha * delta

func alineada(apunta: Vector2) -> bool:
	return absf(angle_difference(torre, apunta.angle())) < 0.14

func disparado() -> void:
	recarga = float(v.recarga)
	culatazo = 1.0
	fogonazo = 0.08
	marcha -= mira().dot(frente()) * float(v.retroceso) * 3.5

func _pieza(textura: Texture2D, donde: Vector2, giro: float, pivote: Vector2, escala: float, color: Color) -> void:
	draw_set_transform(donde, giro, Vector2.ONE * escala)
	draw_texture(textura, -textura.get_size() * 0.5 - pivote, color)

func _draw() -> void:
	var sombra := Color(0, 0, 0, 0.5)
	var eje := (Vector2(v.anillo[0], v.anillo[1]) * LARGO).rotated(rumbo)
	var pivote := Vector2(v.pivote[0], v.pivote[1])
	var retroceso := -mira() * culatazo * float(v.retroceso) * 0.55
	_pieza(_casco, Vector2(5, 7), rumbo, Vector2.ZERO, LARGO, sombra)
	_pieza(_casco, retroceso * 0.25, rumbo, Vector2.ZERO, LARGO, Color.WHITE)
	# Eslabones que corren con la marcha y con el giro de cada oruga.
	draw_set_transform(Vector2.ZERO, rumbo, Vector2.ONE)
	for lado: float in [-1.0, 1.0]:
		var corrida := fposmod(rodado - lado * giro_oruga * 3.0, 9.0)
		for i in 16:
			var x := -72.0 + i * 9.0 + corrida
			draw_line(Vector2(x, lado * 37.0), Vector2(x, lado * 41.0), Color(0.05, 0.05, 0.05, 0.9), 4.0)
	_pieza(_torreta, eje + retroceso + Vector2(5, 6), torre, pivote, LARGO * 0.9, sombra)
	_pieza(_torreta, eje + retroceso, torre, pivote, LARGO * 0.9, Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
