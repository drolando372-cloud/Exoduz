# La libreta de Mori: cuatro hojas que se arman con lo que se encuentra y dos que se llenan solas. Solo dice lo que
# alguien vio, y a veces se equivoca.
class_name Libreta

enum {RASTREADOR, RUIZ, PUEBLO, AVISOS, CERCO, COMPANIA}
const HOJAS := [
	{"titulo": "Rastreador", "premio": "su ametralladora limpia a los trepados un 10 % más rápido", "piezas": ["rastreador_1", "rastreador_2", "rastreador_3", "rastreador_4"]},
	{"titulo": "Los cinco de Ruiz", "premio": "emblema con los cinco nombres para su torreta", "piezas": ["ruiz_1", "ruiz_2", "ruiz_3", "ruiz_4", "ruiz_5"]},
	{"titulo": "El pueblo de mentira", "premio": "Tina lo llama antes de cada operación", "piezas": ["pueblo_1", "pueblo_2", "pueblo_3", "pueblo_4"]},
	{"titulo": "Los once avisos", "premio": "Kern le avisa de cada grieta dos segundos antes", "piezas": ["avisos_1", "avisos_2", "avisos_3", "avisos_4"]},
	{"titulo": "El Cerco", "piezas": []},
	{"titulo": "Compañía Alba", "piezas": []}]
# Dónde está (metros), qué dice la tarjeta al encontrarla y la pista mientras falta.
const PIEZAS := {
	"rastreador_1": [1948, 1326, "Rastreador", "No es hueso ni metal. Nora la pasó por la lima y se gastó la lima.", "cerca del museo"],
	"rastreador_2": [1589, 1261, "Rastreador", "Nos dejaron entrar al almacén. Después apagaron la luz.", "en el almacén de munición"],
	"rastreador_3": [499, 789, "Rastreador", "Una raya: vacía. Dos rayas: hay gente. Llevaban la cuenta.", "en una pared de la ciudad falsa"],
	"rastreador_4": [954, 654, "Rastreador", "Estaba sentado en medio de la calle, moviendo la cola. Le dieron la vuelta.", "en la carretera del oeste"],
	"ruiz_1": [1929, 871, "Tanque 1: ABUELA", "Si ella no se asustó con nada, este tampoco.", "donde duerme Ruiz"],
	"ruiz_2": [1831, 789, "Tanque 3: DOÑA ROSA", "Hacen café en el motor. Está malísimo. Todos se lo toman.", "cerca del hospital"],
	"ruiz_3": [2014, 799, "Tanque 4: MARTES", "Lo iban a dar de baja un martes. Van seis martes.", "al norte del cruce de la base"],
	"ruiz_4": [1829, 959, "Tanque 2: SIN FRENOS", "Los frenos sirven. El que no sirve es Dawson, su conductor.", "en el patio de blindados"],
	"ruiz_5": [2129, 869, "Tanque 5: ÚLTIMA CUOTA", "El recibo de su casa. Le faltaba un pago.", "donde comen los tanquistas"],
	"pueblo_1": [559, 559, "El pueblo de mentira", "¿Otra vez te toca hacer de muerta hoy?", "al norte de la ciudad falsa"],
	"pueblo_2": [795, 697, "El pueblo de mentira", "NO TIENEN CHALECO DE SEGURIDAD.", "donde descansan los actores"],
	"pueblo_3": [699, 863, "El pueblo de mentira", "Cumpleaños de Tina. Torta: la de fresa, NO la de chocolate.", "en la avenida, al sur"],
	"pueblo_4": [601, 769, "El pueblo de mentira", "Cacahuate, soy papá. Voy por ayuda. No le abras a nadie.", "por donde Andrés salió a buscar ayuda"],
	"avisos_1": [2079, 1319, "Los once avisos", "Viene de aquí. Por favor, que alguien me llame.", "en el puesto de mando del museo"],
	"avisos_2": [1519, 1299, "Los once avisos", "40 cajas vacías, forradas. Recoger llenas el 14.", "junto al depósito de munición"],
	"avisos_3": [1447, 689, "Los once avisos", "Dos camiones negros, sin placas. Les hice señas. Me saludaron.", "en una patrulla de la carretera"],
	"avisos_4": [301, 329, "Los once avisos", "Hoy me contestaron, por fin. Fue la señal.", "en Goldstone"]}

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
