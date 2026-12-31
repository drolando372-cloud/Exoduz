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
	{"id": "prueba_tarde", "prueba": true, "abierto": true, "hora": 0.0, "rotulo": "LABORATORIO", "nombre": "La línea, de tarde", "mapa": "irwin", "variante": "prologo", "guion": "campo_prueba", "empieza": "abrams",
		"texto": "Campo de tiro de Fort Irwin, sin niebla. Es una prueba: no da premios ni cambia su partida."},
	{"id": "prueba_noche", "prueba": true, "abierto": true, "hora": 1.0, "rotulo": "LABORATORIO", "nombre": "La línea, de noche", "mapa": "irwin", "variante": "prologo", "guion": "campo_prueba", "empieza": "abrams",
		"texto": "Campo de tiro de Fort Irwin, sin niebla. Es una prueba: no da premios ni cambia su partida."}]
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
	return ficha(id).get("mapa", id)

static func guion(id: String) -> String:
	return ficha(id).get("guion", id)

static func superada(datos: Dictionary, id: String) -> bool:
	if ficha(id).has("prueba"):
		return false
	return int(datos.avance) > lugar(id)

# El laboratorio: qué se puede cambiar, sus valores y cuál viene puesto.
# 9 controles a la izquierda (vehículo y aliados) y 9 a la derecha (grietas, tamaños, jefe y campo).
const LAB := [
	["tanque", "Su vehículo", ["abrams", "m8", "m4a3e8", "m26", "m18", "m7", "brdm1", "t34_85m", "kv2", "isu122s", "gongchen", "tipo58", "is2", "su100", "cascavel"], 0],
	["escuadra", "Su escuadra", [0, 1, 2], 0],
	["tanques", "Abrams en línea", [0, 1, 2, 3, 5, 8], 2],
	["blindados", "Bradley en línea", [0, 1, 2, 3, 5, 8], 2],
	["pelotones", "Pelotones en línea", [0, 2, 4, 6, 8], 2],
	["refuerzos", "Refuerzos aliados", ["Normales", "Rápidos 2s"], 1],
	["remolque", "Aliado averiado", ["No", "Sí"], 1],
	["apoyo", "Recarga art./A-10", ["Normal", "Rápida 5s"], 1],
	["ia_apoyo", "Apoyo automático", ["No", "Batería+Aire"], 0],
	["grietas", "Grietas activas", [0, 1, 2, 3, 4, 5, 6], 3],
	["tamano", "Tamaño grietas", ["Mixtas", "Pequeña", "Mediana", "Grande+Jefe"], 0],
	["reabre", "Reapertura grieta", ["Nunca", "12 s", "25 s", "45 s"], 2],
	["jefe", "Jefe final", ["No", "El Cerco"], 0],
	["oleada", "Cantidad / oleada", [25, 50, 100, 250, 500], 2],
	["intervalo", "Cada cuánto salen", ["3 s", "6 s", "12 s", "20 s"], 1],
	["tope", "Máximo en campo", [0, 300, 1000, 2500, 5000], 1],
	["hora", "Hora", ["Tarde", "Noche"], 0],
	["dano", "Recibe daño", ["Sí", "No"], 0]]
static var lab := {}

# El valor puesto en el laboratorio; para los de texto, su lugar en la lista.
static func ajuste(clave: String) -> Variant:
	for fila: Array in LAB:
		if fila[0] == clave:
			var i: int = lab.get(clave, fila[3])
			return fila[2][i] if fila[2][i] is int or clave == "tanque" else i
	return 0

# Los vehículos que salen: el elegido, el ligero y la artillería. El sitio del que falte
# o del que ya elegiste lo ocupa el primero de los otros que tengas.
static func escuadra(datos: Dictionary, id: String) -> Array[String]:
	var cual := ficha(id)
	var salen: Array[String] = [str(cual.get("empieza", datos.vehiculo))]
	if cual.has("prueba"):
		salen = [str(ajuste("tanque"))]
		for otro: String in ["m4a3e8", "brdm1", "t34_85m"]:
			if salen.size() <= int(ajuste("escuadra")) and not salen.has(otro):
				salen.append(otro)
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
