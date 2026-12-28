# Las cuatro piezas de cada vehículo: qué cambian, cuánto cuestan y qué poder suman.
class_name Piezas

const NOMBRES := ["Armamento", "Motor", "Blindaje", "Óptica"]
# De serie, reforzada y última generación: una línea por sistema.
const TITULOS := [
	["Arma de serie", "Arma reforzada", "Arma con freno de boca"],
	["Motor de serie", "Escape abierto", "Motor con rejilla blindada"],
	["Casco de serie", "Placas soldadas", "Placas espaciadas"],
	["Mira de serie", "Reflector", "Reflector doble y periscopio"]]
const ICONOS := ["i_canon", "i_motor", "i_placa", "i_optica"]
# Por nivel: [chatarra, aleación].
const PRECIO := [[0, 0], [300, 0], [900, 15]]
# Cada dato se multiplica según el nivel de su pieza.
const EFECTO := [
	{"dano": [1.12, 1.21], "recarga": [0.93, 0.865], "mg_cadencia": [1.10, 1.20], "mg_cinta": [1.10, 1.20]},
	{"velocidad": [1.07, 1.14], "aceleracion": [1.12, 1.25], "giro": [1.08, 1.16], "embestida": [1.2, 1.45]},
	{"integridad": [1.14, 1.27]},
	{"vision": [1.10, 1.20], "alcance": [1.06, 1.12], "giro_torreta": [1.12, 1.25], "mg_alcance": [1.06, 1.12]}]

static func montar(v: Dictionary, niveles: Array) -> Dictionary:
	var listo := v.duplicate(true)
	for i in 4:
		var nivel := int(niveles[i])
		if nivel > 0:
			for dato: String in EFECTO[i]:
				listo[dato] = float(listo[dato]) * float(EFECTO[i][dato][nivel - 1])
	if int(niveles[2]) > 0:
		listo.blindaje = float(listo.blindaje) + 0.04 * int(niveles[2])
	listo["piezas"] = niveles.duplicate()
	return listo

# De serie vale 100; con todo de élite, 140. EFECTO cumple esa cifra: el fuego por
# segundo y el aguante suben cerca de un 20 % con la reforzada y un 40 % con la última.
static func poder(niveles: Array) -> int:
	var suma := 100
	for n: Variant in niveles:
		suma += int(n) * 5
	return suma

static func efecto(i: int, nivel: int) -> String:
	if nivel == 0:
		return "Es la que trae el vehículo"
	var n := nivel - 1
	match i:
		0:
			return "Daño +%d %%, recarga -%d %%, ametralladora +%d %%" % [roundi((EFECTO[0].dano[n] - 1.0) * 100.0), roundi((1.0 - EFECTO[0].recarga[n]) * 100.0), roundi((EFECTO[0].mg_cadencia[n] - 1.0) * 100.0)]
		1:
			return "+%d %% de velocidad, arrolla un %d %% más" % [roundi((EFECTO[1].velocidad[n] - 1.0) * 100.0), roundi((EFECTO[1].embestida[n] - 1.0) * 100.0)]
		2:
			return "+%d %% de integridad y encaja mejor los golpes" % roundi((EFECTO[2].integridad[n] - 1.0) * 100.0)
	return "+%d %% de visión, la torreta gira un %d %% más rápido" % [roundi((EFECTO[3].vision[n] - 1.0) * 100.0), roundi((EFECTO[3].giro_torreta[n] - 1.0) * 100.0)]
