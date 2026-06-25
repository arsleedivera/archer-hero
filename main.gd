extends Control

const CAP := 1.0e308
const DRAGON_BASE_HP := 1.0e308
const SAVE_PATH := "user://archer_hero.save"

var coins := 0.0
var dragon_souls := 0.0
var pending_souls := 0.0
var prestige_count := 0
var dragon_hp := DRAGON_BASE_HP
var dragon_max_hp := DRAGON_BASE_HP
var attack_speed := 1.0
var attack_timer := 0.0
var factory := {}
var achievement_count := 0

var bows := [
	{"name": "Twig Bow", "base_damage": 1.0e292, "base_cost": 10.0, "growth": 1.16, "owned": 0, "asc": 0},
	{"name": "Hunter Bow", "base_damage": 8.0e293, "base_cost": 1.0e4, "growth": 1.18, "owned": 0, "asc": 0},
	{"name": "Iron Bow", "base_damage": 6.0e295, "base_cost": 1.0e8, "growth": 1.20, "owned": 0, "asc": 0},
	{"name": "Moon Bow", "base_damage": 4.0e297, "base_cost": 1.0e13, "growth": 1.22, "owned": 0, "asc": 0},
	{"name": "Storm Bow", "base_damage": 3.0e299, "base_cost": 1.0e19, "growth": 1.24, "owned": 0, "asc": 0},
	{"name": "Solar Bow", "base_damage": 2.0e301, "base_cost": 1.0e26, "growth": 1.26, "asc": 0, "owned": 0},
	{"name": "Void Bow", "base_damage": 1.5e303, "base_cost": 1.0e34, "growth": 1.28, "owned": 0, "asc": 0},
	{"name": "Elder Bow", "base_damage": 1.0e305, "base_cost": 1.0e43, "growth": 1.30, "owned": 0, "asc": 0},
]

var factory_defs := [
	{"id": "double_damage", "name": "Double Damage", "cost": 1.0, "max": 1},
	{"id": "ascend_discount", "name": "-25% Ascend Requirement", "cost": 4.0, "max": 1},
	{"id": "auto_buy", "name": "Auto Buy Bows", "cost": 10.0, "max": 1},
	{"id": "double_souls", "name": "Double Dragon Souls", "cost": 10.0, "max": 1},
	{"id": "attack_speed", "name": "Increase Attack Speed", "cost": 36.0, "max": 1},
	{"id": "lower_hp", "name": "Lower Dragon HP", "cost": 100.0, "max": 1},
	{"id": "auto_ascend", "name": "Auto Ascend Bows", "cost": 250.0, "max": 1},
	{"id": "prestige_dps", "name": "DPS x Prestige", "cost": 1000.0, "max": 1},
	{"id": "achievement_souls", "name": "Soul x Achievements", "cost": 7500.0, "max": 1},
	{"id": "soul_25x", "name": "Dragon Souls x25", "cost": 25000.0, "max": 1},
]

var stat_label: Label
var dragon_label: Label
var dragon_bar: ProgressBar
var dps_label: Label
var message_label: Label
var bow_list: VBoxContainer
var factory_list: VBoxContainer
var tab_container: TabContainer
var sacrifice_button: Button
var bow_rows := []
var factory_rows := {}


func _ready() -> void:
	if has_node("FallbackLabel"):
		$FallbackLabel.hide()
	_build_ui()
	_load_game()
	_recalculate_dragon_hp()
	_update_ui()


func _process(delta: float) -> void:
	attack_timer += delta
	var interval := 1.0 / attack_speed
	while attack_timer >= interval:
		attack_timer -= interval
		_attack()
	if _has_upgrade("auto_buy"):
		_auto_buy_bows()
	if _has_upgrade("auto_ascend"):
		_auto_ascend_bows()
	_update_ui()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		_save_game()


