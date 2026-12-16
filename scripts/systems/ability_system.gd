class_name AbilitySystem
extends RefCounted
## Выполняет способности по данным AbilityData: кулдауны, стоимость, эффекты.

var player: Player
var cooldowns: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var spin_angle: float = 0.0

var _channel: AbilityData
var _channel_time: float = 0.0
var _tick: float = 0.0


func _init(hero: Player) -> void:
	player = hero


func use(index: int, aim: Vector3) -> bool:
	if index >= player.data.abilities.size() or cooldowns[index] > 0.0:
		return false
	var ability: AbilityData = player.data.abilities[index]
	var available: float = player.discipline if ability.uses_discipline else player.resource
	if available < ability.cost:
		return false
	if ability.uses_discipline:
		player.discipline -= ability.cost
	else:
		player.resource -= ability.cost
	cooldowns[index] = ability.cooldown
	_execute(ability, _direction(ability, aim), aim)
	return true


func update(delta: float, aim: Vector3) -> void:
	for i: int in cooldowns.size():
		cooldowns[i] = maxf(cooldowns[i] - delta, 0.0)
	if _channel == null:
		return
	_channel_time -= delta
	_tick -= delta
	if _channel.kind == &"spin":
		spin_angle += delta * 16.0
	if _tick <= 0.0:
		if _channel.kind == &"spin":
			_tick = 0.3
			_hit_area(_channel, player.global_position, _channel.aoe_radius, 2.0)
			_show(player.global_position, _channel.aoe_radius, _channel, 0.2)
		else:
			_tick = 0.12
			var direction: Vector3 = _direction(_channel, aim)
			_shoot(_channel, direction.rotated(Vector3.UP, randf_range(-0.08, 0.08)))
	if _channel_time <= 0.0:
		_channel = null
		spin_angle = 0.0


## Направление: прицел, иначе ближайший враг, иначе взгляд героя.
func _direction(ability: AbilityData, aim: Vector3) -> Vector3:
	if aim.length() > 0.3:
		player.facing = aim.normalized()
	elif ability.kind != &"teleport" and ability.id != &"vault":
		var target: Enemy = player.world.nearest_enemy(player.global_position, maxf(ability.attack_range, 3.0))
		if target != null:
			var to: Vector3 = target.global_position - player.global_position
			to.y = 0.0
			player.facing = to.normalized()
	return player.facing


func _execute(ability: AbilityData, direction: Vector3, aim: Vector3) -> void:
	var world: World = player.world
	if player._model is HumanoidCharacter:
		(player._model as HumanoidCharacter).play_attack(ability.kind)
	var origin: Vector3 = player.global_position
	match ability.kind:
		&"melee":
			_hit_area(ability, origin, ability.attack_range, 5.0, direction)
			_show(origin + direction * 1.5, 1.2, ability, 0.12)
		&"projectile":
			_shoot(ability, direction)
			AudioManager.play("cast")
		&"multishot":
			for i: int in range(-3, 4):
				_shoot(ability, direction.rotated(Vector3.UP, i * 0.14))
			AudioManager.play("cast")
		&"nova":
			_hit_area(ability, origin, ability.aoe_radius, 9.0)
			_show(origin, ability.aoe_radius, ability, 0.4)
			AudioManager.play("boom")
			if ability.id == &"cry":
				player.hp = minf(player.hp + player.max_hp() * 0.25, player.max_hp())
				player.resource = minf(player.resource + 40.0, player.data.resource_max)
		&"target_aoe":
			var at: Vector3 = _target_point(ability, direction, aim)
			var on_blast: Callable = func() -> void:
				_hit_area(ability, at, ability.aoe_radius, 7.0)
				_show(at, ability.aoe_radius, ability, 0.3)
				AudioManager.play("boom")
			world.flash(at, ability.aoe_radius, Color(1.0, 0.5, 0.2, 0.35), ability.duration, on_blast)
		&"teleport":
			_show(origin, 1.2, ability, 0.3)
			player.global_position = world.clip_to_floor(origin, origin + direction * ability.attack_range)
			_show(player.global_position, 1.2, ability, 0.3)
			AudioManager.play("cast")
		&"dash":
			# Кувырок уводит от опасности, прыжок бьёт в точке приземления
			var target: Vector3 = _target_point(ability, direction, aim)
			if ability.id == &"vault":
				target = world.clip_to_floor(origin, origin + direction * ability.attack_range)
			var on_land: Callable = func() -> void:
				if ability.damage_mult > 0.0:
					_hit_area(ability, player.global_position, ability.aoe_radius, 8.0)
					_show(player.global_position, ability.aoe_radius, ability, 0.3)
					AudioManager.play("boom")
			player.dash(target - origin, 0.35, on_land)
		&"spin", &"rapid":
			_channel = ability
			_channel_time = ability.duration
			_tick = 0.0


func _target_point(ability: AbilityData, direction: Vector3, aim: Vector3) -> Vector3:
	var origin: Vector3 = player.global_position
	if aim.length() <= 0.3:
		var target: Enemy = player.world.nearest_enemy(origin, ability.attack_range)
		if target != null:
			return player.world.clip_to_floor(origin, target.global_position)
	var strength: float = clampf(aim.length(), 0.6, 1.0)
	return player.world.clip_to_floor(origin, origin + direction * ability.attack_range * strength)


func _hit_area(ability: AbilityData, center: Vector3, radius: float, knockback: float, facing: Vector3 = Vector3.ZERO) -> void:
	var hits: int = player.world.damage_area(center, radius, ability.damage_mult, ability.damage_type, knockback, facing)
	if hits > 0:
		AudioManager.play("hit")
		if ability.cost == 0.0:
			player.resource = minf(player.resource + player.data.resource_on_hit, player.data.resource_max)


func _shoot(ability: AbilityData, direction: Vector3) -> void:
	player.world.shoot(player.global_position, direction, 18.0, ability.damage_mult, ability.damage_type, false, ability.aoe_radius, ability.attack_range)


func _show(at: Vector3, radius: float, ability: AbilityData, time: float) -> void:
	var color: Color = DamageCalculator.TYPE_COLOR.get(ability.damage_type, Color.WHITE)
	color.a = 0.4
	player.world.flash(at, radius, color, time)
