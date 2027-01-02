# Física de balística real, blindaje direccional, rebotes metálicos, módulos críticos
# y perfiles de munición principal (APFSDS / HE / HEAT / HUMO) y secundaria (FMJ / AP-I).
class_name Balistica

const MUNICION_CANON: Array[String] = ["APFSDS", "HE", "HEAT", "HUMO"]
const MUNICION_MG: Array[String] = ["FMJ", "AP-I"]

static func perfil_canon(tipo: String) -> Dictionary:
	match tipo:
		"HE":
			return {"nombre": "HE", "pen": 0.45, "dano": 0.85, "radio": 1.55, "vel": 0.88, "color": Color(1.0, 0.58, 0.22), "humo": false}
		"HEAT":
			return {"nombre": "HEAT", "pen": 1.15, "dano": 1.05, "radio": 0.85, "vel": 1.00, "color": Color(1.0, 0.72, 0.30), "humo": false}
		"HUMO":
			return {"nombre": "HUMO", "pen": 0.0, "dano": 0.0, "radio": 1.80, "vel": 0.82, "color": Color(0.84, 0.86, 0.82), "humo": true}
		_:
			return {"nombre": "APFSDS", "pen": 1.40, "dano": 1.18, "radio": 0.42, "vel": 1.32, "color": Color(1.0, 0.92, 0.65), "humo": false}

static func perfil_mg(tipo: String) -> Dictionary:
	match tipo:
		"AP-I":
			return {"nombre": "AP-I", "vs_inf": 0.90, "vs_blind": 1.15, "color": Color(1.0, 0.54, 0.28, 0.95)}
		_:
			return {"nombre": "FMJ", "vs_inf": 1.25, "vs_blind": 0.35, "color": Color(1.0, 0.86, 0.56, 0.92)}

# BUG-35: incidencia sobre la plancha que de verdad toca el proyectil, en grados desde su normal.
# `local` es el punto de impacto visto desde el centro del blanco y `medio`, medio largo y medio ancho
# del casco. La plancha frontal va inclinada (glacis) y el costado apenas: esa caída también cuenta.
const INCIDENCIA_REBOTE := 65.0
const GLACIS := 60.0
const GLACIS_LIGERO := 48.0
const COSTADO := 20.0
# La plancha no es lisa: soldaduras, bisagras y faldones cambian la normal unos grados en cada impacto.
const IRREGULAR := 5.0
const DANO_REBOTE := 0.15
static func incidencia(dir_tiro: Vector2, rumbo_blanco: float, local: Vector2, medio: Vector2, blindaje: float) -> Array:
	var d := dir_tiro.normalized().rotated(-rumbo_blanco)
	var p := local.rotated(-rumbo_blanco)
	# Un proyectil que llegó por el círculo de choque sin cortar la caja roza la arista más cercana.
	var n := d.orthogonal()
	var silueta := absf(n.x) * medio.x + absf(n.y) * medio.y
	p = n * clampf(p.dot(n), -silueta * 0.97, silueta * 0.97)
	var entra := -INF
	var eje := 0
	for i in 2:
		if absf(d[i]) < 0.0001:
			continue
		var k: float = (-signf(d[i]) * medio[i] - p[i]) / d[i]
		if k > entra:
			entra = k
			eje = i
	var cara := "LATERAL"
	var cae := COSTADO
	if eje == 0:
		cara = "FRONTAL" if d.x < 0.0 else "TRASERO"
		cae = (GLACIS if blindaje >= 0.30 else GLACIS_LIGERO) if cara == "FRONTAL" else 0.0
	var ang := rad_to_deg(acos(clampf(absf(d[eje]) * cos(deg_to_rad(cae)), 0.0, 1.0)))
	return [clampf(ang + clampf(randfn(0.0, IRREGULAR), -2.0 * IRREGULAR, 2.0 * IRREGULAR), 0.0, 90.0), cara]

# Resuelve perforación, rebote metálico y daño a módulos críticos según zona de impacto.
static func resolver_impacto(dir_tiro: Vector2, rumbo_blanco: float, blindaje_base: float, penetracion: float, dano_base: float, tipo_mun: String, lateral: float = 0.58, trasero: float = 0.30, local: Vector2 = Vector2.ZERO, medio: Vector2 = Vector2(90.0, 48.0)) -> Dictionary:
	var perf: Dictionary = perfil_canon(tipo_mun)
	if bool(perf.humo):
		return {"rebote": false, "dano": 0.0, "zona": "HUMO", "modulo": "", "etiqueta": "HUMO", "incidencia": 0.0}
	var entrada: Vector2 = -dir_tiro.normalized()
	var frente: Vector2 = Vector2.from_angle(rumbo_blanco)
	var d_frente: float = entrada.dot(frente)
	var zona: String = "LATERAL"
	var mult_blind: float = lateral
	if d_frente > 0.60:
		zona = "FRONTAL"
		mult_blind = 1.00
	elif d_frente < -0.58:
		zona = "TRASERO"
		mult_blind = trasero
	var inc: Array = incidencia(dir_tiro, rumbo_blanco, local, medio, blindaje_base)
	var blind_eff: float = maxf(0.25, blindaje_base * mult_blind * 10.0)
	var pen_eff: float = maxf(0.5, penetracion) * float(perf.pen)
	# Rebota lo cinético que entra a más de 65° de la normal en frente o costado, y lo que no vence el
	# blindaje. Chapa fina (menos de 0.15) no desvía un proyectil de cañón: la atraviesa igual.
	var oblicuo: bool = tipo_mun == "APFSDS" and str(inc[1]) != "TRASERO" and float(inc[0]) > INCIDENCIA_REBOTE and blindaje_base >= 0.15
	if oblicuo or tipo_mun != "HE" and pen_eff < blind_eff * 0.88:
		return {"rebote": true, "dano": dano_base * float(perf.dano) * DANO_REBOTE, "zona": zona, "modulo": "", "etiqueta": "REBOTE (%s)" % (str(inc[1]) if oblicuo else zona), "incidencia": inc[0]}
	var factor_dano: float = float(perf.dano)
	if tipo_mun == "HE" and blind_eff > 2.2:
		factor_dano *= 0.38
	elif zona == "TRASERO":
		factor_dano *= 1.35
	elif zona == "LATERAL":
		factor_dano *= 1.15
	var dano_final: float = dano_base * factor_dano
	var modulo: String = ""
	var etiqueta: String = "IMPACTO %s" % zona
	if zona == "TRASERO" and randf() < 0.36:
		modulo = "INCENDIO"
		etiqueta = "¡MOTOR EN LLAMAS!"
	elif zona == "LATERAL" and randf() < 0.26:
		modulo = "ORUGA"
		etiqueta = "¡ORUGA ROTA!"
	elif tipo_mun != "HE" and pen_eff > blind_eff * 1.45 and randf() < 0.14:
		modulo = "AMMO_RACK"
		dano_final *= 2.4
		etiqueta = "¡MUNICIÓN DETONADA!"
	return {"rebote": false, "dano": dano_final, "zona": zona, "modulo": modulo, "etiqueta": etiqueta, "incidencia": inc[0]}
