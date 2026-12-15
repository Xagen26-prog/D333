class_name HUD
extends CanvasLayer
## Полосы здоровья и ресурсов, золото, сообщения, здоровье босса, миникарта.

var world: World

var _hp: ProgressBar
var _resource: ProgressBar
var _discipline: ProgressBar
var _boss: ProgressBar
var _boss_label: Label
var _info: Label
var _toast: Label
var _toast_left: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_hp = _bar(Vector2(24, 20), Vector2(340, 34), Color("c0282d"))
	var resource_colors: Dictionary = {"fury": Color("d8641e"), "mana": Color("2f6fe0"), "hatred": Color("9a2fc0")}
	_resource = _bar(Vector2(24, 60), Vector2(340, 24), resource_colors[world.player.data.resource_kind])
	_discipline = _bar(Vector2(24, 88), Vector2(340, 16), Color("2fb0a0"))
	_discipline.visible = world.player.data.discipline_max > 0.0
	_info = _label(Vector2(24, 112), 22)
	_toast = _label(Vector2(24, 180), 28)
	_boss = _bar(Vector2.ZERO, Vector2(420, 20), Color("8a2ac0"))
	_boss_label = _label(Vector2.ZERO, 22)
	var map := Minimap.new()
	map.world = world
	map.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	map.position = Vector2(get_viewport().get_visible_rect().size.x - DungeonGenerator.SIZE * Minimap.PIXEL - 16, 16)
	add_child(map)
	EventBus.toast.connect(_on_toast)


func _process(delta: float) -> void:
	var player: Player = world.player
	_set_bar(_hp, player.hp, player.max_hp())
	_set_bar(_resource, player.resource, player.data.resource_max)
	_set_bar(_discipline, player.discipline, maxf(player.data.discipline_max, 1.0))
	_info.text = "%s\n%s" % [tr("LEVEL") % [GameManager.level, GameManager.depth], tr("GOLD") % GameManager.gold]
	_toast_left -= delta
	_toast.visible = _toast_left > 0.0
	var width: float = get_viewport().get_visible_rect().size.x
	var fighting: bool = world.boss.active and world.boss.aggro
	_boss.visible = fighting
	_boss_label.visible = fighting
	_boss.position = Vector2(width * 0.5 - 210, 130)
	_boss_label.position = Vector2(width * 0.5 - 210, 102)
	_boss_label.text = tr("BOSS")
	_set_bar(_boss, world.boss.hp, world.boss.max_hp)


func _bar(at: Vector2, size: Vector2, color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.position = at
	bar.size = size
	bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0, 0, 0, 0.65)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", back)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	return bar


func _label(at: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.position = at
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	add_child(label)
	return label


func _set_bar(bar: ProgressBar, value: float, maximum: float) -> void:
	bar.max_value = maximum
	bar.value = value


func _on_toast(text: String) -> void:
	_toast.text = text
	_toast_left = 2.5
