class_name ItemData
extends Resource
## Предмет: базовые характеристики плюс аффиксы.

const RARITY_COLORS: Array[Color] = [Color("e8e8e8"), Color("5c8dff"), Color("ffd83d"), Color("ff8a1f")]
const RARITY_KEYS: Array[String] = ["R_COMMON", "R_MAGIC", "R_RARE", "R_LEGENDARY"]

@export var id: String
@export var name: String
@export var rarity: int = 0
@export var slot: String
@export var item_level: int = 1
@export var base_stats: Dictionary = {}
@export var affixes: Dictionary = {}
@export var icon: Texture2D
@export var model_scene: PackedScene


func total(stat_name: String) -> float:
	return float(base_stats.get(stat_name, 0.0)) + float(affixes.get(stat_name, 0.0))


func color() -> Color:
	return RARITY_COLORS[rarity]


func price() -> int:
	return (rarity + 1) * (rarity + 1) * (5 + item_level * 2)


func to_dict() -> Dictionary:
	return {"id": id, "name": name, "rarity": rarity, "slot": slot, "level": item_level, "base": base_stats, "affixes": affixes}


static func from_dict(data: Dictionary) -> ItemData:
	var item := ItemData.new()
	item.id = str(data.get("id", ""))
	item.name = str(data.get("name", ""))
	item.rarity = int(data.get("rarity", 0))
	item.slot = str(data.get("slot", "weapon"))
	item.item_level = int(data.get("level", 1))
	item.base_stats = data.get("base", {})
	item.affixes = data.get("affixes", {})
	return item
