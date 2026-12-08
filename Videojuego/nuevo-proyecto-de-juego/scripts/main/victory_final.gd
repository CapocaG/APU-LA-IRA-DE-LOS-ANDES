extends Control

const MENU_PATH := "res://scenes/main/gestor_escena.tscn"

func _return_to_menu() -> void:
	if LanSession.active:
		LanSession.close_session()
	get_tree().change_scene_to_file(MENU_PATH)
