class_name InventoryScreen
extends CanvasLayer
## Экипировка, сетка 8x5 и карточка предмета со сравнением.

signal closed

var _equipment: GridContainer
var _bag: GridContainer
var _details: RichTextLabel
var _actions: VBoxContainer
var _selected: ItemData
var _selected_slot: String = ""   # пусто — предмет из сумки


func _ready() -> void:
	layer = 5
	var back := ColorRect.new()
	back.color = Color(0.05, 0.04, 0.06, 0.94)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	center.add_child(row)
	_equipment = _grid(row, 3)
	_bag = _grid(row, GameManager.INVENTORY_SIZE / 5)
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(280, 500)
	row.add_child(side)
	_details = RichTextLabel.new()
	_details.bbcode_enabled = true
	_details.custom_minimum_size = Vector2(280, 320)
	_details.add_theme_font_size_override("normal_font_size", 20)
	side.add_child(_details)
	_actions = VBoxContainer.new()
	side.add_child(_actions)
	refresh()


func _grid(parent: Control, columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(grid)
	return grid


func refresh() -> void:
	_clear(_equipment)
	_clear(_bag)
	_clear(_actions)
	for slot: String in GameManager.EQUIP_SLOTS:
		var worn: ItemData = GameManager.equipment.get(slot)
		var button: Button = _cell(_equipment, Vector2(96, 72), tr("S_" + slot.to_upper()), worn)
		button.disabled = worn == null
		if worn != null:
			button.pressed.connect(_select.bind(worn, slot))
	for i: int in GameManager.INVENTORY_SIZE:
		var item: ItemData = GameManager.inventory[i] if i < GameManager.inventory.size() else null
		var cell: Button = _cell(_bag, Vector2(74, 74), tr(item.name) if item else "", item)
		cell.disabled = item == null
		if item != null:
			cell.pressed.connect(_select.bind(item, ""))
	_details.text = "%s\n\n%s" % [tr("INVENTORY"), tr("GOLD") % GameManager.gold]
	if _selected != null:
		_show_details()
	_button(tr("CLOSE"), func() -> void: closed.emit())


func _clear(node: Node) -> void:
	for child: Node in node.get_children():
		node.remove_child(child)
		child.queue_free()


func _cell(parent: Control, min_size: Vector2, text: String, item: ItemData) -> Button:
	var button := Button.new()
	button.custom_minimum_size = min_size
	button.text = text
	button.clip_text = true
	button.add_theme_font_size_override("font_size", 14)
	if item != null:
		button.add_theme_color_override("font_color", item.color())
		var style := StyleBoxFlat.new()
		style.bg_color = Color(item.color(), 0.18)
		style.border_color = item.color()
		style.set_border_width_all(2)
		button.add_theme_stylebox_override("normal", style)
	parent.add_child(button)
	return button


func _button(text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(280, 56)
	button.pressed.connect(action)
	_actions.add_child(button)


func _select(item: ItemData, slot: String) -> void:
	_selected = item
	_selected_slot = slot
	refresh()


func _show_details() -> void:
	var item: ItemData = _selected
	var lines: PackedStringArray = [
		"[color=#%s]%s\n%s[/color] (%d)\n" % [item.color().to_html(false), tr(item.name), tr(ItemData.RARITY_KEYS[item.rarity]), item.item_level],
	]
	var other: ItemData = null
	if _selected_slot == "":
		other = GameManager.equipment.get(GameManager.target_slot(item))
	for stat: String in LootSystem.AFFIXES.keys():
		var mine: float = item.total(stat)
		var theirs: float = other.total(stat) if other else 0.0
		if mine == 0.0 and theirs == 0.0:
			continue
		var line: String = "%s: %d" % [tr(stat), int(mine)]
		if _selected_slot == "" and mine != theirs:
			var better: bool = mine > theirs
			line += " [color=%s]%s%d[/color]" % ["#60e060" if better else "#ff6060", "↑" if better else "↓", int(absf(mine - theirs))]
		lines.append(line)
	_details.text = "\n".join(lines)
	_clear(_actions)
	if _selected_slot == "":
		_button(tr("EQUIP"), func() -> void: _act(func() -> void: GameManager.equip(item)))
		_button("%s (%d)" % [tr("SELL"), item.price()], func() -> void: _act(func() -> void: GameManager.sell(item)))
	else:
		var slot: String = _selected_slot
		_button(tr("UNEQUIP"), func() -> void: _act(func() -> void: GameManager.unequip(slot)))


func _act(action: Callable) -> void:
	action.call()
	_selected = null
	GameManager.save_progress()
	# Отложенно: нельзя удалять кнопку из её же обработчика нажатия
	refresh.call_deferred()
