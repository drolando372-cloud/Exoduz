# Mide los cuadros reales, elige la calidad la primera vez y recorta si hace falta.
extends Node

const TRAMO := 3.0
var op: Node
var activo := true
var _muestras := PackedFloat32Array()
var _suma := 0.0
var _ultimo := 0
var _espera := 4.0
var _malas := 0
var _buenas := 0
var _subidas := 0
var _midiendo := false

func _ready() -> void:
	var datos: Dictionary = op.principal.datos
	_midiendo = activo and int(datos.calidad) == Calidad.AUTOMATICA and int(datos.medida) < 0
	if _midiendo:
		# Sin tope de cuadros se ve cuánto margen tiene el teléfono.
		Engine.max_fps = 0

func _process(_delta: float) -> void:
	var ahora := Time.get_ticks_usec()
	var ms := (ahora - _ultimo) / 1000.0
	_ultimo = ahora
	if not activo or op.terminado or op.detenido() or ms > 400.0:
		return
	if _espera > 0.0:
		_espera -= ms / 1000.0
		return
	if op.estallido.ocupado():
		# Un estallido dura poco: no es motivo para bajar la calidad en plena onda.
		_muestras.clear()
		_suma = 0.0
		return
	_muestras.append(ms)
	_suma += ms / 1000.0
	if _suma < TRAMO * (3.0 if _midiendo else 1.0):
		return
	# El promedio, no el peor: un tirón suelto del procesador no se cura con menos resolución.
	var media := 0.0
	for uno in _muestras:
		media += uno
	media /= _muestras.size()
	_muestras.clear()
	_suma = 0.0
	if _midiendo:
		_elegir(media)
	else:
		_vigilar(media)

func _elegir(media: float) -> void:
	_midiendo = false
	var datos: Dictionary = op.principal.datos
	datos.medida = 2 if media < 9.5 else (0 if media > 24.0 else 1)
	Guardado.guardar(datos)
	Calidad.aplicar(datos)
	op.atmosfera.medir()

func _vigilar(media: float) -> void:
	var tope := 1000.0 / Calidad.v("fps")
	if media > tope * 1.30:
		_malas += 1
		_buenas = 0
	elif media < tope * 1.10:
		_buenas += 1
		_malas = 0
	if _malas >= 3 and Calidad.recorte < 4:
		_malas = 0
		Calidad.recorte += 1
		_ajustar()
	elif _buenas >= 10 and Calidad.recorte > 0 and _subidas < 2:
		_buenas = 0
		_subidas += 1
		Calidad.recorte -= 1
		_ajustar()

# Ajuste atómico con enfriamiento largo para evitar parpadeos por reasignación de framebuffer.
func _ajustar() -> void:
	_espera = 12.0
	op.ajustando = 12
	op.atmosfera.medir_por_partes()
