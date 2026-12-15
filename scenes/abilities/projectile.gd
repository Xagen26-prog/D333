class_name Projectile
extends Node3D
## Пуловый снаряд. У героя damage — множитель скилла, у врагов — готовый урон.

var world: World
var active: bool = false

var _velocity: Vector3
var _damage: float
var _type: StringName
var _hostile: bool
var _aoe: float
var _left: float
var _mesh: MeshInstance3D


func _init() -> void:
	_mesh = MeshFactory.instance(MeshFactory.box(Vector3(0.22, 0.22, 0.6)), Color.WHITE, Vector3.ZERO, true)
	add_child(_mesh)
	_stop()


func launch(origin: Vector3, direction: Vector3, speed: float, damage: float, type: StringName, hostile: bool, aoe: float, reach: float) -> void:
	global_position = origin + Vector3(0, 0.9, 0)
	rotation.y = atan2(-direction.x, -direction.z)
	_velocity = direction.normalized() * speed
	_damage = damage
	_type = type
	_hostile = hostile
	_aoe = aoe
	_left = reach / speed
	var color: Color = DamageCalculator.TYPE_COLOR.get(type, Color.WHITE)
	_mesh.material_override = MeshFactory.material(Color("ff3060") if hostile else color, true)
	active = true
	visible = true
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	position += _velocity * delta
	_left -= delta
	var flat := Vector3(position.x, 0.0, position.z)
	if _hostile:
		if flat.distance_to(world.player.global_position) < 0.7:
			world.player.take_damage(_damage, _type)
			_stop()
			return
	elif not world.spatial.query(flat, 0.2).is_empty():
		_impact(flat)
		return
	if _left <= 0.0 or not world.dungeon.is_floor(flat):
		_impact(flat)


func _impact(at: Vector3) -> void:
	if not _hostile:
		world.damage_area(at, maxf(_aoe, 0.3), _damage, _type, 4.0)
		if _aoe > 0.0:
			var color: Color = DamageCalculator.TYPE_COLOR.get(_type, Color.WHITE)
			color.a = 0.45
			world.flash(at, _aoe, color)
			AudioManager.play("boom")
	_stop()


func _stop() -> void:
	active = false
	visible = false
	set_physics_process(false)


func _ready() -> void:
	# Вход в дерево включает _physics_process заново
	set_physics_process(active)
