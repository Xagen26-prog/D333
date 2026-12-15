class_name Enemy
extends CharacterBody3D
## Враг: патруль, погоня по навмешу, атака. У босса — фазы и телеграфы.

var world: World
var data: EnemyData
var active: bool = false
var aggro: bool = false
var radius: float = 0.45
var hp: float = 1.0
var max_hp: float = 1.0

var _damage: float = 1.0
var _cooldown: float = 0.0
var _stun: float = 0.0
var _knockback: Vector3 = Vector3.ZERO
var _home: Vector3
var _patrol: Vector3
var _special: float = 3.0
var _phase: int = 1
var _agent: NavigationAgent3D
var _collider: CollisionShape3D
var _mesh: MeshInstance3D
var _bar: MeshInstance3D
var _repath: float = 0.0


func _ready() -> void:
	radius = 0.45 * data.size
	collision_layer = 4
	collision_mask = 1 | 4
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var shape := CylinderShape3D.new()
	shape.radius = radius * 0.8
	shape.height = 1.6
	_collider = CollisionShape3D.new()
	_collider.shape = shape
	_collider.position.y = 0.8
	add_child(_collider)
	_mesh = MeshFactory.instance(MeshFactory.capsule(radius, 1.5 * data.size), data.color, Vector3(0, 0.75 * data.size, 0))
	add_child(_mesh)
	_bar = MeshFactory.instance(MeshFactory.box(Vector3(1.0, 0.08, 0.08)), Color("d03030"), Vector3(0, 1.6 * data.size + 0.3, 0), true)
	_bar.rotation.y = PI / 4.0
	add_child(_bar)
	_agent = NavigationAgent3D.new()
	_agent.path_desired_distance = 1.0
	add_child(_agent)
	_deactivate()


func spawn(at: Vector3, depth: int) -> void:
	var scale_factor: float = 1.0 + 0.35 * (depth - 1) + 0.08 * (GameManager.level - 1)
	max_hp = data.max_hp * scale_factor
	hp = max_hp
	_damage = data.damage * scale_factor
	global_position = at
	_home = at
	_patrol = at
	aggro = false
	active = true
	visible = true
	_phase = 1
	_stun = 0.0
	_knockback = Vector3.ZERO
	_cooldown = randf() * data.attack_cooldown
	_bar.visible = false
	_collider.set_deferred("disabled", false)


func take_damage(amount: float, type: StringName, knockback: Vector3, crit: bool) -> void:
	if not active:
		return
	hp -= amount
	aggro = true
	if not data.is_boss:
		_stun = 0.18
		_knockback = knockback
	_bar.visible = true
	_bar.scale.x = clampf(hp / max_hp, 0.02, 1.0) * data.size
	EventBus.damage_dealt.emit(global_position + Vector3(0, 1.6 * data.size, 0), amount, type, false, crit)
	_mesh.material_override = MeshFactory.material(Color.WHITE, true)
	get_tree().create_timer(0.08, false).timeout.connect(_restore_color)
	if hp <= 0.0:
		_deactivate()
		GameManager.add_xp(data.xp)
		EventBus.enemy_died.emit(data, global_position)


func _physics_process(delta: float) -> void:
	if not active:
		return
	_cooldown = maxf(_cooldown - delta, 0.0)
	var player: Player = world.player
	var to: Vector3 = player.global_position - global_position
	to.y = 0.0
	var distance: float = to.length()
	if distance < 10.0 and not player.dead:
		aggro = true
	if _stun > 0.0:
		_stun -= delta
		velocity = _knockback
		_knockback = _knockback.move_toward(Vector3.ZERO, 40.0 * delta)
	elif not aggro or player.dead:
		_wander()
	else:
		if data.is_boss:
			_boss_logic(delta)
		var reach: float = data.attack_range + (radius if not data.ranged else 0.0)
		if distance <= reach:
			velocity = Vector3.ZERO
			if _cooldown <= 0.0:
				_attack(to.normalized())
		else:
			velocity = _steer(player.global_position, delta) * data.speed
	move_and_slide()
	position.y = 0.0


## Вблизи идём напрямую, дальше — по навигационному пути.
func _steer(target: Vector3, delta: float) -> Vector3:
	var direct: Vector3 = target - global_position
	direct.y = 0.0
	if direct.length() < 3.0:
		return direct.normalized()
	_repath -= delta
	if _repath <= 0.0:
		_repath = randf_range(0.3, 0.5)
		_agent.target_position = target
	var next: Vector3 = _agent.get_next_path_position() - global_position
	next.y = 0.0
	return next.normalized() if next.length() > 0.1 else direct.normalized()


func _wander() -> void:
	var to: Vector3 = _patrol - global_position
	to.y = 0.0
	if to.length() < 0.4 or (get_slide_collision_count() > 0 and randf() < 0.1):
		var point: Vector3 = _home + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
		_patrol = point if world.dungeon.is_floor(point) else _home
		velocity = Vector3.ZERO
	else:
		velocity = to.normalized() * data.speed * 0.35


func _attack(direction: Vector3) -> void:
	_cooldown = data.attack_cooldown
	if data.ranged:
		world.shoot(global_position, direction, 9.0, _damage, data.damage_type, true)
		return
	# Замах виден заранее — от удара можно уйти
	_telegraph(global_position + direction * data.attack_range * 0.7, data.attack_range * 0.8, 0.45)


func _telegraph(at: Vector3, reach: float, delay: float) -> void:
	var on_hit: Callable = func() -> void:
		if world.player.global_position.distance_to(at) <= reach + 0.45:
			world.player.take_damage(_damage, data.damage_type)
	world.flash(at, reach, Color(1.0, 0.15, 0.1, 0.35), delay, on_hit)


## Фаза 1: удары по площади. Фаза 2: призыв. Фаза 3: кольцо снарядов.
func _boss_logic(delta: float) -> void:
	var phase: int = 1 if hp > max_hp * 0.66 else (2 if hp > max_hp * 0.33 else 3)
	if phase != _phase:
		_phase = phase
		world.summon_minions(global_position, 2 + phase)
		AudioManager.play("boom")
	_special -= delta
	if _special > 0.0:
		return
	_special = 4.5 - _phase * 0.7
	_telegraph(world.player.global_position, 3.0, 1.1)
	if _phase >= 2:
		for i: int in 2:
			_telegraph(world.player.global_position + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)), 2.4, 1.3)
	if _phase == 3:
		for i: int in 14:
			world.shoot(global_position, Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 14.0), 7.0, _damage * 0.6, &"fire", true)


func _restore_color() -> void:
	_mesh.material_override = MeshFactory.material(data.color)


func _deactivate() -> void:
	active = false
	visible = false
	set_physics_process(false)
	_collider.set_deferred("disabled", true)
