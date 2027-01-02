# Un vehículo de la escuadra: casco con orugas y torreta independiente.
extends Node2D

# Unidades del mundo por punto del dibujo.
var LARGO := 0.31
# Escala de la torreta respecto al casco: las piezas más viejas se dibujaron un poco mayores.
var _torre := 0.9
var v: Dictionary
var maxima := 1.0
var integridad := 1.0
var marcha := 0.0
var rumbo := 0.0
var torre := 0.0
var recarga := 0.0
# OBS-04: disparos del arma principal que quedan; -1, sin límite.
var municion := -1
var municion_max := -1
var culatazo := 0.0
var giro_torre := 0.0
var impulso := Vector2.ZERO
var cabeceo := 0.0
var _balanceo := 0.0
var radio := 50.0
var reversa := false
var emblema := false
var _falta := 0.0
var _ultimo := Vector2.ZERO
var rodado := 0.0
var giro_oruga := 0.0
var cinta := 0
var recarga_mg := 0.0
var _casco: Texture2D
var _torreta: Texture2D
# Tira de eslabones que corre por debajo del casco; las ruedas no llevan.
var _oruga: Texture2D
# Piezas mejoradas que se ven montadas: cañón, escape, placas y foco.
var faros := true
# De 0, todo apagado, a 1. Sin motor no hay corriente: se apagan faros y reflector.
var corriente := 1.0
# De este vehículo al punto donde caerá su proyectil.
var punteria := Vector2(420.0, 0.0)
# Daño recibido por cada lado del casco: frente, derecha, atrás e izquierda.
var lados := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
# Cuánto se le oye, de 0 a 100.
var ruido := 0.0
var ametralla := 0.0
var mordida := 0.0
var ronroneo := 0.0
var ultima_huella := Vector2.ZERO
# Quien lo conduce cuando no eres tú.
var escolta: RefCounted
# Un aliado que se queda atrás corre algo más de lo que da su motor.
var prisa := 1.0
# Un trecho largo no se hace en reversa: da la vuelta aunque tarde.
var de_frente := false
# Sin integridad queda parado; `auxilio` va de 0 a 1 mientras otro lo pone en marcha.
var caido := false
var auxilio := 0.0
# Distancia despejada en cada dirección: hasta dónde ve y alumbra.
var libre := PackedFloat32Array()
# Lo que pesan los que lleva encima: 0 nada, 1 no se mueve.
var lastre := 0.0
# Cuánta horda tiene metida bajo las orugas, de 0 a 1, y cuánto lo frena eso como mucho.
var apreton := 0.0
const APRIETO := {"abrams": 0.08, "pesado": 0.12, "medio": 0.18, "cazacarros": 0.18, "artilleria": 0.24, "ligero": 0.25}
# Tras estallar queda el casco abierto y negro.
var deshecho := false
var _montadas: Array = [null, null, null, null]
# Dónde están las lámparas sobre el dibujo del casco, medidas desde su centro. Las dos
# primeras de delante son las que alumbran.
var lamparas := PackedVector2Array()
var pilotos := PackedVector2Array()
# Borde de cada oruga: izquierda (negativo) y derecha.
var _bordes := PackedFloat32Array()
var _costados := PackedFloat32Array()
# En el taller: la pieza que se está probando lleva el contorno rojo.
var marcada := -1

# Con otra pintura. Mientras se hornea sigue con la que trae.
func vestir(camuflaje: String) -> void:
	v["pinta"] = camuflaje
	_casco = Datos.arte(v.casco)
	_torreta = Datos.arte(v.torreta)
	var casco_: Texture2D = Camuflajes.pintar(v.casco, camuflaje, LARGO, 0.0, func(t: Texture2D) -> void:
		if v.get("pinta", "") == camuflaje:
			_casco = t
			queue_redraw())
	var torreta_: Texture2D = Camuflajes.pintar(v.torreta, camuflaje, LARGO * _torre, 170.0, func(t: Texture2D) -> void:
		if v.get("pinta", "") == camuflaje:
			_torreta = t
			queue_redraw())
	if casco_ != null:
		_casco = casco_
	if torreta_ != null:
		_torreta = torreta_
	queue_redraw()

