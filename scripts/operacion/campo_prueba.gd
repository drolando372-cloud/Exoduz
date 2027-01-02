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
const LARGO_DEDO := 400.0

const Caravana := preload("res://scripts/operacion/caravana.gd")
var _caravana: Caravana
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
const Mecanicos := preload("res://scripts/operacion/mecanicos.gd")
const Despliegue := preload("res://scripts/operacion/horda/despliegue.gd")
const HordaOtan := preload("res://scripts/operacion/horda_otan.gd")

var _lona: Node2D
# Un solo sector en el campo propio de 480 × 360 m: se entra por el oeste y el enemigo espera al este.
# En metros; los lugares salen del mapa (data/campo_pruebas.json).
var _sector := {"nombre": "CAMPO DE PRUEBAS", "spawn": Vector2(68, 180), "frente": Vector2(335, 180), "rumbo": 0.0}
var _otan: Node2D
var _mecanicos: Node2D
# Tropas de La Horda puestas desde el inicio y oleadas por ARCA.
var despliegue: RefCounted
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
	op.avisos_dados["apagado"] = true
	op.activar_todos_apoyos(int(Misiones.ajuste("apoyo")) == 1)
	hora = op.atmosfera.noche
	var d: Dictionary = op.mundo.datos
	_sector.nombre = str(d.nombre).to_upper()
	_sector.spawn = Vector2(float(d.inicio[0]), float(d.inicio[1])) / 25.6
	_sector.frente = Vector2(float(d.despliegue[0]), float(d.despliegue[1])) / 25.6
	_alumbrado(d)
	op.municion_limitada = true
	op.alturas.levantar_mapa()
	if op.tablero != null:
		op.tablero.gem1("GEM-1: Enlace táctico activo. Sector operativo.", 2)
	_lona = Node2D.new()
	_lona.z_index = 40
	_lona.draw.connect(_dibujar_dedos)
	op.tanque.get_parent().add_child(_lona)
	var p_spawn: Vector2 = op.mundo.ajustar(m((_sector.spawn as Vector2).x, (_sector.spawn as Vector2).y), 75.0)
	colocar(p_spawn, float(_sector.rumbo))
	_preparar_taller()
	if int(Misiones.ajuste("remolque")) == 1:
		_preparar_remolque()
	op.navega.preparar(op)
	_desplegar_aliados_sector()
	_desplegar_defensas(d)
	if int(Misiones.ajuste("fuerza")) != 0:
		_desplegar_enemigos_sector()
	if int(Misiones.ajuste("fuerza")) != 1:
		despliegue = Despliegue.new()
		despliegue.empezar(op, d)
	if int(Misiones.ajuste("convoy")) == 1 and not (d.get("convoy", []) as Array).is_empty():
		_caravana = Caravana.new()
		_caravana.preparar(op, d.convoy, p_spawn + Vector2.from_angle(float(_sector.rumbo)) * 860.0, float(_sector.rumbo))
	op.invulnerable = op.invulnerable or int(Misiones.ajuste("dano")) == 1
	_rotulo = Estilo.texto("", 17, Estilo.HUESO)
	_rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	op._capa.add_child(_rotulo)
	op._capa.move_child(_rotulo, 1)
	_actualizar_rotulo()
	_guion()

func invocar_columna_enemiga() -> void:
	if despliegue != null:
		despliegue.forzar()
		return
	_desplegar_enemigos_sector()
	op.tablero.anunciar("COLUMNA BLINDADA ENEMIGA EN SECTOR")

# Por tipo: clave del laboratorio, separación lateral, fondo de la primera fila y radio libre.
const FORMACION := [["enem_tanques", 260.0, 0.0, 80.0], ["enem_ifv", 240.0, -320.0, 72.0], ["enem_caza", 320.0, 290.0, 76.0], ["enem_apoyo", 340.0, 560.0, 82.0]]
const POR_FILA := 10
# Con muchos vehículos las filas se ensanchan: cien tienen que caber en la zona este.
const FILAS_MAX := 8

func _desplegar_enemigos_sector() -> void:
	var frente_pt: Vector2 = _sector.frente as Vector2
	var dir_en: Vector2 = Vector2.from_angle(float(_sector.rumbo))
	var rumbo_en: float = wrapf(float(_sector.rumbo) + PI, -PI, PI)
	var centro_en: Vector2 = m(frente_pt.x, frente_pt.y)
	var por_fila: int = maxi(POR_FILA, ceili(Misiones.total_enemigos() / float(FILAS_MAX)))
	var lat: Vector2 = dir_en.orthogonal()
	# Las primeras diez de cada tipo van en su línea; el resto, en filas detrás de toda la formación.
	var filas_detras := 0
	for f: Array in FORMACION:
		var clave: String = str(f[0])
		var cuantos: int = int(Misiones.ajuste(clave))
		var modelos: Array = Misiones.modelos_enemigos(clave)
		var puestos_f := 0
		while puestos_f < cuantos:
			var en_fila: int = mini(por_fila if puestos_f > 0 else POR_FILA, cuantos - puestos_f)
			var fondo: float = float(f[2])
			if puestos_f > 0:
				fondo = 830.0 + filas_detras * 260.0
				filas_detras += 1
			for i in en_fila:
				var k: int = puestos_f + i
				var crudo: Vector2 = centro_en + lat * ((i - (en_fila - 1) * 0.5) * float(f[1])) + dir_en * fondo
				if clave == "enem_tanques" and puestos_f == 0:
					crudo += dir_en * randf_range(-50.0, 40.0)
				var pos: Vector2 = op.mundo.ajustar(crudo, float(f[3]))
				var u: Node2D = op.unidades.crear_vehiculo(str(modelos[k % modelos.size()]), pos, rumbo_en, "enemigo")
				u.vigila = op.tanque.position
			puestos_f += en_fila

