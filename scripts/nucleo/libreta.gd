# Informes militares: cinco balizas negras escondidas en el mapa, una por hoja, y dos hojas de campaña.
# Cada informe son hechos en viñetas y una frase a mano de Mori.
class_name Libreta

enum {RASTREADOR, CAUDILLO, RUIZ, PUEBLO, AVISOS, CERCO, COMPANIA}
const HOJAS := [
	{"titulo": "Rastreador", "premio": "La ametralladora limpia a los trepados un 10 % más rápido", "piezas": ["rastreador_1"]},
	{"titulo": "Caudillo", "premio": "El cañón le hace un 10 % más de daño por el costado", "piezas": ["caudillo_1"]},
	{"titulo": "Columna Ruiz", "premio": "Emblema con los cinco nombres en su torreta", "piezas": ["ruiz_1"]},
	{"titulo": "Ciudad falsa", "premio": "Tina le llama antes de cada operación", "piezas": ["pueblo_1"]},
	{"titulo": "Goldstone", "premio": "Kern le avisa de cada grieta dos segundos antes", "piezas": ["avisos_1"]},
	{"titulo": "El Cerco", "piezas": []},
	{"titulo": "Compañía Alba", "piezas": []}]
# Dónde está (metros), la baliza, la frase de la tarjeta al encontrarla y la pista mientras falta.
const PIEZAS := {
	"rastreador_1": [2012, 1285, "BALIZA ALFA", "No huyen y no comen. Vienen a cumplir una tarea.", "entre las cajas del patio del museo"],
	"caudillo_1": [1589, 1261, "BALIZA BRAVO", "Alguien le enseñó cómo pelea un tanque.", "dentro del almacén de munición"],
	"ruiz_1": [1829, 959, "BALIZA CHARLIE", "La radio de Ruiz funciona perfectamente.", "el patio de blindados, detrás del hospital"],
	"pueblo_1": [795, 697, "BALIZA DELTA", "No eligieron la base. Eligieron a la gente.", "un callejón de la ciudad falsa, lejos de la avenida"],
	"avisos_1": [301, 329, "BALIZA ECO", "Alguien sabía la hora.", "las antenas de Goldstone"]}
# Lo que dice cada uno, entero.
const INFORMES := {
	"rastreador_1": {"lugar": "PATIO DEL MUSEO · 13 NOV, 23:40", "titulo": "INFORME DE CONTACTO: RASTREADOR", "foto": "rastreador", "pie": "Ejemplar sobre la mesa del taller", "cierre": "No huyen y no comen. Vienen a cumplir una tarea.", "lineas": [
		"Ataca en grupo y nunca de frente si puede rodear.",
		"Blindado detenido: se suben y arrancan piezas. Blindado en marcha: se caen.",
		"Dos impactos de ametralladora lo derriban. No gaste cañón en uno solo.",
		"Cortan la luz antes de entrar. Siempre encuentran el cable correcto."]},
	"caudillo_1": {"lugar": "DEPÓSITO DE MUNICIÓN · 13 NOV, 21:15", "titulo": "INFORME DE CONTACTO: CAUDILLO", "foto": "caudillo", "pie": "Desde el dron, en picada", "cierre": "Alguien le enseñó cómo pelea un tanque.", "lineas": [
		"Dirige a los Rastreadores. Si él cae, la manada se desordena.",
		"La ametralladora no le atraviesa la coraza. Hace falta cañón.",
		"De frente aguanta más. Péguele por el costado o por detrás.",
		"Embiste cuando usted recarga. Está contando sus disparos."]},
	"ruiz_1": {"lugar": "PATIO DE BLINDADOS · 14 NOV, 01:50", "titulo": "PARTE DE LA COLUMNA RUIZ", "foto": "cinco", "pie": "Los cinco, antes de salir", "cierre": "La radio de Ruiz funciona perfectamente.", "lineas": [
		"Cinco tanques en el cruce, cero proyectiles de cañón. Detrás, un hospital lleno.",
		"1 Abuela (Ruiz) · 2 Sin Frenos (Dawson) · 3 Doña Rosa · 4 Martes · 5 Última Cuota (Ellis).",
		"Se le ordenó retirarse dos veces. Respuesta de Ruiz: «Repita, no se oye»."]},
	"pueblo_1": {"lugar": "CIUDAD FALSA · 14 NOV, 02:20", "titulo": "CIVILES EN LA CIUDAD DE PRÁCTICA", "foto": "puerta", "pie": "Dos rayas: hay gente", "cierre": "No eligieron la base. Eligieron a la gente.", "lineas": [
		"43 personas del turno de noche. Les pagan por actuar en una guerra de mentira.",
		"Hay marcas de garra en cada puerta. Una raya: casa vacía. Dos rayas: hay gente.",
		"Las marcas estaban antes del primer ataque. Alguien entró a contar.",
		"Una menor, Tina, sigue transmitiendo por teléfono. Cumple nueve años hoy."]},
	"avisos_1": {"lugar": "ANTENAS DE GOLDSTONE · 14 NOV, 05:30", "titulo": "AVISOS DE LA DOCTORA KERN", "foto": "plato", "pie": "Antena 2, Goldstone", "cierre": "Alguien sabía la hora.", "lineas": [
		"Once avisos en once meses: una señal que sale de debajo del desierto. Todos archivados.",
		"La señal suena justo antes de que se abra cada grieta.",
		"13 NOV, 09:00, ocho horas antes del ataque: orden de recoger 40 cajas vacías y forradas. Devolverlas llenas el 14. Firma: «V.»",
		"Patrulla 12 vio salir dos camiones negros sin placas. Saludaron."]}}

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
