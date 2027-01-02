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
	"motores": ["arranque", "apagado", "b_helice", "b_mq9", "b_caza", "b_ugv", "avion"],
	"voces": ["radio", "telefono", "multitud", "pitido", "aturde"],
	"ambiente": ["b_fuego_vivo", "arbol", "reja", "taller", "toque", "elegir", "montar"]}
# Los que mandan: tienen voces propias para que una ráfaga no los corte a medias.
const GRANDES := ["canon_m4", "canon_t34", "aturde", "estalla_cerca", "estalla_lejos", "tiro_120", "tiro_105", "tiro_76", "muere_tanque", "explosion", "avion", "rugido"]
var _canal := {}
var _mayores: Array[AudioStreamPlayer] = []
var _turno_mayor := 0
# Nueva banda sonora de 4 pistas independientes con fundido cruzado suave.
# Las pistas ausentes en disco quedan en silencio seguro hasta que se agreguen a res://sonido/.
const PISTAS := {
	"jefe": "musica_jefe"}
var activo := true
var _sonidos := {}
var _voces: Array[AudioStreamPlayer] = []
var _ultimo := {}
var _turno := 0
var _motor: AudioStreamPlayer
var _orugas: AudioStreamPlayer
var _torreta_sfx: AudioStreamPlayer
var _lpf_veh: AudioEffectLowPassFilter
var _lpf_ap: AudioEffectLowPassFilter
var _duck_musica: float = 0.0
var _ambiente: AudioStreamPlayer
var _murmullo: AudioStreamPlayer
var _pistas := {}
var _pista_vol := {}
var _pista_activa := "menu"
var _peligro := 0.0
var _meta := 0.0
var _cerca := 0.0
var _estado := "menu"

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
	if AudioServer.get_bus_index("SFX_Apoyos") < 0:
		AudioServer.add_bus()
		var idx_ap := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx_ap, "SFX_Apoyos")
		AudioServer.set_bus_send(idx_ap, "Master")
		var comp := AudioEffectCompressor.new()
		comp.threshold = -6.0
		comp.ratio = 3.2
		AudioServer.add_bus_effect(idx_ap, comp)
		_lpf_ap = AudioEffectLowPassFilter.new()
		_lpf_ap.cutoff_hz = 18000.0
		AudioServer.add_bus_effect(idx_ap, _lpf_ap)
	if AudioServer.get_bus_index("SFX_Vehiculos") < 0:
		AudioServer.add_bus()
		var idx_vh := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx_vh, "SFX_Vehiculos")
		AudioServer.set_bus_send(idx_vh, "Master")
		var comp_v := AudioEffectCompressor.new()
		comp_v.threshold = -8.0
		comp_v.ratio = 2.8
		AudioServer.add_bus_effect(idx_vh, comp_v)
		_lpf_veh = AudioEffectLowPassFilter.new()
		_lpf_veh.cutoff_hz = 16000.0
		AudioServer.add_bus_effect(idx_vh, _lpf_veh)
	if AudioServer.get_bus_index("SFX_GEM1") < 0:
		# Radio blindada (BUG-33B): 400–3000 Hz, saturación leve, compresor y +8 dB.
		AudioServer.add_bus()
		var idx_an := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx_an, "SFX_GEM1")
		AudioServer.set_bus_send(idx_an, "voces")
		var grave := AudioEffectHighPassFilter.new()
		grave.cutoff_hz = 400.0
		grave.db = AudioEffectFilter.FILTER_12DB
		AudioServer.add_bus_effect(idx_an, grave)
		var agudo := AudioEffectLowPassFilter.new()
		agudo.cutoff_hz = 3000.0
		agudo.db = AudioEffectFilter.FILTER_12DB
		AudioServer.add_bus_effect(idx_an, agudo)
		var sucio := AudioEffectDistortion.new()
		sucio.mode = AudioEffectDistortion.MODE_OVERDRIVE
		sucio.drive = 0.12
		AudioServer.add_bus_effect(idx_an, sucio)
		var pareja := AudioEffectCompressor.new()
		pareja.threshold = -20.0
		pareja.ratio = 4.0
		pareja.attack_us = 400.0
		pareja.release_ms = 140.0
		pareja.gain = 6.0
		AudioServer.add_bus_effect(idx_an, pareja)
		# El techo va antes de los +8 dB del bus: a −9 dB la suma nunca satura.
		var techo := AudioEffectHardLimiter.new()
		techo.ceiling_db = -9.0
		AudioServer.add_bus_effect(idx_an, techo)
		AudioServer.set_bus_volume_db(idx_an, 8.0)
	# Atenuador propio en motores y explosiones: no pelea con el volumen que eligió el jugador.
	for canal: String in BAJAN:
		var idx_b := AudioServer.get_bus_index(canal)
		var baja := AudioEffectAmplify.new()
		AudioServer.add_bus_effect(idx_b, baja)
		_atenua.append(baja)
	_gem1_voz = _voz("SFX_GEM1")
	_gem1_fx = _voz("SFX_GEM1")
	_gem1_fx.volume_db = -9.0
	_gem1_voz.finished.connect(func() -> void: _gem1_chirrido("cierra"))
	for canal: String in DE:
		for nombre: String in DE[canal]:
			_canal[nombre] = canal
	for i in 26:
		_voces.append(_voz())
	for i in 12:
		_mayores.append(_voz())
	for i in 8:
		_firmes.append(_voz())
	_motor = _voz("SFX_Vehiculos")
	_motor.finished.connect(_motor.play)
	_orugas = _voz("SFX_Vehiculos")
	_orugas.finished.connect(_orugas.play)
	if ResourceLoader.exists("res://audio/vehiculos/orugas.wav"):
		_orugas.stream = load("res://audio/vehiculos/orugas.wav")
	_torreta_sfx = _voz("SFX_Vehiculos")
	_torreta_sfx.finished.connect(_torreta_sfx.play)
	if ResourceLoader.exists("res://audio/vehiculos/giro_torreta.wav"):
		_torreta_sfx.stream = load("res://audio/vehiculos/giro_torreta.wav")
	_ambiente = _voz("ambiente")
	_ambiente.stream = _bucle("ambiente")
	_ambiente.volume_db = -11.0
	_ambiente.play()
	_murmullo = _voz("criaturas")
	_murmullo.stream = _bucle("murmullo")
	_murmullo.volume_db = -60.0
	_murmullo.play()
	_cargar_banda()
	for clave: String in PISTAS:
		var ruta := "res://sonido/%s.ogg" % PISTAS[clave]
		var voz := _voz("musica")
		voz.volume_db = -60.0
		_pistas[clave] = voz
		_pista_vol[clave] = -60.0
		if ResourceLoader.exists(ruta):
			var stream: AudioStreamOggVorbis = load(ruta)
			stream.loop = true
			voz.stream = stream
	_repartir(1.0)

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
	if _gem1_abre > 0.0:
		_gem1_abre -= delta
		if _gem1_abre <= 0.0:
			_gem1_voz.play()
	if _gem1_habla > 0.0:
		_gem1_habla -= delta
		_duck_musica = maxf(_duck_musica, 5.0)
		_duck_gem1 = move_toward(_duck_gem1, 1.0, delta * 6.0)
	else:
		_duck_gem1 = move_toward(_duck_gem1, 0.0, delta * 2.5)
	for baja in _atenua:
		baja.volume_db = GEM1_DUCK * _duck_gem1
	_peligro = move_toward(_peligro, _meta, delta * (0.45 if _meta > _peligro else 0.12))
	_duck_musica = move_toward(_duck_musica, 0.0, delta * 3.8)
	if _lpf_ap != null:
		_lpf_ap.cutoff_hz = lerpf(_lpf_ap.cutoff_hz, 18000.0, minf(1.0, delta * 2.5))
	if _lpf_veh != null:
		_lpf_veh.cutoff_hz = lerpf(_lpf_veh.cutoff_hz, 16000.0, minf(1.0, delta * 3.0))
	_repartir(delta)

