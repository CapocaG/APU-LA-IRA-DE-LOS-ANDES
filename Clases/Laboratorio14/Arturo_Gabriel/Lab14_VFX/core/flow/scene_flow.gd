extends Node

const LEVELS := {
	&"network": "res://multiplayer/network_menu.tscn",
	&"menu": "res://scenes/campaign/menu.tscn",
	&"vfx": "res://scenes/levels/vfx_lab.tscn",
	&"ai": "res://scenes/levels/ai_lab.tscn",
}

var active_level: StringName
var changing := false
var curtain: ColorRect

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	curtain = ColorRect.new()
	curtain.color = Color("#0b1322")
	curtain.modulate.a = 0.0
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().scene_changed.connect(_publish_level)
	_publish_level.call_deferred()

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if changing:
		get_viewport().set_input_as_handled()
		return
	if active_level not in [&"vfx", &"ai"]:
		return
	var key: Key = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	match key:
		KEY_F1:
			get_viewport().set_input_as_handled()
			go_to(&"vfx")
		KEY_F2:
			get_viewport().set_input_as_handled()
			go_to(&"ai")

func go_to(level_id: StringName) -> bool:
	var path := _path_for(level_id)
	if changing or level_id == active_level or path.is_empty():
		return false
	changing = true
	curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	await _fade(1.0)
	var result := get_tree().change_scene_to_file(path)
	if result == OK:
		await get_tree().scene_changed
	else:
		push_error("Cannot open level %s (error %d)" % [level_id, result])
	await _fade(0.0)
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	changing = false
	return result == OK

func _fade(alpha: float) -> void:
	var animation := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	animation.tween_property(curtain, "modulate:a", alpha, 0.18)
	await animation.finished

func _publish_level() -> void:
	var scene := get_tree().current_scene
	var level: StringName = &""
	if scene:
		var ids := LEVELS.keys() + LevelCatalog.LEVELS.keys()
		for id: StringName in ids:
			if _path_for(id) == scene.scene_file_path:
				level = id
				break
	if level != active_level:
		active_level = level
		EventBus.active_level_changed.emit(level)

func _path_for(id: StringName) -> String:
	var data := LevelCatalog.find(id)
	return data.scene_path if data else LEVELS.get(id, "")
