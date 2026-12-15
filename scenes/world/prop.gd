class_name Prop
extends Node3D
## Бочка (ломается ударом), сундук (открывается при подходе), портал выхода.

var world: World
var kind: String
var active: bool = true

var _mesh: MeshInstance3D


func _ready() -> void:
	match kind:
		"barrel":
			_mesh = MeshFactory.instance(MeshFactory.capsule(0.4, 0.9), Color("8a5a2b"), Vector3(0, 0.45, 0))
		"chest":
			_mesh = MeshFactory.instance(MeshFactory.box(Vector3(1.1, 0.7, 0.7)), Color("c79a35"), Vector3(0, 0.35, 0))
		"portal":
			_mesh = MeshFactory.instance(MeshFactory.disc(1.4), Color("40e0ff"), Vector3(0, 0.12, 0), true)
	add_child(_mesh)
	set_physics_process(kind != "barrel")


func set_enabled(value: bool) -> void:
	active = value
	visible = value


func smash() -> void:
	set_enabled(false)
	AudioManager.play("hit")
	world.drop(global_position, "gold", randi_range(1, 6))


func _physics_process(_delta: float) -> void:
	if not active or global_position.distance_to(world.player.global_position) > 1.5:
		return
	if kind == "chest":
		active = false
		set_physics_process(false)
		_mesh.material_override = MeshFactory.material(Color("5a4a2a"))
		EventBus.chest_opened.emit(global_position)
	elif kind == "portal":
		active = false
		EventBus.portal_entered.emit()