func _desplegar_aliados_sector() -> void:
	var nac_idx: int = clampi(int(Misiones.ajuste("nacion")), 0, Datos.NACIONES.size() - 1)
	var flota: Array = Datos.de_nacion(Datos.NACIONES[nac_idx])
	var id_mbt: String = str(flota[0])
	var id_ifv: String = str(flota[1])
	var base_p: Vector2 = _sector.spawn as Vector2
	var mira_p: Vector2 = m((_sector.frente as Vector2).x, (_sector.frente as Vector2).y)
	var rumbo_s: float = float(_sector.rumbo)
	var dir_s := Vector2.from_angle(rumbo_s)
	var n_t: int = int(Misiones.ajuste("tanques"))
	var n_b: int = int(Misiones.ajuste("blindados"))
	for k in n_t:
		var off: Vector2 = dir_s * 16.0 + dir_s.orthogonal() * _hueco(k)
		var pos: Vector2 = op.mundo.ajustar(m(base_p.x + off.x, base_p.y + off.y), 78.0)
		var u: Node2D = op.unidades.crear_vehiculo(id_mbt, pos, rumbo_s, "aliado")
		u.vigila = mira_p
		_tanques.append(u)
	for k in n_b:
		var off: Vector2 = dir_s * 4.0 + dir_s.orthogonal() * (_hueco(k) * 1.4)
		var pos: Vector2 = op.mundo.ajustar(m(base_p.x + off.x, base_p.y + off.y), 72.0)
		var u: Node2D = op.unidades.crear_vehiculo(id_ifv, pos, rumbo_s, "aliado")
		u.vigila = mira_p
		_blindados.append(u)

# Lugares a los lados del jugador, sin taparle el frente: 9 m a un lado, 9 al otro, 18…
static func _hueco(k: int) -> float:
	return (1.0 if k % 2 == 0 else -1.0) * (9.0 + 9.0 * floorf(k / 2.0))

# Obuses y torretas del sector: aliados desde el primer segundo.
func _desplegar_defensas(d: Dictionary) -> void:
	for q: Array in d.get("defensas", []):
		op.unidades.crear_defensa(str(q[0]), Vector2(float(q[1]), float(q[2])), float(q[3]))

# Zona de Reparación de Campaña al aire libre (16 × 16 m), en la entrada oeste.
func _preparar_taller() -> void:
	var t: Array = op.mundo.datos.taller
	var taller: Dictionary = op.mundo._poner("estacion", Vector2(float(t[0]), float(t[1])), 0.0)
	taller["campana"] = true
	taller.t = Vector2.ONE * op.CAMPANA_LADO
	taller.m = taller.t * 0.5
	taller.solido = false
	taller["reserva"] = 1.0
	op.mundo._archivar(taller)
	op.especiales.append(taller)
	_mecanicos = Mecanicos.new()
	_mecanicos.op = op
	_mecanicos.preparar(taller)
	op.tanque.add_sibling(_mecanicos)

# Faroles, postes de concreto y cables sobre la avenida: lo único alto que no es un edificio.
func _alumbrado(d: Dictionary) -> void:
	for f: Array in d.farolas:
		op.alturas.farola(Vector2(float(f[0]), float(f[1])), float(f[2]))
	var linea: Array[int] = []
	for q: Array in d.postes:
		linea.append(op.alturas.poste(Vector2(float(q[0]), float(q[1])), float(q[2])))
	for k: Array in d.cables:
		op.alturas.cable(linea[int(k[0])], linea[int(k[1])])

# Prepara un vehículo aliado averiado junto al jugador para probar el cable de remolque obligatorio.
func _preparar_remolque() -> void:
	var nac_idx: int = clampi(int(Misiones.ajuste("nacion")), 0, Datos.NACIONES.size() - 1)
	var flota: Array = Datos.de_nacion(Datos.NACIONES[nac_idx])
	# El que falte de la flota; si ya salieron todos, se repite el segundo.
	var id_aliado: String = str(flota[1]) if str(op.tanque.v.id) != str(flota[1]) else str(flota[2])
	for otro: Variant in flota:
		if not op.escuadra.any(func(t: Node2D) -> bool: return str(t.v.id) == str(otro)):
			id_aliado = str(otro)
			break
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

func _guion() -> void:
	var nombre_sec: String = str(_sector.nombre)
	op.tablero.anunciar("CAMPO DE MANIOBRAS · %s" % nombre_sec)
	orden = "MANIOBRAS DE ARMAS COMBINADAS · %s" % nombre_sec
	var frente_pt: Vector2 = _sector.frente as Vector2
	destino = m(frente_pt.x, frente_pt.y)
	op.amplia = 0.88

# Para el tablero: cuántos siguen en marcha y cómo van.
func convoy_estado() -> Array:
	return _caravana.estado() if _caravana != null else []

func avanzar(delta: float) -> void:
	_medir()
	op.marea.ascuas.visible = false
	op.alturas.avanzar(delta)
	if _mecanicos != null:
		_mecanicos.avanzar(delta)
	if despliegue != null:
		despliegue.avanzar(delta)
	if _caravana != null:
		_caravana.avanzar(delta)
	_apoyar(delta)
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
	return m((_sector.frente as Vector2).x, (_sector.frente as Vector2).y)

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
	_rotulo.text = "ALIADOS %d · ENEMIGOS %d · FPS %d" % [aliados_vivos, enemigos_vivos, roundi(_fps)]
	_rotulo.position = Vector2(maxf(20.0, op.get_viewport_rect().size.x - _rotulo.get_minimum_size().x - 128.0), 34.0)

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
