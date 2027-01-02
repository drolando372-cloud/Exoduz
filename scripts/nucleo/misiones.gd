# La campaña en orden: qué paga cada misión, qué entrega y qué se lee en el taller.
# Superar la que está en el lugar N deja `avance` en N + 1.
class_name Misiones

# premio y repetir: chatarra y aleación al terminarla la primera vez y las siguientes.
# escuadra: con cuántos vehículos se sale, si los tienes. `escolta` es solo al repetirla.
# suma: vehículo que se une a mitad de la misión. escuadra_repetir: cuántos salen después.
# empieza: el vehículo que presta la misión, sea cual sea el tuyo.
# entrega: vehículo que se recibe. Sin `lista`, solo tiene ficha en el taller.
const CAMPANA := [
	{"id": "prologo", "lista": true, "rotulo": "PRÓLOGO", "nombre": "El último ejercicio", "abierto": true, "hora": 0.0, "mapa": "irwin", "guion": "irwin_prologo", "empieza": "abrams",
		"donde": "FORT IRWIN, 16:30", "foto": "menu/prologo",
		"texto": "Último ejercicio del día. Blancos de cartón, munición de verdad y todos pensando en la cena.",
		"metas": ["Cumpla el ejercicio", "Vuelva para la cena"], "trae": "y un tanque del museo", "foto_final": "cine_luces", "pie": "17:12. Lo último que grabó la cámara.",
		"premio": [320, 0], "repetir": [40, 0],
		"final": ["EL PRIMER NIDO", "Si destruyes el nido, la marea cae con él, y ahora el mundo lo sabe. El museo de Nora es el nuevo centro de mando.", "El museo sigue en pie."]},
	{"id": "mision_1", "lista": true, "abierto": true, "hora": 1.0, "rotulo": "MISIÓN 1", "nombre": "La noche más larga", "mapa": "irwin", "guion": "irwin",
		"donde": "FORT IRWIN, 02:00", "foto": "menu/mision_1",
		"texto": "Ruiz aguanta con cinco tanques y ni un proyectil. No se va porque detrás hay heridos. Y en el pueblo, una niña contesta el teléfono.",
		"metas": ["Llévele munición a Ruiz", "Saque a las familias", "Que alguien vea amanecer"], "trae": "un vehículo ligero y 5 balizas", "foto_final": "cine_amanece", "pie": "06:52. Amaneció.",
		"premio": [600, 6], "repetir": [20, 2], "entrega": "ligero", "escuadra": 3, "escolta": true,
		"final": ["TODAVÍA", "La doctora Kern está con ustedes y la escuadra ya tiene tres tanques.", "Fort Irwin vuelve a quedar en silencio."]},
	{"id": "vegas", "lista": false, "rotulo": "MISIÓN 2", "nombre": "La ciudad de la luz",
		"texto": "Las Vegas encendida es una muralla. Algo hecho de tanques muertos viene por el desierto."},
	{"id": "hoover", "lista": false, "rotulo": "MISIÓN 3", "nombre": "La presa",
		"texto": "Sin la presa Hoover no hay luz."},
	{"id": "nochevieja", "lista": false, "rotulo": "MISIÓN 4", "nombre": "Nochevieja",
		"texto": "Las Vegas a oscuras."},
	{"id": "mision_2", "lista": false, "rotulo": "MISIÓN DEL PEAJE", "nombre": "El peaje",
		"texto": "Alguien sigue vivo en una garita. Sales con dos vehículos y vuelves con tres.",
		"premio": [900, 24], "repetir": [140, 10], "entrega": "m7", "suma": "m7", "escuadra": 2, "escuadra_repetir": 3,
		"final": ["VEGA A SALVO", "La sargento Vega se queda con ustedes, y la M7 también.", "El peaje queda en silencio otra vez."]}]
# Escenas sueltas para juzgar cómo se ve y se siente algo. No cuentan para la campaña: ni
# premio ni avance.
const PRUEBAS := [
	{"id": "prueba_tarde", "prueba": true, "abierto": true, "hora": 0.0, "rotulo": "MANIOBRAS", "nombre": "Campo de Maniobras (Día)", "mapa": "campo_pruebas", "guion": "campo_prueba", "empieza": "abrams",
		"texto": "Sector 1 (480 × 360 m, urbano-industrial) o Sector 2 (840 × 600 m, avenida con rotonda): edificios destructibles, defensas fijas, bahía con mecánicos y desembarcos de La Horda."},
	{"id": "prueba_noche", "prueba": true, "abierto": true, "hora": 1.0, "rotulo": "MANIOBRAS", "nombre": "Campo de Maniobras (Noche)", "mapa": "campo_pruebas", "guion": "campo_prueba", "empieza": "abrams",
		"texto": "De noche: Sector 1 (480 × 360 m, urbano-industrial) o Sector 2 (840 × 600 m, avenida con rotonda), con defensas fijas, bahía con mecánicos y desembarcos de La Horda."}]
