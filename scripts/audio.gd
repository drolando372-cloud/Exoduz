# Sonido generado por código: no necesita archivos.
extends Node

const RATE := 22050
var enabled := true
var _sounds := {}
var _players: Array[AudioStreamPlayer] = []
var _last := {}
var _next := 0
var _music: AudioStreamPlayer
var _engine: AudioStreamPlayer

func _ready() -> void:
	# nombre: [duración, tono inicial, tono final, ruido, volumen]
	var table := {
		"rifle": [0.13, 260.0, 55.0, 0.55, 0.5], "shotgun": [0.34, 150.0, 28.0, 0.8, 0.8],
		"lmg": [0.1, 200.0, 50.0, 0.7, 0.4], "plasma": [0.36, 520.0, 45.0, 0.25, 0.65],
		"electric": [0.2, 900.0, 120.0, 0.45, 0.45], "hit": [0.05, 300.0, 120.0, 0.5, 0.2],
		"die": [0.14, 180.0, 50.0, 0.4, 0.3], "boom": [0.55, 110.0, 30.0, 0.8, 0.7],
		"hurt": [0.2, 150.0, 60.0, 0.3, 0.6], "level": [0.35, 440.0, 990.0, 0.0, 0.4],
		"reload": [0.08, 800.0, 500.0, 0.3, 0.25], "alarm": [0.7, 330.0, 220.0, 0.05, 0.45],
		"win": [0.6, 330.0, 880.0, 0.0, 0.45],
	}
	for key in table:
		_sounds[key] = _make(table[key])
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.stream = _ambient()
	_music.volume_db = -14.0
	add_child(_music)
	# Se repite al terminar, sin puntos de bucle manuales.
	_music.finished.connect(_music.play)
	_music.play()
	_engine = AudioStreamPlayer.new()
	_engine.stream = _motor()
	_engine.volume_db = -20.0
	add_child(_engine)
	_engine.finished.connect(_engine.play)

func set_enabled(value: bool) -> void:
	enabled = value
	_music.stream_paused = not value

func play(key: String) -> void:
	var now := Time.get_ticks_msec()
	if not enabled or now - int(_last.get(key, -100)) < 45:
		return
	_last[key] = now
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _sounds[key]
	p.pitch_scale = randf_range(0.93, 1.07)
	p.play()

func _wav(bytes: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	return wav

func _make(spec: Array) -> AudioStreamWAV:
	var count := int(spec[0] * RATE)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var phase := 0.0
	for i in count:
		var t := float(i) / count
		phase += TAU * lerpf(spec[1], spec[2], t) / RATE
		var sample := lerpf(sin(phase), randf_range(-1.0, 1.0), spec[3])
		var envelope := pow(1.0 - t, 2.0) * minf(1.0, i / 60.0)
		bytes.encode_s16(i * 2, int(clampf(sample * envelope * spec[4], -1.0, 1.0) * 32767.0))
	return _wav(bytes)

func _ambient() -> AudioStreamWAV:
	var count := RATE * 8
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in count:
		var t := float(i) / RATE
		# Frecuencias con ciclos enteros en 8 s para que el bucle no haga clic.
		var drone := sin(TAU * 55.0 * t) * 0.5 + sin(TAU * 82.5 * t) * 0.25 * (0.5 + 0.5 * sin(TAU * 0.25 * t))
		var pulse := sin(TAU * 41.25 * t) * pow(1.0 - fmod(t, 1.0), 6.0)
		bytes.encode_s16(i * 2, int((drone * 0.5 + pulse * 0.45) * 32767.0 * 0.6))
	return _wav(bytes)

func _motor() -> AudioStreamWAV:
	var count := RATE * 4
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in count:
		var t := float(i) / RATE
		var hum := sin(TAU * 62.0 * t) * 0.5 + sin(TAU * 93.0 * t) * 0.25 + sin(TAU * 186.0 * t) * 0.1
		hum *= 0.8 + 0.2 * sin(TAU * 11.0 * t)
		bytes.encode_s16(i * 2, int(hum * 32767.0 * 0.6))
	return _wav(bytes)

# ratio: 0 detenido, 1 a máxima velocidad; negativo apaga el motor.
func motor(ratio: float) -> void:
	if ratio < 0.0 or not enabled:
		_engine.stop()
		return
	if not _engine.playing:
		_engine.play()
	_engine.pitch_scale = 0.8 + 0.7 * ratio
	_engine.volume_db = lerpf(-22.0, -11.0, ratio)