func preparar(datos: Dictionary) -> void:
	v = datos
	LARGO = float(v.get("escala", 0.31))
	_torre = float(v.get("torre_escala", 0.9))
	maxima = float(v.integridad)
	integridad = maxima
	cinta = int(v.mg_cinta)
	_casco = Datos.arte(v.casco)
	_oruga = Datos.arte(v.oruga) if v.has("oruga") else null
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var medio := _casco.get_size() * 0.5
	lamparas.clear()
	pilotos.clear()
	_bordes.clear()
	for p: Array in v.faros:
		lamparas.append((Vector2(p[0], p[1]) - medio) * LARGO)
	for p: Array in v.pilotos:
		pilotos.append((Vector2(p[0], p[1]) - medio) * LARGO)
	for y: float in v.get("orugas", []):
		_bordes.append((y - medio.y) * LARGO)
	# Los de ruedas no tienen orugas, pero sí costados donde soldar placas.
	_costados = _bordes.duplicate()
	for y: float in v.get("costados", []):
		_costados.append(y * LARGO)
	_torreta = Datos.arte(v.torreta)
	vestir(str(v.get("pinta", "")))
	for i in 4:
		var nivel := int(v.piezas[i]) if v.has("piezas") else 0
		var dibujo := "%s_%s_%d" % [v.sello, ["canon", "escape", "placa", "foco"][i], nivel]
		_montadas[i] = Datos.arte(dibujo) if nivel > 0 and ResourceLoader.exists("res://arte/%s.png" % dibujo) else null

func frente() -> Vector2:
	return Vector2.from_angle(rumbo)

func mira() -> Vector2:
	return Vector2.from_angle(torre)

func anillo() -> Vector2:
	return position + (Vector2(v.anillo[0], v.anillo[1]) * LARGO).rotated(rumbo)

func boca() -> Vector2:
	return anillo() + mira() * float(v.boca) * LARGO * _torre

# La marcha se elige al empujar la palanca, no mientras la giras: dar la vuelta con el
# pulgar hace que el casco lo siga la vuelta entera, y solo entra la reversa si la palanca
# pasa por el centro hacia atrás.
func _embragar(mando: Vector2) -> void:
	var salto := _ultimo.angle_to(mando) if _ultimo != Vector2.ZERO else PI
	_ultimo = mando
	var atras := absf(angle_difference(rumbo, mando.angle()))
	if mando.length() < 0.36 or absf(salto) > 1.3:
		reversa = not de_frente and atras > (1.75 if reversa else 2.0)
		_falta = angle_difference(rumbo + (PI if reversa else 0.0), mando.angle())
		return
	if reversa and (atras < 0.6 or de_frente):
		reversa = false
	var corta := angle_difference(rumbo + (PI if reversa else 0.0), mando.angle())
	# Lo que falta por girar conserva su sentido aunque pase de media vuelta.
	_falta = corta + TAU * roundf((_falta + salto - corta) / TAU)
	# Un aliado no gira con el pulgar: va siempre por el lado corto.
	if absf(_falta) > (5.2 if escolta == null or self == escolta.op.tanque else 3.5):
		_falta = corta

# Conducción con masa: el motor tarda en empujar, el giro toma impulso y el casco
# frena antes de una curva cerrada. Empujar hacia atrás engrana la reversa.
func conducir(delta: float, mando: Vector2, punteria: Vector2) -> Vector2:
	recarga = maxf(0.0, recarga - delta)
	culatazo = lerpf(culatazo, 0.0, minf(1.0, 7.0 * delta))
	apreton = move_toward(apreton, 0.0, 0.9 * delta)
	var tope := float(v.velocidad) * prisa * (1.0 - lastre) * (1.0 - apreton * float(APRIETO.get(v.id, APRIETO.get(v.get("clase", "medio"), 0.18))))
	var rapidez := clampf(absf(marcha) / maxf(tope, 1.0), 0.0, 1.0)
	var antes := marcha
	var deseada := 0.0
	var viraje := 0.0
	if mando != Vector2.ZERO:
		_embragar(mando)
		var tope_giro := float(v.giro) * lerpf(1.0, 0.78, rapidez) * (1.0 - 0.72 * lastre)
		viraje = clampf(_falta * 3.6, -tope_giro, tope_giro)
		# Con el rumbo muy cruzado pivota en el sitio; después arranca sin dejar de girar.
		deseada = tope * mando.length() * smoothstep(1.75, 0.45, absf(_falta))
		if reversa:
			deseada *= -0.6
	else:
		_ultimo = Vector2.ZERO
	giro_oruga = move_toward(giro_oruga, viraje, float(v.inercia_giro) * delta)
	rumbo = wrapf(rumbo + giro_oruga * delta, -PI, PI)
	_falta -= giro_oruga * delta
	if deseada != 0.0 and (marcha == 0.0 or signf(deseada) == signf(marcha)) and absf(deseada) > absf(marcha):
		marcha = move_toward(marcha, deseada, float(v.aceleracion) * prisa * (1.3 - 0.85 * rapidez) * delta)
	else:
		marcha = move_toward(marcha, deseada, float(v.freno) * (1.0 if deseada != 0.0 else 0.62) * delta)
	rodado += marcha * delta
	_rebote += (-hundido * 420.0 - _rebote * 11.0) * delta
	hundido = clampf(hundido + _rebote * delta, -0.5, 1.0)
	# El casco cabecea con los cambios de velocidad.
	var tiron := clampf((marcha - antes) / maxf(delta, 0.001) / 260.0, -1.0, 1.0)
	_balanceo += (-tiron * 55.0 - cabeceo * 90.0 - _balanceo * 9.0) * delta
	cabeceo = clampf(cabeceo + _balanceo * delta, -1.0, 1.0)
	# Las orugas agarran, pero 30 toneladas derrapan un poco al girar.
	impulso = impulso.lerp(frente() * marcha, 1.0 - exp(-6.5 * delta))
	var hacia := punteria.angle()
	if v.has("arco"):
		# El obús solo gira un arco: parado, el casco entero ayuda a encararlo.
		var fuera := angle_difference(rumbo, hacia)
		if mando == Vector2.ZERO and absf(fuera) > float(v.arco) * 0.8:
			giro_oruga = move_toward(giro_oruga, signf(fuera) * float(v.giro) * 0.7, float(v.inercia_giro) * 2.0 * delta)
			torre = wrapf(torre + giro_oruga * delta, -PI, PI)
		hacia = rumbo + clampf(fuera, -float(v.arco), float(v.arco))
	var falta := angle_difference(torre, hacia)
	var tope_torre := float(v.giro_torreta)
	giro_torre = move_toward(giro_torre, clampf(falta * 7.0, -tope_torre, tope_torre), tope_torre * 5.0 * delta)
	torre = wrapf(torre + giro_torre * delta, -PI, PI)
	queue_redraw()
	return position + impulso * delta