var _pista_menu_actual := ""

func _pistas_disponibles() -> Array[String]:
	var disp: Array[String] = []
	for clave: String in PISTAS:
		if _tiene_pista(clave):
			disp.append(clave)
	return disp

# Anexo 4D: el menú suena solo con The Horde; mientras no esté en el proyecto, sigue la pista JEFE.
func _elegir_pista_menu_azar() -> String:
	return "jefe" if _tiene_pista("jefe") else ""

# --- Banda sonora del menú: todo .ogg o .mp3 de res://sonido/banda entra solo, en orden de nombre.
# Las que el jugador quita y la que sonaba se recuerdan en user://banda.cfg (fuera del guardado). ---
const BANDA := "res://sonido/banda"
const BANDA_CFG := "user://banda.cfg"
# Nombres con tildes o en otro alfabeto; el resto sale del nombre del archivo.
const TITULOS := {"el_velo_cosmico": "El Velo Cósmico", "vypolnyayu_prikaz": "Выполняю Приказ"}
var banda: Array[Dictionary] = []
var banda_sonando := -1
var banda_pausa := false
var _banda_voz: AudioStreamPlayer
var _banda_vol := -60.0

func _cargar_banda() -> void:
	var quitadas: Array = []
	var ultima := ""
	var cfg := ConfigFile.new()
	if cfg.load(BANDA_CFG) == OK:
		quitadas = cfg.get_value("banda", "quitadas", [])
		ultima = str(cfg.get_value("banda", "ultima", ""))
	var archivos := Array(ResourceLoader.list_directory(BANDA)) if DirAccess.dir_exists_absolute(BANDA) else []
	archivos.sort()
	for archivo: String in archivos:
		if not archivo.get_extension() in ["ogg", "mp3"]:
			continue
		var base := archivo.get_basename()
		var limpio := base.substr(3) if base.length() > 3 and base.substr(0, 2).is_valid_int() and base[2] == "_" else base
		banda.append({"archivo": archivo, "titulo": str(TITULOS.get(limpio, limpio.replace("_", " ").capitalize())), "activa": not archivo in quitadas})
		if archivo == ultima:
			banda_sonando = banda.size() - 1
	_banda_voz = _voz("musica")
	_banda_voz.volume_db = -60.0
	_banda_voz.finished.connect(_banda_termino)
	if banda_sonando < 0 or not banda[banda_sonando].activa:
		banda_sonando = -1
		banda_pasar(1, false)

