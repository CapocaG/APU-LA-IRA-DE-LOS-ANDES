extends Node

signal progress_changed

var level_id: StringName = &"level_01"
var checkpoint_id: StringName
var score := 0
var collected: Dictionary = {}
var completed := false
var inventory := InventoryComponent.new()

func _ready() -> void:
	add_child(inventory)

func new_run() -> void:
	apply({
		"level_id": String(LevelCatalog.FIRST), "checkpoint_id": "",
		"score": 0, "collected_items": [], "completed": false,
	})

func apply(data: Dictionary) -> void:
	level_id = StringName(data.level_id)
	checkpoint_id = StringName(data.checkpoint_id)
	score = int(data.score)
	completed = data.completed
	collected.clear()
	for item: String in data.collected_items:
		collected[item] = true
	inventory.restore(data.get("inventory", []))
	progress_changed.emit()

func enter_level(id: StringName) -> void:
	level_id = id
	checkpoint_id = &""
	progress_changed.emit()

func set_checkpoint(id: StringName) -> void:
	checkpoint_id = id
	progress_changed.emit()

func collect(id: String, points: int) -> bool:
	if collected.has(id):
		return false
	collected[id] = true
	score += maxi(0, points)
	progress_changed.emit()
	return true

func award_points(points: int) -> void:
	score += maxi(points, 0)
	progress_changed.emit()

func snapshot() -> Dictionary:
	return {
		"level_id": String(level_id), "checkpoint_id": String(checkpoint_id),
		"score": score, "collected_items": collected.keys(), "completed": completed,
		"inventory": inventory.export_slots(),
	}
