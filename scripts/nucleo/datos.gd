class_name Datos

static func leer(ruta: String) -> Dictionary:
	var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	if datos is Dictionary:
		return datos
	push_error("Datos inválidos: " + ruta)
	return {}

# Catálogo oficial de los 28 vehículos modernos (7 naciones × 4 clases: MBT, IFV, Recon/ATGM, Apoyo/Ingeniero).
# Los JSON clásicos siguen en data/vehiculos/ para compatibilidad total con partidas guardadas v4.
const VEHICULOS := [
	"abrams_sepv3", "bradley_m2a4", "stryker_atgm", "himars",
	"t90m", "bmp3m", "kornet_d", "tos1a",
	"leopard_2a7v", "puma_ifv", "wiesel_tow", "kodiak",
	"leclerc_xlr", "vbci", "amx10_rcr", "ebg",
	"challenger2_tes", "warrior_csp", "ajax_recon", "trojan_avre",
	"ztz99a", "zbd04a", "ztl11", "phl16",
	"tam2c", "guarani", "cascavel_mod", "astros_mk6"]

const POR_NACION := {
	"Estados Unidos": ["abrams_sepv3", "bradley_m2a4", "stryker_atgm", "himars"],
	"Rusia": ["t90m", "bmp3m", "kornet_d", "tos1a"],
	"Alemania": ["leopard_2a7v", "puma_ifv", "wiesel_tow", "kodiak"],
	"Francia": ["leclerc_xlr", "vbci", "amx10_rcr", "ebg"],
	"Reino Unido": ["challenger2_tes", "warrior_csp", "ajax_recon", "trojan_avre"],
	"China": ["ztz99a", "zbd04a", "ztl11", "phl16"],
	"Latinoamérica": ["tam2c", "guarani", "cascavel_mod", "astros_mk6"]}

const NACIONES := ["Estados Unidos", "Rusia", "Alemania", "Francia", "Reino Unido", "China", "Latinoamérica"]

static func vehiculo(id: String) -> Dictionary:
	return leer("res://data/vehiculos/%s.json" % id)

static func vehiculos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for id: String in VEHICULOS:
		lista.append(vehiculo(id))
	return lista

static func de_nacion(nacion: String) -> Array:
	return POR_NACION.get(nacion, POR_NACION["Estados Unidos"])

# Se conservan en memoria: una textura dibujada a mano no puede liberarse.
static var _arte := {}

static func foto(nombre: String) -> Texture2D:
	var ruta := nombre + ".jpg"
	if not _arte.has(ruta):
		_arte[ruta] = load("res://arte/" + ruta)
	return _arte[ruta]

static func arte(nombre: String) -> Texture2D:
	if not _arte.has(nombre):
		_arte[nombre] = load("res://arte/%s.png" % nombre)
	return _arte[nombre]
