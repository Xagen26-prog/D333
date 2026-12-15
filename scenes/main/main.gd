extends Node
## Точка входа: переключает меню, уровень, инвентарь и паузу.

var _menu: Menu
var _world: World
var _hud: HUD
var _controls_layer: CanvasLayer
var _controls: TouchControls
var _inventory: InventoryScreen


func _ready() -> void:
	_menu = Menu.new()
	add_child(_menu)
	_menu.new_hero.connect(_on_new_hero)
	_menu.continue_game.connect(_start_game)
	_menu.resume.connect(_on_resume)
	_menu.to_menu.connect(_on_to_menu)
	_menu.revive.connect(_on_revive)
	EventBus.pause_requested.connect(_on_pause_requested)
	EventBus.inventory_requested.connect(_toggle_inventory)
	EventBus.player_died.connect(_on_player_died)
	EventBus.portal_entered.connect(_on_portal)
	get_tree().set_auto_accept_quit(true)
	get_tree().set_quit_on_go_back(false)
	_menu.show_main()
	if OS.get_cmdline_user_args().has("--smoke"):
		_smoke_test.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"inventory"):
		_toggle_inventory()
	elif event.is_action_pressed(&"ui_cancel"):
		_back()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()


## Кнопка «Назад» и Esc.
func _back() -> void:
	if _inventory != null:
		_toggle_inventory()
	elif _world != null:
		if get_tree().paused:
			_on_resume()
		else:
			_on_pause_requested()


func _on_new_hero(class_id: String) -> void:
	GameManager.new_hero(class_id)
	_start_game()


func _start_game() -> void:
	_stop_game()
	_world = World.new()
	add_child(_world)
	_hud = HUD.new()
	_hud.world = _world
	add_child(_hud)
	_controls_layer = CanvasLayer.new()
	_controls_layer.layer = 2
	add_child(_controls_layer)
	_controls = TouchControls.new()
	_controls.player = _world.player
	_controls_layer.add_child(_controls)
	_menu.close()
	GameManager.set_paused(false)
	AudioManager.start_music()
	EventBus.toast.emit(tr("DEEPER") % GameManager.depth)


func _stop_game() -> void:
	for node: Node in [_inventory, _controls_layer, _hud, _world]:
		if node != null:
			remove_child(node)
			node.queue_free()
	_inventory = null
	_controls_layer = null
	_controls = null
	_hud = null
	_world = null


func _on_pause_requested() -> void:
	if _world == null or _inventory != null or _world.player.dead:
		return
	GameManager.set_paused(true)
	_menu.show_pause()


func _on_resume() -> void:
	if _world.player.dead:
		return
	_menu.close()
	GameManager.set_paused(false)


func _on_to_menu() -> void:
	GameManager.save_progress()
	_stop_game()
	GameManager.set_paused(false)
	_menu.show_main()


func _on_player_died() -> void:
	GameManager.set_paused(true)
	_menu.show_death()


func _on_revive() -> void:
	_world.player.revive()
	_menu.close()
	GameManager.set_paused(false)


func _on_portal() -> void:
	GameManager.depth += 1
	GameManager.save_progress()
	# Отложенно: сигнал пришёл из физического шага старого уровня
	_start_game.call_deferred()


func _toggle_inventory() -> void:
	if _inventory != null:
		remove_child(_inventory)
		_inventory.queue_free()
		_inventory = null
		GameManager.set_paused(false)
	elif _world != null and not get_tree().paused:
		GameManager.set_paused(true)
		_inventory = InventoryScreen.new()
		_inventory.closed.connect(_toggle_inventory, CONNECT_DEFERRED)
		add_child(_inventory)


## Автотест для CI: каждым классом применяет все скиллы и убивает босса.
func _smoke_test() -> void:
	for id: String in ["barbarian", "wizard", "hunter"]:
		_on_new_hero(id)
		await get_tree().create_timer(0.5).timeout
		var player: Player = _world.player
		for i: int in 6:
			_world.enemies[i].global_position = player.global_position + Vector3(2.0, 0, i - 3)
		for i: int in 5:
			player.resource = player.data.resource_max
			player.abilities.use(i, Vector3.ZERO)
			await get_tree().create_timer(1.2).timeout
		if player.dead:
			_on_revive()
		for i: int in 8:
			GameManager.add_item(LootSystem.generate(3, 50.0, 1))
		_toggle_inventory()
		_inventory._select(GameManager.inventory[0], "")
		await get_tree().create_timer(0.2).timeout
		GameManager.equip(GameManager.inventory[0])
		_toggle_inventory()
		_world.boss.take_damage(999999.0, &"physical", Vector3.ZERO, false)
		await get_tree().create_timer(1.0).timeout
		GameManager.save_progress()
	_on_portal()
	await get_tree().create_timer(1.0).timeout
	print("SMOKE_OK")
	get_tree().quit()
