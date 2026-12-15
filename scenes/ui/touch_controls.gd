class_name TouchControls
extends Control
## Мультитач: две плавающие палочки и кнопки. Всё эмулирует действия InputMap.

const STICK_RADIUS: float = 90.0
const EDGE: float = 40.0

var player: Player

# действие -> [смещение от правого нижнего угла, радиус, ключ подписи]
const BUTTONS: Dictionary = {
	"skill_1": [Vector2(-90, -90), 56.0, ""], "skill_2": [Vector2(-218, -76), 52.0, ""],
	"skill_3": [Vector2(-180, -188), 52.0, ""], "skill_4": [Vector2(-70, -218), 52.0, ""],
	"dodge": [Vector2(-340, -68), 48.0, "DODGE"], "potion": [Vector2(-70, -340), 44.0, "POTION"],
}

var _fingers: Dictionary = {}   # индекс -> {role, origin, pos, time}
var _tap_left: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_EXIT_TREE:
		_release_all()


func _scale() -> float:
	return 1.2 if GameManager.settings["big_controls"] else 1.0


func _button_center(action: String) -> Vector2:
	var offset: Vector2 = BUTTONS[action][0]
	return size + offset * _scale()


func _bag_center() -> Vector2:
	return Vector2(size.x - 270.0, 48.0)


func _pause_center() -> Vector2:
	return Vector2(size.x - 360.0, 48.0)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			_begin(touch.index, touch.position)
		else:
			_end(touch.index)
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		_move(drag.index, drag.position)


func _begin(index: int, pos: Vector2) -> void:
	if pos.distance_to(_bag_center()) < 44.0:
		EventBus.inventory_requested.emit()
		return
	if pos.distance_to(_pause_center()) < 44.0:
		EventBus.pause_requested.emit()
		return
	var finger: Dictionary = {"role": "", "origin": pos, "pos": pos, "time": Time.get_ticks_msec()}
	for action: String in BUTTONS.keys():
		if pos.distance_to(_button_center(action)) <= float(BUTTONS[action][1]) * _scale():
			finger["role"] = action
			Input.action_press(action)
			break
	if finger["role"] == "":
		if pos.x > size.x - EDGE:
			finger["role"] = "edge"
		elif pos.x < size.x * 0.5:
			finger["role"] = "move"
		else:
			finger["role"] = "aim"
	_fingers[index] = finger


func _move(index: int, pos: Vector2) -> void:
	if not _fingers.has(index):
		return
	var finger: Dictionary = _fingers[index]
	finger["pos"] = pos
	var delta: Vector2 = pos - (finger["origin"] as Vector2)
	var stick: Vector2 = (delta / STICK_RADIUS).limit_length(1.0)
	match finger["role"]:
		"move":
			_set_axis("move_left", "move_right", stick.x)
			_set_axis("move_up", "move_down", stick.y)
		"aim":
			_set_axis("aim_left", "aim_right", stick.x)
			_set_axis("aim_up", "aim_down", stick.y)
			if stick.length() > 0.35:
				Input.action_press("attack")
		"edge":
			# Свайп от правого края открывает инвентарь
			if delta.x < -110.0:
				_fingers.erase(index)
				EventBus.inventory_requested.emit()


func _end(index: int) -> void:
	if not _fingers.has(index):
		return
	var finger: Dictionary = _fingers[index]
	_fingers.erase(index)
	match finger["role"]:
		"move":
			_release(["move_left", "move_right", "move_up", "move_down"])
		"aim":
			_release(["aim_left", "aim_right", "aim_up", "aim_down", "attack"])
			# Короткий тап — атака по ближайшему врагу
			var short: bool = Time.get_ticks_msec() - int(finger["time"]) < 250
			if short and (finger["pos"] as Vector2).distance_to(finger["origin"]) < 24.0:
				Input.action_press("attack")
				_tap_left = 0.1
		"edge":
			pass
		_:
			Input.action_release(finger["role"])


func _set_axis(negative: String, positive: String, value: float) -> void:
	if value < -0.05:
		Input.action_press(negative, -value)
		Input.action_release(positive)
	elif value > 0.05:
		Input.action_press(positive, value)
		Input.action_release(negative)
	else:
		Input.action_release(negative)
		Input.action_release(positive)


func _release(actions: Array) -> void:
	for action: String in actions:
		Input.action_release(action)


func _release_all() -> void:
	for index: int in _fingers.keys():
		_end(index)
	_release(["attack"])
	_tap_left = 0.0


func _process(delta: float) -> void:
	if _tap_left > 0.0:
		_tap_left -= delta
		if _tap_left <= 0.0:
			Input.action_release("attack")
	queue_redraw()


func _draw() -> void:
	if player == null:
		return
	var font: Font = ThemeDB.fallback_font
	for finger: Dictionary in _fingers.values():
		if finger["role"] == "move" or finger["role"] == "aim":
			var origin: Vector2 = finger["origin"]
			var knob: Vector2 = origin + ((finger["pos"] as Vector2) - origin).limit_length(STICK_RADIUS)
			draw_circle(origin, STICK_RADIUS, Color(1, 1, 1, 0.08))
			draw_circle(knob, 36.0, Color(1, 1, 1, 0.3))
	for action: String in BUTTONS.keys():
		var center: Vector2 = _button_center(action)
		var r: float = float(BUTTONS[action][1]) * _scale()
		var label: String = BUTTONS[action][2]
		var cooldown: float = 0.0
		var usable: bool = true
		if action.begins_with("skill_"):
			var i: int = int(action.substr(6))
			var ability: AbilityData = player.data.abilities[i]
			label = ability.name
			cooldown = player.abilities.cooldowns[i]
			usable = (player.discipline if ability.uses_discipline else player.resource) >= ability.cost
		elif action == "dodge":
			cooldown = player.dodge_timer
		else:
			cooldown = player.potion_timer
			usable = GameManager.potions > 0
		var ready: bool = usable and cooldown <= 0.0
		draw_circle(center, r, Color(0.45, 0.2, 0.12, 0.75) if ready else Color(0.15, 0.15, 0.17, 0.75))
		draw_arc(center, r, 0.0, TAU, 40, Color(0.9, 0.7, 0.35, 0.9), 3.0)
		var text: String = tr(label)
		if action == "potion":
			text += " %d" % GameManager.potions
		if cooldown > 0.0:
			text = "%.1f" % cooldown
		draw_string(font, center + Vector2(-r, 7), text, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 18)
	for data: Array in [[_bag_center(), "BAG"], [_pause_center(), "II"]]:
		var at: Vector2 = data[0]
		draw_circle(at, 40.0, Color(0.1, 0.1, 0.12, 0.8))
		draw_string(font, at + Vector2(-40, 6), tr(data[1]), HORIZONTAL_ALIGNMENT_CENTER, 80.0, 18)
