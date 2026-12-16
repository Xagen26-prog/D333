class_name HumanoidCharacter
extends Node3D
## Lightweight procedural fantasy humanoid. No external textures or generated images.

var _body: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _weapon: Node3D
var _time := 0.0
var _move_amount := 0.0
var _dead := false

const SKIN := Color("#b87955")
const LEATHER := Color("#39251e")
const DARK := Color("#211b1b")
const METAL := Color("#777b80")
const GOLD := Color("#b58a43")
const CLOTH := Color("#49352f")


func _ready() -> void:
	_build()


func _mat(color: Color, metallic := 0.0, roughness := 0.82) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	return m


func _part(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.position = pos
	n.rotation = rot
	n.material_override = _mat(color, 0.0 if color == SKIN or color == CLOTH else 0.35)
	parent.add_child(n)
	return n


func _capsule(radius: float, height: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = 12
	m.rings = 5
	return m


func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


func _sphere(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 16
	m.rings = 8
	return m


func _build() -> void:
	_body = Node3D.new()
	add_child(_body)

	# Legs and heavy boots.
	_left_leg = _limb(Vector3(-0.19, 0.83, 0.0), 0.43, 0.13, CLOTH)
	_right_leg = _limb(Vector3(0.19, 0.83, 0.0), 0.43, 0.13, CLOTH)
	_part(_left_leg, _box(Vector3(0.25, 0.16, 0.38)), Vector3(0, -0.25, -0.09), DARK)
	_part(_right_leg, _box(Vector3(0.25, 0.16, 0.38)), Vector3(0, -0.25, -0.09), DARK)

	# Broad torso, belt, chest armor and shoulder plates.
	_part(_body, _capsule(0.29, 0.76), Vector3(0, 1.48, 0), CLOTH)
	_part(_body, _box(Vector3(0.53, 0.13, 0.34)), Vector3(0, 1.22, 0), LEATHER)
	_part(_body, _box(Vector3(0.15, 0.16, 0.08)), Vector3(0, 1.22, -0.19), GOLD)
	_part(_body, _capsule(0.23, 0.43), Vector3(0, 1.62, -0.015), LEATHER)
	_part(_body, _box(Vector3(0.42, 0.08, 0.08)), Vector3(0, 1.76, -0.20), METAL)
	_part(_body, _sphere(0.17), Vector3(-0.30, 1.76, 0), METAL)
	_part(_body, _sphere(0.17), Vector3(0.30, 1.76, 0), METAL)

	# Neck, head, hair and beard.
	_part(_body, _capsule(0.085, 0.20), Vector3(0, 1.99, 0), SKIN)
	_part(_body, _sphere(0.19), Vector3(0, 2.18, -0.005), SKIN)
	_part(_body, _sphere(0.195), Vector3(0, 2.27, 0.045), DARK)
	_part(_body, _capsule(0.105, 0.22), Vector3(0, 2.08, -0.145), CLOTH)
	_part(_body, _box(Vector3(0.045, 0.035, 0.025)), Vector3(-0.07, 2.20, -0.177), DARK)
	_part(_body, _box(Vector3(0.045, 0.035, 0.025)), Vector3(0.07, 2.20, -0.177), DARK)

	# Articulated arms.
	_left_arm = _limb(Vector3(-0.39, 1.72, 0), 0.43, 0.095, SKIN)
	_right_arm = _limb(Vector3(0.39, 1.72, 0), 0.43, 0.095, SKIN)
	_part(_left_arm, _capsule(0.125, 0.25), Vector3(0, 0.13, 0), METAL)
	_part(_right_arm, _capsule(0.125, 0.25), Vector3(0, 0.13, 0), METAL)
	_part(_left_arm, _box(Vector3(0.20, 0.12, 0.20)), Vector3(0, -0.28, 0), LEATHER)
	_part(_right_arm, _box(Vector3(0.20, 0.12, 0.20)), Vector3(0, -0.28, 0), LEATHER)

	# Simple hand-held battle axe silhouette.
	_weapon = Node3D.new()
	_weapon.position = Vector3(0, -0.34, -0.02)
	_right_arm.add_child(_weapon)
	_part(_weapon, _box(Vector3(0.055, 0.72, 0.055)), Vector3(0, -0.16, 0), LEATHER)
	_part(_weapon, _box(Vector3(0.34, 0.22, 0.07)), Vector3(0.13, 0.13, 0), METAL)
	_part(_weapon, _box(Vector3(0.12, 0.30, 0.08)), Vector3(0.24, 0.13, 0), METAL)

	# Small rear cloth panels add a readable silhouette.
	_part(_body, _box(Vector3(0.18, 0.40, 0.055)), Vector3(-0.13, 0.94, 0.20), CLOTH, Vector3(0, 0, -0.08))
	_part(_body, _box(Vector3(0.18, 0.40, 0.055)), Vector3(0.13, 0.94, 0.20), CLOTH, Vector3(0, 0, 0.08))


func _limb(at: Vector3, length: float, radius: float, color: Color) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	_body.add_child(pivot)
	_part(pivot, _capsule(radius, length), Vector3(0, -length * 0.42, 0), color)
	return pivot


func set_motion(amount: float, dead := false) -> void:
	_move_amount = clampf(amount, 0.0, 1.0)
	_dead = dead


func _process(delta: float) -> void:
	_time += delta
	if _body == null:
		return
	if _dead:
		_body.rotation.z = lerpf(_body.rotation.z, -PI * 0.5, delta * 4.0)
		return
	var swing := sin(_time * 9.0) * _move_amount * 0.55
	_left_leg.rotation.x = swing
	_right_leg.rotation.x = -swing
	_left_arm.rotation.x = -swing * 0.75
	_right_arm.rotation.x = swing * 0.75
	_body.position.y = sin(_time * 3.0) * 0.025 + _move_amount * absf(sin(_time * 9.0)) * 0.035
	_body.rotation.z = lerpf(_body.rotation.z, 0.0, delta * 8.0)
