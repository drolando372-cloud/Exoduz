# La libreta de Mori: registros recuperados de cinco balizas militares negras y hojas de campaña.
# Redacción de informe de campo: solo hechos verificados por radio, telemetría o inspección visual.
class_name Libreta

enum {RASTREADOR, RUIZ, PUEBLO, AVISOS, CERCO, COMPANIA}
const HOJAS := [
	{"titulo": "Rastreador", "premio": "su ametralladora limpia a los trepados un 10 % más rápido", "piezas": ["rastreador_1", "rastreador_2", "rastreador_3"]},
	{"titulo": "Columna Ruiz", "premio": "emblema con los cinco nombres para su torreta", "piezas": ["ruiz_1"]},
	{"titulo": "El pueblo de mentira", "premio": "sin baliza asignada", "piezas": []},
	{"titulo": "Goldstone", "premio": "Kern le avisa de cada grieta dos segundos antes", "piezas": ["avisos_1"]},
	{"titulo": "El Cerco", "piezas": []},
	{"titulo": "Compañía Alba", "piezas": []}]
# Dónde está (metros), qué dice la tarjeta al encontrarla y la pista mientras falta.
const PIEZAS := {
	"rastreador_1": [1940, 1336, "Baliza ALPHA-1 · Museo", "INFORME 01: Contacto con espécimen de clase ligera. Tejido queratinizado de densidad anómala; melló herramienta de corte de taller.", "ala oeste del museo"],
	"rastreador_2": [1519, 1299, "Baliza BRAVO-2 · Depósito", "INFORME 02: Corte eléctrico coordinado en sector de munición. Las unidades hostiles esperan sobre accesos y claraboyas.", "junto al depósito de munición"],
	"rastreador_3": [515, 785, "Baliza CHARLIE-3 · Pueblo Falso", "INFORME 03: Marcaje táctico detectado en puertas de práctica. Una raya: vacío. Dos rayas: personal en interior. Cuentan antes de entrar.", "patio lateral del pueblo falso"],
	"ruiz_1": [1929, 871, "Baliza DELTA-4 · Columna Ruiz", "PARTE DE COLUMNA: Cinco blindados sin munición pesada. 1 ABUELA, 2 SIN FRENOS, 3 DOÑA ROSA, 4 MARTES, 5 ÚLTIMA CUOTA. Mantienen línea defensiva.", "puesto de avanzada de Ruiz"],
	"avisos_1": [301, 329, "Baliza ECHO-5 · Goldstone", "MEMO KERN 11/11: Anomalía de frecuencia recurrente de origen subterráneo. Once avisos archivados sin respuesta previa a la apertura.", "sector de antenas Goldstone"]}

static func hoja_de(id: String) -> int:
	for i in HOJAS.size():
		if id in HOJAS[i].piezas:
			return i
	return -1

static func van(datos: Dictionary, hoja: int) -> int:
	return HOJAS[hoja].piezas.filter(func(id: String) -> bool: return datos.paginas.has(id)).size()

static func completa(datos: Dictionary, hoja: int) -> bool:
	return not HOJAS[hoja].piezas.is_empty() and van(datos, hoja) == HOJAS[hoja].piezas.size()

# El Cerco se anota al vencerlo; las demás hojas están desde el principio.
static func existe(datos: Dictionary, hoja: int) -> bool:
	return hoja != CERCO or datos.oidos.has("cerco")

static func total(datos: Dictionary) -> int:
	return range(HOJAS.size()).reduce(func(suma: int, i: int) -> int: return suma + van(datos, i), 0)
