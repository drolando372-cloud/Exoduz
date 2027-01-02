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

# Resuelve perforación, rebote metálico y daño a módulos críticos según zona de impacto.
static func resolver_impacto(dir_tiro: Vector2, rumbo_blanco: float, blindaje_base: float, penetracion: float, dano_base: float, tipo_mun: String, lateral: float = 0.58, trasero: float = 0.30) -> Dictionary:
	var perf: Dictionary = perfil_canon(tipo_mun)
	if bool(perf.humo):
		return {"rebote": false, "dano": 0.0, "zona": "HUMO", "modulo": "", "etiqueta": "HUMO"}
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
	var blind_eff: float = maxf(0.25, blindaje_base * mult_blind * 10.0)
	var pen_eff: float = maxf(0.5, penetracion) * float(perf.pen)
	# Rebote real cuando APFSDS/HEAT no logra vencer el blindaje frontal/oblicuo.
	if tipo_mun != "HE" and pen_eff < blind_eff * 0.88:
		return {"rebote": true, "dano": 0.0, "zona": zona, "modulo": "", "etiqueta": "REBOTE (%s)" % zona}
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
	return {"rebote": false, "dano": dano_final, "zona": zona, "modulo": modulo, "etiqueta": etiqueta}
