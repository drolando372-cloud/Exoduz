# Cortometraje de apertura documental «El Diagnóstico» (Bloque 5 · Canon v1.4).
# 9 láminas JPG animadas con Ken Burns + 8 clips de voz (bus Voces y bus Radio HF) + ducking musical.
extends CanvasLayer

signal terminada

const LAMINAS := [
	{"img": "res://intro/intro_01_selva.jpg", "voz": "res://sonido/voces_intro/intro_01_kern.ogg", "bus": "Voces", "extra": 0.8, "z0": 1.00, "z1": 1.08, "pan": Vector2.ZERO, "etiqueta": "[ARCHIVO · DRA. E. KERN]", "sub": "«Durante décadas apuntamos antenas al espacio buscando vida. Nunca nos preguntamos qué veían ellos cuando miraban hacia abajo.»"},
	{"img": "res://intro/intro_02_plaga.jpg", "voz": "res://sonido/voces_intro/intro_02_kern.ogg", "bus": "Voces", "extra": 0.8, "z0": 1.06, "z1": 1.06, "pan": Vector2(-24.0, 24.0), "etiqueta": "[ARCHIVO · DRA. E. KERN]", "sub": "«No vieron civilizaciones ni fronteras. Vieron concreto, humo... una plaga asfixiando el último ecosistema vivo que quedaba.»"},
	{"img": "res://intro/intro_03a_anillo_intacto.jpg", "voz": "res://sonido/voces_intro/intro_03a_control.ogg", "bus": "Radio", "extra": 0.5, "z0": 1.08, "z1": 1.00, "pan": Vector2.ZERO, "etiqueta": "[14-11-2031 · ÓRBITA BAJA · ANILLO]", "sub": "«Estación Anillo, confirmamos calibración en tres, dos... espera. El receptor ya marcó once segundos.»"},
	{"img": "res://intro/intro_03b_anillo_abierto.jpg", "voz": "res://sonido/voces_intro/intro_03b_operador.ogg", "bus": "Radio", "extra": 0.7, "z0": 1.00, "z1": 1.12, "pan": Vector2.ZERO, "sacude": 0.25, "etiqueta": "[14-11-2031 · ÓRBITA BAJA · ANILLO]", "sub": "«¿Qué? Si todavía no— ¡Perdimos telemetría! ¡Algo está saliendo por el centro—!»"},
	{"img": "res://intro/intro_04a_radar.jpg", "voz": "res://sonido/voces_intro/intro_04a_radar.ogg", "bus": "Radio", "extra": 0.6, "z0": 1.00, "z1": 1.06, "pan": Vector2.ZERO, "alarma": true, "etiqueta": "[RED SATELITAL: SIN SEÑAL]", "sub": "«¡Se cayeron todos los satélites! ¡Perdimos enlace orbital!»"},
	{"img": "res://intro/intro_04b_asia.jpg", "voz": "", "bus": "Voces", "extra": 3.0, "z0": 1.02, "z1": 1.07, "pan": Vector2.ZERO, "etiqueta": "[ASIA · AMANECER]", "sub": ""},
	{"img": "res://intro/intro_04c_andes.jpg", "voz": "res://sonido/voces_intro/intro_04c_andes.ogg", "bus": "Voces", "extra": 0.4, "z0": 1.00, "z1": 1.10, "pan": Vector2.ZERO, "sacude": 0.20, "etiqueta": "[BOGOTÁ · ANDES]", "sub": "«¡Mire el cielo! ¡Están pasando por encima de las montañas, van directo a la ciudad!»"},
	{"img": "res://intro/intro_04d_mojave.jpg", "voz": "res://sonido/voces_intro/intro_04d_mojave.ogg", "bus": "Radio", "extra": 0.4, "z0": 1.00, "z1": 1.09, "pan": Vector2.ZERO, "etiqueta": "[DESIERTO DE MOJAVE]", "sub": "«¡Se cayeron todos los satélites! ¡Múltiples impactos entrando sobre el sector norte!»"},
	{"img": "res://intro/intro_05_fort_irwin.jpg", "voz": "res://sonido/voces_intro/intro_05_mori.ogg", "bus": "Voces", "extra": 1.0, "z0": 1.00, "z1": 1.16, "pan": Vector2.ZERO, "etiqueta": "[FORT IRWIN · 14-11-2031]", "sub": "«14 de noviembre de 2031. El cielo dejó de ser nuestro. Lo único que quedaba era aguantar... hasta que amanezca.»"}
]

var _omitida := false
var _fondo: ColorRect
var _imagen: TextureRect
var _alarma_rect: ColorRect
var _etiqueta: Label
var _subtitulo: Label
var _musica: AudioStreamPlayer
var _voz: AudioStreamPlayer
var _tween_mus: Tween

