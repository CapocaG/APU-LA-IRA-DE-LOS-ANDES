class_name InventoryComponent
extends Node

signal inventory_changed

const CAPACITY := 20
var slots: Array[Dictionary] = []

func _init() -> void:
	slots.resize(CAPACITY)
	for i in CAPACITY:
		slots[i] = {}

func add_item(item_id: String, quantity: int) -> bool:
	var data := ItemCatalog.find(item_id)
	if not data or quantity <= 0:
		return false
	var free_capacity := 0
	for slot in slots:
		if slot.is_empty():
			free_capacity += data.max_stack
		elif slot.item_id == item_id:
			free_capacity += data.max_stack - int(slot.quantity)
	if quantity > free_capacity:
		return false
	for i in CAPACITY:
		var slot := slots[i]
		if slot.get("item_id") == item_id:
			var added := mini(quantity, data.max_stack - int(slot.quantity))
			slot.quantity += added
			quantity -= added
	for i in CAPACITY:
		if quantity == 0:
			break
		if slots[i].is_empty():
			var added := mini(quantity, data.max_stack)
			slots[i] = {"item_id": item_id, "quantity": added}
			quantity -= added
	inventory_changed.emit()
	return true

func consume_at(index: int) -> bool:
	if index < 0 or index >= CAPACITY or slots[index].is_empty():
		return false
	var slot := slots[index]
	slot.quantity -= 1
	if slot.quantity == 0:
		slots[index] = {}
	inventory_changed.emit()
	return true

func total() -> int:
	var count := 0
	for slot in slots:
		count += int(slot.get("quantity", 0))
	return count

func export_slots() -> Array[Dictionary]:
	return slots.duplicate(true)

func restore(data: Array) -> void:
	for i in CAPACITY:
		slots[i] = {}
		if i >= data.size() or not data[i] is Dictionary:
			continue
		var slot: Dictionary = data[i]
		var id: Variant = slot.get("item_id")
		var quantity: Variant = slot.get("quantity")
		if not id is String or not (quantity is int or quantity is float):
			continue
		var item := ItemCatalog.find(id)
		if item and is_finite(float(quantity)) and float(quantity) >= 1.0 and floorf(float(quantity)) == float(quantity):
			slots[i] = {"item_id": id, "quantity": int(minf(float(quantity), float(item.max_stack)))}
	inventory_changed.emit()
