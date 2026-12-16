class_name Player
extends CharacterBody3D
## Герой: движение, уклонение, зелья, ресурсы. Скиллы выполняет AbilitySystem.

const DODGE_COOLDOWN: float = 2.5
const POTION_COOLDOWN: float = 8.0

var world: World
var data: ClassData
var abilities: AbilitySystem
var hp: float = 1.0
var resource: float = 0.0
var discipline: float = 0.0
var facing: Vector3 = Vector3(0, 0, -1)
var dodge_timer: float = 0.0
var potion_timer: float = 0.0
var dead: bool = false

var _invulnerable: float = 0.0
var _dash_time: float = 0.0
var _dash_velocity: Vector3 = Vector3.ZERO
var _dash_end: Callable
var _model: Node3D
var _model_base_y: float = 0.0
var _model_time: float = 0.0


func _ready() -> void:
	data = load("res://data/abilities/class_%s.tres" % GameManager.class_id)
	abilities = AbilitySystem.new(self)
	collision_layer = 2
	collision_mask = 1
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var shape := CapsuleShape3D.new()
	shape.radius = 0.45
	shape.height = 1.6
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.8
	add_child(collider)
	# Use the character model stored in res://model. This GLB is a static mesh
	# (it has no skeleton/animation clips), so keep the gameplay controller separate.
	var model_scene := load("res://model/BSKCNGOSFXDY6QQ63HUQRLVQT.glb") as PackedScene
	if model_scene != null:
		_model = model_scene.instantiate() as Node3D
	if _model != null and not _sanitize_imported_model(_model):
		_model.free()
		_model = null
	if _model == null:
		_model = HumanoidCharacter.new()
	if _model is HumanoidCharacter:
		_model.position.y = -0.36
		_model.scale = Vector3.ONE * 0.75
	else:
		# The GLB is 3.5 units tall with its origin below the body center.
		# Fit it to the 1.6-unit player capsule and place its feet on the floor.
		_model.scale = Vector3.ONE * 0.46
		_model.position.y = 0.46
	_model_base_y = _model.position.y
	add_child(_model)
	var light := OmniLight3D.new()
	light.position.y = 3.0
	light.omni_range = 11.0
	light.light_color = Color("ffc98a")
	add_child(light)
	hp = max_hp()
	resource = 0.0 if data.resource_regen < 0.0 else data.resource_max
	discipline = data.discipline_max


func max_hp() -> float:
	return data.max_hp + (GameManager.level - 1) * 12.0 + GameManager.stat("hp")


func roll_damage(mult: float, type: StringName) -> Dictionary:
	var base: float = data.base_damage + (GameManager.level - 1) * 2.0
	var crit: float = 0.05 + GameManager.stat("crit") / 100.0
	return DamageCalculator.roll(base, GameManager.stat("damage"), mult, crit, type)


func _physics_process(delta: float) -> void:
	if dead:
		return
	_invulnerable = maxf(_invulnerable - delta, 0.0)
	dodge_timer = maxf(dodge_timer - delta, 0.0)
	potion_timer = maxf(potion_timer - delta, 0.0)
	resource = clampf(resource + (data.resource_regen + GameManager.stat("regen")) * delta, 0.0, data.resource_max)
	discipline = minf(discipline + delta, data.discipline_max)
	hp = minf(hp + GameManager.stat("regen") * delta, max_hp())

	# Ввод проецируется на плоскость XZ с учётом поворота камеры на 45°
	var input: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var move: Vector3 = Basis(Vector3.UP, PI / 4.0) * Vector3(input.x, 0.0, input.y)
	var aim: Vector2 = Input.get_vector(&"aim_left", &"aim_right", &"aim_up", &"aim_down")
	var aim_world: Vector3 = Basis(Vector3.UP, PI / 4.0) * Vector3(aim.x, 0.0, aim.y)
	if move.length() > 0.1:
		facing = move.normalized()

	if _dash_time > 0.0:
		_dash_time -= delta
		velocity = _dash_velocity
		if _dash_time <= 0.0 and _dash_end.is_valid():
			_dash_end.call()
	else:
		velocity = move * data.speed * (1.0 + GameManager.stat("speed") / 100.0)
	move_and_slide()
	position.y = 0.0

	if Input.is_action_just_pressed(&"dodge") and dodge_timer <= 0.0:
		dodge_timer = DODGE_COOLDOWN
		dash(facing * 4.5, 0.2)
	if Input.is_action_just_pressed(&"potion"):
		drink_potion()

	if Input.is_action_pressed(&"attack"):
		abilities.use(0, aim_world)
	for i: int in range(1, data.abilities.size()):
		if Input.is_action_just_pressed("skill_%d" % i):
			abilities.use(i, aim_world)
	abilities.update(delta, aim_world)
	if _model is HumanoidCharacter:
		(_model as HumanoidCharacter).set_motion(move.length())
	else:
		# The imported GLB has separate static meshes, but no skeleton or clips.
		# Add restrained idle/walk motion until a rigged animation set is supplied.
		_model_time += delta
		var moving := move.length() > 0.1
		var bob_speed := 10.0 if moving else 2.4
		var bob_height := 0.035 if moving else 0.012
		_model.position.y = _model_base_y + sin(_model_time * bob_speed) * bob_height
	_model.rotation.y = atan2(-facing.x, -facing.z) + abilities.spin_angle


## Рывок с неуязвимостью.
func dash(offset: Vector3, time: float, on_end: Callable = Callable()) -> void:
	_dash_time = time
	_dash_velocity = offset / time
	_dash_end = on_end
	_invulnerable = time + 0.15


func take_damage(amount: float, type: StringName) -> void:
	if dead or _invulnerable > 0.0:
		return
	var final: float = DamageCalculator.mitigate(amount, GameManager.stat("armor"))
	if _model is HumanoidCharacter:
		(_model as HumanoidCharacter).play_hurt()
	hp -= final
	EventBus.damage_dealt.emit(global_position + Vector3(0, 2, 0), final, type, true, false)
	AudioManager.play("hurt")
	if data.resource_regen < 0.0:
		resource = minf(resource + 4.0, data.resource_max)
	if hp <= 0.0:
		dead = true
		if _model is HumanoidCharacter:
			(_model as HumanoidCharacter).set_motion(0.0, true)
		EventBus.player_died.emit()


func drink_potion() -> void:
	if potion_timer > 0.0 or GameManager.potions <= 0 or hp >= max_hp():
		return
	GameManager.potions -= 1
	potion_timer = POTION_COOLDOWN
	hp = minf(hp + max_hp() * 0.6, max_hp())
	AudioManager.play("potion")
	EventBus.hero_changed.emit()


func revive() -> void:
	dead = false
	hp = max_hp()
	_invulnerable = 2.0
	global_position = world.dungeon.to_world(world.dungeon.rooms[world.dungeon.start_room].get_center())


## Remove empty imported mesh nodes before the scene enters the renderer.
## Some source GLB nodes contain no usable surfaces after import.
func _sanitize_imported_model(node: Node) -> bool:
	var has_renderable_mesh := false
	for child: Node in node.get_children():
		if child is MeshInstance3D:
			var mesh_instance := child as MeshInstance3D
			if mesh_instance.mesh == null or mesh_instance.mesh.get_surface_count() == 0:
				child.free()
			else:
				has_renderable_mesh = true
		else:
			var child_has_mesh := _sanitize_imported_model(child)
			has_renderable_mesh = has_renderable_mesh or child_has_mesh
	return has_renderable_mesh
