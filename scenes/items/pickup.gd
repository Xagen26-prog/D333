class_name Pickup
extends Node3D
## Добыча на полу. Золото и зелья подбираются издалека, вещи — вплотную.

var world: World
var active: bool = false

var _kind: String
var _value: int
var _item: ItemData
var _mesh: MeshInstance3D
var _label: Label3D
var _check: float = 0.0


func _init() -> void:
	_mesh = MeshFactory.instance(MeshFactory.box(Vector3(0.35, 0.35, 0.35)), Color.WHITE, Vector3(0, 0.3, 0), true)
	add_child(_mesh)
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 48
	_label.outline_size = 12
	_label.pixel_size = 0.007
	_label.position.y = 0.9
	add_child(_label)
	visible = false


func _ready() -> void:
	set_physics_process(active)


func spawn(at: Vector3, kind: String, value: int, item: ItemData) -> void:
	global_position = at
	_kind = kind
	_value = value
	_item = item
	var color: Color = Color("ffc93c")
	if kind == "potion":
		color = Color("e0303a")
	elif kind == "item":
		color = item.color()
	_mesh.material_override = MeshFactory.material(color, true)
	_label.visible = kind == "item"
	if kind == "item":
		_label.text = tr(item.name)
		_label.modulate = color
	_check = 0.35
	active = true
	visible = true
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	_check -= delta
	if _check > 0.0:
		return
	var player: Player = world.player
	var distance: float = global_position.distance_to(player.global_position)
	if _kind == "item":
		if distance < 1.2:
			if GameManager.add_item(_item):
				EventBus.toast.emit(tr(_item.name))
				AudioManager.play("item")
				_stop()
			else:
				EventBus.toast.emit(tr("BAG_FULL"))
				_check = 2.0
	elif distance < 3.0:
		global_position = global_position.move_toward(player.global_position, 12.0 * delta)
		if global_position.distance_to(player.global_position) < 0.5:
			if _kind == "gold":
				GameManager.gold += _value
			else:
				GameManager.potions += 1
			AudioManager.play("gold")
			EventBus.hero_changed.emit()
			_stop()


func _stop() -> void:
	active = false
	visible = false
	set_physics_process(false)
