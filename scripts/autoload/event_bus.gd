extends Node
## Глобальная шина сигналов: системы общаются через неё, без прямых ссылок.

signal game_paused(is_paused: bool)
signal game_saving(data: Dictionary)
signal game_loaded(data: Dictionary)
signal settings_changed(settings: Dictionary)

signal damage_dealt(position: Vector3, amount: float, damage_type: StringName, to_player: bool, crit: bool)
signal enemy_died(data: EnemyData, position: Vector3)
signal chest_opened(position: Vector3)
signal hero_changed
signal player_died
signal portal_entered
signal toast(text: String)
signal inventory_requested
signal pause_requested
