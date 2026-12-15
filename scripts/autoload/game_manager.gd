extends Node
## Настройки, профиль героя (уровень, золото, вещи), пауза и автосохранение.

const SETTINGS_PATH: String = "user://settings.cfg"
const INVENTORY_SIZE: int = 40   # сетка 8x5
const EQUIP_SLOTS: Array[String] = ["helmet", "armor", "weapon", "gloves", "boots", "amulet", "ring1", "ring2", "belt"]

var settings: Dictionary = {
	"music_volume": 0.6, "sfx_volume": 1.0, "shadows": true,
	"low_quality": false, "big_controls": false, "language": "ru",
}

var class_id: String = ""
var level: int = 1
var xp: int = 0
var gold: int = 0
var potions: int = 3
var depth: int = 1
var inventory: Array[ItemData] = []
var equipment: Dictionary = {}   # слот -> ItemData


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Loc.install()
	load_settings()
	EventBus.game_saving.connect(_on_saving)
	EventBus.game_loaded.connect(_on_loaded)
	SaveSystem.load_game()
	var autosave := Timer.new()
	autosave.wait_time = 30.0
	autosave.autostart = true
	autosave.timeout.connect(save_progress)
	add_child(autosave)


func has_hero() -> bool:
	return class_id != ""


func new_hero(id: String) -> void:
	class_id = id
	level = 1
	xp = 0
	gold = 0
	potions = 3
	depth = 1
	inventory.clear()
	equipment.clear()
	save_progress()


func save_progress() -> void:
	if has_hero():
		SaveSystem.save_game()


func xp_to_next() -> int:
	return 60 + level * 40


func add_xp(amount: int) -> void:
	xp += amount
	while xp >= xp_to_next():
		xp -= xp_to_next()
		level += 1
		EventBus.toast.emit(tr("LEVEL_UP") % level)
		AudioManager.play("level")
	EventBus.hero_changed.emit()


func add_item(item: ItemData) -> bool:
	if inventory.size() >= INVENTORY_SIZE:
		return false
	inventory.append(item)
	EventBus.hero_changed.emit()
	return true


## Сумма характеристики по всей экипировке.
func stat(stat_name: String) -> float:
	var total: float = 0.0
	for item: ItemData in equipment.values():
		total += item.total(stat_name)
	return total


## Слот, в который встанет предмет (для колец — свободный или первый).
func target_slot(item: ItemData) -> String:
	if item.slot != "ring":
		return item.slot
	if not equipment.has("ring1"):
		return "ring1"
	return "ring2" if not equipment.has("ring2") else "ring1"


func equip(item: ItemData) -> void:
	var slot: String = target_slot(item)
	var index: int = inventory.find(item)
	if index == -1:
		return
	inventory.remove_at(index)
	if equipment.has(slot):
		inventory.insert(index, equipment[slot])
	equipment[slot] = item
	EventBus.hero_changed.emit()


func unequip(slot: String) -> void:
	if equipment.has(slot) and inventory.size() < INVENTORY_SIZE:
		inventory.append(equipment[slot])
		equipment.erase(slot)
		EventBus.hero_changed.emit()


func sell(item: ItemData) -> void:
	inventory.erase(item)
	gold += item.price()
	EventBus.hero_changed.emit()


func set_paused(paused: bool) -> void:
	if get_tree().paused == paused:
		return
	get_tree().paused = paused
	EventBus.game_paused.emit(paused)


func _notification(what: int) -> void:
	# Свернули приложение: пауза и сохранение, пока ОС нас не выгрузила
	if what == NOTIFICATION_APPLICATION_PAUSED:
		EventBus.pause_requested.emit()
		save_progress()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_progress()


func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		for key: String in settings.keys():
			settings[key] = config.get_value("settings", key, settings[key])
	apply_settings()


func save_settings() -> void:
	var config := ConfigFile.new()
	for key: String in settings.keys():
		config.set_value("settings", key, settings[key])
	config.save(SETTINGS_PATH)
	apply_settings()


func apply_settings() -> void:
	TranslationServer.set_locale(settings["language"])
	get_tree().root.scaling_3d_scale = 0.7 if settings["low_quality"] else 1.0
	EventBus.settings_changed.emit(settings)


func _on_saving(data: Dictionary) -> void:
	var bag: Array = []
	for item: ItemData in inventory:
		bag.append(item.to_dict())
	var worn: Dictionary = {}
	for slot: String in equipment.keys():
		worn[slot] = (equipment[slot] as ItemData).to_dict()
	data["hero"] = {
		"class": class_id, "level": level, "xp": xp, "gold": gold,
		"potions": potions, "depth": depth, "inventory": bag, "equipment": worn,
	}


func _on_loaded(data: Dictionary) -> void:
	var hero: Dictionary = data.get("hero", {})
	class_id = str(hero.get("class", ""))
	level = int(hero.get("level", 1))
	xp = int(hero.get("xp", 0))
	gold = int(hero.get("gold", 0))
	potions = int(hero.get("potions", 3))
	depth = int(hero.get("depth", 1))
	inventory.clear()
	for entry: Dictionary in hero.get("inventory", []):
		inventory.append(ItemData.from_dict(entry))
	equipment.clear()
	var worn: Dictionary = hero.get("equipment", {})
	for slot: String in worn.keys():
		equipment[slot] = ItemData.from_dict(worn[slot])
