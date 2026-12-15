class_name Menu
extends CanvasLayer
## Главное меню, выбор класса, настройки, пауза, экран смерти.

signal new_hero(class_id: String)
signal continue_game
signal resume
signal to_menu
signal revive

var _box: VBoxContainer
var _back: ColorRect


func _ready() -> void:
	layer = 10
	_back = ColorRect.new()
	_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_back)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	center.add_child(_box)


func show_main() -> void:
	_begin("TITLE", 1.0)
	if GameManager.has_hero():
		_button("CONTINUE", func() -> void: continue_game.emit())
	_button("NEW_HERO", show_classes)
	_button("SETTINGS", show_settings.bind(show_main))


func show_classes() -> void:
	_begin("NEW_HERO", 1.0)
	for id: String in ["barbarian", "wizard", "hunter"]:
		_button("C_" + id.to_upper(), func() -> void: new_hero.emit(id))
	_button("BACK", show_main)


func show_pause() -> void:
	_begin("PAUSE", 0.7)
	_button("RESUME", func() -> void: resume.emit())
	_button("SETTINGS", show_settings.bind(show_pause))
	_button("MAIN_MENU", func() -> void: to_menu.emit())


func show_death() -> void:
	_begin("DIED", 0.7)
	_button("RESPAWN", func() -> void: revive.emit())
	_button("MAIN_MENU", func() -> void: to_menu.emit())


func show_settings(previous: Callable) -> void:
	_begin("SETTINGS", 1.0 if previous == show_main else 0.9)
	for entry: Array in [["SHADOWS", "shadows"], ["LOW_QUALITY", "low_quality"], ["BIG_CONTROLS", "big_controls"]]:
		var key: String = entry[1]
		var state: String = tr("ON") if GameManager.settings[key] else tr("OFF")
		_button_text("%s: %s" % [tr(entry[0]), state], func() -> void: _change(key, not GameManager.settings[key], previous))
	for entry: Array in [["MUSIC", "music_volume"], ["SOUND", "sfx_volume"]]:
		var key: String = entry[1]
		var value: float = GameManager.settings[key]
		# Нажатие переключает громкость по кругу с шагом 20%
		var next: float = 0.0 if value > 0.95 else minf(value + 0.2, 1.0)
		_button_text("%s: %d%%" % [tr(entry[0]), roundi(value * 100.0)], func() -> void: _change(key, next, previous))
	var other: String = "en" if GameManager.settings["language"] == "ru" else "ru"
	_button("LANGUAGE", func() -> void: _change("language", other, previous))
	_button("BACK", previous)


func close() -> void:
	visible = false


func _change(key: String, value: Variant, previous: Callable) -> void:
	GameManager.settings[key] = value
	GameManager.save_settings()
	show_settings.call_deferred(previous)


func _begin(title: String, opacity: float) -> void:
	visible = true
	_back.color = Color(0.07, 0.05, 0.07, opacity)
	for child: Node in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	var label := Label.new()
	label.text = tr(title)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 46)
	_box.add_child(label)


func _button(key: String, action: Callable) -> void:
	_button_text(tr(key), action)


func _button_text(text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(420, 62)
	button.add_theme_font_size_override("font_size", 26)
	button.pressed.connect(action)
	_box.add_child(button)
