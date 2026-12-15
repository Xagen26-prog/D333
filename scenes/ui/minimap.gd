class_name Minimap
extends Control
## Миникарта: открывается по мере исследования.

const PIXEL: float = 4.0

var world: World
var _seen: Dictionary = {}
var _timer: float = 0.0


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0 or world == null:
		return
	_timer = 0.2
	var center: Vector2i = world.dungeon.to_cell(world.player.global_position)
	for x: int in range(-6, 7):
		for y: int in range(-6, 7):
			var cell: Vector2i = center + Vector2i(x, y)
			if world.dungeon.floor_cells.has(cell):
				_seen[cell] = true
	queue_redraw()


func _draw() -> void:
	if world == null:
		return
	var side: float = DungeonGenerator.SIZE * PIXEL
	draw_rect(Rect2(Vector2.ZERO, Vector2(side, side)), Color(0, 0, 0, 0.4))
	for cell: Vector2i in _seen.keys():
		draw_rect(Rect2(Vector2(cell) * PIXEL, Vector2(PIXEL, PIXEL)), Color(0.6, 0.55, 0.5, 0.8))
	_dot(world.player.global_position, Color.GREEN)
	if world.boss.active and _seen.has(world.dungeon.to_cell(world.boss.global_position)):
		_dot(world.boss.global_position, Color.MAGENTA)
	if world.portal.visible:
		_dot(world.portal.global_position, Color.CYAN)


func _dot(at: Vector3, color: Color) -> void:
	draw_circle(Vector2(at.x, at.z) / DungeonGenerator.CELL * PIXEL, 4.0, color)
