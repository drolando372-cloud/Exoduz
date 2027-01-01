# El laboratorio de pruebas: estrés hasta 5000 enemigos, 6 grietas por tamaño,
# taller siempre disponible para probar el cable de remolque y jefe real El Cerco.
# Mantiene las constantes/helpers base usados por irwin_prologo.gd.
extends "res://scripts/operacion/mision.gd"

const NORTE := -PI / 2.0
const PUESTOS := [1930, 1980, 2030, 2130, 2180]
const BLINDADOS := [1955, 2005, 2055, 2105, 2155]
const PELOTONES := [1942, 1992, 2018, 2068, 2092, 2142]
# Posiciones ampliadas solo para el laboratorio (hasta 8 tanques, 8 blindados, 8 pelotones).
const PUESTOS_LAB := [1880, 1930, 1980, 2030, 2080, 2130, 2180, 2230]
const BLINDADOS_LAB := [1895, 1945, 1995, 2045, 2095, 2145, 2195, 2245]
const PELOTONES_LAB := [1908, 1942, 1992, 2018, 2068, 2092, 2142, 2186]
# 6 ranuras de grieta repartidas por el campo de tiro norte.
const PUNTOS_GRIETA := [
	Vector2(1972, 376),
	Vector2(2012, 370),
	Vector2(2052, 365),
	Vector2(2092, 365),
	Vector2(2132, 370),
	Vector2(2172, 376)]
# Posición dedicada del taller de pruebas (siempre presente para validar remolque y curación).
const TALLER_LAB := Vector2(2040, 449)
# Perfiles de grieta por tamaño: pequeña (Rastreadores), mediana (mixta extensible), grande (horda + jefe).
const TIERS := {
	"pequena": {"ancho": 360.0, "vida": 1400.0, "factor": 1.0, "caudillos": 0, "etiqueta": "PEQUEÑA"},
	"mediana": {"ancho": 520.0, "vida": 3200.0, "factor": 1.4, "caudillos": 2, "etiqueta": "MEDIANA"},
	"grande": {"ancho": 960.0, "vida": 5600.0, "factor": 2.2, "caudillos": 4, "etiqueta": "GRANDE"}}
const REAPERTURAS := [-1.0, 12.0, 25.0, 45.0]
const INTERVALOS := [3.0, 6.0, 12.0, 20.0]
# Autos cruzados en el camino a la línea y árboles sueltos alrededor.
const AUTOS := [["coche_0", 2081, 437, 0.3], ["coche_3", 2074, 419, 1.4], ["coche_5", 2088, 425, -0.5], ["coche_2", 2006, 453.4, 0.2], ["coche_7", 2098, 446, 0.9], ["coche_4", 2020, 456.6, 3.0], ["coche_1", 2104, 428, 1.8], ["coche_6", 2016, 438, -0.8], ["coche_0", 2146, 436, 2.8], ["coche_2", 1975, 436, 0.6], ["coche_4", 2172, 437, 1.2]]
# Árboles por debajo de los que se pasa: tipo, lugar, giro, ancho de la copa y altura.
const ARBOLES := [["fi_josue_alto", 2062, 431, 1.0, 270, 175], ["fi_josue_alto", 2074, 427, 0.4, 285, 190], ["fi_josue_joven", 2061, 420, 2.0, 190, 135], ["fi_josue_alto", 2079, 414, 2.4, 260, 170], ["fi_josue_seco", 2020, 430, 0.8, 210, 150], ["fi_josue_alto", 2008, 440, 1.7, 270, 180], ["fi_josue_alto", 1970, 444, 1.6, 275, 180], ["fi_josue_joven", 1957, 449, 0.2, 200, 140], ["fi_josue_alto", 2093, 418, 2.9, 260, 170], ["fi_josue_joven", 2150, 446, 2.7, 190, 135], ["fi_josue_alto", 2140, 421, 0.9, 270, 180]]
const COPAS := {"fi_josue_alto": "alto_copa_mezquite", "fi_josue_joven": "alto_copa_josue", "fi_josue_seco": "alto_copa_seca"}
# Por dónde suben los refuerzos sin meterse en un edificio.
const CARRILES := [1935, 1968, 2016, 2069, 2100, 2147, 2190]
const LARGO_DEDO := 400.0

var hora := 0.0
var _tanques: Array = []
var _blindados: Array = []
var _pelotones: Array = []
# Cada ranura: {o: Dictionary, pos: Vector2, tier: String, reabre_en: float, abriendo: bool, cerrada_antes: bool}
var _ranuras: Array[Dictionary] = []
var _grietas_objetivo := 0
var _grietas_cerradas := 0
var _oleada_reloj := 2.5
var _salva := 16.0
var _aire := 24.0
var _bombas := 48.0
var _luz := 0.0
var _refuerzo := 4.0
var _obuses: Array[Dictionary] = []
# Estado del jefe real El Cerco en el laboratorio.
var _cerco_boca := {}
var _cerco_fase := 3
var _cerco_aguanta := 0.0
var _cerco_ola := 4.0
var _dedos: Array[Dictionary] = []
const HordaOtan := preload("res://scripts/operacion/horda_otan.gd")

var _lona: Node2D
var _taller_aviso: Node2D
# 4 sectores jugables del mapa completo (Ciudad Urbana, Base Militar, Línea Norte, Goldstone).
const SECTORES := [
	{"nombre": "CIUDAD URBANA", "spawn": Vector2(722, 868), "taller": Vector2(722, 912), "frente": Vector2(722, 790), "rumbo": NORTE},
	{"nombre": "BASE MILITAR", "spawn": Vector2(1984, 1325), "taller": Vector2(1955, 1325), "frente": Vector2(1790, 1300), "rumbo": PI},
	{"nombre": "LÍNEA NORTE", "spawn": Vector2(1948, 455), "taller": Vector2(2040, 449), "frente": Vector2(2064, 395), "rumbo": 0.0},
	{"nombre": "GOLDSTONE", "spawn": Vector2(250, 360), "taller": Vector2(280, 360), "frente": Vector2(250, 290), "rumbo": NORTE}]

var _sector: Dictionary = SECTORES[0]
var _otan: Node2D
# Medición en tiempo real.
var _cuadros := 0
var _suma := 0.0
var _fps := 60.0
var _aguanto := 0
var _bien := 0.0
var _rotulo: Label
var _reloj_real := 0