func _build_ui() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 8)
	root.offset_left = 12
	root.offset_top = 12
	root.offset_right = -12
	root.offset_bottom = -12
	add_child(root)

	var title := Label.new()
	title.text = "Archer Hero"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	root.add_child(title)

	stat_label = Label.new()
	stat_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(stat_label)

	var dragon_panel := PanelContainer.new()
	root.add_child(dragon_panel)
	var dragon_box := VBoxContainer.new()
	dragon_box.add_theme_constant_override("separation", 8)
	dragon_panel.add_child(dragon_box)

	dragon_label = Label.new()
	dragon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dragon_label.add_theme_font_size_override("font_size", 20)
	dragon_box.add_child(dragon_label)

	var dragon_art := preload("res://DragonView.gd").new()
	dragon_art.custom_minimum_size = Vector2(0, 150)
	dragon_box.add_child(dragon_art)

	dragon_bar = ProgressBar.new()
	dragon_bar.min_value = 0
	dragon_bar.max_value = 1000
	dragon_bar.custom_minimum_size = Vector2(0, 22)
	dragon_box.add_child(dragon_bar)

	var attack_button := Button.new()
	attack_button.text = "Attack"
	attack_button.custom_minimum_size = Vector2(0, 46)
	attack_button.pressed.connect(_attack)
	dragon_box.add_child(attack_button)

	dps_label = Label.new()
	dps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dragon_box.add_child(dps_label)

	var prestige_row := HBoxContainer.new()
	prestige_row.add_theme_constant_override("separation", 8)
	root.add_child(prestige_row)

	var prestige_button := Button.new()
	prestige_button.text = "Prestige"
	prestige_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prestige_button.pressed.connect(_prestige)
	prestige_row.add_child(prestige_button)

	sacrifice_button = Button.new()
	sacrifice_button.text = "Sacrifice"
	sacrifice_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sacrifice_button.pressed.connect(_sacrifice)
	prestige_row.add_child(sacrifice_button)

	message_label = Label.new()
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(message_label)

	tab_container = TabContainer.new()
	tab_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(tab_container)

	var bows_scroll := ScrollContainer.new()
	bows_scroll.name = "Bows"
	tab_container.add_child(bows_scroll)
	bow_list = VBoxContainer.new()
	bow_list.add_theme_constant_override("separation", 6)
	bows_scroll.add_child(bow_list)
	_build_bow_rows()

	var factory_scroll := ScrollContainer.new()
	factory_scroll.name = "Dragon Factory"
	tab_container.add_child(factory_scroll)
	factory_list = VBoxContainer.new()
	factory_list.add_theme_constant_override("separation", 6)
	factory_scroll.add_child(factory_list)
	_build_factory_rows()


func _build_bow_rows() -> void:
	for i in bows.size():
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(0, 92)
		bow_list.add_child(panel)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		panel.add_child(box)
		var info := Label.new()
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(info)
		var buttons := HBoxContainer.new()
		buttons.add_theme_constant_override("separation", 6)
		box.add_child(buttons)
		var buy := Button.new()
		buy.text = "Buy"
		buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buy.pressed.connect(_buy_bow.bind(i))
		buttons.add_child(buy)
		var ascend := Button.new()
		ascend.text = "Ascend"
		ascend.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ascend.pressed.connect(_ascend_bow.bind(i))
		buttons.add_child(ascend)
		bow_rows.append({"info": info, "buy": buy, "ascend": ascend})


func _build_factory_rows() -> void:
	for def in factory_defs:
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(0, 74)
		factory_list.add_child(panel)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		panel.add_child(row)
		var info := Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(info)
		var buy := Button.new()
		buy.text = "Buy"
		buy.custom_minimum_size = Vector2(88, 44)
		buy.pressed.connect(_buy_factory_upgrade.bind(def["id"]))
		row.add_child(buy)
		factory_rows[def["id"]] = {"info": info, "buy": buy}