# Medio largo y medio ancho del casco, para chocar con él.
func casco() -> Vector2:
	return Vector2(_casco.get_width() * 0.5, _casco.get_height() * 0.5) * LARGO * 0.94

# Algo muy pesado le cae encima: la suspensión se hunde y rebota.
var hundido := 0.0
var _rebote := 0.0
func aplastar(cuanto: float) -> void:
	_rebote += 17.0 * cuanto

# Un tumbo: la masa se levanta y vuelve a caer.
func sacudir(cuanto: float) -> void:
	_balanceo += 9.0 * cuanto * (1.0 if marcha >= 0.0 else -1.0)

func revoluciones() -> float:
	var r := clampf(absf(marcha) / float(v.velocidad), 0.0, 1.0)
	if r < 0.03:
		return clampf(absf(giro_oruga) / float(v.giro) * 0.45, 0.0, 0.45)
	# Cuatro marchas: el tono sube y cae en cada cambio.
	var marchas := minf(r * 4.0, 3.99)
	return clampf(0.22 + 0.42 * (marchas - floorf(marchas)) + 0.11 * floorf(marchas), 0.0, 1.0)

func alineada(punteria: Vector2, margen: float) -> bool:
	return absf(angle_difference(torre, punteria.angle())) < margen

func disparado() -> void:
	recarga = float(v.recarga)
	culatazo = 1.0
	_balanceo -= mira().dot(frente()) * float(v.retroceso) * 0.45
	marcha -= mira().dot(frente()) * float(v.retroceso) * 2.4

func _pieza(textura: Texture2D, donde: Vector2, giro: float, pivote: Vector2, escala: float, color: Color) -> void:
	draw_set_transform(donde, giro, Vector2.ONE * escala)
	draw_texture(textura, -textura.get_size() * 0.5 - pivote, color)

func _montar(cual: int, dibujo: Texture2D, r: Rect2, claro: float) -> void:
	if cual == marcada:
		for i in 12:
			draw_texture_rect(dibujo, Rect2(r.position + Vector2.from_angle(i * TAU / 12.0) * 1.3, r.size), false, Color(10.0, 0.5, 0.3))
	draw_texture_rect(dibujo, r, false, Color(claro, claro, claro))

# Los eslabones corren con la marcha y con el giro; el casco tapa casi todo y asoma el canto.
func _orugas() -> void:
	if _oruga == null or _casco == null:
		return
	draw_set_transform(Vector2.ZERO, rumbo, Vector2.ONE)
	var largo := _casco.get_width() * 0.86 * LARGO
	var ancho := clampf(_casco.get_height() * 0.14 * LARGO, 8.0, 22.0)
	var k := _oruga.get_height() / maxf(ancho, 1.0)
	for borde in _bordes:
		var lado := signf(borde)
		var corrida := rodado - lado * giro_oruga * 3.0
		var fuera := borde + lado * 2.5 * LARGO
		draw_texture_rect_region(_oruga, Rect2(-largo * 0.5, minf(fuera, fuera - lado * ancho), largo, ancho), Rect2(fposmod(-corrida * k, _oruga.get_width()), 0.0, largo * k, _oruga.get_height()), Color(0.72, 0.70, 0.68))

