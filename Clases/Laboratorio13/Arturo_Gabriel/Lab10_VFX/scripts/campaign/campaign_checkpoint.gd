class_name CampaignCheckpoint
extends Area2D

signal activated(id: StringName)

@export var checkpoint_id: StringName
@onready var spawn: Marker2D = $Spawn

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body is CombatPlayer and body.health.current_health > 0.0:
		activated.emit(checkpoint_id)

func show_active(active: bool) -> void:
	$Flag.color = Color("#70e4b3") if active else Color("#7c96b6")