func empezar(_desde_puesto: bool) -> void:
	guardia = [0, 0]
	goteo = 0
	dureza = 0.42
	op.manadas.sordas = true
	op.mundo.nidos.clear()
	op.permite.artilleria = true
	op.permite.a10 = true
	op.permite.geran3 = true
	op.permite.nuke = true
	op.avisos_dados["apagado"] = true
	if int(Misiones.ajuste("apoyo")) == 1:
		op.recarga_artilleria = 5.0
		op.recarga_a10 = 5.0
		op.recarga_geran3 = 5.0
		op.recarga_nuke = 15.0
	else:
		op.recarga_artilleria = op.RECARGA_ARTILLERIA
		op.recarga_a10 = op.RECARGA_A10
		op.recarga_geran3 = op.RECARGA_GERAN3
		op.recarga_nuke = op.RECARGA_NUKE
	op.artilleria = op.recarga_artilleria
	op.a10 = op.recarga_a10
	op.geran3 = op.recarga_geran3
	op.nuke_cd = op.recarga_nuke
	hora = op.atmosfera.noche
	var sec_idx: int = clampi(int(Misiones.ajuste("sector")), 0, SECTORES.size() - 1)
	_sector = SECTORES[sec_idx]
	if sec_idx == 2:
		var i := 0
		for a: Array in AUTOS + ARBOLES:
			var o: Dictionary = op.mundo._poner(a[0], m(a[1], a[2]), a[3], float(a[4]) if a.size() > 4 else 0.0)
			op.mundo._archivar(o)
			if a.size() > 4:
				op.alturas.copa(o, COPAS[a[0]] if i % 3 > 0 or a[0] != "fi_josue_alto" else "alto_copa_josue", a[4], a[5])
				i += 1
		_levantar()
	op.alturas.levantar_mapa()
	_lona = Node2D.new()
	_lona.z_index = 40
	_lona.draw.connect(_dibujar_dedos)
	op.tanque.get_parent().add_child(_lona)
	var p_spawn: Vector2 = op.mundo.ajustar(m((_sector.spawn as Vector2).x, (_sector.spawn as Vector2).y), 75.0)
	colocar(p_spawn, float(_sector.rumbo))
	_preparar_taller()
	_desplegar_poligono_modular()
	if int(Misiones.ajuste("remolque")) == 1:
		_preparar_remolque()
	_desplegar_aliados_sector(sec_idx)
	_desplegar_enemigos_sector()
	op.invulnerable = op.invulnerable or int(Misiones.ajuste("dano")) == 1
	_rotulo = Estilo.texto("", 17, Estilo.HUESO)
	_rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	op._capa.add_child(_rotulo)
	op._capa.move_child(_rotulo, 1)
	_actualizar_rotulo()
	_guion()

func invocar_columna_enemiga() -> void:
	_desplegar_enemigos_sector()
	op.tablero.anunciar("COLUMNA BLINDADA ENEMIGA EN SECTOR")

func _flota_enemiga() -> Array:
	var idx: int = int(Misiones.ajuste("bando_en"))
	var orden := ["Rusia", "China", "Estados Unidos", "Alemania", "Francia", "Reino Unido", "Latinoamérica"]
	if idx >= 0 and idx < orden.size():
		return Datos.de_nacion(orden[idx])
	return []

func _desplegar_enemigos_sector() -> void:
	var frente_pt: Vector2 = _sector.frente as Vector2
	var dir_en: Vector2 = Vector2.from_angle(float(_sector.rumbo))
	var rumbo_en: float = wrapf(float(_sector.rumbo) + PI, -PI, PI)
	var centro_en: Vector2 = m(frente_pt.x, frente_pt.y) + dir_en * 680.0
	var lat: Vector2 = dir_en.orthogonal()
	var n_t: int = int(Misiones.ajuste("enem_tanques"))
	var n_ifv: int = int(Misiones.ajuste("enem_ifv"))
	var n_caza: int = int(Misiones.ajuste("enem_caza"))
	var n_ap: int = int(Misiones.ajuste("enem_apoyo"))
	var n_inf: int = int(Misiones.ajuste("enem_inf"))
	var flota: Array = _flota_enemiga()
	var modelos_mbt: Array = [str(flota[0])] if flota.size() >= 4 else ["t90m", "ztz99a", "leopard_2a7v", "leclerc_xlr", "challenger2_tes", "tam2c"]
	var modelos_ifv: Array = [str(flota[1])] if flota.size() >= 4 else ["bmp3m", "zbd04a", "puma_ifv", "vbci", "warrior_csp", "guarani"]
	var modelos_td: Array = [str(flota[2])] if flota.size() >= 4 else ["kornet_d", "ztl11", "wiesel_tow", "amx10_rcr", "ajax_recon", "cascavel_mod"]
	var modelos_ap: Array = [str(flota[3])] if flota.size() >= 4 else ["tos1a", "phl16", "kodiak", "ebg", "trojan_avre", "astros_mk6"]
	for k in n_t:
		var raw_p: Vector2 = centro_en + lat * ((k - (n_t - 1) * 0.5) * 260.0) + dir_en * randf_range(-80.0, 120.0)
		var pos_e: Vector2 = op.mundo.ajustar(raw_p, 80.0)
		var u_e: Node2D = op.unidades.crear_vehiculo(str(modelos_mbt[k % modelos_mbt.size()]), pos_e, rumbo_en, "enemigo")
		u_e.vigila = op.tanque.position
	for k in n_ifv:
		var raw_i: Vector2 = centro_en + lat * ((k - (n_ifv - 1) * 0.5) * 240.0) - dir_en * 140.0
		var pos_i: Vector2 = op.mundo.ajustar(raw_i, 72.0)
		var u_i: Node2D = op.unidades.crear_vehiculo(str(modelos_ifv[k % modelos_ifv.size()]), pos_i, rumbo_en, "enemigo")
		u_i.vigila = op.tanque.position
	for k in n_caza:
		var raw_c: Vector2 = centro_en + lat * ((k - (n_caza - 1) * 0.5) * 320.0) + dir_en * 260.0
		var pos_c: Vector2 = op.mundo.ajustar(raw_c, 76.0)
		var u_c: Node2D = op.unidades.crear_vehiculo(str(modelos_td[k % modelos_td.size()]), pos_c, rumbo_en, "enemigo")
		u_c.vigila = op.tanque.position
	for k in n_ap:
		var raw_a: Vector2 = centro_en + lat * ((k - (n_ap - 1) * 0.5) * 340.0) + dir_en * 420.0
		var pos_a: Vector2 = op.mundo.ajustar(raw_a, 82.0)
		var u_a: Node2D = op.unidades.crear_vehiculo(str(modelos_ap[k % modelos_ap.size()]), pos_a, rumbo_en, "enemigo")
		u_a.vigila = op.tanque.position
	for k in n_inf:
		var raw_p: Vector2 = centro_en + lat * ((k - (n_inf - 1) * 0.5) * 210.0) - dir_en * 210.0
		var pos_p: Vector2 = op.mundo.ajustar(raw_p, 58.0)
		var u_p: Node2D = op.unidades.crear("peloton", pos_p, rumbo_en, [], 6)
		u_p.bando = "enemigo"
		u_p.vigila = op.tanque.position

