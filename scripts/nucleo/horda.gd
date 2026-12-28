# Cómo se llama cada criatura de la Horda en pantalla. El código conserva los nombres de antes;
# lo que lee el jugador sale siempre de aquí.
class_name Horda

const NOMBRES := {
	"rastrero": ["Rastreador", "Rastreadores"], "coloso": ["Caudillo", "Caudillos"], "lamprea": ["Abordador", "Abordadores"],
	"cepo": ["Trampero", "Tramperos"], "verdugo": ["Verdugo", "Verdugos"], "escupidor": ["Cegador", "Cegadores"],
	"yunta": ["Acechador", "Acechadores"], "costra": ["Usurpador", "Usurpadores"], "eco": ["Señuelo", "Señuelos"]}

static func uno(cual: String) -> String:
	return NOMBRES[cual][0]

static func varios(cual: String) -> String:
	return NOMBRES[cual][1]
