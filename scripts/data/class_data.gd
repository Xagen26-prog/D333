class_name ClassData
extends Resource

@export var id: String
@export var name: String
@export var max_hp: float = 100.0
@export var base_damage: float = 10.0
@export var speed: float = 6.0
@export var resource_kind: String
@export var resource_max: float = 100.0
@export var resource_regen: float = 5.0     # отрицательное значение — угасание (ярость)
@export var resource_on_hit: float = 0.0
@export var discipline_max: float = 0.0
@export var color: Color = Color.WHITE
@export var abilities: Array = []   # [0] — обычная атака, [1..4] — скиллы
