extends Node

signal inventory_changed(inventory: Dictionary)
signal item_added(item_id: String, amount: int)
signal selected_slot_changed(slot_index: int)

const ITEM_ORDER: Array[String] = [
	"COCA",
	"CHICHA_DE_JORA",
	"FRAGMENTO_DE_ILLAPA",
	"QUIPU",
	"ILLA",
	"SEMILLA_DE_PACHAMAMA",
	"ESCAMA_DE_AMARU"
]

const ITEM_NAMES: Dictionary[String, String] = {
	"COCA": "Coca",
	"CHICHA_DE_JORA": "Chicha de jora",
	"FRAGMENTO_DE_ILLAPA": "Fragmento de Illapa",
	"QUIPU": "Quipu",
	"ILLA": "Illa",
	"SEMILLA_DE_PACHAMAMA": "Semilla de Pachamama",
	"ESCAMA_DE_AMARU": "Escama de Amaru",
}

const CONSUMABLES: Array[String] = ["COCA", "CHICHA_DE_JORA", "QUIPU", "ILLA"]

var level: int = 1
var experience: int = 0

var bonus_damage: int = 0
var bonus_speed: int = 0
var bonus_max_hp: int = 0
var bonus_max_energy: float = 0.0

var selected_slot: int = 0
var collected_pickups: Dictionary = {}
var altar_restored: bool = false

var inventory: Dictionary = {
	"COCA": 0,
	"CHICHA_DE_JORA": 0,
	"FRAGMENTO_DE_ILLAPA": 0,
	"QUIPU": 0,
	"ILLA": 0,
	"SEMILLA_DE_PACHAMAMA": 0,
	"ESCAMA_DE_AMARU": 0
}

func add_item(item_name: String, amount: int = 1) -> bool:
	if not inventory.has(item_name) or amount <= 0:
		return false
	inventory[item_name] += amount
	ensure_quick_slot()
	inventory_changed.emit(inventory)
	item_added.emit(item_name, amount)
	return true

func consume_item(item_name: String) -> bool:
	if inventory.get(item_name, 0) <= 0:
		return false
	inventory[item_name] -= 1
	ensure_quick_slot()
	inventory_changed.emit(inventory)
	return true

func ensure_quick_slot() -> void:
	if get_selected_item_name().is_empty():
		cycle_next_available_slot()

func cycle_next_available_slot() -> void:
	for offset in range(1, ITEM_ORDER.size() + 1):
		var index := (selected_slot + offset) % ITEM_ORDER.size()
		var item := ITEM_ORDER[index]
		if item in CONSUMABLES and inventory.get(item, 0) > 0:
			if selected_slot != index:
				selected_slot = index
				selected_slot_changed.emit(selected_slot)
			return

func get_selected_item_name() -> String:
	if selected_slot >= 0 and selected_slot < ITEM_ORDER.size():
		var item := ITEM_ORDER[selected_slot]
		if item in CONSUMABLES and inventory.get(item, 0) > 0:
			return item
	return ""

func can_restore_altar() -> bool:
	return not altar_restored and int(inventory.get("FRAGMENTO_DE_ILLAPA", 0)) > 0 and int(inventory.get("ESCAMA_DE_AMARU", 0)) > 0

func restore_altar() -> bool:
	if not can_restore_altar():
		return false
	inventory["FRAGMENTO_DE_ILLAPA"] -= 1
	inventory["ESCAMA_DE_AMARU"] -= 1
	altar_restored = true
	inventory_changed.emit(inventory)
	return true

func reset_run() -> void:
	level = 1
	experience = 0
	bonus_damage = 0
	bonus_speed = 0
	bonus_max_hp = 0
	bonus_max_energy = 0.0
	selected_slot = 0
	collected_pickups.clear()
	altar_restored = false
	for key in inventory.keys():
		inventory[key] = 0
	inventory_changed.emit(inventory)
	selected_slot_changed.emit(selected_slot)
