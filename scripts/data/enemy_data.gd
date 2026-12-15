class_name EnemyData
extends Resource

@export var id: StringName
@export var name: String
@export var max_hp: float = 40.0
@export var damage: float = 8.0
@export var speed: float = 3.5
@export var attack_range: float = 1.6
@export var attack_cooldown: float = 1.4
@export var ranged: bool = false
@export var damage_type: StringName = &"physical"
@export var xp: int = 10
@export var size: float = 1.0
@export var color: Color = Color.GRAY
@export var is_boss: bool = false
