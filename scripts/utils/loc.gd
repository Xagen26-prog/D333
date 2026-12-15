class_name Loc
extends RefCounted
## Тексты интерфейса: [ru, en].

const TEXT: Dictionary = {
	"TITLE": ["Глубины пепла", "Ashen Depths"], "CONTINUE": ["Продолжить", "Continue"],
	"NEW_HERO": ["Новый герой", "New hero"], "SETTINGS": ["Настройки", "Settings"],
	"BACK": ["Назад", "Back"], "RESUME": ["Вернуться", "Resume"], "MAIN_MENU": ["В меню", "Main menu"],
	"PAUSE": ["Пауза", "Paused"],
	"SHADOWS": ["Тени", "Shadows"], "LOW_QUALITY": ["Низкое качество", "Low quality"],
	"BIG_CONTROLS": ["Крупное управление", "Large controls"], "MUSIC": ["Музыка", "Music"],
	"SOUND": ["Звуки", "Sound"], "LANGUAGE": ["Язык: Русский", "Language: English"],
	"ON": ["вкл", "on"], "OFF": ["выкл", "off"],
	"C_BARBARIAN": ["Варвар", "Barbarian"], "C_WIZARD": ["Волшебник", "Wizard"],
	"C_HUNTER": ["Охотник на демонов", "Demon Hunter"],
	"A_CLEAVE": ["Удар", "Cleave"], "A_WHIRL": ["Вихрь", "Whirl"], "A_LEAP": ["Прыжок", "Leap"],
	"A_SLAM": ["Раскол", "Slam"], "A_CRY": ["Клич", "Cry"],
	"A_BOLT": ["Искра", "Bolt"], "A_FIREBALL": ["Шар", "Fireball"], "A_NOVA": ["Нова", "Nova"],
	"A_TELEPORT": ["Прыск", "Blink"], "A_METEOR": ["Метеор", "Meteor"],
	"A_ARROW": ["Болт", "Arrow"], "A_RAPID": ["Очередь", "Rapid"], "A_VAULT": ["Кувырок", "Vault"],
	"A_MULTI": ["Залп", "Volley"], "A_TRAP": ["Мина", "Trap"],
	"DODGE": ["Рывок", "Dodge"], "POTION": ["Зелье", "Potion"], "BAG": ["Сумка", "Bag"],
	"INVENTORY": ["Инвентарь", "Inventory"], "EQUIP": ["Надеть", "Equip"], "UNEQUIP": ["Снять", "Unequip"],
	"SELL": ["Продать", "Sell"], "CLOSE": ["Закрыть", "Close"], "GOLD": ["Золото: %d", "Gold: %d"],
	"LEVEL": ["Ур. %d · этаж %d", "Lvl %d · floor %d"], "LEVEL_UP": ["Новый уровень: %d", "Level up: %d"],
	"BAG_FULL": ["Инвентарь полон", "Inventory is full"], "DIED": ["Вы погибли", "You died"],
	"RESPAWN": ["Воскреснуть", "Revive"], "PORTAL": ["Портал открыт!", "The portal is open!"],
	"DEEPER": ["Этаж %d", "Floor %d"], "BOSS": ["Хранитель глубин", "Warden of the Depths"],
	"R_COMMON": ["Обычный", "Common"], "R_MAGIC": ["Магический", "Magic"],
	"R_RARE": ["Редкий", "Rare"], "R_LEGENDARY": ["Легендарный", "Legendary"],
	"S_HELMET": ["Шлем", "Helmet"], "S_ARMOR": ["Броня", "Armor"], "S_WEAPON": ["Оружие", "Weapon"],
	"S_GLOVES": ["Перчатки", "Gloves"], "S_BOOTS": ["Сапоги", "Boots"], "S_AMULET": ["Амулет", "Amulet"],
	"S_RING": ["Кольцо", "Ring"], "S_RING1": ["Кольцо", "Ring"], "S_RING2": ["Кольцо", "Ring"],
	"S_BELT": ["Пояс", "Belt"],
	"damage": ["Урон", "Damage"], "hp": ["Здоровье", "Health"], "armor": ["Броня", "Armor"],
	"crit": ["Крит %", "Crit %"], "speed": ["Скорость %", "Speed %"],
	"magic_find": ["Поиск вещей %", "Magic find %"], "regen": ["Восстановление", "Regen"],
}


static func install() -> void:
	var locales: Array[String] = ["ru", "en"]
	for i: int in locales.size():
		var translation := Translation.new()
		translation.locale = locales[i]
		for key: String in TEXT.keys():
			translation.add_message(key, TEXT[key][i])
		TranslationServer.add_translation(translation)