func _draw() -> void:
	if deshecho:
		_pieza(_casco, Vector2(4, 6), rumbo, Vector2.ZERO, LARGO, Color(0, 0, 0, 0.6))
		_pieza(_casco, Vector2.ZERO, rumbo, Vector2.ZERO, LARGO, Color(0.17, 0.15, 0.14))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	Trazo.sombra_sol(self, _casco, Vector2.ZERO, rumbo, _casco.get_size() * LARGO, 44.0)
	var sombra := Color(0, 0, 0, 0.5)
	var eje := (Vector2(v.anillo[0], v.anillo[1]) * LARGO).rotated(rumbo)
	var pivote := Vector2(v.pivote[0], v.pivote[1])
	var talla := LARGO * (1.0 - 0.07 * hundido)
	var retroceso := -mira() * culatazo * float(v.retroceso) * 0.55
	var mece := frente() * cabeceo * 5.0
	_pieza(_casco, Vector2(5, 7) - mece * 0.7, rumbo, Vector2.ZERO, LARGO, sombra)
	_orugas()
	_pieza(_casco, retroceso * 0.25 + mece * 0.4, rumbo, Vector2.ZERO, talla, Color.WHITE)
	draw_set_transform(retroceso * 0.25 + mece * 0.4, rumbo, Vector2.ONE)
	if _montadas[1] != null:
		var humo: Texture2D = _montadas[1]
		var sale: Array = v.get("escape", [-52.0, 34.0])
		var lado := float(sale[1]) * humo.get_height() / humo.get_width()
		_montar(1, humo, Rect2(sale[0], -lado * 0.5, -float(sale[1]), lado), 0.9)
	if _montadas[2] != null:
		for borde in _costados:
			_montar(2, _montadas[2], Rect2(-60.0, borde - 6.0, 118.0, 12.0 * signf(borde)), 0.92)
	if _montadas[3] != null:
		var foco: Texture2D = _montadas[3]
		_montar(3, foco, Rect2(float(v.get("foco", 54.0)), -28.0, 18.0, 18.0 * foco.get_height() / foco.get_width()), 1.0)
	# Faros delante, pilotos rojos detrás: el frente se reconoce de un vistazo.
	if faros and corriente > 0.4:
		for p in lamparas:
			Trazo.halo(self, p + Vector2(3.0, 0.0), 13.0, Color(1.0, 0.86, 0.60, 0.85))
			Trazo.disco(self, p, 2.5, Color(1.0, 0.95, 0.82))
		for p in pilotos:
			Trazo.halo(self, p, 6.0, Color(1.0, 0.95, 0.85, 0.6) if reversa else Color(1.0, 0.12, 0.06, 0.6))
			Trazo.disco(self, p, 1.6, Color(1.0, 0.95, 0.85) if reversa else Color(1.0, 0.22, 0.12))
	eje += mece
	Trazo.sombra_sol(self, _torreta, eje + retroceso, torre, _torreta.get_size() * LARGO * _torre, 26.0, Vector2(0.5, 0.5) + pivote / _torreta.get_size())
	_pieza(_torreta, eje + retroceso + Vector2(5, 6), torre, pivote, LARGO * _torre, sombra)
	_pieza(_torreta, eje + retroceso, torre, pivote, talla * _torre, Color.WHITE)
	if emblema:
		# El de los cinco de Ruiz, ganado hoja por hoja.
		draw_set_transform(eje + retroceso, torre, Vector2.ONE)
		draw_texture_rect(preload("res://arte/libreta/emblema.png"), Rect2(-36.0, -9.0, 18.0, 18.0), false, Color(0.9, 0.9, 0.88))
	if _montadas[0] != null:
		var tubo: Texture2D = _montadas[0]
		var fin := float(v.boca) * LARGO * _torre * (1.03 if int(v.piezas[0]) == 1 else 1.10)
		var largo := fin - 44.0
		draw_set_transform(eje + retroceso, torre, Vector2.ONE)
		_montar(0, tubo, Rect2(44.0, -largo * 0.5 * tubo.get_height() / tubo.get_width(), largo, largo * tubo.get_height() / tubo.get_width()), 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
