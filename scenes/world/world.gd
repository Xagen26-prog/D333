class_name World
extends Node3D
## Игровой уровень: подземелье, навигация, пулы, враги, добыча, камера.

const MAX_ACTIVE: int = 30
const ACTIVE_RADIUS: float = 24.0

var dungeon := DungeonGenerator.new()
var spatial := SpatialHash.new()
var player: Player
var enemies: Array[Enemy] = []
var boss: Enemy
var props: Array[Prop] = []
var portal: Prop

var projectiles: ObjectPool
var effects: ObjectPool
var numbers: ObjectPool
var pickups: ObjectPool

var _camera: Camera3D
var _sun: DirectionalLight3D
var _summons: Array[Enemy] = []
var _activation_timer: float = 0.0
var _camera_offset: Vector3


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	dungeon.generate()
	_build_environment()
	_build_geometry()
	_build_navigation()
	projectiles = ObjectPool.new(self, 96, func() -> Node: return Projectile.new())
	effects = ObjectPool.new(self, 40, func() -> Node: return Effect.new())
	numbers = ObjectPool.new(self, 40, func() -> Node: return DamageNumber.new())
	pickups = ObjectPool.new(self, 60, func() -> Node: return Pickup.new())
	for pool: ObjectPool in [projectiles, effects, pickups]:
		for node: Node in pool.items:
			node.set("world", self)
	_spawn_player()
	_spawn_enemies()
	_spawn_props()
	EventBus.damage_dealt.connect(_on_damage_dealt)
	EventBus.enemy_died.connect(_on_enemy_died)
	EventBus.chest_opened.connect(_on_chest_opened)
	EventBus.settings_changed.connect(_on_settings_changed)
	_on_settings_changed(GameManager.settings)
	_update_activation()


func _physics_process(delta: float) -> void:
	_activation_timer -= delta
	if _activation_timer <= 0.0:
		_activation_timer = 0.3
		_update_activation()
	var alive: Array = []
	for enemy: Enemy in enemies:
		if enemy.active:
			alive.append(enemy)
	spatial.rebuild(alive)
	var target: Vector3 = player.global_position + _camera_offset
	_camera.global_position = _camera.global_position.lerp(target, 1.0 - exp(-8.0 * delta))


## Урон по всем врагам и разрушаемым объектам в радиусе.
func damage_area(center: Vector3, radius: float, mult: float, type: StringName, knockback: float, facing: Vector3 = Vector3.ZERO) -> int:
	var hits: int = 0
	for node: Node3D in spatial.query(center, radius):
		var enemy: Enemy = node as Enemy
		var away: Vector3 = enemy.global_position - player.global_position
		away.y = 0.0
		# facing ограничивает удар сектором перед героем
		if facing != Vector3.ZERO and away.length() > 1.0 and facing.dot(away.normalized()) < 0.35:
			continue
		var hit: Dictionary = player.roll_damage(mult, type)
		enemy.take_damage(hit["amount"], type, away.normalized() * knockback, hit["crit"])
		hits += 1
	for prop: Prop in props:
		if prop.kind == "barrel" and prop.active and prop.global_position.distance_to(center) <= radius + 0.6:
			if facing == Vector3.ZERO or facing.dot((prop.global_position - player.global_position).normalized()) > 0.35:
				prop.smash()
	return hits


func nearest_enemy(from: Vector3, max_distance: float) -> Enemy:
	var best: Enemy = null
	var best_distance: float = max_distance
	for enemy: Enemy in enemies:
		if not enemy.active:
			continue
		var d: float = enemy.global_position.distance_to(from)
		if d < best_distance:
			best = enemy
			best_distance = d
	return best


## Самая дальняя проходимая точка по лучу (для телепорта и рывка).
func clip_to_floor(from: Vector3, to: Vector3) -> Vector3:
	var result: Vector3 = from
	for i: int in range(1, 21):
		var point: Vector3 = from.lerp(to, i / 20.0)
		if dungeon.is_floor(point):
			result = point
	return result


