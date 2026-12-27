# Efectos, motores y música. La música son tres capas que suenan a la vez y suben o
# bajan según el peligro: así nunca se corta al empezar un combate.
extends Node

# Cuántas versiones tiene cada sonido; se alternan para que no suene a máquina.
const NOMBRES := {"canon_t34": 1, "canon_m4": 1, "cinta": 1, "aullido": 1, "taller": 1, "ametralladora": 3, "explosion": 1, "chasquidos": 2, "muerte": 3, "rugido": 1, "golpe": 2, "radio": 1, "recarga": 1, "chillido": 1, "arranque": 1, "latido": 1}
# Milisegundos mínimos entre dos repeticiones del mismo sonido.
const PAUSA := {"taller": 900, "ametralladora": 60, "muerte": 70, "golpe": 160, "explosion": 90, "chasquidos": 900, "chillido": 700}
const NIVEL := [-80.0, 0.0, -9.0, -18.0]
const CAPAS := ["musica_calma", "musica_tension", "musica_combate"]
var activo := true
var _sonidos := {}
var _voces: Array[AudioStreamPlayer] = []
var _ultimo := {}
var _turno := 0
var _motor: AudioStreamPlayer
var _orugas: AudioStreamPlayer
var _ambiente: AudioStreamPlayer
var _murmullo: AudioStreamPlayer
var _musica: AudioStreamPlayer
var _mezcla: AudioStreamSynchronized
var _peligro := 0.0
var _meta := 0.0
var _cerca := 0.0

func _ready() -> void:
	# Tope general: una andanada con la música encima no debe saturar el altavoz.
	if AudioServer.get_bus_effect_count(0) == 0:
		AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for nombre: String in NOMBRES:
		var versiones := []
		for i in int(NOMBRES[nombre]):
			versiones.append(load("res://sonido/%s%s.wav" % [nombre, "_%d" % i if NOMBRES[nombre] > 1 else ""]))
		_sonidos[nombre] = versiones
	for i in 16:
		_voces.append(_voz())
	_motor = _voz()
	_motor.finished.connect(_motor.play)
	_orugas = _voz()
	_orugas.stream = load("res://sonido/orugas.wav")
	_orugas.finished.connect(_orugas.play)
	_ambiente = _voz()
	_ambiente.stream = _bucle("ambiente")
	_ambiente.volume_db = -11.0
	_ambiente.play()
	_murmullo = _voz()
	_murmullo.stream = _bucle("murmullo")
	_murmullo.volume_db = -60.0
	_murmullo.play()
	_mezcla = AudioStreamSynchronized.new()
	_mezcla.stream_count = CAPAS.size()
	for i in CAPAS.size():
		_mezcla.set_sync_stream(i, _bucle(CAPAS[i]))
	_musica = _voz()
	_musica.stream = _mezcla
	_repartir()
	_musica.play()

func _bucle(nombre: String) -> AudioStream:
	var pista: AudioStreamOggVorbis = load("res://sonido/%s.ogg" % nombre)
	pista.loop = true
	return pista

func _voz() -> AudioStreamPlayer:
	var voz := AudioStreamPlayer.new()
	add_child(voz)
	return voz

func _process(delta: float) -> void:
	# Sube en un par de segundos y tarda bastante más en soltar.
	_peligro = move_toward(_peligro, _meta, delta * (0.45 if _meta > _peligro else 0.10))
	_repartir()

func _repartir() -> void:
	var fuerza := [lerpf(-7.0, -13.0, _peligro), lerpf(-46.0, -5.5, smoothstep(0.10, 0.50, _peligro)), lerpf(-54.0, -5.0, smoothstep(0.45, 0.95, _peligro))]
	for i in CAPAS.size():
		_mezcla.set_sync_stream_volume(i, fuerza[i])

# De 0, calma, a 1, combate.
func musica(peligro: float) -> void:
	_meta = peligro

# El murmullo de la horda que te está oyendo, de 0 a 1.
func acecho(cuanto: float, delta: float) -> void:
	_cerca = move_toward(_cerca, cuanto, delta * 0.8)
	_murmullo.volume_db = lerpf(-44.0, -3.0, sqrt(_cerca)) if _cerca > 0.01 else -80.0
	_murmullo.pitch_scale = lerpf(0.86, 1.08, _cerca)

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
	voz.stream = _sonidos[nombre].pick_random()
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
		_orugas.stop()
		return
	if not _motor.playing:
		_motor.play()
		_orugas.play()
	_motor.pitch_scale = lerpf(_motor.pitch_scale, 0.72 + 1.05 * esfuerzo, 0.12)
	_motor.volume_db = lerpf(-19.0, -11.5, esfuerzo)
	_orugas.pitch_scale = lerpf(_orugas.pitch_scale, 0.6 + 0.8 * esfuerzo, 0.12)
	_orugas.volume_db = lerpf(-46.0, -17.0, smoothstep(0.02, 0.6, esfuerzo))