func _desplegar_aliados_sector(sec_idx: int) -> void:
	var nac_idx: int = clampi(int(Misiones.ajuste("nacion")), 0, Datos.NACIONES.size() - 1)
	var flota: Array = Datos.de_nacion(Datos.NACIONES[nac_idx])
	var id_mbt: String = str(flota[0])
	var id_ifv: String = str(flota[1])
	var base_p: Vector2 = _sector.spawn as Vector2
	var mira_p: Vector2 = m((_sector.frente as Vector2).x, (_sector.frente as Vector2).y)
	var rumbo_s: float = float(_sector.rumbo)
	var n_t: int = int(Misiones.ajuste("tanques"))
	var n_b: int = int(Misiones.ajuste("blindados"))
	var n_p: int = int(Misiones.ajuste("pelotones"))
	for k in n_t:
		var off := Vector2((k - (n_t - 1) * 0.5) * 14.0, -14.0) if sec_idx != 2 else Vector2(20.0 + k * 14.0, -28.0)
		var pos: Vector2 = op.mundo.ajustar(m(base_p.x + off.x, base_p.y + off.y), 78.0)
		var u: Node2D = op.unidades.crear_vehiculo(id_mbt, pos, rumbo_s, "aliado")
		u.vigila = mira_p
		_tanques.append(u)
	for k in n_b:
		var off := Vector2((k - (n_b - 1) * 0.5) * 14.0, -24.0) if sec_idx != 2 else Vector2(26.0 + k * 14.0, -16.0)
		var pos: Vector2 = op.mundo.ajustar(m(base_p.x + off.x, base_p.y + off.y), 72.0)
		var u: Node2D = op.unidades.crear_vehiculo(id_ifv, pos, rumbo_s, "aliado")
		u.vigila = mira_p
		_blindados.append(u)
	for k in n_p:
		var off := Vector2((k - (n_p - 1) * 0.5) * 12.0, -8.0)
		var pos: Vector2 = op.mundo.ajustar(m(base_p.x + off.x, base_p.y + off.y), 55.0)
		var u := aliado("peloton", pos.x / 25.6, pos.y / 25.6, rumbo_s, [], 6)
		u.vigila = mira_p
		_pelotones.append(u)

# Siempre asegura un taller operativo en el sector actual con reserva amplia y marca visible.
func _preparar_taller() -> void:
	var t_pt: Vector2 = _sector.taller as Vector2
	var pos: Vector2 = op.mundo.ajustar(m(t_pt.x, t_pt.y), 85.0)
	var taller := {}
	for e: Dictionary in op.especiales:
		if e.tipo == "estacion" and e.p.distance_to(pos) < 600.0:
			taller = e
			break
	if taller.is_empty():
		taller = op.mundo._poner("estacion", pos, 0.0)
		taller.solido = false
		taller["dentro"] = true
		op.especiales.append(taller)
		op.mundo.cruz(taller.p)
	taller["reserva"] = 99.0
	_taller_aviso = Node2D.new()
	_taller_aviso.z_index = 18
	_taller_aviso.draw.connect(_dibujar_marca_taller.bind(taller.p))
	op.tanque.get_parent().add_child(_taller_aviso)

var _etiquetas_poligono: Array[Dictionary] = []

# BUG-05: Polígono modular limpio para probar las 4 categorías de edificios (1p, 2p, 3p, Industrial), trincheras y búnkeres.
func _desplegar_poligono_modular() -> void:
	_etiquetas_poligono.clear()
	var dir_f: Vector2 = Vector2.from_angle(float(_sector.rumbo))
	var lat: Vector2 = dir_f.orthogonal()
	var origen: Vector2 = op.tanque.position + dir_f * 520.0 + lat * 540.0
	var piezas: Array = [
		{"tipo": "fi_casa_1", "off": Vector2(-360.0, 0.0), "lbl": "CASA 1P (1100 HP)"},
		{"tipo": "fi_casa_patio", "off": Vector2(0.0, 0.0), "lbl": "RESIDENCIAL 2P (1850 HP)"},
		{"tipo": "fi_edificio_esquina", "off": Vector2(400.0, 0.0), "lbl": "APARTAMENTOS 3P (2700 HP)"},
		{"tipo": "fi_taller_autos", "off": Vector2(780.0, 0.0), "lbl": "INDUSTRIAL (2100 HP)"},
		{"tipo": "fi_trinchera", "off": Vector2(-240.0, -290.0), "lbl": "TRINCHERA"},
		{"tipo": "fi_puesto_sacos", "off": Vector2(60.0, -290.0), "lbl": "PUESTO SACOS"},
		{"tipo": "fi_bunker_tierra", "off": Vector2(420.0, -320.0), "lbl": "BÚNKER"}
	]
	for item: Dictionary in piezas:
		var off_v: Vector2 = item.off as Vector2
		var pos: Vector2 = origen + lat * off_v.x + dir_f * (-off_v.y)
		if pos.x < op.mundo.zona.position.x + 350.0 or pos.x > op.mundo.zona.end.x - 350.0 or pos.y < op.mundo.zona.position.y + 350.0 or pos.y > op.mundo.zona.end.y - 350.0:
			continue
		var o: Dictionary = op.mundo._poner(str(item.tipo), pos, 0.0)
		op.mundo._archivar(o)
		_etiquetas_poligono.append({"p": pos, "lbl": str(item.lbl), "o": o})

