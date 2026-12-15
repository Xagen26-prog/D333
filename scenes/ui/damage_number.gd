class_name DamageNumber
extends Label3D
## Всплывающее число урона (из пула).

var active: bool = false
var _left: float = 0.0


func _init() -> void:
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	outline_size = 16
	pixel_size = 0.008
	visible = false


func _ready() -> void:
	set_physics_process(active)


func show_number(at: Vector3, amount: float, color: Color, crit: bool) -> void:
	global_position = at + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4))
	text = str(maxi(roundi(amount), 1)) + ("!" if crit else "")
	font_size = 110 if crit else 72
	modulate = color
	_left = 0.7
	active = true
	visible = true
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	position.y += delta * 1.8
	_left -= delta
	if _left <= 0.0:
		active = false
		visible = false
		set_physics_process(false)
