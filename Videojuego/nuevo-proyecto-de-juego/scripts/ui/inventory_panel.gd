extends Control

const ITEM_ICONS: Array[Texture2D] = [
	preload("res://Assets/items/coca_reference.png"),
	preload("res://Assets/items/cicha_reference.png"),
	preload("res://Assets/items/fragmento_reference.png"),
	preload("res://Assets/items/quipu_reference.png"),
	preload("res://Assets/items/illa_reference.png"),
	preload("res://Assets/items/semilla_reference.png"),
	preload("res://Assets/items/escama_reference.png")
]

const ITEM_DETAILS: Array[String] = [
	"Recupera vida y energía", "Aumenta la velocidad", "Objeto del altar",
	"Recupera energía", "Protección temporal", "Objeto de misión", "Objeto del altar"
]

const QUICK_KEYS: Dictionary[String, String] = {
	"COCA": "1", "CHICHA_DE_JORA": "2", "QUIPU": "4", "ILLA": "5",
}

@onready var grid: GridContainer = $Window/Margin/Content/Grid
@onready var close_button: Button = $Window/Margin/Content/Actions/CloseButton
@onready var use_button: Button = $Window/Margin/Content/Actions/UseButton
@onready var selection: Label = $Window/Margin/Content/Actions/Selection

var inspected_index := 0
var lan_player: CharacterBody2D
var was_processing_physics := false
var was_processing_input := false
var paused_locally := false

func _ready() -> void:
	close_button.pressed.connect(_close)
	use_button.pressed.connect(_use_selected)
	PlayerData.inventory_changed.connect(_refresh)
	PlayerData.selected_slot_changed.connect(_on_quick_slot_changed)
	var normal := (grid.get_child(0) as Button).get_theme_stylebox("normal") as StyleBoxFlat
	var selected := normal.duplicate() as StyleBoxFlat
	selected.bg_color = Color(0.21, 0.26, 0.23)
	selected.border_color = Color(0.96, 0.77, 0.46)
	selected.set_border_width_all(2)
	for i in PlayerData.ITEM_ORDER.size():
		var slot := grid.get_child(i) as Button
		var icon := slot.get_node("Icon") as TextureRect
		icon.texture = ITEM_ICONS[i]
		(slot.get_node("NameLabel") as Label).text = PlayerData.ITEM_NAMES[PlayerData.ITEM_ORDER[i]]
		(slot.get_node("DetailLabel") as Label).text = ITEM_DETAILS[i]
		slot.accessibility_name = PlayerData.ITEM_NAMES[PlayerData.ITEM_ORDER[i]]
		slot.add_theme_stylebox_override("hover", selected)
		slot.add_theme_stylebox_override("pressed", selected)
		slot.focus_entered.connect(_inspect.bind(i))
		slot.pressed.connect(_inspect.bind(i))
	_refresh(PlayerData.inventory)
	hide()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB:
		if visible:
			_close()
		elif not get_tree().paused and not _dialogue_open():
			_open()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("ui_cancel"):
		_close()
		get_viewport().set_input_as_handled()

func _dialogue_open() -> bool:
	for dialogue in get_tree().get_nodes_in_group("dialogue_ui"):
		if dialogue.get("dialogue_open") == true:
			return true
	return false

func _local_player() -> CharacterBody2D:
	for candidate in get_tree().get_nodes_in_group("player"):
		if candidate is CharacterBody2D and candidate.has_method("use_inventory_item"):
			if not LanSession.active or candidate.is_multiplayer_authority():
				return candidate
	return null

func _open() -> void:
	var player := _local_player()
	if player == null or player.is_dead():
		return
	var chosen := PlayerData.get_selected_item_name()
	if chosen.is_empty():
		for item in PlayerData.ITEM_ORDER:
			if PlayerData.inventory.get(item, 0) > 0:
				chosen = item
				break
	inspected_index = maxi(0, PlayerData.ITEM_ORDER.find(chosen))
	_refresh(PlayerData.inventory)
	show()
	if LanSession.active:
		lan_player = player
		was_processing_physics = player.is_physics_processing()
		was_processing_input = player.is_processing_unhandled_input()
		player.set_physics_process(false)
		player.set_process_unhandled_input(false)
	else:
		paused_locally = true
		get_tree().paused = true
	(grid.get_child(inspected_index) as Button).grab_focus()

func _close() -> void:
	hide()
	_restore_gameplay()

func _exit_tree() -> void:
	_restore_gameplay()

func _restore_gameplay() -> void:
	if is_instance_valid(lan_player):
		lan_player.set_physics_process(was_processing_physics)
		lan_player.set_process_unhandled_input(was_processing_input)
	lan_player = null
	if paused_locally:
		get_tree().paused = false
		paused_locally = false

func _use_selected() -> void:
	if not visible or use_button.disabled:
		return
	var player := _local_player()
	if player == null or player.is_dead() or _dialogue_open():
		return
	var item := PlayerData.ITEM_ORDER[inspected_index]
	_close()
	player.use_inventory_item(item)

func _refresh(inventory: Dictionary) -> void:
	for i in PlayerData.ITEM_ORDER.size():
		var slot := grid.get_child(i) as Button
		var count := int(inventory.get(PlayerData.ITEM_ORDER[i], 0))
		(slot.get_node("CountLabel") as Label).text = "×%d" % count
		(slot.get_node("Icon") as TextureRect).modulate.a = 1.0 if count > 0 else 0.35
	_inspect(inspected_index)

func _on_quick_slot_changed(_index: int) -> void:
	_inspect(inspected_index)

func _inspect(index: int) -> void:
	inspected_index = index
	var quick_item := PlayerData.get_selected_item_name()
	for i in PlayerData.ITEM_ORDER.size():
		var slot := grid.get_child(i) as Button
		slot.self_modulate = Color(1.5, 1.35, 1.05) if i == index else Color.WHITE
		var shortcut: String = QUICK_KEYS.get(PlayerData.ITEM_ORDER[i], "")
		if PlayerData.ITEM_ORDER[i] == quick_item:
			shortcut += " / R"
		(slot.get_node("KeyLabel") as Label).text = shortcut
	var item := PlayerData.ITEM_ORDER[index]
	var count := int(PlayerData.inventory.get(item, 0))
	var consumable := item in PlayerData.CONSUMABLES
	use_button.disabled = not consumable or count == 0
	if count == 0:
		selection.text = "%s · Sin unidades" % PlayerData.ITEM_NAMES[item]
	else:
		selection.text = "%s · %s" % [PlayerData.ITEM_NAMES[item], ITEM_DETAILS[index]]