# Sonó de verdad: así se distingue una canción que terminó de una que aún no empieza.
var _banda_arranco := false

func _banda_tocar() -> void:
	_banda_voz.play()
	_banda_arranco = true

# Al acabar pasa a la siguiente que esté en la lista y, tras la última, vuelve a la primera.
func _banda_termino() -> void:
	_banda_arranco = false
	if _estado == "menu" and not banda_pausa:
		banda_pasar(1)

func _guardar_banda() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("banda", "quitadas", banda.filter(func(c: Dictionary) -> bool: return not c.activa).map(func(c: Dictionary) -> String: return str(c.archivo)))
	cfg.set_value("banda", "ultima", str(banda[banda_sonando].archivo) if banda_sonando >= 0 else "")
	cfg.save(BANDA_CFG)

func banda_hay() -> bool:
	return banda.any(func(c: Dictionary) -> bool: return c.activa)

# La siguiente (o la anterior) que esté puesta en la lista.
func banda_pasar(paso: int, tocar: bool = true) -> void:
	if not banda_hay():
		banda_sonando = -1
		if _banda_voz != null:
			_banda_arranco = false
			_banda_voz.stop()
		return
	var i := banda_sonando
	for n in banda.size():
		i = posmod(i + paso, banda.size())
		if banda[i].activa:
			break
	banda_elegir(i, tocar)

func banda_elegir(i: int, tocar: bool = true) -> void:
	banda_sonando = i
	banda[i].activa = true
	_banda_arranco = false
	var cancion: AudioStream = load(BANDA + "/" + str(banda[i].archivo))
	# En bucle no terminaría nunca.
	if cancion is AudioStreamOggVorbis or cancion is AudioStreamMP3:
		cancion.set("loop", false)
	_banda_voz.stream = cancion
	if tocar and _estado == "menu" and not banda_pausa:
		_banda_tocar()
	_guardar_banda()

func banda_alternar(i: int) -> void:
	banda[i].activa = not banda[i].activa
	if i == banda_sonando and not banda[i].activa:
		banda_pasar(1)
	elif banda_sonando < 0 and banda[i].activa:
		banda_elegir(i)
	_guardar_banda()

func banda_pausar() -> void:
	banda_pausa = not banda_pausa
	_banda_voz.stream_paused = banda_pausa
	if not banda_pausa and not _banda_voz.playing and _estado == "menu":
		_banda_tocar()

func banda_titulo() -> String:
	return str(banda[banda_sonando].titulo) if banda_sonando >= 0 else "Sin canciones"

func banda_avance() -> float:
	if _banda_voz == null or _banda_voz.stream == null:
		return 0.0
	return clampf(_banda_voz.get_playback_position() / maxf(1.0, _banda_voz.stream.get_length()), 0.0, 1.0)

# Solo en el menú; fuera se calla y se para, sin gastar.
func _repartir_banda(delta: float) -> void:
	var meta := -4.5 - _duck_musica if _estado == "menu" else -60.0
	_banda_vol = move_toward(_banda_vol, meta, delta * 26.0)
	_banda_voz.volume_db = _banda_vol
	if _estado == "menu" and not _banda_voz.playing and not banda_pausa and banda_sonando >= 0:
		# Si ya venía sonando es que se acabó, y este cuadro se adelantó a `finished`: volver a tocarla
		# aquí se comía la señal y repetía siempre la misma canción.
		if _banda_arranco:
			_banda_termino()
		else:
			_banda_tocar()
	elif _estado != "menu" and _banda_vol <= -59.0 and _banda_voz.playing:
		_banda_arranco = false
		_banda_voz.stop()

