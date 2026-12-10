class_name InventoryUse
extends Node

signal notice(message: String)

var inventory: InventoryComponent
var health: HealthComponent

func use(index: int) -> void:
	if index < 0 or index >= inventory.slots.size():
		return
	var slot := inventory.slots[index]
	if slot.is_empty():
		notice.emit("La ranura está vacía.")
		return
	var data := ItemCatalog.find(slot.item_id)
	if not data:
		return
	match data.item_id:
		"potion_small":
			if health.current_health <= 0 or health.current_health >= health.max_health:
				notice.emit("La poción requiere vida faltante.")
				return
			inventory.consume_at(index)
			health.heal(data.value)
		"coin_bundle":
			inventory.consume_at(index)
			GameState.award_points(data.value)
		_:
			notice.emit("La llave es un objeto de colección.")
			return
	notice.emit("%s utilizado." % data.title)
