class_name DamageCalculator
extends RefCounted
## damage = (base + weapon) * skill_mult * крит * тип. Крит бросается случайно.

const CRIT_MULT: float = 1.8
const TYPE_MOD: Dictionary = {&"physical": 1.0, &"fire": 1.1, &"cold": 0.95, &"poison": 1.05, &"holy": 1.15}
const TYPE_COLOR: Dictionary = {
	&"physical": Color("ffffff"), &"fire": Color("ff7a2a"), &"cold": Color("7ad7ff"),
	&"poison": Color("8cff5a"), &"holy": Color("fff2a0"),
}


static func roll(base: float, weapon: float, skill_mult: float, crit_chance: float, type: StringName) -> Dictionary:
	var crit: bool = randf() < crit_chance
	var amount: float = (base + weapon) * skill_mult * (CRIT_MULT if crit else 1.0) * float(TYPE_MOD.get(type, 1.0))
	return {"amount": amount * randf_range(0.9, 1.1), "crit": crit}


static func mitigate(amount: float, armor: float) -> float:
	return amount * 100.0 / (100.0 + maxf(armor, 0.0))
