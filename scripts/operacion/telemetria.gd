# Telemetría QA: mide la partida y la exporta en .md y .json para la carpeta Telemetria_y_Pruebas.
# En Android abre la hoja nativa de Compartir con los dos archivos.
class_name Telemetria
extends Node

const TRAMOS := [0, 1, 10, 20, 40, 70, 100]
const CARPETA := "user://telemetria"
# El último informe armado, para exportarlo también desde el menú del Laboratorio.
static var ultimo := {}

var op: Node
var _fps: Array[Dictionary] = []
var _cuadros := 0
var _reloj := 0.0
var _peor_ms := 0.0
var disparos := {}
var impactos := 0
var rebotes := 0
var dano := 0.0
var angulos := {"0-30": [0, 0], "30-60": [0, 0], "60-90": [0, 0], "90-180": [0, 0]}
# Incidencia sobre la plancha tocada, desde su normal: a partir de 65° lo cinético rebota.
var incidencias := {"0-30": [0, 0], "30-50": [0, 0], "50-65": [0, 0], "65-90": [0, 0]}
var zonas := {}
var bajas := {}

func preparar(operacion: Node) -> void:
	op = operacion
	for i in TRAMOS.size():
		_fps.append({"ventanas": 0, "suma": 0.0, "min": INF, "max": 0.0})

func _process(delta: float) -> void:
	if op == null or op.terminado or op.panel.visible:
		_reloj = 0.0
		_cuadros = 0
		return
	_cuadros += 1
	_reloj += delta
	_peor_ms = maxf(_peor_ms, delta * 1000.0)
	# Por ventanas de un segundo: un cuadro suelto no dice a cuántos FPS se juega.
	if _reloj < 1.0:
		return
	var fps := _cuadros / _reloj
	_reloj = 0.0
	_cuadros = 0
	var n: int = op.unidades.contar_bando("enemigo")
	var cual := 0
	while cual + 1 < TRAMOS.size() and n >= int(TRAMOS[cual + 1]):
		cual += 1
	var t: Dictionary = _fps[cual]
	t.ventanas += 1
	t.suma += fps
	t["min"] = minf(t["min"], fps)
	t["max"] = maxf(t["max"], fps)

func disparo(mun: String) -> void:
	disparos[mun] = int(disparos.get(mun, 0)) + 1

# Un impacto directo del jugador. El ángulo va de 0° (de frente al casco) a 180° (por detrás).
func impacto(dir: Vector2, rumbo: float, res: Dictionary) -> void:
	impactos += 1
	var ang := rad_to_deg(absf((-dir).angle_to(Vector2.from_angle(rumbo))))
	var clave := "0-30" if ang < 30.0 else ("30-60" if ang < 60.0 else ("60-90" if ang < 90.0 else "90-180"))
	var rebota := bool(res.rebote)
	angulos[clave][1 if rebota else 0] += 1
	var inc := float(res.get("incidencia", 0.0))
	incidencias["0-30" if inc < 30.0 else ("30-50" if inc < 50.0 else ("50-65" if inc <= 65.0 else "65-90"))][1 if rebota else 0] += 1
	zonas[res.zona] = int(zonas.get(res.zona, 0)) + 1
	if rebota:
		rebotes += 1
	dano += float(res.dano)

func baja(clase: String) -> void:
	bajas[clase] = int(bajas.get(clase, 0)) + 1

