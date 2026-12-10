class_name CampaignCollectible
extends Area2D

@export var item_id: String
@export var points := 100

func _ready() -> void:
	if GameState.collected.has(item_id):
		hide()
		queue_free()
		return
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body is CombatPlayer and body.health.current_health > 0.0:
		if GameState.collect(item_id, points):
			hide()
			queue_free()