func _attack() -> void:
	var damage := _damage_per_attack()
	dragon_hp = max(0.0, dragon_hp - damage)
	coins = _cap(coins + damage)
	if dragon_hp <= 0.0:
		var gained := _soul_gain_per_kill()
		pending_souls = _cap(pending_souls + gained)
		achievement_count = min(15, achievement_count + 1)
		dragon_hp = dragon_max_hp
		message_label.text = "Dragon slain. Prestige to bank " + _fmt(pending_souls) + " souls."


func _buy_bow(index: int) -> bool:
	var cost := _bow_cost(index)
	if coins < cost:
		return false
	coins -= cost
	bows[index]["owned"] += 1
	return true


func _ascend_bow(index: int) -> bool:
	var req := _ascend_requirement()
	if int(bows[index]["owned"]) < req:
		return false
	bows[index]["owned"] = int(bows[index]["owned"]) - req
	bows[index]["asc"] += 1
	return true


func _auto_buy_bows() -> void:
	for i in range(bows.size() - 1, -1, -1):
		var guard := 0
		while guard < 25 and _buy_bow(i):
			guard += 1


func _auto_ascend_bows() -> void:
	for i in bows.size():
		var guard := 0
		while guard < 25 and _ascend_bow(i):
			guard += 1


func _prestige() -> void:
	if pending_souls <= 0.0:
		message_label.text = "Kill a dragon before prestiging."
		return
	dragon_souls = _cap(dragon_souls + pending_souls)
	pending_souls = 0.0
	prestige_count += 1
	coins = 0.0
	for bow in bows:
		bow["owned"] = 0
		bow["asc"] = 0
	_recalculate_dragon_hp()
	dragon_hp = dragon_max_hp
	_save_game()
	message_label.text = "Prestige complete. Dragon souls banked."


func _buy_factory_upgrade(id: String) -> void:
	var def: Dictionary = _factory_def(id)
	if def.is_empty():
		return
	if _factory_level(id) >= int(def["max"]):
		return
	if dragon_souls < float(def["cost"]):
		message_label.text = "Need " + _fmt(float(def["cost"])) + " dragon souls."
		return
	dragon_souls -= float(def["cost"])
	factory[id] = _factory_level(id) + 1
	_recalculate_dragon_hp()
	_save_game()
	message_label.text = str(def["name"]) + " unlocked."


func _sacrifice() -> void:
	if dragon_souls < CAP:
		message_label.text = "Reach 1e308 dragon souls to unlock Arrows."
		return
	dragon_souls = 0.0
	message_label.text = "Arrows unlocked. Part II is ready for the next update."
	_save_game()


func _damage_per_attack() -> float:
	var total := 0.0
	for bow in bows:
		var bow_damage: float = float(bow["owned"]) * float(bow["base_damage"]) * pow(1.5, int(bow["asc"]))
		total = _cap(total + bow_damage)
	if _has_upgrade("double_damage"):
		total = _cap(total * 2.0)
	if _has_upgrade("prestige_dps"):
		total = _cap(total * max(1, prestige_count))
	return max(1.0, total)


func _soul_gain_per_kill() -> float:
	var gain := 1.0
	if _has_upgrade("double_souls"):
		gain *= 2.0
	if _has_upgrade("achievement_souls"):
		gain *= float(clamp(achievement_count, 1, 15))
	if _has_upgrade("soul_25x"):
		gain *= 25.0
	return _cap(gain)


func _bow_cost(index: int) -> float:
	var bow: Dictionary = bows[index]
	return _cap(float(bow["base_cost"]) * pow(float(bow["growth"]), int(bow["owned"]) + int(bow["asc"]) * _ascend_requirement()))


func _ascend_requirement() -> int:
	if _has_upgrade("ascend_discount"):
		return 75
	return 100


func _recalculate_dragon_hp() -> void:
	dragon_max_hp = DRAGON_BASE_HP
	if _has_upgrade("lower_hp"):
		dragon_max_hp = DRAGON_BASE_HP * 0.01
	attack_speed = 2.0 if _has_upgrade("attack_speed") else 1.0
	dragon_hp = min(dragon_hp, dragon_max_hp)


