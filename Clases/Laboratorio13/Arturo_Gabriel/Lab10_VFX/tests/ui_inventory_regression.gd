extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, name: String) -> void:
	print("PASS " if ok else "FAIL ", name)
	if not ok:
		failures += 1

func key(code: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	var release := e.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)
	await process_frame

func joy(code: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = code
	e.pressed = true
	Input.parse_input_event(e)
	var release := e.duplicate() as InputEventJoypadButton
	release.pressed = false
	Input.parse_input_event(release)
	await process_frame

func run() -> void:
	if not "lab13-test-" in ProjectSettings.globalize_path("user://"):
		push_error("Use a separate lab13-test- directory for APPDATA")
		quit(2)
		return
	var state := root.get_node("GameState")
	var saves := root.get_node("SaveManager")
	var flow := root.get_node("SceneFlow")
	change_scene_to_file("res://scenes/campaign/level_01.tscn")
	await scene_changed
	await process_frame
	var ui := current_scene.get_node("HUD")
	var player := current_scene.get_node("Player") as CombatPlayer
	var inv: InventoryComponent = state.inventory
	if "--reopen" in OS.get_cmdline_user_args():
		var loaded: Dictionary = saves.read_progress()
		check(loaded.get("save_version") == 2, "version two save reopened from another process")
		state.apply(loaded)
		check(inv.total() == 8 and inv.slots[0].quantity == 4 and inv.slots[1].quantity == 3, "slots and quantities persisted")
		check(saves.delete_save(), "test profile cleaned")
		quit(1 if failures else 0)
		return

	for dimension in [Vector2i(1280,720), Vector2i(1024,768), Vector2i(1600,900)]:
		root.size = dimension
		await process_frame
		await key(KEY_I)
		await process_frame
		var panel: Control = ui.get_node("Root/InventoryOverlay/SafeArea/Center/Panel")
		var panel_rect := panel.get_global_rect()
		check(ui.item_panel.visible and root.get_visible_rect().grow(1).encloses(panel_rect), "inventory visible at %s" % dimension)
		await key(KEY_I)
	await key(KEY_I)
	check(ui.inventory_slots.size() == 20 and ui.hot_slots.size() == 5 and inv.total() == 0, "20 empty slots and five quick slots")
	check(root.gui_get_focus_owner() == ui.inventory_slots[0], "inventory grants initial focus")
	await key(KEY_I)
	await key(KEY_ESCAPE)
	check(paused and ui.pause_panel.visible and root.gui_get_focus_owner().name == &"Resume", "escape pauses and focuses Resume")
	var before := player.global_position
	Input.action_press("move_right")
	for i in 7:
		await process_frame
	Input.action_release("move_right")
	check(before == player.global_position, "paused world stops movement")
	await key(KEY_DOWN)
	check(root.gui_get_focus_owner().name == &"MainMenu", "keyboard moves focus to main menu")
	await key(KEY_UP)
	await key(KEY_ENTER)
	check(not paused and not ui.pause_panel.visible, "keyboard resumes")
	await joy(JOY_BUTTON_START)
	check(paused and ui.pause_panel.visible, "controller Start pauses")
	await joy(JOY_BUTTON_DPAD_DOWN)
	check(root.gui_get_focus_owner().name == &"MainMenu", "controller D-pad moves focus")
	await joy(JOY_BUTTON_START)
	check(not paused, "controller Start resumes")
	player.health.take_damage(42.0)
	check(ui.get_node("%Health").value == 58, "HUD receives health changes")
	state.award_points(100)
	check(ui.get_node("%Score").text.ends_with("100"), "HUD receives score changes")
	check(inv.add_item("potion_small", 8) and inv.slots[0].quantity == 5 and inv.slots[1].quantity == 3, "partial stacks split at five")
	check(inv.add_item("coin_bundle", 1), "add updates inventory")
	var click := InputEventMouseButton.new()
	click.position = ui.hot_slots[2].get_global_rect().get_center()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	var motion := InputEventMouseMotion.new()
	motion.position = click.position
	root.push_input(motion, true)
	root.push_input(click, true)
	var up := click.duplicate() as InputEventMouseButton
	up.pressed = false
	root.push_input(up, true)
	await process_frame
	check(ui.hot_index == 2, "decorative HUD allows clicking quick slots")
	await key(KEY_2)
	check(ui.hot_index == 1, "number key selects hotbar")
	await key(KEY_1)
	await key(KEY_E)
	check(player.health.current_health == 93 and inv.slots[0].quantity == 4, "quick use heals and consumes")
	await key(KEY_I)
	ui.filter.select(3)
	ui.filter.item_selected.emit(3)
	check(ui.inventory_slots[2].visible and not ui.inventory_slots[0].visible, "category filter shows only selected category")
	await key(KEY_I)
	check(saves.save_game(), "current inventory saved")
	var file := FileAccess.open("user://savegame.json", FileAccess.READ)
	var version_two := file.get_as_text()
	file.close()
	file = FileAccess.open("user://savegame.json", FileAccess.WRITE)
	file.store_string('{"save_version":1,"level_id":"level_01","checkpoint_id":"cp_01","score":45,"collected_items":[]}')
	file.close()
	var migrated: Dictionary = saves.read_progress()
	check(migrated.get("save_version") == 2 and migrated.get("inventory", [1]).is_empty(), "v1 migrates to empty inventory")
	inv.restore([{"item_id": "missing_item", "quantity": 1}])
	check(inv.slots[0].is_empty(), "unknown item ignored without UI failure")
	check(inv.add_item("key_blue", 20) and not inv.add_item("potion_small", 1) and inv.total() == 20, "full inventory refuses additions without partial writes")
	file = FileAccess.open("user://savegame.json", FileAccess.WRITE)
	file.store_string(version_two)
	file.close()
	await key(KEY_ESCAPE)
	ui.get_node("%MainMenu").pressed.emit()
	for i in 80:
		await process_frame
		if flow.active_level == &"menu" and not flow.changing:
			break
	check(flow.active_level == &"menu" and not paused, "pause can return to main menu")
	quit(1 if failures else 0)