func summon_minions(around: Vector3, count: int) -> void:
	for minion: Enemy in _summons:
		if count <= 0:
			return
		if not minion.active:
			var point: Vector3 = around + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
			minion.spawn(point if dungeon.is_floor(point) else around, GameManager.depth)
			minion.aggro = true
			count -= 1


func shoot(origin: Vector3, direction: Vector3, speed: float, damage: float, type: StringName, hostile: bool, aoe: float = 0.0, reach: float = 13.0) -> void:
	var projectile: Projectile = projectiles.acquire() as Projectile
	projectile.launch(origin, direction, speed, damage, type, hostile, aoe, reach)


func flash(center: Vector3, radius: float, color: Color, duration: float = 0.3, on_end: Callable = Callable()) -> void:
	var effect: Effect = effects.acquire() as Effect
	effect.play(center, radius, color, duration, on_end)


func drop(at: Vector3, kind: String, value: int = 0, item: ItemData = null) -> void:
	var pickup: Pickup = pickups.acquire() as Pickup
	var point: Vector3 = at + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
	pickup.spawn(point if dungeon.is_floor(point) else at, kind, value, item)


func _build_environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("0b0809")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("8a7f9a")
	environment.ambient_light_energy = 0.8
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-60, 20, 0)
	_sun.light_color = Color("ffe2bd")
	add_child(_sun)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = 15.0
	_camera.rotation_degrees = Vector3(-55, 45, 0)
	_camera.far = 100.0
	_camera_offset = _camera.basis.z * 30.0
	add_child(_camera)
	_camera.current = true


func _build_geometry() -> void:
	var walls: Dictionary = {}
	for cell: Vector2i in dungeon.floor_cells.keys():
		for x: int in range(-1, 2):
			for y: int in range(-1, 2):
				var near: Vector2i = cell + Vector2i(x, y)
				if not dungeon.floor_cells.has(near):
					walls[near] = true
	var size: float = DungeonGenerator.CELL
	_multimesh(dungeon.floor_cells.keys(), MeshFactory.box(Vector3(size * 0.97, 0.2, size * 0.97)), Color("4a403c"), -0.1)
	_multimesh(walls.keys(), MeshFactory.box(Vector3(size, 1.6, size)), Color("2b2428"), 0.8)
	var rubble: Array = []
	for cell: Vector2i in dungeon.floor_cells.keys():
		if randf() < 0.08:
			rubble.append(cell)
	_multimesh(rubble, MeshFactory.box(Vector3(0.3, 0.12, 0.22)), Color("6d625a"), 0.06)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	add_child(body)
	var shape := BoxShape3D.new()
	shape.size = Vector3(size, 3.0, size)
	for cell: Vector2i in walls.keys():
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position = dungeon.to_world(cell) + Vector3(0, 1.0, 0)
		body.add_child(collider)


func _multimesh(cells: Array, mesh: Mesh, color: Color, height: float) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = cells.size()
	for i: int in cells.size():
		var at: Vector3 = dungeon.to_world(cells[i]) + Vector3(0, height, 0)
		multi.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = MeshFactory.material(color)
	add_child(node)


## Навигационная сетка строится прямо из клеток пола.
func _build_navigation() -> void:
	var mesh := NavigationMesh.new()
	var vertices := PackedVector3Array()
	var index: Dictionary = {}
	var polygons: Array[PackedInt32Array] = []
	for cell: Vector2i in dungeon.floor_cells.keys():
		var polygon := PackedInt32Array()
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			var point: Vector2i = cell + corner
			if not index.has(point):
				index[point] = vertices.size()
				vertices.append(Vector3(point.x * DungeonGenerator.CELL, 0.0, point.y * DungeonGenerator.CELL))
			polygon.append(index[point])
		polygons.append(polygon)
	mesh.vertices = vertices
	for polygon: PackedInt32Array in polygons:
		mesh.add_polygon(polygon)
	var region := NavigationRegion3D.new()
	region.navigation_mesh = mesh
	add_child(region)


