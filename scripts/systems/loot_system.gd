class_name LootSystem
extends RefCounted
## Генерация предметов: вес редкости с учётом magic_find, аффиксы от item_level.

const SLOTS: Array[String] = ["helmet", "armor", "weapon", "gloves", "boots", "amulet", "ring", "belt"]
const RARITY_WEIGHTS: Array[float] = [70.0, 22.0, 7.0, 1.0]
const AFFIX_COUNT: Array[int] = [0, 2, 3, 5]
# стат: [минимум, прирост за уровень предмета]
const AFFIXES: Dictionary = {
	"damage": [1.0, 0.8], "hp": [8.0, 4.0], "armor": [3.0, 1.5], "crit": [1.0, 0.25],
	"speed": [2.0, 0.2], "magic_find": [4.0, 1.0], "regen": [0.5, 0.15],
}


static func roll_rarity(magic_find: float, minimum: int = 0) -> int:
	var weights: Array[float] = []
	var total: float = 0.0
	for i: int in RARITY_WEIGHTS.size():
		var w: float = RARITY_WEIGHTS[i] * (1.0 + magic_find / 100.0 if i > 0 else 1.0)
		if i < minimum:
			w = 0.0
		weights.append(w)
		total += w
	var pick: float = randf() * total
	for i: int in weights.size():
		pick -= weights[i]
		if pick < 0.0:
			return i
	return minimum


static func generate(item_level: int, magic_find: float, minimum_rarity: int = 0) -> ItemData:
	var item := ItemData.new()
	item.rarity = roll_rarity(magic_find, minimum_rarity)
	item.slot = SLOTS.pick_random()
	item.item_level = item_level
	item.id = "%s_%d" % [item.slot, randi()]
	item.name = "S_" + item.slot.to_upper()
	var power: float = 1.0 + item.rarity * 0.25
	match item.slot:
		"weapon":
			item.base_stats = {"damage": roundf((4.0 + item_level * 2.0) * power)}
		"amulet", "ring":
			item.base_stats = {"crit": roundf((1.0 + item_level * 0.2) * power)}
		_:
			item.base_stats = {"armor": roundf((4.0 + item_level * 1.6) * power)}
	var pool: Array = AFFIXES.keys()
	pool.shuffle()
	for i: int in AFFIX_COUNT[item.rarity]:
		var key: String = pool[i]
		var range_data: Array = AFFIXES[key]
		var value: float = (range_data[0] + range_data[1] * item_level) * randf_range(0.8, 1.3)
		item.affixes[key] = maxf(roundf(value), 1.0)
	return item