func _dibujar_marca_taller(p: Vector2) -> void:
	var fuente := ThemeDB.fallback_font
	var pulso := 0.55 + 0.35 * sin(op.tiempo * 2.8)
	Trazo.arco(_taller_aviso, p, 148.0, 0.0, TAU, Color(Estilo.ROJO, pulso * 0.45), 4.0)
	_taller_aviso.draw_string(fuente, p + Vector2(-72.0, -162.0), "TALLER · REPARACIÓN", HORIZONTAL_ALIGNMENT_CENTER, 144.0, 18, Estilo.HUESO)
	for et: Dictionary in _etiquetas_poligono:
		var o_ref: Dictionary = et.o as Dictionary
		var pos_e: Vector2 = et.p as Vector2
		var suf: String = ""
		if not bool(o_ref.get("vivo", true)):
			suf = " [ARRASADO]" if o_ref.has("arrasado") else " [RUINA]"
		elif int(o_ref.get("fase", 0)) == 2:
			suf = " [CRÍTICO]"
		elif int(o_ref.get("fase", 0)) == 1:
			suf = " [DAÑADO]"
		_taller_aviso.draw_string(fuente, pos_e + Vector2(-120.0, -155.0), str(et.lbl) + suf, HORIZONTAL_ALIGNMENT_CENTER, 240.0, 14, Color(0.92, 0.90, 0.82, 0.85))

# Prepara un vehículo aliado averiado junto al jugador para probar el cable de remolque obligatorio.
func _preparar_remolque() -> void:
	var nac_idx: int = clampi(int(Misiones.ajuste("nacion")), 0, Datos.NACIONES.size() - 1)
	var flota: Array = Datos.de_nacion(Datos.NACIONES[nac_idx])
	var id_aliado: String = str(flota[1]) if str(op.tanque.v.id) != str(flota[1]) else str(flota[2])
	var p_av: Vector2 = op.mundo.ajustar(op.tanque.position + Vector2(220.0, 40.0), 75.0)
	var averiado: Node2D = op.aparcar(id_aliado, p_av, float(_sector.rumbo))
	op.sumar(averiado)
	averiado.caido = true
	averiado.integridad = 0.0
	averiado.faros = false
	averiado.auxilio = 0.0
	op._contar()

# Los primeros puestos desde el centro de la línea hacia fuera.
func _centrales(puestos: Array, clave: String) -> Array:
	var orden_x := puestos.duplicate()
	orden_x.sort_custom(func(a: int, b: int) -> bool: return absi(a - 2070) < absi(b - 2070))
	return orden_x.slice(0, int(Misiones.ajuste(clave)))

# Determina el tamaño de cada ranura según la configuración (Mixtas, Pequeña, Mediana, Grande+Jefe).
func _tier_de(indice: int) -> String:
	match int(Misiones.ajuste("tamano")):
		1: return "pequena"
		2: return "mediana"
		3: return "grande"
		_:
			var ciclo := ["pequena", "mediana", "grande", "pequena", "mediana", "grande"]
			return ciclo[indice % ciclo.size()]

# Prepara hasta 6 ranuras reales de grietas cerrables en el campo norte.
func _preparar_grietas() -> void:
	_grietas_objetivo = clampi(int(Misiones.ajuste("grietas")), 0, PUNTOS_GRIETA.size())
	_ranuras.clear()
	var existentes: Array[Dictionary] = []
	for o: Dictionary in op.especiales:
		if o.tipo == "grieta":
			existentes.append(o)
	for i in _grietas_objetivo:
		var pos := m(PUNTOS_GRIETA[i].x, PUNTOS_GRIETA[i].y)
		var tier := _tier_de(i)
		var cfg: Dictionary = TIERS[tier]
		var g: Dictionary
		if i < existentes.size():
			g = existentes[i]
			op.mundo.trasladar(g, pos, 0.0)
		else:
			g = op.mundo._poner("grieta", pos, 0.0, float(cfg.ancho))
			g["grupo"] = 30 + i
			g["clave"] = op.especiales.size()
			op.mundo._archivar(g)
			op.especiales.append(g)
		g.t = Vector2(float(cfg.ancho), float(cfg.ancho) * (g.t.y / maxf(1.0, g.t.x)))
		g["total"] = float(cfg.vida)
		g.vida = float(cfg.vida)
		g["dormida"] = true
		g.vivo = false
		g.solido = false
		g["abre"] = 0.0
		g.erase("carga")
		g.erase("sello")
		g.erase("suelo")
		_ranuras.append({"o": g, "pos": pos, "tier": tier, "reabre_en": 0.0, "abriendo": false, "cerrada_antes": true})

# Abre una grieta específica con su escala y vida por tamaño.
func _abrir_ranura(r: Dictionary) -> void:
	if r.abriendo:
		return
	r.abriendo = true
	r.cerrada_antes = false
	var cfg: Dictionary = TIERS[str(r.tier)]
	var o: Dictionary = r.o
	o.erase("carga")
	o.erase("sello")
	o.erase("dormida")
	o.erase("suelo")
	o.vivo = true
	o.solido = true
	o["total"] = float(cfg.vida)
	o.vida = float(cfg.vida)
	o.abre = 0.02
	op.mundo.trasladar(o, r.pos, 0.0)
	await op.abrir_grieta(o, 2.0)
	r.abriendo = false