func _spawn_player() -> void:
	var scene: PackedScene = load("res://scenes/player/Player.tscn")
	player = scene.instantiate() as Player
	player.world = self
	player.position = dungeon.to_world(dungeon.rooms[dungeon.start_room].get_center())
	add_child(player)
	_camera.position = player.position + _camera_offset


func _spawn_enemies() -> void:
	var kinds: Array[EnemyData] = [
		load("res://data/enemies/skeleton.tres"), load("res://data/enemies/skeleton.tres"),
		load("res://data/enemies/archer.tres"), load("res://data/enemies/brute.tres"),
	]
	for room: int in dungeon.rooms.size():
		if room == dungeon.start_room or room == dungeon.boss_room:
			continue
		for i: int in randi_range(6, 9):
			_add_enemy(kinds.pick_random()).spawn(dungeon.random_point(room), GameManager.depth)
	boss = _add_enemy(load("res://data/enemies/boss.tres"))
	boss.spawn(dungeon.to_world(dungeon.rooms[dungeon.boss_room].get_center()), GameManager.depth)
	# Прислужники босса создаются заранее и ждут в пуле
	for i: int in 10:
		_summons.append(_add_enemy(kinds[0]))


func _add_enemy(data: EnemyData) -> Enemy:
	var scene: PackedScene = load("res://scenes/enemies/EnemyBase.tscn")
	var enemy: Enemy = scene.instantiate() as Enemy
	enemy.world = self
	enemy.data = data
	add_child(enemy)
	enemies.append(enemy)
	return enemy


func _spawn_props() -> void:
	for room: int in dungeon.rooms.size():
		if room == dungeon.start_room:
			continue
		for i: int in randi_range(2, 4):
			_add_prop("barrel", dungeon.random_point(room))
		if randf() < 0.45:
			_add_prop("chest", dungeon.random_point(room))
	portal = _add_prop("portal", dungeon.to_world(dungeon.rooms[dungeon.boss_room].get_center()))
	portal.set_enabled(false)


func _add_prop(kind: String, at: Vector3) -> Prop:
	var prop := Prop.new()
	prop.world = self
	prop.kind = kind
	prop.position = at
	add_child(prop)
	props.append(prop)
	return prop


## Активны только ближайшие враги (не больше MAX_ACTIVE), остальные спят.
func _update_activation() -> void:
	var near: Array[Enemy] = []
	for enemy: Enemy in enemies:
		if not enemy.active:
			continue
		enemy.set_physics_process(false)
		if enemy.global_position.distance_to(player.global_position) < ACTIVE_RADIUS:
			near.append(enemy)
	var center: Vector3 = player.global_position
	near.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		return a.global_position.distance_squared_to(center) < b.global_position.distance_squared_to(center))
	for i: int in mini(near.size(), MAX_ACTIVE):
		near[i].set_physics_process(true)


func _on_damage_dealt(at: Vector3, amount: float, type: StringName, to_player: bool, crit: bool) -> void:
	var number: DamageNumber = numbers.acquire() as DamageNumber
	var color: Color = Color("ff4040") if to_player else DamageCalculator.TYPE_COLOR.get(type, Color.WHITE)
	number.show_number(at, amount, color, crit)


func _on_enemy_died(data: EnemyData, at: Vector3) -> void:
	var find: float = GameManager.stat("magic_find")
	drop(at, "gold", randi_range(2, 8) * GameManager.depth)
	if data.is_boss:
		for i: int in 4:
			drop(at, "item", 0, LootSystem.generate(GameManager.level + 2, find, 2))
		portal.set_enabled(true)
		EventBus.toast.emit(tr("PORTAL"))
		return
	if randf() < 0.14:
		drop(at, "item", 0, LootSystem.generate(GameManager.level, find))
	if randf() < 0.07:
		drop(at, "potion", 1)


func _on_chest_opened(at: Vector3) -> void:
	drop(at, "gold", randi_range(20, 50) * GameManager.depth)
	drop(at, "item", 0, LootSystem.generate(GameManager.level + 1, GameManager.stat("magic_find"), 1))


func _on_settings_changed(settings: Dictionary) -> void:
	_sun.shadow_enabled = settings["shadows"] and not settings["low_quality"]
