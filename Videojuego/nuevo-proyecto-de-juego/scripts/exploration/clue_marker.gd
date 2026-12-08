extends Area2D

@export var clue_id: String = ""
@export_multiline var clue_text: String = ""
@export var prompt_text: String = "E · Examinar"
@export var icon_texture: Texture2D
@export_range(16.0, 80.0) var icon_size_px: float = 44.0
@export var clue_group: String = ""
@export_range(0, 10) var group_target: int = 0
@export_multiline var group_complete_text: String = ""

@onready var icon: Sprite2D = $Icon
@onready var prompt: Label = $Prompt
@onready var message: Label = $Message

var nearby_player: CharacterBody2D
var discovered: bool = false

func _ready() -> void:
	if not clue_group.is_empty():
		add_to_group(clue_group)
	icon.texture = icon_texture
	if icon_texture != null:
		var side: float = maxf(icon_texture.get_width(), icon_texture.get_height())
		icon.scale = Vector2.ONE * (icon_size_px / side)
	prompt.text = prompt_text
	prompt.hide()
	message.hide()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(nearby_player) or not event.is_action_pressed(&"interact"):
		return
	if event is InputEventKey and event.echo:
		return
	if nearby_player.get("dialogue_active") == true or nearby_player.get("inventory_active") == true:
		return
	if nearby_player.has_method("is_dead") and nearby_player.call("is_dead") == true:
		return
	if not discovered:
		discovered = true
		icon.modulate = Color(0.72, 0.94, 1.0, 1.0)
	var result: String = clue_text
	if group_target > 0 and _discovered_in_group() >= group_target:
		result = group_complete_text
	message.text = result
	message.show()
	get_viewport().set_input_as_handled()

func _discovered_in_group() -> int:
	var count: int = 0
	for marker in get_tree().get_nodes_in_group(clue_group):
		if marker.get("discovered") == true:
			count += 1
	return count

func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D and body.is_in_group("player"):
		nearby_player = body
		prompt.show()

func _on_body_exited(body: Node2D) -> void:
	if body == nearby_player:
		nearby_player = null
		prompt.hide()
		message.hide()