func _elegir_pista() -> String:
	# BUG-07: Música desactivada durante combate y Campo de Pruebas; solo al azar en menú principal.
	if _estado != "menu":
		return ""
	if _pista_menu_actual == "" or not _tiene_pista(_pista_menu_actual):
		_pista_menu_actual = _elegir_pista_menu_azar()
	return _pista_menu_actual

func _tiene_pista(clave: String) -> bool:
	if not _pistas.has(clave):
		return false
	var voz: AudioStreamPlayer = _pistas[clave]
	return voz != null and voz.stream != null

func _repartir(delta: float = 0.016) -> void:
	_pista_activa = _elegir_pista()
	if _banda_voz != null and banda_hay():
		# Con banda sonora, las pistas viejas no suenan.
		_pista_activa = ""
		_repartir_banda(delta)
	elif _banda_voz != null and _banda_voz.playing:
		_banda_arranco = false
		_banda_voz.stop()
	var meta_db := -4.5
	for clave: String in _pistas:
		var voz: AudioStreamPlayer = _pistas[clave]
		if voz == null or voz.stream == null:
			continue
		var objetivo_db := (meta_db - _duck_musica) if clave == _pista_activa else -60.0
		var vol := move_toward(float(_pista_vol[clave]), objetivo_db, delta * (26.0 if clave == _pista_activa else 24.0))
		_pista_vol[clave] = vol
		voz.volume_db = vol
		if vol > -58.0:
			if not voz.playing:
				if clave == _pista_activa and voz.stream is AudioStreamOggVorbis:
					(voz.stream as AudioStreamOggVorbis).loop = false
					if not voz.finished.is_connected(_al_terminar_pista_menu):
						voz.finished.connect(_al_terminar_pista_menu)
				voz.play()
		elif voz.playing:
			voz.stop()

func _al_terminar_pista_menu() -> void:
	if _estado == "menu":
		_pista_menu_actual = _elegir_pista_menu_azar()

# De 0, calma, a 1, combate.
func musica(peligro: float) -> void:
	_meta = peligro

# Estados musicales dinámicos: solo "menu" reproduce pistas al azar; combate/simulador queda en silencio musical.
func musica_estado(estado: String) -> void:
	var antes := _estado
	_estado = estado
	if estado == "menu" and antes != "menu":
		_pista_menu_actual = _elegir_pista_menu_azar()
	match estado:
		"menu":
			_meta = 0.0
		"jefe", "evacuacion":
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

# De 0 a 100 cada uno. En los canales, 75 es la mezcla pensada; criaturas usa el bus unificado de armas.
func activar(datos: Dictionary) -> void:
	activo = int(datos.vol_general) > 0
	AudioServer.set_bus_mute(0, not activo)
	AudioServer.set_bus_volume_db(0, linear_to_db(pow(maxf(0.01, int(datos.vol_general) / 100.0), 1.6)))
	for canal: String in CANALES:
		var i := AudioServer.get_bus_index(canal)
		var clave_vol := "vol_armas" if canal == "criaturas" else ("vol_" + canal)
		var nivel := int(datos.get(clave_vol, 75))
		AudioServer.set_bus_mute(i, nivel == 0)
		AudioServer.set_bus_volume_db(i, linear_to_db(pow(maxf(0.01, nivel / 75.0), 1.6)))

# Sonidos que siguen mientras dura su causa: fuego, estampida, hélice. `fuerza` de 0 a 1.
var _lazos := {}

func lazo(nombre: String, fuerza: float, delta: float, tono: float = 1.0) -> void:
	if not _lazos.has(nombre):
		if fuerza <= 0.01:
			return
		var pista: AudioStreamWAV = load(("res://audio/horda/%s.wav" if nombre.begins_with("b_horda") else "res://sonido/%s.wav") % nombre).duplicate()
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
	var st: AudioStream = null
	var bus_destino := str(_canal.get(nombre, "armas"))
	if _sonidos.has(nombre):
		st = _sonidos[nombre].pick_random()
	else:
		st = _vehiculos_sfx.get(nombre)
		if st == null:
			for ruta: String in ["res://audio/vehiculos/%s.wav" % nombre, "res://audio/vehiculos/%s.ogg" % nombre]:
				if ResourceLoader.exists(ruta):
					st = load(ruta)
					_vehiculos_sfx[nombre] = st
					break
		if st == null:
			return
		bus_destino = "SFX_Vehiculos" if AudioServer.get_bus_index("SFX_Vehiculos") >= 0 else "armas"
	var voz: AudioStreamPlayer
	if GRANDES.has(nombre) or nombre == "canon_120":
		voz = _mayores[_turno_mayor]
		_turno_mayor = (_turno_mayor + 1) % _mayores.size()
	else:
		voz = _voces[_turno]
		_turno = (_turno + 1) % _voces.size()
	voz.bus = bus_destino
	voz.stream = st
	voz.volume_db = volumen
	voz.pitch_scale = tono * randf_range(0.93, 1.07)
	voz.play()

