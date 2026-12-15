class_name MeshFactory
extends RefCounted
## Плейсхолдер-модели из примитивов с кэшем материалов.

static var _materials: Dictionary = {}


static func material(color: Color, unshaded: bool = false) -> StandardMaterial3D:
	var key: String = "%s_%s" % [color.to_html(), unshaded]
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.9
		if unshaded:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if color.a < 1.0:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_materials[key] = mat
	return _materials[key]


static func instance(mesh: Mesh, color: Color, position: Vector3 = Vector3.ZERO, unshaded: bool = false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material(color, unshaded)
	node.position = position
	node.visibility_range_end = 60.0
	return node


static func box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func capsule(radius: float, height: float) -> CapsuleMesh:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 3
	return mesh


static func disc(radius: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.05
	mesh.radial_segments = 24
	mesh.rings = 0
	return mesh
