# La campaña en orden: qué paga cada misión, qué entrega y qué se lee en el taller.
# Superar la que está en el lugar N deja `avance` en N + 1.
class_name Misiones

# premio y repetir: chatarra y aleación al terminarla la primera vez y las siguientes.
# escuadra: con cuántos vehículos se sale, si los tienes. `escolta` es solo al repetirla.
# suma: vehículo que se une a mitad de la misión. escuadra_repetir: cuántos salen después.
# entrega: vehículo que se recibe. Sin `lista`, solo tiene ficha en el taller.
const CAMPANA := [
	{"id": "prologo", "lista": true, "rotulo": "PRÓLOGO", "nombre": "Lo único que arranca", "mapa": "irwin", "guion": "irwin_prologo",
		"texto": "Fort Irwin, primera noche. Saca el tanque del museo y cierra tu primera grieta.",
		"premio": [320, 0], "repetir": [40, 0],
		"final": ["A SALVO", "Su escuadra ya tiene un taller. Con lo que recogió alcanza para la primera mejora.", "De vuelta en el taller."]},
	{"id": "mision_1", "lista": true, "rotulo": "MISIÓN 1", "nombre": "Fort Irwin", "mapa": "irwin", "guion": "irwin",
		"texto": "Cruza la base apagada por la ruta que quieras y llega a las antenas de Goldstone.",
		"premio": [600, 20], "repetir": [100, 8], "entrega": "brdm1", "escuadra": 3, "escolta": true,
		"final": ["CERCO ROTO", "La doctora Kern está a salvo. Con lo que quedó en la base, su taller levantó un vehículo ligero: el BRDM-1.", "Fort Irwin vuelve a quedar en silencio."]},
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
# Repetir una misión superada rinde menos: el dinero grande está en avanzar.
const RINDE_REPETIDA := 0.35

static func lugar(id: String) -> int:
	for i in CAMPANA.size():
		if CAMPANA[i].id == id:
			return i
	push_error("Misión desconocida: " + id)
	return 0

static func ficha(id: String) -> Dictionary:
	return CAMPANA[lugar(id)]

# Varias misiones pueden compartir lugar, cada una con su guion.
static func mapa(id: String) -> String:
	return ficha(id).get("mapa", id)

static func guion(id: String) -> String:
	return ficha(id).get("guion", id)

static func superada(datos: Dictionary, id: String) -> bool:
	return int(datos.avance) > lugar(id)

# Los vehículos que salen: el elegido, el ligero y la artillería. El sitio del que falte
# o del que ya elegiste lo ocupa el primero de los otros que tengas.
static func escuadra(datos: Dictionary, id: String) -> Array[String]:
	var salen: Array[String] = [str(datos.vehiculo)]
	var cual := ficha(id)
	if cual.has("escolta") and not superada(datos, id):
		return salen
	var cuantos := int(cual.get("escuadra_repetir" if superada(datos, id) else "escuadra", cual.get("escuadra", 1)))
	var orden := ["brdm1", "m7"] + Datos.VEHICULOS
	for otro: String in orden:
		if salen.size() < cuantos and Guardado.tiene(datos, otro) and not salen.has(otro):
			salen.append(otro)
	return salen

# La que toca jugar ahora, o nada si ya superaste todas las que existen.
static func siguiente(datos: Dictionary) -> Dictionary:
	var i := int(datos.avance)
	return CAMPANA[i] if i < CAMPANA.size() and CAMPANA[i].lista else {}
