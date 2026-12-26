class_name Config

const WORLD_SIZE := 3600.0
const ZOOM := 0.68
const DEFENSE := 10.0
const MAX_LEVEL := 5
# 0 corredor, 1 tanque, 2 artillero, 3 acechador, 4 explosivo
const ENEMIES := [
	{"hp": 42.0, "damage": 11.0, "speed": 146.0, "radius": 14.0, "range": 26.0, "cooldown": 0.75, "color": "ef4444"},
	{"hp": 155.0, "damage": 24.0, "speed": 78.0, "radius": 24.0, "range": 38.0, "cooldown": 1.3, "color": "f97316"},
	{"hp": 76.0, "damage": 16.0, "speed": 96.0, "radius": 16.0, "range": 420.0, "cooldown": 2.4, "color": "38bdf8"},
	{"hp": 68.0, "damage": 18.0, "speed": 162.0, "radius": 15.0, "range": 26.0, "cooldown": 1.0, "color": "a855f7"},
	{"hp": 58.0, "damage": 34.0, "speed": 132.0, "radius": 16.0, "range": 80.0, "cooldown": 1.0, "color": "fbbf24"},
]
const BOSS := {"name": "Coloso de la Colmena", "hp": 2400.0, "damage": 34.0, "speed": 90.0, "radius": 56.0}
const BOSS_TIME := 90.0
const EXTRACT_HOLD := 2.0

static var WEAPONS: Array = _load("weapons")
static var SUPPORTS: Array = _load("supports")
static var VEHICLES: Array = _load("vehicles")
static var SECTORS: Array = _load("sectors")

static func _load(file: String) -> Array:
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % file))
	if data is Array:
		return data
	push_error("Datos inválidos: " + file)
	return []
