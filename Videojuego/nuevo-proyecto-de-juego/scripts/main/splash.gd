extends Control

const MENU_SCENE := "res://scenes/main/gestor_escena.tscn"

@onready var logo: TextureRect = $Logo

var leaving := false

func _ready() -> void:
	var intro := create_tween().set_trans(Tween.TRANS_SINE)
	intro.tween_property(logo, "modulate:a", 1.0, 0.55)
	intro.parallel().tween_property(logo, "scale", Vector2.ONE, 0.55).set_ease(Tween.EASE_OUT)
	intro.tween_interval(1.05)
	intro.tween_property(logo, "modulate:a", 0.0, 0.40)
	intro.tween_callback(_open_menu)

func _input(event: InputEvent) -> void:
	var clicked: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	var tapped: bool = event is InputEventScreenTouch and event.pressed
	if clicked or tapped or event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_open_menu()

func _open_menu() -> void:
	if leaving:
		return
	leaving = true
	get_tree().change_scene_to_file(MENU_SCENE)