func informe() -> Dictionary:
	var tramos := []
	var ventanas := 0
	var suma := 0.0
	var menor := INF
	var mayor := 0.0
	for i in TRAMOS.size():
		var t: Dictionary = _fps[i]
		if int(t.ventanas) == 0:
			continue
		ventanas += int(t.ventanas)
		suma += float(t.suma)
		menor = minf(menor, t["min"])
		mayor = maxf(mayor, t["max"])
		tramos.append({"enemigos": "%d+" % TRAMOS[i] if i == TRAMOS.size() - 1 else ("%d-%d" % [TRAMOS[i], int(TRAMOS[i + 1]) - 1] if i > 0 else "0"), "segundos": t.ventanas, "min": snappedf(t["min"], 0.1), "prom": snappedf(t.suma / t.ventanas, 0.1), "max": snappedf(t["max"], 0.1)})
	var tiros := 0
	for m: String in disparos:
		tiros += int(disparos[m])
	var r := {
		"juego": "Exterminio: Guerra Total", "fecha": Time.get_datetime_string_from_system(false, true),
		"equipo": "%s · %s · %s" % [OS.get_model_name(), OS.get_name(), RenderingServer.get_video_adapter_name()],
		"calidad": Calidad.NIVELES[Calidad.nivel].nombre, "mision": op.principal.mision,
		"sector": Misiones.SECTORES[int(Misiones.ajuste("sector"))][1] if Misiones.ficha(op.principal.mision).has("prueba") else "",
		"vehiculo": op.tanque.v.nombre, "duracion_s": roundi(op.tiempo),
		"fps": {"min": snappedf(menor, 0.1) if ventanas > 0 else 0.0, "prom": snappedf(suma / maxi(1, ventanas), 0.1), "max": snappedf(mayor, 0.1), "peor_cuadro_ms": snappedf(_peor_ms, 0.1), "por_enemigos": tramos},
		"balistica": {"disparos": tiros, "por_municion": disparos.duplicate(), "impactos_directos": impactos, "perforaciones": impactos - rebotes, "rebotes": rebotes, "dano_efectivo": roundi(dano), "por_zona": zonas.duplicate(), "angulo_perfora_rebota": angulos.duplicate(true), "incidencia_perfora_rebota": incidencias.duplicate(true)},
		"edificios": _edificios(), "bajas_por_clase": bajas.duplicate()}
	ultimo = r
	return r

func _edificios() -> Dictionary:
	var e := {"intactos": 0, "danados": 0, "ruinas": 0, "arrasados": 0}
	for o: Dictionary in op.mundo.objetos:
		if not op.mundo.es(o, "ruina"):
			continue
		if o.has("arrasado"):
			e.arrasados += 1
		elif not o.vivo:
			e.ruinas += 1
		elif int(o.get("fase", 0)) > 0:
			e.danados += 1
		else:
			e.intactos += 1
	return e

static func texto(r: Dictionary) -> String:
	var f: Dictionary = r.fps
	var b: Dictionary = r.balistica
	var l := PackedStringArray(["# Reporte QA · %s" % r.juego, "", "- Fecha: %s" % r.fecha, "- Equipo: %s" % r.equipo, "- Calidad: %s" % r.calidad,
		"- Misión: %s %s" % [r.mision, r.sector], "- Vehículo: %s" % r.vehiculo, "- Duración: %d s" % r.duracion_s, "",
		"## FPS", "", "Mínimo %.1f · promedio %.1f · máximo %.1f · peor cuadro %.1f ms" % [f["min"], f.prom, f["max"], f.peor_cuadro_ms], "",
		"| Enemigos | Segundos | Mín | Prom | Máx |", "|---|---|---|---|---|"])
	for t: Dictionary in f.por_enemigos:
		l.append("| %s | %d | %.1f | %.1f | %.1f |" % [t.enemigos, t.segundos, t["min"], t.prom, t["max"]])
	l.append_array(["", "## Balística (jugador)", "", "- Disparos: %d %s" % [b.disparos, _lista(b.por_municion)], "- Impactos directos: %d" % b.impactos_directos,
		"- Perforaciones: %d · rebotes: %d" % [b.perforaciones, b.rebotes], "- Daño efectivo de impacto directo: %d" % b.dano_efectivo, "- Por zona: %s" % _lista(b.por_zona), "",
		"| Ángulo (0° = frente) | Perfora | Rebota |", "|---|---|---|"])
	for a: String in b.angulo_perfora_rebota:
		l.append("| %s° | %d | %d |" % [a, b.angulo_perfora_rebota[a][0], b.angulo_perfora_rebota[a][1]])
	if b.has("incidencia_perfora_rebota"):
		l.append_array(["", "| Incidencia en la plancha (0° = perpendicular) | Perfora | Rebota |", "|---|---|---|"])
		for a: String in b.incidencia_perfora_rebota:
			l.append("| %s° | %d | %d |" % [a, b.incidencia_perfora_rebota[a][0], b.incidencia_perfora_rebota[a][1]])
	l.append_array(["", "## Edificios", "", _lista(r.edificios), "", "## Bajas por clase", "", _lista(r.bajas_por_clase), ""])
	return "\n".join(l)

