class_name AbilityData
extends Resource
## Описание способности. Поведение выбирается по kind в AbilitySystem.

@export var id: StringName
@export var name: String            # ключ перевода
@export var icon: Texture2D
@export var kind: StringName        # melee, projectile, nova, target_aoe, teleport, dash, spin, rapid, multishot
@export var cooldown: float = 0.0
@export var cost: float = 0.0
@export var uses_discipline: bool = false
@export var damage_mult: float = 1.0
@export var damage_type: StringName = &"physical"
@export var attack_range: float = 8.0
@export var aoe_radius: float = 0.0
@export var duration: float = 0.0
@export var description: String = ""
@export var visual_effect_scene: PackedScene
