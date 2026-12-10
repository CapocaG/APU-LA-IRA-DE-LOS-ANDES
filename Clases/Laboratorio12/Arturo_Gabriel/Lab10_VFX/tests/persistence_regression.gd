extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, description: String) -> void:
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		failures += 1

func wait_for(predicate: Callable, frames: int = 100) -> bool:
	for i in range(frames):
		await physics_frame
		if predicate.call():
			return true
	return false

func warp_to(node: Node2D) -> void:
	var player := current_scene.get_node("Player") as CombatPlayer
	player.respawn_at(node.global_position)
	for i in range(5):
		await physics_frame

func write_json(value: Variant) -> void:
	var file := FileAccess.open("user://savegame.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(value) if not value is String else value)
	file.close()

func run() -> void:
	if not "lab12-test-" in ProjectSettings.globalize_path("user://"):
		push_error("Use a dedicated lab12-test- APPDATA directory.")
		quit(2)
		return
	change_scene_to_file("res://scenes/campaign/menu.tscn")
	await scene_changed
	await physics_frame
	var saves := root.get_node("SaveManager")
	var state := root.get_node("GameState")
	var flow := root.get_node("SceneFlow")
	var args := OS.get_cmdline_user_args()
	if "--prepare" in args:
		check(current_scene.get_node("Continue").disabled and saves.read_progress().is_empty(), "P01 missing save")
		current_scene.get_node("NewGame").pressed.emit()
		check(await wait_for(func(): return flow.active_level == &"level_01" and not flow.changing), "new game opens level 01")
		await warp_to(current_scene.get_node("Collectibles/Gem1"))
		check(state.score == 100 and not current_scene.has_node("Collectibles/Gem1"), "collectible adds points")
		await warp_to(current_scene.get_node("Checkpoints/Checkpoint1"))
		check(saves.read_progress().get("checkpoint_id") == "cp_01", "checkpoint triggers autosave")
		await warp_to(current_scene.get_node("Checkpoints/Checkpoint2"))
		check(saves.read_progress().get("checkpoint_id") == "cp_02", "next checkpoint overwrites primary")
		var player := current_scene.get_node("Player") as CombatPlayer
		player.global_position.y = 900
		check(await wait_for(func(): return absf(player.global_position.x - 795.0) < 1.0 and player.global_position.y < 550.0), "fall respawn uses checkpoint")
	elif "--resume-one" in args:
		current_scene.get_node("Continue").pressed.emit()
		check(await wait_for(func(): return flow.active_level == &"level_01" and not flow.changing), "P02 reopen level 01")
		check(state.checkpoint_id == &"cp_02" and absf(current_scene.get_node("Player").global_position.x - 795.0) < 1.0, "P02 loads cp_02 spawn")
		check(state.score == 100 and not current_scene.has_node("Collectibles/Gem1"), "collectible stays removed after reopening")
		await warp_to(current_scene.get_node("Exit"))
		check(await wait_for(func(): return flow.active_level == &"level_02" and not flow.changing), "exit opens level 02")
		check(saves.read_progress().get("level_id") == "level_02", "transition autosaves the next level")
	elif "--resume-two" in args:
		current_scene.get_node("Continue").pressed.emit()
		check(await wait_for(func(): return flow.active_level == &"level_02" and not flow.changing), "P03 reopen level 02")
		await warp_to(current_scene.get_node("Exit"))
		check(await wait_for(func(): return flow.active_level == &"level_03" and not flow.changing), "exit opens level 03")
		await warp_to(current_scene.get_node("Exit"))
		check(await wait_for(func(): return flow.active_level == &"menu" and not flow.changing), "third exit returns to menu")
		check(saves.read_progress().get("completed") == true, "completion persists")
		write_json("{bad json")
		check(not saves.read_progress().is_empty(), "invalid primary recovers valid backup")
		check(saves.delete_save(), "delete removes primary and backup")
		write_json("{bad json")
		check(saves.read_progress().is_empty(), "P04 corrupt save safely rejected without backup")
		var invalid := {"save_version": 73, "level_id": "level_02", "checkpoint_id": "", "score": 1, "collected_items": []}
		write_json(invalid)
		check(saves.read_progress().is_empty(), "unsupported version rejected")
		invalid.save_version = 1
		invalid.level_id = "missing_level"
		write_json(invalid)
		check(saves.read_progress().is_empty(), "unknown level rejected")
		invalid.level_id = "level_02"
		invalid.checkpoint_id = "removed_checkpoint"
		invalid.score = -50
		write_json(invalid)
		current_scene.get_node("Continue").pressed.emit()
		check(await wait_for(func(): return flow.active_level == &"level_02" and not flow.changing), "P05 removed checkpoint loads level")
		check(state.checkpoint_id == &"" and absf(current_scene.get_node("Player").global_position.x - 96.0) < 1.0, "P05 default spawn used")
		check(state.score == 0, "P06 negative score normalized")
		check(saves.delete_save() and not saves.has_files(), "all save files removed")
	quit(1 if failures else 0)
