extends Label

func _ready() -> void:
	EventBus.active_level_changed.connect(_on_level_changed)
	_on_level_changed(SceneFlow.active_level)

func _on_level_changed(level: StringName) -> void:
	var current := "VFX" if level == &"vfx" else "IA" if level == &"ai" else ""
	text = "F1  Arena VFX    /    F2  Arena IA"
	if not current.is_empty():
		text += "\nEscena activa · " + current
