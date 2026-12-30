# Efectos, motores y música. La música son tres capas que suenan a la vez y suben o
# bajan según el peligro: así nunca se corta al empezar un combate.
extends Node

# Cuántas versiones tiene cada sonido; se alternan para que no suene a máquina.
const NOMBRES := {"canon_t34": 1, "canon_m4": 1, "cinta": 1, "aullido": 1, "taller": 1, "ametralladora": 3, "explosion": 1, "chasquidos": 2, "muerte": 3, "rugido": 1, "golpe": 2, "radio": 1, "recarga": 1, "chillido": 1, "arranque": 1, "latido": 1, "toque": 1, "elegir": 1, "montar": 1, "apagado": 1, "desgarro": 1,
	"tiro_120": 2, "estalla_cerca": 3, "estalla_lejos": 3, "bala_arena": 3, "bala_metal": 3, "rafaga": 3, "coaxial": 3, "tiro_76": 2, "tiro_30": 1, "tiro_105": 1, "avion": 1, "silbido": 2, "aplasta": 3, "arbol": 2, "garras": 3, "topetazo": 2, "sube_bengala": 1, "muere_tanque": 1, "pitido": 1, "aturde": 1, "cohete": 1, "telefono": 1, "multitud": 1, "reja": 1}
# Milisegundos mínimos entre dos repeticiones del mismo sonido.
const PAUSA := {"taller": 900, "ametralladora": 60, "muerte": 70, "golpe": 160, "explosion": 90, "chasquidos": 900, "chillido": 700, "rafaga": 45, "coaxial": 40, "bala_arena": 70, "bala_metal": 90, "topetazo": 130, "garras": 110, "estalla_lejos": 120, "estalla_cerca": 60}
# Cada clase de sonido sale por su propio canal, con su volumen en las opciones.
const CANALES := ["armas", "motores", "criaturas", "voces", "ambiente", "musica"]
const DE := {
	"criaturas": ["aullido", "chasquidos", "muerte", "rugido", "chillido", "latido", "desgarro", "garras", "topetazo", "golpe", "b_garganta", "b_estampida"],
	"motores": ["arranque", "apagado", "b_helice", "avion"],
	"voces": ["radio", "telefono", "multitud", "pitido", "aturde"],
	"ambiente": ["b_fuego_vivo", "arbol", "reja", "taller", "toque", "elegir", "montar"]}
# Los que mandan: tienen voces propias para que una ráfaga no los corte a medias.
const GRANDES := ["aturde", "estalla_cerca", "estalla_lejos", "tiro_120", "tiro_105", "tiro_76", "muere_tanque", "explosion", "avion", "rugido"]
var _canal := {}
var _mayores: Array[AudioStreamPlayer] = []
var _turno_mayor := 0
const CAPAS := ["musica_calma", "musica_tension", "musica_combate"]
var activo := true
var _sonidos := {}
var _voces: Array[AudioStreamPlayer] = []
var _ultimo := {}
var _turno := 0
var _motor: AudioStreamPlayer
var _ambiente: AudioStreamPlayer
var _murmullo: AudioStreamPlayer
var _musica: AudioStreamPlayer
var _pulso: AudioStreamPlayer
var _metal: AudioStreamPlayer
var _mezcla: AudioStreamSynchronized
var _peligro := 0.0
var _meta := 0.0
var _cerca := 0.0
var _estado := "calma"
var _pulso_meta := -60.0
var _pulso_vol := -60.0
var _metal_meta := -60.0
var _metal_vol := -60.0