func _ready() -> void:
	layer = 40
	_asegurar_buses()
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(raiz)

	_fondo = ColorRect.new()
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo.color = Color(0.02, 0.02, 0.025, 1.0)
	raiz.add_child(_fondo)

	_imagen = TextureRect.new()
	_imagen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	raiz.add_child(_imagen)

	_alarma_rect = ColorRect.new()
	_alarma_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_alarma_rect.color = Color(0.75, 0.08, 0.06, 0.0)
	_alarma_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_alarma_rect)

	var banda_sup := ColorRect.new()
	banda_sup.set_anchors_preset(Control.PRESET_TOP_WIDE)
	banda_sup.offset_bottom = 64.0
	banda_sup.color = Color(0.0, 0.0, 0.0, 0.55)
	banda_sup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(banda_sup)

	_etiqueta = Label.new()
	_etiqueta.position = Vector2(28.0, 18.0)
	_etiqueta.add_theme_font_size_override("font_size", 18)
	_etiqueta.add_theme_color_override("font_color", Color(0.85, 0.61, 0.22, 0.95))
	raiz.add_child(_etiqueta)

	var btn := Button.new()
	btn.text = "OMITIR ▸"
	btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	btn.offset_left = -148.0
	btn.offset_top = 14.0
	btn.offset_right = -20.0
	btn.offset_bottom = 50.0
	btn.pressed.connect(_omitir)
	raiz.add_child(btn)

	var banda_inf := ColorRect.new()
	banda_inf.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	banda_inf.offset_top = -96.0
	banda_inf.color = Color(0.0, 0.0, 0.0, 0.65)
	banda_inf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(banda_inf)

	_subtitulo = Label.new()
	_subtitulo.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_subtitulo.offset_left = 48.0
	_subtitulo.offset_right = -48.0
	_subtitulo.offset_top = -86.0
	_subtitulo.offset_bottom = -14.0
	_subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitulo.add_theme_font_size_override("font_size", 20)
	_subtitulo.add_theme_color_override("font_color", Color(0.93, 0.90, 0.83, 0.98))
	banda_inf.visible = false
	_subtitulo.visible = false
	raiz.add_child(_subtitulo)

	_musica = AudioStreamPlayer.new()
	_musica.bus = "Musica" if AudioServer.get_bus_index("Musica") >= 0 else "Master"
	if ResourceLoader.exists("res://sonido/musica_intro.ogg"):
		_musica.stream = load("res://sonido/musica_intro.ogg")
	_musica.volume_db = -7.0
	add_child(_musica)

	_voz = AudioStreamPlayer.new()
	_voz.volume_db = 4.0
	add_child(_voz)

	_reproducir()

func _asegurar_buses() -> void:
	if AudioServer.get_bus_index("Musica") < 0:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "Musica")
	if AudioServer.get_bus_index("Voces") < 0:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "Voces")
	if AudioServer.get_bus_index("Radio") < 0:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "Radio")
		var filtro := AudioEffectBandPassFilter.new()
		filtro.cutoff_hz = 1400.0
		filtro.resonance = 0.65
		AudioServer.add_bus_effect(idx, filtro)
		var dist := AudioEffectDistortion.new()
		dist.mode = AudioEffectDistortion.MODE_OVERDRIVE
		dist.drive = 0.18
		AudioServer.add_bus_effect(idx, dist)

func _duck(bajar: bool) -> void:
	if _musica == null or not is_instance_valid(_musica):
		return
	if _tween_mus != null and _tween_mus.is_running():
		_tween_mus.kill()
	_tween_mus = create_tween()
	_tween_mus.tween_property(_musica, "volume_db", -14.0 if bajar else -4.0, 0.35)

func _reproducir() -> void:
	if _musica.stream != null:
		_musica.play()
	for paso: Dictionary in LAMINAS:
		if _omitida:
			break
		if ResourceLoader.exists(paso.img):
			_imagen.texture = load(paso.img)
		_etiqueta.text = str(paso.etiqueta)
		_subtitulo.text = str(paso.sub)
		_imagen.pivot_offset = _imagen.size * 0.5
		_imagen.scale = Vector2.ONE * float(paso.z0)
		var pan: Vector2 = paso.pan
		_imagen.position = Vector2(pan.x, 0.0)

		var dura := float(paso.extra)
		var ruta_voz := str(paso.voz)
		if not ruta_voz.is_empty() and ResourceLoader.exists(ruta_voz):
			var st: AudioStream = load(ruta_voz)
			_voz.bus = str(paso.bus) if AudioServer.get_bus_index(str(paso.bus)) >= 0 else "Master"
			_voz.stream = st
			_voz.play()
			_duck(true)
			dura = maxf(1.2, st.get_length()) + float(paso.extra)
		else:
			_duck(false)

		var t := 0.0
		var sacude := float(paso.get("sacude", 0.0))
		var alarma := bool(paso.get("alarma", false))
		while t < dura and not _omitida:
			var dt := get_process_delta_time()
			t += dt
			var k := clampf(t / maxf(dura, 0.01), 0.0, 1.0)
			_imagen.pivot_offset = _imagen.size * 0.5
			_imagen.scale = Vector2.ONE * lerpf(float(paso.z0), float(paso.z1), k)
			var base_x := lerpf(pan.x, pan.y, k)
			if t < sacude:
				_imagen.position = Vector2(base_x + randf_range(-8.0, 8.0), randf_range(-6.0, 6.0))
			else:
				_imagen.position = Vector2(base_x, 0.0)
			_alarma_rect.color.a = (0.14 + 0.12 * sin(t * 7.5)) if alarma else 0.0
			await get_tree().process_frame
		_voz.stop()
	_cerrar()

func _omitir() -> void:
	_omitida = true

func _cerrar() -> void:
	if _voz != null and is_instance_valid(_voz):
		_voz.stop()
	if _musica != null and is_instance_valid(_musica):
		_musica.stop()
	terminada.emit()
	queue_free()