# Lo que se cruza por encima del camino a la línea.
func _levantar() -> void:
	var alto: Node2D = op.alturas
	for o: Dictionary in op.mundo.cercanos(m(2045, 436), 120.0):
		if o.tipo == "fi_torre":
			op.mundo.rutas.pintar(op.mundo, o, -1)
			o.solido = false
			o["dentro"] = true
	for x: int in [1956, 1975, 2010, 2029, 2048, 2084, 2106]:
		alto.farola(m(x, 459.8), NORTE)
	alto.farola(m(2075.5, 437), PI)
	alto.farola(m(2058.5, 424), 0.0)
	var linea := []
	for p: Array in [[1938, 447, 1.57], [1972, 447, 1.57], [2012, 446, 1.2], [2036, 464, 1.2], [2072, 464, 1.57], [2110, 464, 1.57]]:
		linea.append(alto.poste(m(p[0], p[1]), p[2]))
	for i in linea.size() - 1:
		alto.cable(linea[i], linea[i + 1])
	alto.viaducto(1992.5 * 25.6, 420.0 * 25.6, 490.0 * 25.6, 235.0, 25.0 * 25.6, 165.0)
	alto.red(m(2068, 445), 330.0, 0.0)
	alto.red(m(2087, 434), 310.0, 1.57)
	op.mundo._archivar(op.mundo._poner("fi_patrulla", m(2089, 432), NORTE))
	alto.caja("edi_taller", m(2046, 440), 33.3 * 25.6, Rect2(20, 0, 764, 262), 125.0, "edi_taller_techo", Rect2(24, 262, 756, 36), true)
	alto._solido(m(2042.5, 445.6), 0.0, Vector2(105, 185))
	alto._solido(m(2035.0, 445.2), 0.0, Vector2(80, 95))
	alto.caja("edi_almacen", m(2122, 441), 30.0 * 25.6, Rect2(0, 20, 434, 252), 110.0, "", Rect2(), false)
	alto.porton(m(1966, 455), 390.0, PI / 2.0)
	alto.torre_agua(m(2162, 442), 235.0)

func _en_linea(tipo: String, x: float, y: float, cuantos: int = 0) -> Node2D:
	var u := aliado(tipo, x, y, NORTE, [], cuantos)
	u.vigila = u.position + Vector2(0, -900)
	u.vida *= 2.2 if cuantos > 0 else 1.6
	u.maxima = u.vida
	return u

func _guion() -> void:
	var nombre_sec: String = str(_sector.nombre)
	op.tablero.anunciar("CAMPO DE MANIOBRAS · %s" % nombre_sec)
	orden = "MANIOBRAS DE ARMAS COMBINADAS · %s" % nombre_sec
	var frente_pt: Vector2 = _sector.frente as Vector2
	destino = m(frente_pt.x, frente_pt.y)
	op.amplia = 0.88
	await espera(0.8)
	op.tablero.anti("ANTI: Enlace táctico activo. Sector operativo.", 3)

func avanzar(delta: float) -> void:
	_medir()
	op.marea.ascuas.visible = false
	op.alturas.avanzar(delta)
	_apoyar(delta)
	if int(Misiones.ajuste("sector")) == 2:
		_reforzar(delta)
	if _taller_aviso != null:
		_taller_aviso.queue_redraw()
	if _lona != null:
		_lona.queue_redraw()

# --- Grietas por tamaño (extensible a futuros enemigos y tanques hostiles) ---

func _actualizar_grietas(delta: float) -> void:
	var reabre_seg: float = REAPERTURAS[clampi(int(Misiones.ajuste("reabre")), 0, REAPERTURAS.size() - 1)]
	for r: Dictionary in _ranuras:
		var o: Dictionary = r.o
		if o.vivo:
			r.cerrada_antes = false
			continue
		if is_same(o, _cerco_boca) and cerco:
			continue
		if not r.cerrada_antes and not r.abriendo:
			r.cerrada_antes = true
			_grietas_cerradas += 1
			op.tablero.anunciar("GRIETA %s CERRADA (%d)" % [str(TIERS[str(r.tier)].etiqueta), _grietas_cerradas])
			if reabre_seg > 0.0:
				r.reabre_en = reabre_seg
		elif reabre_seg > 0.0 and r.reabre_en > 0.0 and not r.abriendo:
			r.reabre_en -= delta
			if r.reabre_en <= 0.0:
				_abrir_ranura(r)

func _actualizar_oleadas(delta: float) -> void:
	var tope := mini(int(Misiones.ajuste("tope")), op.marea.MAXIMO)
	if tope <= 0:
		return
	var vivas: Array[Dictionary] = []
	for r: Dictionary in _ranuras:
		if r.o.vivo and not r.abriendo:
			vivas.append(r)
	if vivas.is_empty():
		return
	_oleada_reloj -= delta
	if _oleada_reloj > 0.0:
		return
	_oleada_reloj = INTERVALOS[clampi(int(Misiones.ajuste("intervalo")), 0, INTERVALOS.size() - 1)]
	var base := int(Misiones.ajuste("oleada"))
	for r: Dictionary in vivas:
		_spawnear_por_tier(r.o, str(r.tier), base, tope)

# Pequeña: solo Rastreadores. Mediana: Rastreadores + Caudillos (hueco listo para futuros tanques).
# Grande: horda masiva + Caudillos + compatible con jefes finales.
func _spawnear_por_tier(o: Dictionary, tier: String, base: int, tope: int) -> void:
	var cfg: Dictionary = TIERS[tier]
	var libres := maxi(0, tope - op.marea.cantidad)
	if libres > 0:
		var cuantos := mini(roundi(float(base) * float(cfg.factor)), libres)
		if cuantos > 0:
			_brotar_rapido(o, cuantos, 1.25 if tier == "grande" else 1.15)
	var max_caudillos := int(cfg.caudillos)
	if max_caudillos > 0 and op.colosos.lista.size() < max_caudillos:
		op.colosos.nacer(o.p + Vector2(randf_range(-180, 180), 130), 900.0)

# Emisión rápida para poder alcanzar hasta 5000 enemigos reales en pruebas de rendimiento.
func _brotar_rapido(o: Dictionary, cuantos: int, brio: float) -> void:
	var g: int = op.marea.nueva_manada(op.marea.ATACA, op.tanque.position, brio)
	var quedan := cuantos
	var r: float = float(o.t.x) * 0.5 * 0.65
	var tanda := 25 if cuantos >= 100 else 10
	while quedan > 0 and o.vivo:
		var van := mini(quedan, tanda)
		quedan -= van
		o["suelta"] = op.tiempo
		if g < 0 or op.marea.vivos[g] <= 0:
			g = op.marea.nueva_manada(op.marea.ATACA, op.tanque.position, brio)
		if g >= 0:
			op.marea.raiz[g] = int(o.get("clave", -1))
		for i in van:
			op.marea.nacer(o.p + Vector2.from_angle(randf() * TAU) * randf() * r * 0.72, op.manadas.VIDA, g, randf_range(0.75, 1.15))
		if quedan > 0:
			await espera(0.08)

# --- Jefe final real: El Cerco (dedos destructibles + barra de jefe + fases por tercios) ---

