# Base: campaña y hangar.
extends Control

const SectorMap := preload("res://scripts/ui/sector_map.gd")
const Icon := preload("res://scripts/ui/icon.gd")

var game: Node
var save: Dictionary
var tab := 0
var _root: VBoxContainer

func setup(owner_game: Node) -> void:
	game = owner_game
	save = game.save

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	_root = VBoxContainer.new()
	_root.add_theme_constant_override("separation", 10)
	margin.add_child(_root)

func open() -> void:
	visible = true
	refresh()

func refresh() -> void:
	for child in _root.get_children():
		_root.remove_child(child)
		child.queue_free()
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	_root.add_child(header)
	for i in 2:
		var item := Kit.button(["CAMPAÑA", "HANGAR"][i], _go.bind(i), Kit.GOLD, i == tab, 60.0)
		item.custom_minimum_size.x = 230
		header.add_child(item)
	var exp_label := Kit.label("EXPERIENCIA  %d" % save.exp, 28, Kit.GOLD)
	exp_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(exp_label)
	var sound := Kit.button("Sonido: %s" % ("sí" if save.sound == 1 else "no"), _sound, Kit.DIM, false, 60.0)
	sound.custom_minimum_size.x = 170
	header.add_child(sound)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	_root.add_child(body)
	if tab == 0:
		_campaign(body)
	else:
		_hangar(body)

func _go(index: int) -> void:
	tab = index
	refresh()

func _changed() -> void:
	Save.store(save)
	game.sfx.play("level")
	refresh()

func _sound() -> void:
	save.sound = 1 - int(save.sound)
	game.sfx.set_enabled(save.sound == 1)
	_changed()

func _column(parent: Node, width: float = 0.0) -> VBoxContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Kit.box(Color(0.02, 0.03, 0.07, 0.86), Color(1, 1, 1, 0.12)))
	if width > 0.0:
		card.custom_minimum_size.x = width
	else:
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	card.add_child(column)
	return column

func _wrap(parent: Node, text: String) -> void:
	var node := Kit.label(text, 19, Kit.DIM)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(node)

func _icon(parent: Node, kind: String, color: Color, dimensions: Vector2) -> void:
	var icon := Icon.new()
	icon.kind = kind
	icon.color = color
	icon.size = dimensions
	icon.custom_minimum_size = dimensions
	parent.add_child(icon)

func _campaign(body: HBoxContainer) -> void:
	save.sector = clampi(save.sector, 0, save.unlocked_sector)
	var map := SectorMap.new()
	map.unlocked = save.unlocked_sector
	map.selected = save.sector
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map.picked.connect(_pick_sector, CONNECT_DEFERRED)
	body.add_child(map)
	var s: Dictionary = Config.SECTORS[save.sector]
	var info := _column(body, 390.0)
	info.add_child(Kit.label("LUNA · SECTOR %d" % (save.sector + 1), 20, Kit.GOLD))
	info.add_child(Kit.label(s.name, 30))
	info.add_child(Kit.bar("Resistencia", s.hp / 2.8, Color("ef4444")))
	info.add_child(Kit.bar("Agresión", s.damage / 2.3, Color("f97316")))
	info.add_child(Kit.bar("Horda", s.cap / 180.0, Color("a855f7")))
	_wrap(info, "Destruye %d amenazas%s y extráete." % [int(s.kills), " y al jefe" if s.boss > 0 else ""])
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info.add_child(gap)
	info.add_child(Kit.button("Prueba de hordas", game.open_bench, Kit.DIM, false, 50.0))
	info.add_child(Kit.button("DESPLEGAR", game._start.bind(int(save.sector)), Color("ef4444"), true, 90.0))

func _pick_sector(index: int) -> void:
	save.sector = index
	_changed()

func _hangar(body: HBoxContainer) -> void:
	var ride: Dictionary = Config.VEHICLES[0]
	var left := _column(body, 380.0)
	left.add_child(Kit.label(ride.name, 30, Kit.GOLD))
	_icon(left, "vehiculo", Kit.GOLD, Vector2(350, 190))
	_level_row(left, "Blindaje", "armor_lv")
	_level_row(left, "Motor", "engine_lv")
	_level_row(left, "Dron Cazador", "drone_lv")
	_choices(_column(body), "ARMA PRINCIPAL", Config.WEAPONS, "weapon", "weapon_lv")
	_choices(_column(body), "APOYO ORBITAL", Config.SUPPORTS, "support", "support_lv")

func _upgrade_button(parent: Node, level: int, action: Callable) -> void:
	var cost := 250 * (level + 1)
	var button := Kit.button("Mejorar · %d EXP" % cost if level < Config.MAX_LEVEL else "MÁXIMO", action, Kit.GOLD, false, 54.0)
	button.disabled = level >= Config.MAX_LEVEL or save.exp < cost
	parent.add_child(button)

func _level_row(parent: Node, text: String, key: String) -> void:
	var level: int = save[key]
	parent.add_child(Kit.bar("%s %d" % [text, level], float(level) / Config.MAX_LEVEL, Kit.GOLD))
	_upgrade_button(parent, level, _up.bind(key))

func _up(key: String) -> void:
	save.exp -= 250 * (int(save[key]) + 1)
	save[key] += 1
	_changed()

func _choices(column: VBoxContainer, title: String, list: Array, key: String, levels: String) -> void:
	column.add_child(Kit.label(title, 24, Kit.GOLD))
	var selected: int = save[key]
	for i in list.size():
		var owned: bool = save[levels][i] >= 0
		var text: String = list[i].name if owned else "%s · %d EXP" % [list[i].name, int(list[i].price)]
		var button := Kit.button(text, _choose.bind(list, key, levels, i), Color(str(list[i].color)), i == selected, 72.0)
		button.disabled = not owned and save.exp < list[i].price
		column.add_child(button)
	var item: Dictionary = list[selected]
	if item.has("kind"):
		_icon(column, str(item.kind), Color(str(item.color)), Vector2(100, 100))
	_wrap(column, item.text)
	var level: int = save[levels][selected]
	column.add_child(Kit.bar("Nivel %d" % level, float(level) / Config.MAX_LEVEL, Color(str(item.color))))
	_upgrade_button(column, level, _up_item.bind(levels, selected))

func _choose(list: Array, key: String, levels: String, index: int) -> void:
	if save[levels][index] < 0:
		save.exp -= int(list[index].price)
		save[levels][index] = 0
	save[key] = index
	_changed()

func _up_item(levels: String, index: int) -> void:
	save.exp -= 250 * (int(save[levels][index]) + 1)
	save[levels][index] += 1
	_changed()