# Repetir una misión superada rinde menos: el dinero grande está en avanzar.
const RINDE_REPETIDA := 0.35

static func lugar(id: String) -> int:
	for i in CAMPANA.size():
		if CAMPANA[i].id == id:
			return i
	push_error("Misión desconocida: " + id)
	return 0

static func ficha(id: String) -> Dictionary:
	for p: Dictionary in PRUEBAS:
		if p.id == id:
			return p
	return CAMPANA[lugar(id)]

# Varias misiones pueden compartir lugar, cada una con su guion.
static func mapa(id: String) -> String:
	if ficha(id).has("prueba"):
		return str(SECTORES[clampi(int(lab.get("sector", 0)), 0, SECTORES.size() - 1)][0])
	return ficha(id).get("mapa", id)

static func guion(id: String) -> String:
	return ficha(id).get("guion", id)

static func superada(datos: Dictionary, id: String) -> bool:
	if ficha(id).has("prueba"):
		return false
	return int(datos.avance) > lugar(id)

# Campo de Maniobras 100 % mecanizado: 7 controles a la izquierda y 7 a la derecha (cero infantería).
# "tanque" permanece en índice 0 para compatibilidad con scripts/nucleo/prueba.gd (--tanque=).
# Terrenos del laboratorio: [mapa, nombre corto, ficha].
const SECTORES := [
	["campo_pruebas", "SECTOR 1", "480 × 360 m · Urbano-industrial denso"],
	["avenida_metropolitana", "SECTOR 2", "840 × 600 m · Avenida Metropolitana"]]
const LAB := [
	["tanque", "Su vehículo", Datos.VEHICULOS, 0],
	["sector", "Sector", ["Sector 1", "Sector 2"], 0],
	["fuerza", "Fuerza enemiga", ["La Horda", "Nación", "Ambas"], 0],
	["nacion", "Nación aliada", Datos.NACIONES, 0],
	["escuadra", "Escolta jugador", [0, 1, 2, 3], 3],
	["tanques", "MBT aliados", [0, 1, 2, 3, 4, 6], 2],
	["blindados", "IFV aliados", [0, 1, 2, 3, 4, 6], 2],
	["remolque", "Aliado averiado", ["No", "Sí"], 1],
	["convoy", "Convoy de escolta", ["No", "Sí"], 0],
	["bando_en", "Nación enemiga", ["Rusia", "China", "Estados Unidos", "Alemania", "Francia", "Reino Unido", "Latinoamérica", "Coalición"], 0],
	["enem_tanques", "MBT enemigos", [], 2],
	["enem_ifv", "IFV enemigos", [], 2],
	["enem_caza", "Recon/ATGM enem.", [], 1],
	["enem_apoyo", "Artillería/MLRS", [], 1],
	["apoyo", "Recarga Apoyos", ["Normal", "Rápida 5s"], 1],
	["hora", "Hora / Clima", ["Día", "Noche"], 0]]
static var lab := {}

# UX-04: contadores enemigos de rango libre. Guardan la cantidad misma (no un lugar en una lista);
# entre los cuatro tipos se despliegan de 1 a 100 vehículos.
const ENEMIGOS := ["enem_tanques", "enem_ifv", "enem_caza", "enem_apoyo"]
const ENEMIGOS_MAX := 100
const NACIONES_ENEMIGAS := ["Rusia", "China", "Estados Unidos", "Alemania", "Francia", "Reino Unido", "Latinoamérica"]
# Modelos por tipo para la Coalición, o cuando la nación no tiene vehículo propio de ese tipo.
const COALICION := {
	"enem_tanques": ["t90m", "ztz99a", "leopard_2a7v", "leclerc_xlr", "challenger2_tes", "tam2c"],
	"enem_ifv": ["bmp3m", "zbd04a", "puma_ifv", "vbci", "warrior_csp", "guarani"],
	"enem_caza": ["kornet_d", "ztl11", "wiesel_tow", "amx10_rcr", "ajax_recon", "cascavel_mod"],
	"enem_apoyo": ["tos1a", "phl16", "himars", "astros_mk6"]}