func jefe() -> Dictionary:
	if cerco and not _cerco_boca.is_empty() and _cerco_boca.vivo:
		var vivos_d := _dedos.filter(func(f: Dictionary) -> bool: return not f.roto).size()
		return {"nombre": "EL CERCO" if vivos_d == 0 else "EL CERCO · ROMPA LOS DEDOS: %d" % vivos_d, "parte": float(_cerco_boca.vida) / maxf(1.0, float(_cerco_boca.total)), "cortes": [1.0 / 3.0, 2.0 / 3.0]}
	return super()

func invocar_cerco() -> void:
	if cerco and not _cerco_boca.is_empty() and _cerco_boca.vivo:
		op.tablero.anunciar("EL CERCO YA ESTÁ ACTIVO")
		return
	var boca := {}
	for r: Dictionary in _ranuras:
		if r.tier == "grande":
			boca = r.o
			break
	if boca.is_empty() and not _ranuras.is_empty():
		boca = _ranuras[0].o
	if boca.is_empty():
		var pos := m(2072, 365)
		boca = op.mundo._poner("grieta", pos, 0.0, 960.0)
		boca["grupo"] = 40
		boca["clave"] = op.especiales.size()
		op.mundo._archivar(boca)
		op.especiales.append(boca)
	boca.t = Vector2(960.0, 960.0 * (boca.t.y / maxf(1.0, boca.t.x)))
	boca["total"] = 5600.0
	boca.vida = 5600.0
	boca["suelo"] = 5600.0
	boca.vivo = true
	boca.solido = true
	boca.abre = 1.0
	boca.erase("dormida")
	boca.erase("sello")
	boca.erase("carga")
	_cerco_boca = boca
	_cerco_fase = 3
	_cerco_aguanta = 0.0
	_cerco_ola = 3.0
	cerco = true
	orden = "ROMPA LOS DEDOS DE EL CERCO"
	destino = boca.p
	op.tablero.anunciar("EL CERCO HA APARECIDO")
	dice("Objetivo pesado detectado en sector. Concentren fuego de saturación.", "control")
	_salen_dedos(7)

func _salen_dedos(cuantos: int) -> void:
	if _cerco_boca.is_empty():
		return
	var boca: Vector2 = _cerco_boca.p
	_dedos.clear()
	for i in cuantos:
		var d := Vector2.from_angle(-2.75 + i * TAU / cuantos)
		var aguanta := 330.0 + 60.0 * (3 - _cerco_fase)
		_dedos.append({"p": boca, "d": d, "k": 0.0, "vida": aguanta, "total": aguanta, "roto": false, "alza": 0.0, "t": randf_range(3.0, 8.0), "va": "clava", "duele": 0.0})
		op.sonido("topetazo", 3.0, 0.34)
		op.sacudida = maxf(op.sacudida, 8.0 + i * 1.5)
		for k in op.tantas(8):
			op.humo.soltar(boca + d * 420.0, Vector2.from_angle(randf() * TAU) * randf_range(20, 140), 30.0, 70.0, randf_range(0.9, 1.6), Color(0.44, 0.38, 0.30, 0.45))
	_cerco_boca["suelo"] = float(_cerco_boca.vida)

func _punta(f: Dictionary) -> Vector2:
	return f.p + f.d * (95.0 + LARGO_DEDO)

func estalla(donde: Vector2, radio: float, dano: float) -> void:
	if _otan != null:
		_otan.danar_area(donde, radio, dano)
	if _dedos.is_empty() or not cerco:
		return
	for f in _dedos:
		if f.roto:
			continue
		var cerca := Geometry2D.get_closest_point_to_segment(donde, f.p + f.d * 90.0, _punta(f))
		if cerca.distance_to(donde) > radio * 0.7 + 48.0:
			continue
		f.vida -= minf(dano, 190.0)
		f.duele = 1.0
		op.impactos.manchar(cerca, 90.0, 1)
		for i in op.tantas(8):
			op.restos.soltar(cerca, Vector2.from_angle(randf() * TAU) * randf_range(80, 420), randf_range(3, 9), 0.0, randf_range(4, 16), Color(0.20, 0.14, 0.10), op.restos.TERRON)
		if f.vida <= 0.0:
			f.roto = true
			f.va = "clava"
			op.sonido("rugido", 3.0, 0.55)
			op.sonido("topetazo", 4.0, 0.5)
			op.sacudida = maxf(op.sacudida, 20.0)
			if _dedos.all(func(x: Dictionary) -> bool: return x.roto):
				_cerco_boca["suelo"] = float(_cerco_boca.total) * (_cerco_fase - 1) / 3.0 if _cerco_fase > 1 else -INF
				orden = "¡DISPARE AL CENTRO DE EL CERCO!"
				dice("¡Quedó abierto! ¡Al centro, al centro!", "acosta")