func _ready() -> void:
	add_to_group("sonido")
	# Tope general: una andanada con la música encima no debe saturar el altavoz.
	if AudioServer.get_bus_effect_count(0) == 0:
		AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for nombre: String in NOMBRES:
		var versiones := []
		for i in int(NOMBRES[nombre]):
			versiones.append(load("res://sonido/%s%s.wav" % [nombre, "_%d" % i if NOMBRES[nombre] > 1 else ""]))
		_sonidos[nombre] = versiones
	for canal: String in CANALES:
		if AudioServer.get_bus_index(canal) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, canal)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	for canal: String in DE:
		for nombre: String in DE[canal]:
			_canal[nombre] = canal
	for i in 26:
		_voces.append(_voz())
	for i in 12:
		_mayores.append(_voz())
	_motor = _voz("motores")
	_motor.finished.connect(_motor.play)
	_ambiente = _voz("ambiente")
	_ambiente.stream = _bucle("ambiente")
	_ambiente.volume_db = -11.0
	_ambiente.play()
	_murmullo = _voz("criaturas")
	_murmullo.stream = _bucle("murmullo")
	_murmullo.volume_db = -60.0
	_murmullo.play()
	_mezcla = AudioStreamSynchronized.new()
	_mezcla.stream_count = CAPAS.size()
	for i in CAPAS.size():
		_mezcla.set_sync_stream(i, _bucle(CAPAS[i]))
	_musica = _voz("musica")
	_musica.stream = _mezcla
	_pulso = _voz("musica")
	if ResourceLoader.exists("res://sonido/musica_alerta.wav"):
		var alerta_wav: AudioStreamWAV = load("res://sonido/musica_alerta.wav").duplicate()
		alerta_wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		alerta_wav.loop_begin = 0
		alerta_wav.loop_end = maxi(1, int(alerta_wav.get_length() * alerta_wav.mix_rate))
		_pulso.stream = alerta_wav
		_pulso.volume_db = -60.0
		_pulso.play()
	_metal = _voz("musica")
	if ResourceLoader.exists("res://sonido/musica_metal.wav"):
		var metal_wav: AudioStreamWAV = load("res://sonido/musica_metal.wav").duplicate()
		metal_wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		metal_wav.loop_begin = 0
		metal_wav.loop_end = maxi(1, int(metal_wav.get_length() * metal_wav.mix_rate))
		_metal.stream = metal_wav
		_metal.volume_db = -60.0
		_metal.play()
	_repartir()
	_musica.play()

func _bucle(nombre: String) -> AudioStream:
	var pista: AudioStreamOggVorbis = load("res://sonido/%s.ogg" % nombre)
	pista.loop = true
	return pista

func _voz(canal: String = "armas") -> AudioStreamPlayer:
	var voz := AudioStreamPlayer.new()
	voz.bus = canal
	add_child(voz)
	return voz

func _process(delta: float) -> void:
	_calar(delta)
	# Sube en un par de segundos y tarda bastante más en soltar.
	_peligro = move_toward(_peligro, _meta, delta * (0.45 if _meta > _peligro else 0.10))
	_pulso_vol = move_toward(_pulso_vol, _pulso_meta, delta * 24.0)
	_metal_vol = move_toward(_metal_vol, _metal_meta, delta * 20.0)
	_repartir()