var _tono := 1.0

func elegir_motor(nombre: String, tono: float = 1.0) -> void:
	_motor.stop()
	var st: AudioStream = null
	for ruta: String in ["res://audio/vehiculos/%s.wav" % nombre, "res://audio/vehiculos/%s.ogg" % nombre, "res://sonido/%s.wav" % nombre]:
		if ResourceLoader.exists(ruta):
			st = load(ruta)
			break
	_motor.stream = st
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
		if _orugas != null:
			_orugas.stop()
		if _torreta_sfx != null:
			_torreta_sfx.stop()
		return
	if not _motor.playing:
		_motor.play()
	# Recién prendido da un acelerón y tarda en asentarse.
	var vueltas := maxf(esfuerzo, 0.55 * smoothstep(0.0, 0.7, _sube))
	_motor.pitch_scale = lerpf(_motor.pitch_scale, (0.62 + 0.75 * vueltas) * _tono, 0.12 if _sube <= 0.0 else 0.06)
	_motor.volume_db = lerpf(-14.0, -5.0, vueltas)

var _apoyos_sfx := {}
var _vehiculos_sfx := {}

func duckear_musica(db: float = 4.5) -> void:
	_duck_musica = maxf(_duck_musica, clampf(db, 0.0, 12.0))

func mecanica_vehiculo(vel_norm: float, giro_torreta: float) -> void:
	if not activo:
		if _orugas.playing:
			_orugas.stop()
		if _torreta_sfx.playing:
			_torreta_sfx.stop()
		return
	if _orugas.stream != null:
		if vel_norm > 0.06:
			if not _orugas.playing:
				_orugas.play()
			_orugas.volume_db = lerpf(-26.0, -10.0, clampf(vel_norm, 0.0, 1.0))
			_orugas.pitch_scale = lerpf(0.72, 1.28, clampf(vel_norm, 0.0, 1.0))
		elif _orugas.playing:
			_orugas.stop()
	if _torreta_sfx.stream != null:
		if giro_torreta > 0.12:
			if not _torreta_sfx.playing:
				_torreta_sfx.play()
			_torreta_sfx.volume_db = lerpf(-28.0, -15.0, clampf(giro_torreta * 0.5, 0.0, 1.0))
			_torreta_sfx.pitch_scale = lerpf(0.88, 1.16, clampf(giro_torreta * 0.45, 0.0, 1.0))
		elif _torreta_sfx.playing:
			_torreta_sfx.stop()

const APOYOS_REALES := {
	"geran_turbina": "geran_turbina_loop",
	"geran_impacto": "geran_impacto_termobarico",
	"a10_brrrt": "a10_brrrt",
	"a10_impactos": "a10_impactos",
	"artilleria_155_disparo": "artilleria_disparo_lejano",
	"artilleria_155_silbido": "artilleria_silbido"
}

func _cargar_apoyo(nombre: String) -> AudioStream:
	var st: AudioStream = _apoyos_sfx.get(nombre)
	if st != null:
		return st
	var real_ogg: String = str(APOYOS_REALES.get(nombre, ""))
	var rutas: Array[String] = []
	if real_ogg != "":
		rutas.append("res://sonido/apoyos/%s.ogg" % real_ogg)
	rutas.append("res://audio/apoyos/%s.wav" % nombre)
	rutas.append("res://audio/apoyos/%s.ogg" % nombre)
	rutas.append("res://sonido/apoyos/%s.ogg" % nombre)
	rutas.append("res://audio/horda/%s.wav" % nombre)
	for ruta: String in rutas:
		if ResourceLoader.exists(ruta):
			st = load(ruta)
			_apoyos_sfx[nombre] = st
			return st
	return null

# Golpes que no pueden perderse: voz propia, que las ametralladoras no les quitan, y un tope a lo que
# los apaga la distancia, en dB.
const FIRMES := {"hellfire_lanzamiento": 5.0, "hellfire_impacto": 5.0, "titan_carga": 9.0, "a10_brrrt": 9.0, "geran_impacto": 9.0}
var _firmes: Array[AudioStreamPlayer] = []
var _turno_firme := 0