func _avanzar_cerco(delta: float) -> void:
	if not cerco:
		return
	if _cerco_boca.is_empty() or not _cerco_boca.vivo:
		cerco = false
		for f in _dedos:
			f.roto = true
		_dedos.clear()
		op.tablero.anunciar("EL CERCO DERROTADO")
		op.marea.apagar(op.tanque.position, 9000.0, -1)
		op.colosos.apagar(op.tanque.position, 9000.0, -1, true)
		orden = "PRUEBA DE GRIETAS Y TALLER"
		return
	for f in _dedos:
		f.k = move_toward(f.k, 0.0 if f.roto else 1.0, delta * (1.1 if f.roto else 3.0))
		f.duele = maxf(0.0, f.duele - delta * 3.0)
		if f.roto or op.escena:
			continue
		f.t -= delta
		match f.va:
			"clava":
				f.alza = move_toward(f.alza, 0.0, delta * 2.0)
				if f.t <= 0.0:
					var t: Node2D = op.acosado(_punta(f))
					var hacia: float = (t.position - f.p).angle()
					if t.position.distance_to(f.p) < 640.0 and absf(angle_difference((f.d as Vector2).angle(), hacia)) < 0.6:
						f.va = "alza"
						f.t = 1.05
						op.sonido("rugido", -6.0, 1.1)
					else:
						f.t = 0.5
			"alza":
				f.alza = move_toward(f.alza, 1.0, delta * 1.6)
				if f.t > 0.35:
					var t: Node2D = op.acosado(_punta(f))
					f.d = (f.d as Vector2).rotated(clampf(angle_difference((f.d as Vector2).angle(), (t.position - f.p).angle()), -0.7 * delta, 0.7 * delta))
				if f.t <= 0.0:
					f.va = "clava"
					f.t = randf_range(4.5, 8.0)
					f.alza = 0.0
					_golpea_dedo(f)
	if _cerco_aguanta > 0.0:
		_cerco_aguanta -= delta
		if _cerco_aguanta <= 0.0:
			_cerco_fase -= 1
			orden = "ROMPA LOS DEDOS DE EL CERCO"
			_salen_dedos(5 if _cerco_fase == 2 else 3)
		return
	if _cerco_fase > 1 and _dedos.all(func(f: Dictionary) -> bool: return f.roto) and float(_cerco_boca.vida) <= float(_cerco_boca.suelo) + 1.0:
		_cerco_aguanta = 3.5
		op.sacudida = 18.0
		op.sonido("rugido", 4.0, 0.42)
		op.estallido.soltar_onda(_cerco_boca.p, 900.0, 0.0)
		op.aliviar(0.20)
		op.colosos.nacer(_cerco_boca.p + Vector2(-60.0, 320.0), 680.0)
	_cerco_ola -= delta
	if _cerco_ola <= 0.0:
		_cerco_ola = 5.5
		var tope := mini(int(Misiones.ajuste("tope")), op.marea.MAXIMO)
		var libres := maxi(0, tope - op.marea.cantidad)
		if libres > 0:
			_brotar_rapido(_cerco_boca, mini(60 + (3 - _cerco_fase) * 40, libres), 1.32)
		if op.colosos.lista.size() < 4:
			op.colosos.nacer(_cerco_boca.p + Vector2(randf_range(-200, 200), 160), 760.0)

func _golpea_dedo(f: Dictionary) -> void:
	var a: Vector2 = f.p + f.d * 260.0
	var b: Vector2 = _punta(f) + f.d * 70.0
	op.sonido("explosion", -3.0, 0.55)
	op.sacudida = maxf(op.sacudida, 18.0)
	for i in op.tantas(16):
		var q := a.lerp(b, randf())
		op.humo.soltar(q, Vector2.from_angle(randf() * TAU) * randf_range(60, 260), 34.0, 80.0, randf_range(0.8, 1.6), Color(0.50, 0.44, 0.35, 0.48))
	for t: Node2D in op.en_pie.duplicate() + op.unidades.blancos.duplicate():
		var cerca := Geometry2D.get_closest_point_to_segment(t.position, a, b)
		if cerca.distance_to(t.position) > t.radio + 70.0:
			continue
		if t.has_method("herida"):
			t.herida(260.0)
		else:
			op.herir(62.0, cerca, true, t)
			op.empujar((t.position - cerca).normalized() * 40.0, t)

func _dibujar_dedos() -> void:
	if _dedos.is_empty():
		return
	var piel := Datos.arte("fi_cerco_palma")
	for f in _dedos:
		var d: Vector2 = f.d
		var n := d.orthogonal()
		if f.k <= 0.01:
			continue
		var largo: float = LARGO_DEDO * ease(f.k, 0.35) * (1.0 - 0.10 * f.alza)
		var dobla := sin(op.tiempo * 1.3 + d.x * 5.0) * 16.0
		var ejes := PackedVector2Array()
		var anchos := PackedFloat32Array()
		for i in 19:
			var u := i / 18.0
			var alza: float = pow(sin(pow(u, 0.8) * PI), 0.8) * 92.0 + f.alza * 190.0 * pow(u, 1.5)
			ejes.append(f.p + d * (95.0 + largo * u) + n * dobla * u * u + Vector2(0, -alza * f.k))
			var nudo := exp(-pow((u - 0.36) * 11.0, 2.0)) + exp(-pow((u - 0.70) * 13.0, 2.0))
			anchos.append(lerpf(58.0, 23.0, u) * (1.0 + 0.24 * nudo))
		var suelo := PackedVector2Array()
		for lado: float in [-1.0, 1.0]:
			for i in 19:
				var j: int = i if lado < 0.0 else 18 - i
				var u := j / 18.0
				suelo.append(f.p + d * (95.0 + largo * u) + n * (dobla * u * u + lado * anchos[j]) + Vector2(44, 40) * (sin(u * PI) + 2.2 * f.alza * u))
		if f.k > 0.3 and not Geometry2D.triangulate_polygon(suelo).is_empty():
			_lona.draw_colored_polygon(suelo, Color(0, 0, 0, 0.34))
		var garra := ejes[18]
		var va := (ejes[18] - ejes[16]).normalized()
		var m2 := va.orthogonal()
		_lona.draw_primitive(PackedVector2Array([garra - m2 * 21.0, garra + va * 46.0 - m2 * 15.0, garra + va * 96.0 + m2 * 8.0, garra + m2 * 21.0]), PackedColorArray([Color(0.26, 0.22, 0.19), Color(0.15, 0.13, 0.12), Color(0.04, 0.035, 0.03), Color(0.10, 0.085, 0.08)]), PackedVector2Array())
		var puntos := PackedVector2Array()
		var tonos := PackedColorArray()
		var uves := PackedVector2Array()
		var caras := PackedInt32Array()
		for i in 19:
			var u := i / 18.0
			var va2: Vector2 = (ejes[mini(18, i + 1)] - ejes[maxi(0, i - 1)]).normalized().orthogonal()
			var nudo := exp(-pow((u - 0.36) * 11.0, 2.0)) + exp(-pow((u - 0.70) * 13.0, 2.0))
			for j in 7:
				var e := j / 3.0 - 1.0
				puntos.append(ejes[i] + va2 * anchos[i] * e)
				var luz := lerpf(0.20, 1.0, sqrt(maxf(0.0, 1.0 - pow(e * va2.y * 0.5 + absf(e) * 0.75, 2.0)))) * (1.0 + 0.22 * nudo)
				luz *= smoothstep(-0.12, 0.22, u)
				var sano: float = clampf(float(f.vida) / float(f.total), 0.0, 1.0)
				tonos.append(Color(luz * (0.92 + 0.5 * f.duele), luz * lerpf(0.52, 0.86, sano), luz * lerpf(0.44, 0.80, sano), smoothstep(0.0, 0.07, u)))
				uves.append(Vector2(lerpf(0.36, 0.80, u), 0.47 + 0.15 * e))
				if i > 0 and j > 0:
					var q := i * 7 + j
					caras.append_array([q - 8, q - 7, q, q - 8, q, q - 1])
		RenderingServer.canvas_item_add_triangle_array(_lona.get_canvas_item(), caras, puntos, tonos, uves, PackedInt32Array(), PackedFloat32Array(), piel.get_rid())

