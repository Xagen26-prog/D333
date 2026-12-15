class_name Effect
extends Node3D
## Плоский круг: вспышка удара или телеграф (on_end срабатывает по окончании).

var world: World
var active: bool = false

var _left: float = 0.0
var _time: float = 1.0
var _radius: float = 1.0
var _on_end: Callable
var _outer: MeshInstance3D
var _inner: MeshInstance3D


func _init() -> void:
	_outer = MeshFactory.instance(MeshFactory.disc(1.0), Color(1, 1, 1, 0.2), Vector3.ZERO, true)
	_inner = MeshFactory.instance(MeshFactory.disc(1.0), Color(1, 1, 1, 0.3), Vector3(0, 0.04, 0), true)
	add_child(_outer)
	add_child(_inner)
	visible = false


func _ready() -> void:
	set_physics_process(active)


func play(center: Vector3, radius: float, color: Color, duration: float, on_end: Callable) -> void:
	global_position = center + Vector3(0, 0.08, 0)
	_radius = radius
	_time = maxf(duration, 0.05)
	_left = _time
	_on_end = on_end
	_outer.material_override = MeshFactory.material(Color(color, color.a * 0.5), true)
	_inner.material_override = MeshFactory.material(color, true)
	_outer.scale = Vector3(radius, 1, radius)
	_inner.scale = Vector3(0.05, 1, 0.05)
	active = true
	visible = true
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	_left -= delta
	var progress: float = clampf(1.0 - _left / _time, 0.05, 1.0)
	_inner.scale = Vector3(_radius * progress, 1, _radius * progress)
	if _left <= 0.0:
		active = false
		visible = false
		set_physics_process(false)
		var callback: Callable = _on_end
		_on_end = Callable()
		if callback.is_valid():
			callback.call()