func sonar_apoyo(nombre: String, volumen: float = 0.0, tono: float = 1.0) -> void:
	if not activo or _voces.is_empty():
		return
	var st: AudioStream = _cargar_apoyo(nombre)
	if st == null:
		return
	duckear_musica(4.5 if volumen >= 0.0 else 2.5)
	var voz: AudioStreamPlayer
	if FIRMES.has(nombre):
		voz = _firmes[_turno_firme]
		_turno_firme = (_turno_firme + 1) % _firmes.size()
	else:
		voz = _voces[_turno]
		_turno = (_turno + 1) % _voces.size()
	voz.bus = "SFX_Apoyos" if AudioServer.get_bus_index("SFX_Apoyos") >= 0 else "Master"
	voz.stream = st
	voz.volume_db = volumen
	voz.pitch_scale = clampf(tono, 0.4, 2.2)
	voz.play()

# Audio posicional realista con atenuación, filtro paso-bajo por distancia y Doppler vía pitch_scale.
func sonar_apoyo_pos(nombre: String, origen: Vector2, oyente: Vector2, volumen: float = 0.0, tono: float = 1.0, doppler: float = 0.0) -> void:
	var dist_m: float = origen.distance_to(oyente) / 25.6
	var aten_db: float = clampf(dist_m / 22.0, 0.0, float(FIRMES.get(nombre, 18.0)))
	if _lpf_ap != null:
		var corte: float = lerpf(18000.0, 1500.0, clampf(dist_m / 140.0, 0.0, 1.0))
		_lpf_ap.cutoff_hz = minf(_lpf_ap.cutoff_hz, corte)
	var pitch_d: float = clampf(tono * (1.0 + clampf(doppler, -0.25, 0.25)), 0.45, 2.1)
	sonar_apoyo(nombre, volumen - aten_db, pitch_d)

func sonar_vehiculo(nombre: String, origen: Vector2, oyente: Vector2, volumen: float = 0.0, tono: float = 1.0) -> void:
	if not activo or _voces.is_empty():
		return
	var st: AudioStream = _vehiculos_sfx.get(nombre)
	if st == null:
		for ruta: String in ["res://audio/vehiculos/%s.wav" % nombre, "res://audio/vehiculos/%s.ogg" % nombre]:
			if ResourceLoader.exists(ruta):
				st = load(ruta)
				_vehiculos_sfx[nombre] = st
				break
	if st == null:
		return
	var dist_m: float = origen.distance_to(oyente) / 25.6
	var aten_db: float = clampf(dist_m / 18.0, 0.0, 20.0)
	if _lpf_veh != null:
		var corte_v: float = lerpf(16000.0, 1800.0, clampf(dist_m / 110.0, 0.0, 1.0))
		_lpf_veh.cutoff_hz = minf(_lpf_veh.cutoff_hz, corte_v)
	var voz: AudioStreamPlayer
	if nombre == "canon_120":
		# El cañón conserva su eco: las ráfagas no le cortan la cola.
		voz = _mayores[_turno_mayor]
		_turno_mayor = (_turno_mayor + 1) % _mayores.size()
	else:
		voz = _voces[_turno]
		_turno = (_turno + 1) % _voces.size()
	voz.bus = "SFX_Vehiculos" if AudioServer.get_bus_index("SFX_Vehiculos") >= 0 else "Master"
	voz.stream = st
	voz.volume_db = volumen - aten_db
	voz.pitch_scale = clampf(tono, 0.5, 2.0)
	voz.play()

var _enemigos_sfx := {}

func sonar_enemigo(nombre: String, volumen: float = 0.0, tono: float = 1.0) -> void:
	if not activo or _voces.is_empty():
		return
	var st: AudioStream = _enemigos_sfx.get(nombre)
	if st == null:
		var ruta := "res://sonido/enemigos/%s.ogg" % nombre
		if not ResourceLoader.exists(ruta):
			return
		st = load(ruta)
		_enemigos_sfx[nombre] = st
	var voz := _voces[_turno]
	_turno = (_turno + 1) % _voces.size()
	voz.bus = "criaturas" if AudioServer.get_bus_index("criaturas") >= 0 else "Master"
	voz.stream = st
	voz.volume_db = volumen
	voz.pitch_scale = tono
	voz.play()

var _impactos_sfx := {}

# BUG-39: varias tomas por golpe (`_0`, `_1`…), para que dos impactos seguidos no suenen iguales.
func _tomas_impacto(clave: String) -> Array:
	if _impactos_sfx.has(clave):
		return _impactos_sfx[clave]
	var tomas := []
	for i in 4:
		var ruta := "res://audio/impactos/%s_%d.wav" % [clave, i]
		if ResourceLoader.exists(ruta):
			tomas.append(load(ruta))
	if tomas.is_empty() and ResourceLoader.exists("res://audio/impactos/%s.wav" % clave):
		tomas.append(load("res://audio/impactos/%s.wav" % clave))
	_impactos_sfx[clave] = tomas
	return tomas