# --- Acciones manuales desde la pausa ---

func forzar_oleada() -> void:
	for r: Dictionary in _ranuras:
		if not r.o.vivo and not r.abriendo:
			r.reabre_en = 0.0
			_abrir_ranura(r)
	_oleada_reloj = 0.2
	op.tablero.anunciar("OLEADA SOLICITADA")

func invocar_coffin() -> void:
	if _otan == null:
		return
	var punto := m(clampf(op.tanque.position.x / 25.6 + randf_range(-18.0, 18.0), 1930.0, 2190.0), randf_range(372.0, 388.0))
	_otan.invocar_coffin(punto)

func limpiar_campo() -> void:
	vaciar()
	op.colosos.lista.clear()
	if op.trepadores != null:
		op.trepadores.lista.clear()
	if _otan != null:
		_otan.limpiar()
	op.tablero.anunciar("CAMPO DESPEJADO")

# --- Apoyo automático opcional ---

func _donde_mas() -> Vector2:
	if cerco and not _cerco_boca.is_empty() and _cerco_boca.vivo:
		return _cerco_boca.p
	for r: Dictionary in _ranuras:
		if r.o.vivo:
			return r.o.p
	return m(2064, 366)

func _apoyar(delta: float) -> void:
	for i in range(_obuses.size() - 1, -1, -1):
		var o := _obuses[i]
		o.t -= delta
		if o.t < 1.15 and not o.silba:
			o.silba = true
			op.sonido("silbido", -7.0 - clampf(o.p.distance_to(op.tanque.position) / 300.0, 0.0, 10.0), randf_range(0.88, 1.15))
		if o.t <= 0.0:
			_obuses.remove_at(i)
			op.explotar(o.p, 180.0, 280.0, true, {}, Vector2.INF, 3, false, 215.0)
	if op.atmosfera.noche > 0.4 and not op.tanque.caido:
		_luz -= delta
		if _luz <= 0.0:
			_luz = 8.0
			op.bengala(m(clampf(op.tanque.position.x / 25.6 + randf_range(-34, 34), 1880, 2220), randf_range(362, 378)), 16.0, 1350.0)
	if int(Misiones.ajuste("ia_apoyo")) != 1:
		return
	_salva -= delta
	_aire -= delta
	_bombas -= delta
	if _salva <= 0.0:
		_salva = randf_range(16.0, 24.0)
		var c := _donde_mas()
		dice("Fuego de batería en camino.", "control")
		for i in 9:
			_obuses.append({"p": c + Vector2(randfn(0.0, 320.0), randfn(0.0, 140.0) - 40.0), "t": 1.6 + i * 0.26 + randf() * 0.2, "silba": false})
	if _aire <= 0.0:
		_aire = randf_range(28.0, 36.0)
		op.aviacion.pasada(_donde_mas(), randf() < 0.5)
	if _bombas <= 0.0:
		_bombas = randf_range(58.0, 72.0)
		dice("Avión entrando sobre la zona.", "control")
		op.aviacion.bombardeo(_donde_mas() + Vector2(0, -100), randf() < 0.5)

# Por cada aliado caído de la línea llega otro desde atrás (rápido 2s para estrés continuo).
func _reforzar(delta: float) -> void:
	_refuerzo -= delta
	if _refuerzo > 0.0:
		return
	_refuerzo = 2.0 if int(Misiones.ajuste("refuerzos")) == 1 else 10.0
	for grupo: Array in [[_tanques, _centrales(PUESTOS_LAB, "tanques"), "tanque", 402.0, 0], [_blindados, _centrales(BLINDADOS_LAB, "blindados"), "blindado", 416.0, 0], [_pelotones, _centrales(PELOTONES_LAB, "pelotones"), "peloton", 407.0, 6]]:
		for i in grupo[0].size():
			var u: Variant = grupo[0][i]
			if is_instance_valid(u) and not u.caido:
				continue
			var x: float = grupo[1][i] + (8.5 if randf() < 0.5 else -8.5)
			var carril: float = CARRILES[0]
			for c: int in CARRILES:
				if absf(c - x) < absf(carril - x):
					carril = c
			var nuevo := _en_linea(grupo[2], carril, 474.0, grupo[4])
			nuevo.ir(camino([[carril, 440.0], [carril, 420.0], [x, grupo[3] + 5.0]]), 1.1)
			grupo[0][i] = nuevo
			return

func cambiar_hora() -> void:
	hora = 0.0 if hora >= 0.5 else 1.0
	op.atmosfera.pasar_a(hora, 14.0, hora < 0.5)

# --- Medición ---

func _grietas_vivas() -> int:
	var n := 0
	for r: Dictionary in _ranuras:
		if r.o.vivo:
			n += 1
	return n

func _actualizar_rotulo() -> void:
	if _rotulo == null:
		return
	var aliados_vivos: int = op.unidades.blancos.size() + op.en_pie.size()
	var enemigos_vivos: int = op.unidades.contar_bando("enemigo")
	_rotulo.text = "SECTOR %s · ALIADOS %d · ENEMIGOS %d · FPS %d" % [str(_sector.nombre), aliados_vivos, enemigos_vivos, roundi(_fps)]
	_rotulo.position = Vector2(maxf(20.0, op.get_viewport_rect().size.x - _rotulo.size.x - 110.0), 34.0)

func _medir() -> void:
	var ahora := Time.get_ticks_usec()
	var paso := (ahora - _reloj_real) / 1e6
	_reloj_real = ahora
	if paso > 0.5:
		return
	_cuadros += 1
	_suma += paso
	if _suma < 1.0:
		return
	_fps = _cuadros / _suma
	_cuadros = 0
	_suma = 0.0
	_actualizar_rotulo()

func parte() -> String:
	return "Sector: %s · Aliados: %d · Enemigos: %d · FPS: %d" % [str(_sector.nombre), op.unidades.blancos.size() + op.en_pie.size(), op.unidades.contar_bando("enemigo"), roundi(_fps)]