func _repartir() -> void:
	var c_db := lerpf(-7.0, -13.0, _peligro)
	var t_db := lerpf(-46.0, -5.5, smoothstep(0.10, 0.50, _peligro))
	var k_db := lerpf(-54.0, -5.0, smoothstep(0.45, 0.95, _peligro))
	var pitch := 1.0
	var pulso_pitch := 1.0
	var metal_pitch := 1.0
	match _estado:
		"menu":
			c_db = -18.0
			t_db = -54.0
			k_db = -60.0
			pitch = 1.0
			_pulso_meta = -60.0
			_metal_meta = -5.5
			pulso_pitch = 1.0
			metal_pitch = 0.98
		"combate":
			c_db = minf(c_db, -14.0)
			t_db = maxf(t_db, -8.0)
			k_db = lerpf(k_db, -8.0, 0.6)
			pitch = 1.0
			_pulso_meta = -22.0
			_metal_meta = -8.0
			pulso_pitch = 1.0
			metal_pitch = 1.0
		"grieta":
			t_db = maxf(t_db, -4.0)
			k_db = lerpf(k_db, -18.0, 0.5)
			pitch = 0.96
			_pulso_meta = -11.0
			_metal_meta = -11.5
			pulso_pitch = 0.90
			metal_pitch = 0.96
		"horda":
			c_db = minf(c_db, -16.0)
			t_db = maxf(t_db, -7.0)
			k_db = maxf(k_db, -3.5)
			pitch = 1.02
			_pulso_meta = -15.0
			_metal_meta = -4.2
			pulso_pitch = 1.0
			metal_pitch = 1.02
		"evacuacion":
			c_db = minf(c_db, -22.0)
			t_db = maxf(t_db, -4.5)
			k_db = maxf(k_db, -2.5)
			pitch = 1.06
			_pulso_meta = -7.0
			_metal_meta = -2.8
			pulso_pitch = 1.12
			metal_pitch = 1.05
		_:
			_pulso_meta = -60.0
			_metal_meta = -60.0
	var fuerza := [c_db, t_db, k_db]
	for i in CAPAS.size():
		_mezcla.set_sync_stream_volume(i, fuerza[i])
	_musica.pitch_scale = lerpf(_musica.pitch_scale, pitch, 0.08)
	if _pulso != null and _pulso.stream != null:
		_pulso.volume_db = _pulso_vol
		_pulso.pitch_scale = lerpf(_pulso.pitch_scale, pulso_pitch, 0.1)
	if _metal != null and _metal.stream != null:
		_metal.volume_db = _metal_vol
		_metal.pitch_scale = lerpf(_metal.pitch_scale, metal_pitch, 0.1)

# De 0, calma, a 1, combate.
func musica(peligro: float) -> void:
	_meta = peligro

# Estados musicales dinámicos: menu, calma, combate, grieta, horda, evacuacion.
func musica_estado(estado: String) -> void:
	_estado = estado
	match estado:
		"menu":
			_meta = 0.0
		"evacuacion":
			_meta = 1.0
		"horda":
			_meta = maxf(_meta, 0.88)
		"combate":
			_meta = maxf(_meta, 0.65)
		"grieta":
			_meta = maxf(_meta, 0.55)
		_:
			_meta = minf(_meta, 0.25)

# El murmullo de la horda que te está oyendo, de 0 a 1.
func acecho(cuanto: float, delta: float) -> void:
	_cerca = move_toward(_cerca, cuanto, delta * 0.8)
	_murmullo.volume_db = lerpf(-44.0, -3.0, sqrt(_cerca)) if _cerca > 0.01 else -80.0
	_murmullo.pitch_scale = lerpf(0.86, 1.08, _cerca)

# De 0 a 100 cada uno. En los canales, 75 es la mezcla pensada: se puede subir o bajar.
func activar(datos: Dictionary) -> void:
	activo = int(datos.vol_general) > 0
	AudioServer.set_bus_mute(0, not activo)
	AudioServer.set_bus_volume_db(0, linear_to_db(pow(maxf(0.01, int(datos.vol_general) / 100.0), 1.6)))
	for canal: String in CANALES:
		var i := AudioServer.get_bus_index(canal)
		var nivel := int(datos["vol_" + canal])
		AudioServer.set_bus_mute(i, nivel == 0)
		AudioServer.set_bus_volume_db(i, linear_to_db(pow(maxf(0.01, nivel / 75.0), 1.6)))

# Sonidos que siguen mientras dura su causa: fuego, estampida, hélice. `fuerza` de 0 a 1.
var _lazos := {}