# El casco propio, oído desde dentro: grave y metálico. `fuerza` de 0 (arañazo) a 1 (penetración).
func sonar_casco(fuerza: float) -> void:
	if not activo or _mayores.is_empty():
		return
	var clave := "imp_casco" if fuerza > 0.3 else "imp_mg_metal"
	var ahora := Time.get_ticks_msec()
	if ahora - int(_ultimo.get(clave + "_propio", -9999)) < (110 if fuerza > 0.3 else 60):
		return
	_ultimo[clave + "_propio"] = ahora
	var tomas := _tomas_impacto(clave)
	if tomas.is_empty():
		return
	var voz := _mayores[_turno_mayor]
	_turno_mayor = (_turno_mayor + 1) % _mayores.size()
	voz.bus = "armas"
	voz.stream = tomas.pick_random()
	voz.volume_db = lerpf(-9.0, 5.0, clampf(fuerza, 0.0, 1.0))
	voz.pitch_scale = randf_range(0.94, 1.04) * lerpf(1.06, 0.92, clampf(fuerza, 0.0, 1.0))
	voz.play()

func sonar_impacto(calibre: String, superficie: String, origen: Vector2, oyente: Vector2, volumen: float = 0.0) -> void:
	if not activo or _voces.is_empty():
		return
	var clave := "imp_artilleria" if calibre == "artilleria" else ("imp_%s_%s" % [calibre, superficie])
	var ahora := Time.get_ticks_msec()
	if ahora - int(_ultimo.get(clave, -9999)) < (45 if calibre in ["mg", "autocanon"] else 70):
		return
	_ultimo[clave] = ahora
	var tomas := _tomas_impacto(clave)
	if tomas.is_empty():
		return
	var st: AudioStream = tomas.pick_random()
	var dist_m: float = origen.distance_to(oyente) / 25.6
	var aten_db: float = clampf(dist_m / 20.0, 0.0, 18.0)
	if _lpf_veh != null:
		var corte_i: float = lerpf(16000.0, 1600.0, clampf(dist_m / 115.0, 0.0, 1.0))
		_lpf_veh.cutoff_hz = minf(_lpf_veh.cutoff_hz, corte_i)
	var voz := _voces[_turno]
	_turno = (_turno + 1) % _voces.size()
	voz.bus = "SFX_Vehiculos" if AudioServer.get_bus_index("SFX_Vehiculos") >= 0 else "armas"
	voz.stream = st
	voz.volume_db = volumen - aten_db
	voz.pitch_scale = randf_range(0.92, 1.08)
	voz.play()

# --- Voz de GEM-1 ---

# Familias de avisos con toma grabada, y las que esperan la suya: si falta el archivo solo suena el
# chasquido de la radio, nunca una voz inventada.
const GEM1_TOMAS := {
	"aereo": ["anti_aereo_01", "anti_aereo_02", "anti_aereo_03"],
	"pesado": ["anti_pesado_01", "anti_pesado_02", "anti_pesado_03"],
	"hiper": ["anti_hiper_01", "anti_hiper_02"],
	"nuke": ["anti_nuke_01", "anti_nuke_02"],
	"3": ["anti_3"], "2": ["anti_2"], "1": ["anti_1"],
	"tactico_uav": ["anti_tactico_uav"], "caza_superioridad": ["anti_caza_superioridad"],
	"municion_baja": ["anti_municion_baja"], "dano_critico": ["anti_dano_critico"],
	"servicio_listo": ["anti_servicio_listo"], "fuera_rango": ["anti_fuera_rango"],
	"bajas_confirmadas": ["anti_bajas_confirmadas"]}
