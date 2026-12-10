class_name CampaignCollectible
extends Area2D

@export var item_id: String
@export var points := 100
@export var inventory_item: String

var claimed := false

func _ready() -> void:
	if GameState.collected.has(item_id):
		hide()
		queue_free()
		return
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if claimed or not body is CombatPlayer or body.health.current_health <= 0.0:
		return
	if GameState.collected.has(item_id):
		return
	if not inventory_item.is_empty() and not GameState.inventory.add_item(inventory_item, 1):
		EventBus.campaign_notice.emit("Inventario lleno.")
		return
	claimed = GameState.collect(item_id, points)
	if claimed:
		if not inventory_item.is_empty():
			EventBus.campaign_notice.emit("Recogiste: " + ItemCatalog.find(inventory_item).title)
		hide()
		queue_free()