static func total_enemigos() -> int:
	var suma := 0
	for clave: String in ENEMIGOS:
		suma += int(ajuste(clave))
	return suma

# Cambia un contador sin que el total salga de 1..100.
static func sumar_enemigos(clave: String, cuanto: int) -> void:
	var tiene: int = int(ajuste(clave))
	var otros: int = total_enemigos() - tiene
	lab[clave] = clampi(tiene + cuanto, 1 if otros == 0 else 0, ENEMIGOS_MAX - otros)

static func modelos_enemigos(clave: String) -> Array:
	var nac: int = int(ajuste("bando_en"))
	if nac >= 0 and nac < NACIONES_ENEMIGAS.size():
		var flota: Array = Datos.de_nacion(str(NACIONES_ENEMIGAS[nac]))
		var lugar_f: int = ENEMIGOS.find(clave)
		if lugar_f < flota.size():
			return [flota[lugar_f]]
	return COALICION[clave]

# El valor puesto en el laboratorio; para los de texto, su lugar en la lista.
static func ajuste(clave: String) -> Variant:
	if clave == "dano":
		return int(lab.get("dano", 0))
	for fila: Array in LAB:
		if fila[0] == clave:
			if clave in ENEMIGOS:
				return clampi(int(lab.get(clave, fila[3])), 0, ENEMIGOS_MAX)
			var arr: Array = fila[2]
			var i: int = clampi(int(lab.get(clave, fila[3])), 0, arr.size() - 1)
			return arr[i] if arr[i] is int or clave == "tanque" else i
	return 0

# Los vehículos que salen: el elegido y escoltas modernos de su nación.
static func escuadra(datos: Dictionary, id: String) -> Array[String]:
	var cual := ficha(id)
	var salen: Array[String] = [str(cual.get("empieza", datos.vehiculo))]
	if cual.has("prueba"):
		var elegido: String = str(ajuste("tanque"))
		salen = [elegido]
		var nac_idx: int = clampi(int(ajuste("nacion")), 0, Datos.NACIONES.size() - 1)
		var flota: Array = Datos.de_nacion(Datos.NACIONES[nac_idx])
		# El aliado averiado es el cuarto de la escuadra: se suma a los tres en cuanto lo remolcan.
		var acompanan: int = mini(int(ajuste("escuadra")), 2 if int(ajuste("remolque")) == 1 else 3)
		for otro_v: Variant in flota:
			var otro: String = str(otro_v)
			if salen.size() <= acompanan and not salen.has(otro):
				salen.append(otro)
		# Las naciones con tres vehículos completan la escuadra repitiendo los suyos.
		var i := 0
		while salen.size() <= acompanan and not flota.is_empty():
			salen.append(str(flota[i % flota.size()]))
			i += 1
		return salen
	if cual.has("empieza"):
		return salen
	if cual.has("escolta") and not superada(datos, id):
		return salen
	var cuantos := int(cual.get("escuadra_repetir" if superada(datos, id) else "escuadra", cual.get("escuadra", 1)))
	var orden := ["brdm1", "m8", "m7"] + Datos.VEHICULOS
	for otro: String in orden:
		if salen.size() < cuantos and Guardado.tiene(datos, otro) and not salen.has(otro):
			salen.append(otro)
	return salen

# Lo que se recibe al superarla. Si ya lo tienes, el primero de los que te falten.
static func premia(datos: Dictionary, id: String) -> String:
	var cual := ficha(id)
	if not cual.has("entrega"):
		return ""
	# El ligero es el del país del tanque que sacó del museo.
	var suyo := "m8" if Datos.vehiculo(datos.vehiculo).nacion == "Estados Unidos" else "brdm1"
	for otro: String in [suyo if cual.entrega == "ligero" else str(cual.entrega), "brdm1", "m8", "m4a3e8", "t34_85m"]:
		if not Guardado.tiene(datos, otro):
			return otro
	return ""

# La que toca jugar ahora, o nada si ya superaste todas las que existen.
static func siguiente(datos: Dictionary) -> Dictionary:
	var i := int(datos.avance)
	return CAMPANA[i] if i < CAMPANA.size() and CAMPANA[i].lista else {}