func _update_ui() -> void:
	stat_label.text = "Coins: %s\nDragon Souls: %s  Pending: %s\nPrestige: %d  Achievements: %d/15" % [
		_fmt(coins), _fmt(dragon_souls), _fmt(pending_souls), prestige_count, achievement_count
	]
	dragon_label.text = "Dragon HP: %s / %s" % [_fmt(dragon_hp), _fmt(dragon_max_hp)]
	var ratio := 0.0
	if dragon_max_hp > 0.0:
		ratio = clamp(dragon_hp / dragon_max_hp, 0.0, 1.0)
	dragon_bar.value = ratio * 1000.0
	dps_label.text = "Damage: %s per hit  Speed: %.1f/s" % [_fmt(_damage_per_attack()), attack_speed]
	sacrifice_button.disabled = dragon_souls < CAP

	for i in bows.size():
		var bow: Dictionary = bows[i]
		var row: Dictionary = bow_rows[i]
		var cost := _bow_cost(i)
		row["info"].text = "%s  Owned: %d  Asc: %d\nDamage: %s  Cost: %s  Ascend at: %d" % [
			bow["name"], int(bow["owned"]), int(bow["asc"]), _fmt(float(bow["base_damage"]) * pow(1.5, int(bow["asc"]))), _fmt(cost), _ascend_requirement()
		]
		row["buy"].disabled = coins < cost
		row["ascend"].disabled = int(bow["owned"]) < _ascend_requirement()

	for def in factory_defs:
		var id: String = def["id"]
		var level := _factory_level(id)
		var row: Dictionary = factory_rows[id]
		row["info"].text = "%s\nCost: %s souls  Status: %s" % [
			def["name"], _fmt(float(def["cost"])), "Unlocked" if level > 0 else "Locked"
		]
		row["buy"].disabled = level >= int(def["max"]) or dragon_souls < float(def["cost"])
		row["buy"].text = "Owned" if level >= int(def["max"]) else "Buy"


func _factory_def(id: String) -> Dictionary:
	for def in factory_defs:
		if def["id"] == id:
			return def
	return {}


func _factory_level(id: String) -> int:
	return int(factory.get(id, 0))


func _has_upgrade(id: String) -> bool:
	return _factory_level(id) > 0


func _cap(value: float) -> float:
	if is_inf(value) or value > CAP:
		return CAP
	return max(0.0, value)


func _fmt(value: float) -> String:
	if value >= CAP:
		return "1e308"
	if value >= 1.0e6:
		var exponent := int(floor(log(value) / log(10.0)))
		var mantissa := value / pow(10.0, exponent)
		return "%.2fe%d" % [mantissa, exponent]
	if value >= 1000.0:
		return "%0.0f" % value
	if value >= 10.0:
		return "%0.1f" % value
	return "%0.2f" % value


func _save_game() -> void:
	var data := {
		"coins": coins,
		"dragon_souls": dragon_souls,
		"pending_souls": pending_souls,
		"prestige_count": prestige_count,
		"dragon_hp": dragon_hp,
		"factory": factory,
		"achievement_count": achievement_count,
		"bows": bows,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_var(data)


func _load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return
	var data = file.get_var()
	if typeof(data) != TYPE_DICTIONARY:
		return
	coins = _cap(float(data.get("coins", 0.0)))
	dragon_souls = _cap(float(data.get("dragon_souls", 0.0)))
	pending_souls = _cap(float(data.get("pending_souls", 0.0)))
	prestige_count = int(data.get("prestige_count", 0))
	dragon_hp = _cap(float(data.get("dragon_hp", DRAGON_BASE_HP)))
	factory = data.get("factory", {})
	achievement_count = int(data.get("achievement_count", 0))
	var saved_bows = data.get("bows", [])
	if typeof(saved_bows) == TYPE_ARRAY and saved_bows.size() == bows.size():
		for i in bows.size():
			bows[i]["owned"] = int(saved_bows[i].get("owned", 0))
			bows[i]["asc"] = int(saved_bows[i].get("asc", 0))
