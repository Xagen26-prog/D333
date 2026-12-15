class_name DungeonGenerator
extends RefCounted
## Комнаты на сетке, соединённые коридорами в связный граф.

const SIZE: int = 48
const CELL: float = 2.0
const ROOMS: int = 8

var floor_cells: Dictionary = {}   # Vector2i -> true
var rooms: Array[Rect2i] = []
var start_room: int = 0
var boss_room: int = 0


func generate() -> void:
	floor_cells.clear()
	rooms.clear()
	var attempts: int = 0
	while rooms.size() < ROOMS and attempts < 400:
		attempts += 1
		var size := Vector2i(randi_range(6, 9), randi_range(6, 9))
		var pos := Vector2i(randi_range(1, SIZE - size.x - 2), randi_range(1, SIZE - size.y - 2))
		var room := Rect2i(pos, size)
		var fits: bool = true
		for other: Rect2i in rooms:
			if other.grow(1).intersects(room):
				fits = false
				break
		if fits:
			rooms.append(room)
	for i: int in rooms.size():
		_carve(rooms[i])
		if i == 0:
			continue
		# Соединяем с ближайшей из уже связанных комнат
		var best: int = 0
		for j: int in i:
			if _distance(i, j) < _distance(i, best):
				best = j
		_corridor(rooms[best].get_center(), rooms[i].get_center())
	start_room = 0
	boss_room = 0
	for i: int in rooms.size():
		if _distance(start_room, i) > _distance(start_room, boss_room):
			boss_room = i


func to_world(cell: Vector2i) -> Vector3:
	return Vector3((cell.x + 0.5) * CELL, 0.0, (cell.y + 0.5) * CELL)


func to_cell(pos: Vector3) -> Vector2i:
	return Vector2i(floori(pos.x / CELL), floori(pos.z / CELL))


func is_floor(pos: Vector3) -> bool:
	return floor_cells.has(to_cell(pos))


func random_point(room_index: int) -> Vector3:
	var room: Rect2i = rooms[room_index]
	return to_world(Vector2i(randi_range(room.position.x + 1, room.end.x - 2), randi_range(room.position.y + 1, room.end.y - 2)))


func _distance(a: int, b: int) -> float:
	return Vector2(rooms[a].get_center()).distance_to(Vector2(rooms[b].get_center()))


func _carve(rect: Rect2i) -> void:
	for x: int in range(rect.position.x, rect.end.x):
		for y: int in range(rect.position.y, rect.end.y):
			floor_cells[Vector2i(x, y)] = true


func _corridor(a: Vector2i, b: Vector2i) -> void:
	_carve(Rect2i(mini(a.x, b.x), a.y, absi(a.x - b.x) + 2, 2))
	_carve(Rect2i(b.x, mini(a.y, b.y), 2, absi(a.y - b.y) + 2))