# Lo que dice cada clip, al pie de la letra (transcrito de las tomas de IA_MILITAR). Los siete últimos
# aún no están grabados: su texto es el del guion oficial (Killstreaks v2.5, 1.3).
const GEM1_GUION := {
	"anti_aereo_01": "Coordenadas enviadas. Apoyo aéreo entrando. Mantén la posición.",
	"anti_aereo_02": "Te cubro. Pájaros en camino. Prepárate para el espectáculo.",
	"anti_aereo_03": "Apoyo aéreo en ruta. Vamos a cobrarles cada metro que nos quitaron.",
	"anti_pesado_01": "Fuego pesado confirmado. Aléjate de la marca. Esto va a doler.",
	"anti_pesado_02": "Bombardeo en camino. Vamos a barrer ese sector.",
	"anti_pesado_03": "Lluvia de acero en camino. Que La Horda pruebe lo que es artillería de verdad.",
	"anti_hiper_01": "Hipersónico en vuelo. Parpadea y te lo pierdes.",
	"anti_hiper_02": "Hipersónico lanzado. A ver si su escudo aguanta esto.",
	"anti_nuke_01": "¡Autorización nuclear confirmada! ¡Sácanos de aquí, ya!",
	"anti_nuke_02": "Nuclear en camino. Que paguen por todo lo que destruyeron. ¡Muévete!",
	"anti_3": "Tres.", "anti_2": "Dos.", "anti_1": "Uno.",
	"anti_tactico_uav": "UAV en estación, comandante. Transmitiendo telemetría y marcas en mapa.",
	"anti_caza_superioridad": "Cazas en vector de ataque. Limpiando hostiles del espacio aéreo.",
	"anti_municion_baja": "Reserva de munición crítica, piloto. Busca la línea de reabastecimiento.",
	"anti_dano_critico": "Daño severo en chasis. Sal de la línea de fuego o no lo contamos.",
	"anti_servicio_listo": "Apoyo táctico disponible, comandante. Marca coordenadas.",
	"anti_fuera_rango": "Coordenadas inválidas. Fuera del alcance del vector.",
	"anti_bajas_confirmadas": "Impacto confirmado. Bajas en sector."}
# Lo que se aparta 6 dB mientras ella habla.
const BAJAN: Array[String] = ["armas", "motores", "criaturas", "SFX_Vehiculos", "SFX_Apoyos"]
const GEM1_DUCK := -6.0
# Lo que dura el chasquido que abre la transmisión; la voz entra justo después.
const GEM1_CHASQUIDO := 0.08
# BUG-33: por defecto solo habla la Fase 1 (despliegue). La cuenta 3-2-1 queda en subtítulos.
const GEM1_CUENTA_HABLADA := false
var _atenua: Array[AudioEffectAmplify] = []
var _gem1_abre := 0.0
var _gem1_voz: AudioStreamPlayer
var _gem1_fx: AudioStreamPlayer
var _gem1_habla := 0.0
var _duck_gem1 := 0.0

func _gem1_chirrido(cual: String) -> void:
	_gem1_fx.stream = load("res://audio/anti/radio_%s.wav" % cual)
	_gem1_fx.play()

# Hay transmisión abierta, con sus chasquidos.
func gem1_en_el_aire() -> bool:
	return _gem1_abre > 0.0 or _gem1_voz.playing

# Segundos que le quedan a la frase.
func gem1_resta() -> float:
	return maxf(0.0, _gem1_habla)

func gem1_chasquea() -> bool:
	return _gem1_fx.playing

# `cabe`: segundos libres antes de la cuenta regresiva. Entre las tomas que caben elige al azar; si no
# cabe ninguna, la más corta. Los números de la cuenta nunca pisan una frase: esperan o callan.
# Devuelve el subtítulo de lo que suena; si el clip aún no existe, el del guion; "" si calla.
func gem1_voz(familia: String, cabe: float = INF, manda: bool = false) -> String:
	var cuenta := familia in ["3", "2", "1"]
	if cuenta and not GEM1_CUENTA_HABLADA:
		return "" if _gem1_habla > 0.0 else str(GEM1_GUION["anti_" + familia])
	if cuenta and _gem1_habla > 0.4:
		_gem1_chirrido("tic")
		return ""
	if not cuenta and _gem1_habla > 0.0 and not manda:
		return ""
	var tomas: Array[AudioStream] = []
	var clips := {}
	for nombre: String in GEM1_TOMAS.get(familia, []):
		for ext: String in ["ogg", "wav"]:
			var ruta := "res://audio/anti/%s.%s" % [nombre, ext]
			if ResourceLoader.exists(ruta):
				tomas.append(load(ruta))
				clips[tomas[-1]] = nombre
				break
	if tomas.is_empty():
		if familia == "bajas_confirmadas":
			return ""
		_gem1_chirrido("tic")
		return str(GEM1_GUION.get(str((GEM1_TOMAS.get(familia, [""]) as Array)[0]), ""))
	var caben := tomas.filter(func(s: AudioStream) -> bool: return s.get_length() <= cabe)
	tomas.sort_custom(func(a: AudioStream, b: AudioStream) -> bool: return a.get_length() < b.get_length())
	var toma: AudioStream = caben.pick_random() if not caben.is_empty() else tomas[0]
	_gem1_chirrido("tic" if cuenta else "abre")
	_gem1_voz.stream = toma
	_gem1_voz.stop()
	_gem1_abre = GEM1_CHASQUIDO
	_gem1_habla = GEM1_CHASQUIDO + toma.get_length()
	return str(GEM1_GUION[clips[toma]])
