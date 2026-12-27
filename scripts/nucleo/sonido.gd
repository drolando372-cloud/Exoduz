extends Node

const NOMBRES := ["canon_t34", "canon_m4", "cinta", "aullido", "taller", "ametralladora", "explosion", "chasquidos", "muerte", "rugido", "sirena", "golpe", "radio", "recarga", "chillido", "arranque", "latido"]
# Milisegundos mínimos entre dos repeticiones del mismo sonido.
const PAUSA := {"taller": 900, "ametralladora": 60, "muerte": 70, "golpe": 160, "explosion": 90, "chasquidos": 900, "chillido": 700}
const NIVEL := [-80.0, 0.0, -9.0, -18.0]
var activo := true
var _sonidos := {}
var _voces: Array[AudioStreamPlayer] = []
var _ultimo := {}
var _turno := 0
var _motor: AudioStreamPlayer
var _ambiente: AudioStreamPlayer
var _maquina: AudioStreamPlayer

func _ready() -> void:
	for nombre: String in NOMBRES:
		_sonidos[nombre] = load("res://sonido/%s.wav" % nombre)
	for i in 14:
		_voces.append(_voz())
	_motor = _voz()
	_motor.finished.connect(_motor.play)
	_maquina = _voz()
	_maquina.stream = load("res://sonido/generador.wav")
	_maquina.finished.connect(_maquina.play)
	_ambiente = _voz()
	_ambiente.stream = load("res://sonido/ambiente.wav")
	_ambiente.volume_db = -13.0
	_ambiente.finished.connect(_ambiente.play)
	_ambiente.play()

func _voz() -> AudioStreamPlayer:
	var voz := AudioStreamPlayer.new()
	add_child(voz)
	return voz

# 0 apagado, 1 alto, 2 medio, 3 bajo.
func activar(nivel: int) -> void:
	activo = nivel != 0
	AudioServer.set_bus_mute(0, not activo)
	AudioServer.set_bus_volume_db(0, NIVEL[clampi(nivel, 0, 3)])

func tocar(nombre: String, volumen: float = 0.0, tono: float = 1.0) -> void:
	var ahora := Time.get_ticks_msec()
	if not activo or ahora - int(_ultimo.get(nombre, -9999)) < int(PAUSA.get(nombre, 30)):
		return
	_ultimo[nombre] = ahora
	var voz := _voces[_turno]
	_turno = (_turno + 1) % _voces.size()
	voz.stream = _sonidos[nombre]
	voz.volume_db = volumen
	voz.pitch_scale = tono * randf_range(0.93, 1.07)
	voz.play()

func elegir_motor(nombre: String) -> void:
	_motor.stop()
	_motor.stream = load("res://sonido/%s.wav" % nombre)

# esfuerzo: 0 al ralentí, 1 a fondo; negativo apaga el motor.
func motor(esfuerzo: float) -> void:
	if esfuerzo < 0.0 or _motor.stream == null:
		_motor.stop()
		_maquina.stop()
		return
	if not _motor.playing:
		_motor.play()
	_motor.pitch_scale = lerpf(_motor.pitch_scale, 0.62 + 0.75 * esfuerzo, 0.12)
	_motor.volume_db = lerpf(-15.0, -6.0, esfuerzo)

# Generador en marcha: se oye según lo lejos que esté; negativo lo apaga.
func maquina(lejos: float) -> void:
	if lejos < 0.0:
		_maquina.stop()
		return
	if not _maquina.playing:
		_maquina.play()
	_maquina.volume_db = lerpf(-6.0, -34.0, clampf(lejos / 1500.0, 0.0, 1.0))

func silencio(valor: bool) -> void:
	create_tween().tween_property(_ambiente, "volume_db", -50.0 if valor else -13.0, 0.6)