static func _lista(d: Dictionary) -> String:
	var partes := PackedStringArray()
	for k: String in d:
		partes.append("%s %d" % [k, int(d[k])])
	return " · ".join(partes) if not partes.is_empty() else "ninguna"

func exportar() -> void:
	informe()
	var dice := exportar_ultimo()
	if op.tablero != null:
		op.tablero.anunciar(dice)

# Guarda el último informe y lo ofrece para compartir. Devuelve qué pasó, para enseñarlo.
static func exportar_ultimo() -> String:
	if ultimo.is_empty():
		return "SIN DATOS: JUEGUE UNA BATALLA PRIMERO"
	DirAccess.make_dir_recursive_absolute(CARPETA)
	var base := "%s/reporte_qa_%s" % [CARPETA, str(ultimo.fecha).replace(" ", "_").replace(":", "-")]
	var cuerpo := texto(ultimo)
	var rutas: Array[String] = [base + ".md", base + ".json"]
	for par: Array in [[rutas[0], cuerpo], [rutas[1], JSON.stringify(ultimo, "\t")]]:
		var a := FileAccess.open(par[0], FileAccess.WRITE)
		if a == null:
			return "NO SE PUDO GUARDAR EL REPORTE"
		a.store_string(par[1])
		a.close()
	if OS.get_name() == "Android":
		if _compartir(rutas, cuerpo):
			return "REPORTE QA LISTO PARA COMPARTIR"
		DisplayServer.clipboard_set(cuerpo)
		return "REPORTE QA COPIADO AL PORTAPAPELES"
	return "REPORTE QA GUARDADO"

# Hoja Compartir de Android: primero los dos archivos; si el sistema no los acepta, el texto.
static func _compartir(rutas: Array[String], cuerpo: String) -> bool:
	if not Engine.has_singleton("AndroidRuntime"):
		return false
	var actividad: Variant = Engine.get_singleton("AndroidRuntime").getActivity()
	if actividad == null:
		return false
	var Intento: Variant = JavaClassWrapper.wrap("android.content.Intent")
	if Intento == null:
		return false
	var it: Variant = Intento.Intent()
	it.setType("text/plain")
	var uris: Variant = _uris(actividad, rutas)
	if uris != null:
		it.setAction("android.intent.action.SEND_MULTIPLE")
		it.putParcelableArrayListExtra("android.intent.extra.STREAM", uris)
		it.addFlags(1)
	else:
		it.setAction("android.intent.action.SEND")
		it.putExtra("android.intent.extra.TEXT", cuerpo)
	JavaClassWrapper.get_exception()
	actividad.startActivity(it)
	return JavaClassWrapper.get_exception() == null

static func _uris(actividad: Variant, rutas: Array[String]) -> Variant:
	var Proveedor: Variant = JavaClassWrapper.wrap("androidx.core.content.FileProvider")
	var Archivo: Variant = JavaClassWrapper.wrap("java.io.File")
	var Lista: Variant = JavaClassWrapper.wrap("java.util.ArrayList")
	if Proveedor == null or Archivo == null or Lista == null:
		return null
	var lista: Variant = Lista.ArrayList()
	for r in rutas:
		var uri: Variant = Proveedor.getUriForFile(actividad, str(actividad.getPackageName()) + ".fileprovider", Archivo.File(ProjectSettings.globalize_path(r)))
		if JavaClassWrapper.get_exception() != null or uri == null:
			return null
		lista.add(uri)
	return lista