func lazo(nombre: String, fuerza: float, delta: float, tono: float = 1.0) -> void:
	if not _lazos.has(nombre):
		if fuerza <= 0.01:
			return
		var pista: AudioStreamWAV = load("res://sonido/%s.wav" % nombre).duplicate()
		pista.loop_mode = AudioStreamWAV.LOOP_FORWARD
		pista.loop_begin = 0
		pista.loop_end = int(pista.get_length() * pista.mix_rate)
		var voz := _voz(_canal.get(nombre, "armas"))
		voz.stream = pista
		voz.volume_db = -60.0
		_lazos[nombre] = {"voz": voz, "va": 0.0}
	var l: Dictionary = _lazos[nombre]
	l.va = move_toward(l.va, fuerza, delta * 1.6)
	if l.va <= 0.01:
		l.voz.stop()
		return
	if not l.voz.playing:
		l.voz.play()
	l.voz.volume_db = linear_to_db(l.va * l.va) - 3.0
	l.voz.pitch_scale = tono

func callar_lazos() -> void:
	for l: Dictionary in _lazos.values():
		l.voz.stop()
		l.va = 0.0

func tocar(nombre: String, volumen: float = 0.0, tono: float = 1.0) -> void:
	var ahora := Time.get_ticks_msec()
	if not activo or ahora - int(_ultimo.get(nombre, -9999)) < int(PAUSA.get(nombre, 30)):
		return
	_ultimo[nombre] = ahora
	var voz: AudioStreamPlayer
	if GRANDES.has(nombre):
		voz = _mayores[_turno_mayor]
		_turno_mayor = (_turno_mayor + 1) % _mayores.size()
	else:
		voz = _voces[_turno]
		_turno = (_turno + 1) % _voces.size()
	voz.bus = _canal.get(nombre, "armas")
	voz.stream = _sonidos[nombre].pick_random()
	voz.volume_db = volumen
	voz.pitch_scale = tono * randf_range(0.93, 1.07)
	voz.play()

var _tono := 1.0

func elegir_motor(nombre: String, tono: float = 1.0) -> void:
	_motor.stop()
	_motor.stream = load("res://sonido/%s.wav" % nombre)
	_tono = tono

# Al apagarse no se corta: las vueltas caen con el mismo sonido del motor hasta calarse.
const CAIDA := 1.15
var _cae := 0.0
var _desde := 0.62
var _sube := 0.0

func apagar_motor() -> void:
	tocar("apagado", -5.0)
	if _motor.playing:
		_cae = CAIDA
		_desde = _motor.pitch_scale

# El arranque eléctrico y, cuando prende, el motor que sube de golpe y se asienta.
func arrancar_motor(suena: bool = true) -> void:
	if suena:
		tocar("arranque", -3.0)
	_cae = 0.0
	_sube = 1.0
	if _motor.stream != null:
		_motor.pitch_scale = 0.24 * _tono
		_motor.volume_db = -16.0
		_motor.play()

func _calar(delta: float) -> void:
	_sube = maxf(0.0, _sube - delta)
	if _cae <= 0.0:
		return
	_cae -= delta
	var k := clampf(_cae / CAIDA, 0.0, 1.0)
	_motor.pitch_scale = maxf(0.10, _desde * lerpf(0.20, 1.0, k * k))
	_motor.volume_db = lerpf(-30.0, -11.0, sqrt(k))
	if _cae <= 0.0:
		_motor.stop()

# esfuerzo: 0 al ralentí, 1 a fondo; negativo apaga el motor.
func motor(esfuerzo: float) -> void:
	_cae = 0.0
	if esfuerzo < 0.0 or _motor.stream == null:
		_motor.stop()
		return
	if not _motor.playing:
		_motor.play()
	# Recién prendido da un acelerón y tarda en asentarse.
	var vueltas := maxf(esfuerzo, 0.55 * smoothstep(0.0, 0.7, _sube))
	_motor.pitch_scale = lerpf(_motor.pitch_scale, (0.62 + 0.75 * vueltas) * _tono, 0.12 if _sube <= 0.0 else 0.06)
	_motor.volume_db = lerpf(-14.0, -5.0, vueltas)
