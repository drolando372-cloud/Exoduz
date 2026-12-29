# La campaña en orden: qué paga cada misión, qué entrega y qué se lee en el taller.
# Superar la que está en el lugar N deja `avance` en N + 1.
class_name Misiones

# premio y repetir: chatarra y aleación al terminarla la primera vez y las siguientes.
# escuadra: con cuántos vehículos se sale, si los tienes. `escolta` es solo al repetirla.
# suma: vehículo que se une a mitad de la misión. escuadra_repetir: cuántos salen después.
# empieza: el vehículo que presta la misión, sea cual sea el tuyo.
# entrega: vehículo que se recibe. Sin `lista`, solo tiene ficha en el taller.
const CAMPANA := [
	{"id": "prologo", "lista": true, "rotulo": "PRÓLOGO", "nombre": "El último sol", "mapa": "irwin", "guion": "irwin_prologo", "empieza": "abrams",
		"texto": "Fort Irwin, 13 de noviembre, 16:51. Tarde clara, prueba de tiro. Faltan veintiún minutos.",
		"premio": [320, 0], "repetir": [40, 0],
		"final": ["LA PRIMERA QUE SE CIERRA", "Una grieta se puede cerrar. En el museo hay sesenta personas y un taller.", "La luz del museo sigue encendida."]},
	{"id": "mision_1", "lista": true, "rotulo": "MISIÓN 1", "nombre": "La noche más larga", "mapa": "irwin", "guion": "irwin",
		"texto": "Son las nueve de la noche. Lo que siga en la base al amanecer ya no va a existir. Crúzala hasta Goldstone y saca a quien puedas.",
		"premio": [600, 6], "repetir": [20, 2], "entrega": "brdm1", "escuadra": 3, "escolta": true,
		"final": ["ES EL MISMO MINUTO", "La doctora Kern está con ustedes. Entre lo que quedó en la base, Nora levantó otro vehículo para la escuadra.", "Fort Irwin vuelve a quedar en silencio."]},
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
	{"id": "prueba_tarde", "prueba": true, "abierto": true, "hora": 0.0, "rotulo": "ESCENA DE PRUEBA", "nombre": "La línea, de tarde", "mapa": "irwin", "variante": "prologo", "guion": "campo_prueba", "empieza": "abrams",
		"texto": "Campo de tiro de Fort Irwin, sin niebla. Es una prueba: no da premios ni cambia tu partida."},
	{"id": "prueba_noche", "prueba": true, "abierto": true, "hora": 1.0, "rotulo": "ESCENA DE PRUEBA", "nombre": "La línea, de noche", "mapa": "irwin", "variante": "prologo", "guion": "campo_prueba", "empieza": "abrams",
		"texto": "Campo de tiro de Fort Irwin, sin niebla. Es una prueba: no da premios ni cambia tu partida."}]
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

# Con cuál se sale en la escena de prueba, para comparar disparos y explosiones.
static var tanque_prueba := "abrams"

static func otro_tanque() -> String:
	var todos := ["abrams", "m26", "t34_85m", "m4a3e8", "m7", "brdm1"]
	return todos[(todos.find(tanque_prueba) + 1) % todos.size()]

# Los vehículos que salen: el elegido, el ligero y la artillería. El sitio del que falte
# o del que ya elegiste lo ocupa el primero de los otros que tengas.
static func escuadra(datos: Dictionary, id: String) -> Array[String]:
	var cual := ficha(id)
	var salen: Array[String] = [str(cual.get("empieza", datos.vehiculo))]
	if cual.has("prueba"):
		return [tanque_prueba]
	if cual.has("empieza"):
		return salen
	if cual.has("escolta") and not superada(datos, id):
		return salen
	var cuantos := int(cual.get("escuadra_repetir" if superada(datos, id) else "escuadra", cual.get("escuadra", 1)))
	var orden := ["brdm1", "m7"] + Datos.VEHICULOS
	for otro: String in orden:
		if salen.size() < cuantos and Guardado.tiene(datos, otro) and not salen.has(otro):
			salen.append(otro)
	return salen

# Lo que se recibe al superarla. Si ya lo tienes, el primero de los que te falten.
static func premia(datos: Dictionary, id: String) -> String:
	var cual := ficha(id)
	if not cual.has("entrega"):
		return ""
	for otro: String in [str(cual.entrega), "m4a3e8", "t34_85m"]:
		if not Guardado.tiene(datos, otro):
			return otro
	return ""

# La que toca jugar ahora, o nada si ya superaste todas las que existen.
static func siguiente(datos: Dictionary) -> Dictionary:
	var i := int(datos.avance)
	return CAMPANA[i] if i < CAMPANA.size() and CAMPANA[i].lista else {}
