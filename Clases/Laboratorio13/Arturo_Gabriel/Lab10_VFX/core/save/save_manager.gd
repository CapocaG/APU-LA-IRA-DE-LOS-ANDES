extends Node

signal save_finished(success: bool)

const SAVE_PATH := "user://savegame.json"
const BACKUP_PATH := "user://savegame.json.bak"
const TEMP_PATH := "user://savegame.json.tmp"
const VERSION := 2

func read_progress() -> Dictionary:
	var data := _read(SAVE_PATH)
	return _read(BACKUP_PATH) if data.is_empty() else data

func save_game() -> bool:
	var result := _write()
	save_finished.emit(result)
	return result

func _write() -> bool:
	var data := GameState.snapshot()
	data["save_version"] = VERSION
	var file := FileAccess.open(TEMP_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	var failure := file.get_error()
	file.close()
	if failure != OK or _read(TEMP_PATH).is_empty():
		return false
	if not _read(SAVE_PATH).is_empty():
		if DirAccess.copy_absolute(SAVE_PATH, BACKUP_PATH) != OK:
			return false
	return DirAccess.rename_absolute(TEMP_PATH, SAVE_PATH) == OK

func delete_save() -> bool:
	for path: String in [BACKUP_PATH, TEMP_PATH, SAVE_PATH]:
		if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
			return false
	return true

func has_files() -> bool:
	return FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(BACKUP_PATH)

func _read(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > 65536:
		return {}
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK or not parser.data is Dictionary:
		return {}
	var data: Dictionary = parser.data
	var version: Variant = data.get("save_version")
	var level: Variant = data.get("level_id")
	var checkpoint: Variant = data.get("checkpoint_id")
	var score: Variant = data.get("score")
	var items: Variant = data.get("collected_items")
	var completed: Variant = data.get("completed", false)
	if not _whole_number(version) or int(version) not in [1, VERSION] or not level is String:
		return {}
	if LevelCatalog.find(StringName(level)) == null or not checkpoint is String or checkpoint.length() > 80:
		return {}
	if not _whole_number(score) or not items is Array or items.size() > 1024 or not completed is bool:
		return {}
	var inventory: Variant = [] if int(version) == 1 else data.get("inventory")
	if not inventory is Array or inventory.size() > InventoryComponent.CAPACITY:
		return {}
	# Unknown IDs remain harmless and are ignored by the inventory catalog on restore.
	for slot: Variant in inventory:
		if not slot is Dictionary:
			return {}
		if not slot.is_empty():
			var quantity: Variant = slot.get("quantity")
			var id: Variant = slot.get("item_id")
			if not id is String or id.length() > 128 or not _whole_number(quantity) or int(quantity) <= 0:
				return {}
	var unique: Dictionary = {}
	for id: Variant in items:
		if not id is String or id.is_empty() or id.length() > 128:
			return {}
		unique[id] = true
	return {
		"save_version": VERSION, "level_id": level, "checkpoint_id": checkpoint,
		"score": maxi(0, int(score)), "collected_items": unique.keys(), "completed": completed,
		"inventory": inventory,
	}

func _whole_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and (
		floorf(float(value)) == float(value) and absf(float(value)) <= 1000000000.0
	)
