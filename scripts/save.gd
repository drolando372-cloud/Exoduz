# Guardado de la v11 (partida nueva) con copia de respaldo.
class_name Save

const PATH := "user://exodus_v11.json"
const BACKUP := "user://exodus_v11.bak"

static func defaults() -> Dictionary:
	return {"exp": 0, "unlocked_sector": 0, "sector": 0, "weapon": 0, "support": 0,
		"weapon_lv": [0, -1], "support_lv": [0, -1], "drone_lv": 0, "armor_lv": 0, "engine_lv": 0,
		"sound": 1, "extractions": 0, "deaths": 0}

static func load_data() -> Dictionary:
	var data := defaults()
	for path in [PATH, BACKUP]:
		if not FileAccess.file_exists(path):
			continue
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not parsed is Dictionary:
			continue
		for key in data:
			if not parsed.has(key):
				continue
			if data[key] is Array:
				for i in mini(data[key].size(), parsed[key].size()):
					data[key][i] = int(parsed[key][i])
			else:
				data[key] = int(parsed[key])
		break
	return data

static func store(data: Dictionary) -> void:
	var tmp := PATH + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_error("No se pudo guardar")
		return
	file.store_string(JSON.stringify(data))
	file.close()
	if FileAccess.file_exists(PATH):
		DirAccess.copy_absolute(PATH, BACKUP)
	DirAccess.rename_absolute(tmp, PATH)
