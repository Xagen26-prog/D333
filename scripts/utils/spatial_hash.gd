class_name SpatialHash
extends RefCounted
## Быстрый поиск врагов в радиусе без физических запросов.

const CELL: float = 4.0

var _cells: Dictionary = {}


func rebuild(nodes: Array) -> void:
	_cells.clear()
	for node: Node3D in nodes:
		var key: Vector2i = _key(node.global_position)
		if not _cells.has(key):
			_cells[key] = []
		_cells[key].append(node)


func query(center: Vector3, radius: float) -> Array[Node3D]:
	var result: Array[Node3D] = []
	var lo: Vector2i = _key(center - Vector3(radius + 2.0, 0, radius + 2.0))
	var hi: Vector2i = _key(center + Vector3(radius + 2.0, 0, radius + 2.0))
	for x: int in range(lo.x, hi.x + 1):
		for y: int in range(lo.y, hi.y + 1):
			for node: Node3D in _cells.get(Vector2i(x, y), []):
				var flat: Vector3 = node.global_position - center
				flat.y = 0.0
				if flat.length() <= radius + float(node.get("radius")):
					result.append(node)
	return result


func _key(pos: Vector3) -> Vector2i:
	return Vector2i(floori(pos.x / CELL), floori(pos.z / CELL))
