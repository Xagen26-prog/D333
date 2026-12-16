class_name HumanoidCharacter
extends Node3D
## Procedural first-pass barbarian built from the four-view reference.

var _body: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _left_forearm: Node3D
var _right_forearm: Node3D
var _left_shin: Node3D
var _right_shin: Node3D
var _time := 0.0
var _move_amount := 0.0
var _dead := false
var _attack_time: float = 0.0
var _hurt_time: float = 0.0
var _attack_kind: StringName = &"melee"

const SKIN := Color("#a96e50")
const SKIN_LIGHT := Color("#bd8060")
const LEATHER := Color("#38251c")
const LEATHER_LIGHT := Color("#61402b")
const DARK := Color("#211b19")
const METAL := Color("#77716a")
const GOLD := Color("#a77d42")
const FUR := Color("#514238")
const FUR_LIGHT := Color("#766354")
const TATTOO := Color("#342d2a")


func _ready() -> void:
	_body = Node3D.new()
	add_child(_body)
	_build_legs()
	_build_torso()
	_build_head()
	_build_arms()
	_build_fur()
	_build_gear()
	_build_reference_details()


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = 0.35 if color == METAL or color == GOLD else 0.0
	m.roughness = 0.88
	return m


func _part(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color,
		rot := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.position = pos
	n.rotation = rot
	n.scale = size
	n.material_override = _mat(color)
	parent.add_child(n)
	return n


func _capsule(radius: float, height: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = 16
	m.rings = 8
	return m


func _sphere(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 16
	m.rings = 10
	return m


func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


func _cylinder(radius: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = 16
	return m


func _limb(at: Vector3, length: float, radius: float, color: Color) -> Node3D:
	var p := Node3D.new()
	p.position = at
	_body.add_child(p)
	_part(p, _capsule(radius, length), Vector3(0, -length * 0.42, 0), color)
	return p


func _build_legs() -> void:
	_left_leg = _limb(Vector3(-0.19, 0.83, 0), 0.57, 0.145, SKIN)
	_right_leg = _limb(Vector3(0.19, 0.83, 0), 0.57, 0.145, SKIN)
	_left_shin = Node3D.new()
	_left_shin.position = Vector3(0, -0.34, 0)
	_left_leg.add_child(_left_shin)
	_right_shin = Node3D.new()
	_right_shin.position = Vector3(0, -0.34, 0)
	_right_leg.add_child(_right_shin)
	for shin in [_left_shin, _right_shin]:
		_part(shin, _capsule(0.125, 0.40), Vector3(0, -0.19, 0), SKIN)
		_part(shin, _capsule(0.16, 0.24), Vector3(0, -0.35, 0), LEATHER)
		_part(shin, _box(Vector3(0.29, 0.13, 0.40)), Vector3(0, -0.45, -0.09), DARK)
		_part(shin, _capsule(0.18, 0.16), Vector3(0, -0.08, 0), FUR_LIGHT)
		_part(shin, _cylinder(0.16, 0.045), Vector3(0, -0.14, 0), LEATHER_LIGHT)
	_part(_body, _sphere(0.22), Vector3(-0.19, 0.78, -0.005), SKIN, Vector3.ZERO, Vector3(1, 1.45, 0.88))
	_part(_body, _sphere(0.22), Vector3(0.19, 0.78, -0.005), SKIN, Vector3.ZERO, Vector3(1, 1.45, 0.88))


func _build_torso() -> void:
	_part(_body, _capsule(0.30, 0.78), Vector3(0, 1.48, 0), SKIN)
	_part(_body, _sphere(0.20), Vector3(-0.16, 1.67, -0.12), SKIN_LIGHT, Vector3.ZERO, Vector3(1.22, 0.72, 0.60))
	_part(_body, _sphere(0.20), Vector3(0.16, 1.67, -0.12), SKIN_LIGHT, Vector3.ZERO, Vector3(1.22, 0.72, 0.60))
	_part(_body, _sphere(0.13), Vector3(-0.12, 1.39, -0.16), SKIN, Vector3.ZERO, Vector3(0.85, 1, 0.55))
	_part(_body, _sphere(0.13), Vector3(0.12, 1.39, -0.16), SKIN, Vector3.ZERO, Vector3(0.85, 1, 0.55))
	_part(_body, _capsule(0.10, 0.22), Vector3(0, 1.98, 0), SKIN)
	for side in [-1.0, 1.0]:
		_part(_body, _sphere(0.19), Vector3(side * 0.34, 1.76, 0), SKIN, Vector3.ZERO, Vector3(1.25, 0.88, 1))
		_part(_body, _box(Vector3(0.025, 0.055, 0.19)), Vector3(side * 0.405, 1.78, -0.015), TATTOO, Vector3(0, 0, side * 0.12))
		_part(_body, _box(Vector3(0.025, 0.035, 0.17)), Vector3(side * 0.405, 1.70, -0.015), TATTOO, Vector3(0, 0, -side * 0.18))


func _build_head() -> void:
	_part(_body, _sphere(0.18), Vector3(0, 2.18, -0.01), SKIN)
	_part(_body, _sphere(0.19), Vector3(0, 2.27, 0.035), DARK, Vector3.ZERO, Vector3(1.03, 0.72, 1))
	_part(_body, _capsule(0.105, 0.28), Vector3(0, 2.07, -0.145), DARK)
	_part(_body, _sphere(0.105), Vector3(0, 2.00, -0.15), DARK, Vector3.ZERO, Vector3(1, 1.25, 0.82))
	for side in [-1.0, 1.0]:
		_part(_body, _box(Vector3(0.075, 0.025, 0.025)), Vector3(side * 0.072, 2.205, -0.168), DARK)
	# Long individual locks visible from the side and rear.
	for i in range(13):
		var x: float = -0.19 + float(i) * 0.032
		var z: float = 0.11 + 0.035 * sin(float(i) * 1.7)
		var length: float = 0.82 + 0.12 * sin(float(i) * 2.1)
		_part(_body, _capsule(0.035, length), Vector3(x, 1.67 - length * 0.30, z), DARK,
			Vector3(0.10 * sin(float(i)), 0, 0.12 * cos(float(i))))
		_part(_body, _sphere(0.036), Vector3(x, 1.67 - length * 0.78, z), LEATHER)


func _build_arms() -> void:
	_left_arm = _limb(Vector3(-0.40, 1.72, 0), 0.47, 0.105, SKIN)
	_right_arm = _limb(Vector3(0.40, 1.72, 0), 0.47, 0.105, SKIN)
	_left_forearm = Node3D.new()
	_left_forearm.position = Vector3(0, -0.23, 0)
	_left_arm.add_child(_left_forearm)
	_right_forearm = Node3D.new()
	_right_forearm.position = Vector3(0, -0.23, 0)
	_right_arm.add_child(_right_forearm)
	for forearm in [_left_forearm, _right_forearm]:
		_part(forearm, _capsule(0.105, 0.34), Vector3(0, -0.14, 0), SKIN)
		_part(forearm, _sphere(0.105), Vector3(0, -0.31, 0), SKIN)
		_part(forearm, _capsule(0.14, 0.26), Vector3(0, -0.13, 0), LEATHER)
		_part(forearm, _cylinder(0.145, 0.07), Vector3(0, -0.02, 0), FUR_LIGHT)
		_part(forearm, _cylinder(0.145, 0.055), Vector3(0, -0.23, 0), LEATHER_LIGHT)
		_part(forearm, _box(Vector3(0.20, 0.12, 0.20)), Vector3(0, -0.34, 0), SKIN)


func _build_fur() -> void:
	# Large pelt on one shoulder, then a long mantle over the back.
	_part(_body, _sphere(0.27), Vector3(-0.34, 1.79, 0.08), FUR, Vector3.ZERO, Vector3(1.35, 1, 1.25))
	_part(_body, _sphere(0.24), Vector3(-0.43, 1.54, 0.13), FUR_LIGHT, Vector3(0, 0, -0.18), Vector3(1, 1.5, 1.2))
	_part(_body, _sphere(0.29), Vector3(-0.22, 1.63, 0.23), FUR, Vector3.ZERO, Vector3(1, 1.45, 0.75))
	for i in range(18):
		var x: float = -0.49 + float(i % 6) * 0.095
		var y: float = 1.84 - float(i / 6) * 0.22
		var z: float = 0.19 + 0.035 * sin(float(i) * 2)
		var fur_color := FUR_LIGHT if i % 3 == 0 else FUR
		_part(_body, _sphere(0.075), Vector3(x, y, z), fur_color, Vector3(0, 0, 0.12), Vector3(1, 1.35, 0.8))
	_part(_body, _capsule(0.22, 0.82), Vector3(0.08, 1.25, 0.22), FUR, Vector3(0, 0, -0.08), Vector3(1, 1, 0.65))
	for i in range(7):
		_part(_body, _sphere(0.075), Vector3(-0.18 + float(i) * 0.075, 0.94, 0.22), FUR_LIGHT,
			Vector3(0, 0, 0.12), Vector3(0.9, 1.5, 0.8))


func _build_gear() -> void:
	# Crossed leather straps and a metal shoulder medallion.
	_part(_body, _box(Vector3(0.075, 0.78, 0.055)), Vector3(-0.10, 1.56, -0.235), LEATHER, Vector3(0, 0, -0.48))
	_part(_body, _box(Vector3(0.075, 0.78, 0.055)), Vector3(0.10, 1.56, -0.235), LEATHER, Vector3(0, 0, 0.48))
	_part(_body, _sphere(0.105), Vector3(-0.27, 1.77, -0.20), GOLD, Vector3.ZERO, Vector3(1, 1, 0.28))
	_part(_body, _sphere(0.075), Vector3(-0.27, 1.77, -0.235), METAL, Vector3.ZERO, Vector3(1, 1, 0.25))
	_part(_body, _box(Vector3(0.58, 0.14, 0.38)), Vector3(0, 1.16, 0), LEATHER)
	_part(_body, _box(Vector3(0.13, 0.13, 0.045)), Vector3(0, 1.16, -0.215), GOLD)
	_part(_body, _box(Vector3(0.055, 0.07, 0.025)), Vector3(0, 1.16, -0.245), DARK)
	for side in [-1.0, 0.0, 1.0]:
		var x: float = side * 0.19
		_part(_body, _box(Vector3(0.19, 0.48, 0.075)), Vector3(x, 0.88, -0.17), LEATHER_LIGHT, Vector3(0, 0, -side * 0.07))
		_part(_body, _box(Vector3(0.20, 0.09, 0.09)), Vector3(x, 0.62, -0.18), FUR)
		_part(_body, _sphere(0.035), Vector3(x, 1.10, -0.225), METAL)
	for i in range(5):
		var x: float = -0.20 + float(i) * 0.10
		_part(_body, _capsule(0.018, 0.22), Vector3(x, 0.78, -0.23), LEATHER)
		_part(_body, _sphere(0.035), Vector3(x, 0.64, -0.24), GOLD)


func set_motion(amount: float, dead := false) -> void:
	_move_amount = clampf(amount, 0.0, 1.0)
	_dead = dead


func play_attack(kind: StringName = &"melee") -> void:
	_attack_kind = kind
	_attack_time = 1.0


func play_hurt() -> void:
	_hurt_time = 1.0


func _process(delta: float) -> void:
	_time += delta
	_attack_time = maxf(_attack_time - delta * 3.8, 0.0)
	_hurt_time = maxf(_hurt_time - delta * 4.5, 0.0)
	if _body == null:
		return
	if _dead:
		_body.rotation.z = lerpf(_body.rotation.z, -PI * 0.5, delta * 4.0)
		return
	var walk_phase: float = _time * 9.0
	var swing: float = sin(walk_phase) * _move_amount * 0.42
	var attack_progress: float = 1.0 - _attack_time
	var attack_pose: float = sin(attack_progress * PI) * _attack_time
	var hurt_pose: float = sin((1.0 - _hurt_time) * PI) * _hurt_time
	var attack_left: float = 0.0
	var attack_right: float = 0.0
	var forearm_left: float = 0.0
	var forearm_right: float = 0.0
	var attack_spread: float = 0.0
	match _attack_kind:
		&"melee":
			# Силовой удар: замах правой рукой и резкий вынос предплечья.
			attack_right = attack_pose * 1.35
			forearm_right = -attack_pose * 1.05
			attack_left = -attack_pose * 0.28
		&"projectile", &"target_aoe":
			# Прицеливание обеими руками вперёд.
			attack_left = -attack_pose * 0.62
			attack_right = attack_pose * 0.72
			forearm_left = -attack_pose * 0.38
			forearm_right = -attack_pose * 0.48
		&"multishot", &"rapid":
			# Быстрая серия: руки поочерёдно работают в разные стороны.
			var volley: float = sin(attack_progress * TAU * 2.0)
			attack_left = attack_pose * (0.65 + volley * 0.35)
			attack_right = attack_pose * (0.65 - volley * 0.35)
			forearm_left = -attack_pose * 0.55
			forearm_right = -attack_pose * 0.55
		&"spin":
			# Вращение: локти разведены, руки раскрыты.
			attack_left = -attack_pose * 0.85
			attack_right = attack_pose * 0.85
			attack_spread = attack_pose * 0.9
		&"nova":
			# Взрывная способность: руки широко раскрываются.
			attack_left = -attack_pose * 0.95
			attack_right = attack_pose * 0.95
			attack_spread = attack_pose * 0.65
		_:
			attack_right = attack_pose * 0.55
			forearm_right = -attack_pose * 0.35
	_left_leg.rotation.x = swing
	_right_leg.rotation.x = -swing
	_left_shin.rotation.x = maxf(0.0, -swing) * 0.75
	_right_shin.rotation.x = maxf(0.0, swing) * 0.75
	_left_arm.rotation.x = -swing * 0.65 + attack_left
	_right_arm.rotation.x = swing * 0.65 + attack_right
	_left_forearm.rotation.x = forearm_left + maxf(0.0, swing) * 0.25
	_right_forearm.rotation.x = forearm_right + maxf(0.0, -swing) * 0.25
	_left_arm.rotation.z = -attack_spread + hurt_pose * 0.22
	_right_arm.rotation.z = attack_spread - hurt_pose * 0.22
	# Ноги сгибаются поочерёдно, руки компенсируют шаг плечами и локтями.
	_left_arm.rotation.y = -swing * 0.16
	_right_arm.rotation.y = swing * 0.16
	_left_arm.rotation.z = -swing * 0.16 + hurt_pose * 0.22
	_right_arm.rotation.z = swing * 0.16 - hurt_pose * 0.22
	# Небольшое дыхание в покое и вертикальная передача веса при ходьбе.
	var idle_breath: float = sin(_time * 2.4) * (1.0 - _move_amount)
	_body.scale.y = 1.0 + idle_breath * 0.006
	_body.position.y = sin(_time * 3.0) * 0.018 + _move_amount * absf(sin(walk_phase)) * 0.025
	var body_sway: float = sin(walk_phase) * _move_amount * 0.035
	_body.rotation.z = lerpf(_body.rotation.z, body_sway + hurt_pose * 0.10, delta * 10.0)



func _build_reference_details() -> void:
	# Reference-specific silhouette: asymmetric fur mantle, bare tattooed arms,
	# layered hide apron, wrapped bracers and small bone ornaments.
	# Front is -Z; the mantle hangs down the back (+Z).
	_part(_body, _sphere(0.31), Vector3(-0.34, 1.82, 0.02), FUR_LIGHT,
		Vector3(0, 0, -0.18), Vector3(1.25, 1.0, 1.18))
	_part(_body, _capsule(0.25, 1.30), Vector3(-0.31, 1.20, 0.25),
		FUR, Vector3(0, 0, -0.10), Vector3(1.20, 1.0, 0.82))
	_part(_body, _capsule(0.21, 1.12), Vector3(0.03, 1.20, 0.28),
		FUR_LIGHT, Vector3(0, 0, 0.05), Vector3(1.25, 1.0, 0.75))
	# Layered, uneven hide panels hanging from the belt at the front.
	for i in range(5):
		var x: float = -0.25 + float(i) * 0.125
		var h: float = 0.48 + 0.10 * float((i + 1) % 3)
		var y: float = 0.88 - h * 0.42
		_part(_body, _box(Vector3(0.13, h, 0.055)), Vector3(x, y, -0.235),
			LEATHER_LIGHT if i % 2 == 0 else LEATHER,
			Vector3(0, 0, (float(i) - 2.0) * 0.045))
		_part(_body, _box(Vector3(0.135, 0.035, 0.065)),
			Vector3(x, y + h * 0.35, -0.27), GOLD)
	# Heavy layered belt, pouches and rope details.
	_part(_body, _box(Vector3(0.62, 0.18, 0.40)), Vector3(0, 1.14, 0), DARK)
	_part(_body, _box(Vector3(0.64, 0.09, 0.42)), Vector3(0, 1.22, 0), LEATHER_LIGHT)
	for side in [-1.0, 1.0]:
		_part(_body, _box(Vector3(0.17, 0.19, 0.13)),
			Vector3(side * 0.28, 1.12, -0.23), LEATHER)
		_part(_body, _sphere(0.045), Vector3(side * 0.28, 1.12, -0.305), GOLD)
	# Bracers with raised leather plates and crossed bindings.
	for forearm in [_left_forearm, _right_forearm]:
		_part(forearm, _capsule(0.15, 0.30), Vector3(0, -0.13, -0.015), LEATHER_LIGHT)
		_part(forearm, _box(Vector3(0.19, 0.22, 0.075)),
			Vector3(0, -0.15, -0.115), LEATHER)
		for j in range(3):
			_part(forearm, _box(Vector3(0.20, 0.035, 0.09)),
				Vector3(0, -0.04 - float(j) * 0.10, -0.15), GOLD if j == 1 else LEATHER_LIGHT)
	# Fur cuffs and layered boot wraps.
	for shin in [_left_shin, _right_shin]:
		_part(shin, _sphere(0.17), Vector3(0, -0.08, 0), FUR_LIGHT,
			Vector3.ZERO, Vector3(1.15, 0.55, 1.15))
		for j in range(3):
			_part(shin, _box(Vector3(0.27, 0.045, 0.30)),
				Vector3(0, -0.17 - float(j) * 0.075, -0.015), LEATHER_LIGHT,
				Vector3(0, 0, 0.06 if j % 2 == 0 else -0.06))
	# Bone/skull trophies on the belt and outer boot; stylized, non-realistic props.
	_part(_body, _sphere(0.075), Vector3(-0.29, 0.91, -0.285), Color("#c4b79a"),
		Vector3.ZERO, Vector3(0.82, 1.0, 0.55))
	_part(_body, _sphere(0.052), Vector3(0.31, 0.65, -0.18), Color("#c4b79a"),
		Vector3.ZERO, Vector3(0.8, 1.0, 0.55))
	for side in [-1.0, 1.0]:
		_part(_body, _capsule(0.018, 0.15), Vector3(side * 0.055, 0.82, -0.32),
			Color("#c4b79a"), Vector3(0, 0, side * 0.28))
	# Necklace and central metal/bone tokens.
	for i in range(7):
		var a: float = PI * 0.15 + float(i) * PI * 0.70 / 6.0
		var x: float = 0.17 * cos(a)
		var y: float = 1.91 - 0.11 * sin(a)
		_part(_body, _sphere(0.027), Vector3(x, y, -0.235), GOLD)
	_part(_body, _sphere(0.055), Vector3(0.02, 1.78, -0.255),
		Color("#c4b79a"), Vector3.ZERO, Vector3(0.75, 1.2, 0.5))
