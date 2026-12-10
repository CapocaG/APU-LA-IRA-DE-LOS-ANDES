extends CanvasLayer

const CONTROLLER_KEYS := {
	JOY_BUTTON_START: KEY_ESCAPE,
	JOY_BUTTON_Y: KEY_I,
	JOY_BUTTON_X: KEY_E,
	JOY_BUTTON_LEFT_SHOULDER: KEY_BRACKETLEFT,
	JOY_BUTTON_RIGHT_SHOULDER: KEY_BRACKETRIGHT,
}

const SLOT := preload("res://ui/game/inventory_slot.tscn")

@onready var pause_panel: Control = %PauseOverlay
@onready var item_panel: Control = %InventoryOverlay
@onready var grid: GridContainer = %Grid
@onready var hotbar: HBoxContainer = %Hotbar
@onready var filter: OptionButton = %Filter
@onready var use_button: Button = %UseItem

var inventory: InventoryComponent
var selected := 0
var hot_index := 0
var screen: StringName
var inventory_slots: Array[Button] = []
var hot_slots: Array[Button] = []
var notice_tween: Tween

func _ready() -> void:
	%Resume.pressed.connect(_close)
	%MainMenu.pressed.connect(_go_to_menu)
	%CloseItems.pressed.connect(_close)
	use_button.pressed.connect(_use_selected)
	for tag in ["Todos", "Consumible", "Llave", "Monedas"]:
		filter.add_item(tag)
	filter.item_selected.connect(func(_index: int): _refresh())
	for i in InventoryComponent.CAPACITY:
		inventory_slots.append(_make_slot(grid, i, false))
	for i in 5:
		hot_slots.append(_make_slot(hotbar, i, true))

func bind(health: HealthComponent, title: String) -> void:
	inventory = GameState.inventory
	%Title.text = title
	health.health_changed.connect(_display_health)
	_display_health(health.current_health, health.max_health)
	inventory.inventory_changed.connect(_refresh)
	GameState.progress_changed.connect(_display_score)
	EventBus.campaign_notice.connect(notify)
	_display_score()
	_refresh()

func _make_slot(parent: Container, index: int, quick: bool) -> Button:
	var button := SLOT.instantiate() as Button
	button.index = index
	if quick:
		button.focus_mode = Control.FOCUS_NONE
	parent.add_child(button)
	button.pressed.connect(func():
		if quick:
			hot_index = index
		else:
			selected = index
		_refresh()
	)
	if not quick:
		button.focus_entered.connect(func():
			selected = index
			_details()
		)
	return button

func _input(event: InputEvent) -> void:
	if not inventory or SceneFlow.changing:
		return
	if event is InputEventKey or event is InputEventJoypadButton:
		if not event.pressed or event.is_echo():
			return
		var code: int
		if event is InputEventKey:
			code = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		else:
			code = CONTROLLER_KEYS.get(event.button_index, 0)
		match code:
			KEY_ESCAPE:
				_toggle(&"pause")
			KEY_I:
				_toggle(&"items")
			KEY_E:
				if screen == &"":
					_use_slot(hot_index)
				elif screen == &"items":
					_use_selected()
			KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
				if screen == &"":
					hot_index = posmod(hot_index + (-1 if code == KEY_BRACKETLEFT else 1), 5)
					_refresh()
			_:
				if screen == &"" and code >= KEY_1 and code <= KEY_5:
					hot_index = code - KEY_1
					_refresh()
				else:
					return
		get_viewport().set_input_as_handled()
	elif screen == &"" and event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			hot_index = posmod(hot_index + (-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1), 5)
			_refresh()

func _toggle(next: StringName) -> void:
	if screen != &"":
		_close()
		return
	screen = next
	get_tree().paused = true
	pause_panel.visible = next == &"pause"
	item_panel.visible = next == &"items"
	if pause_panel.visible:
		%Resume.grab_focus()
	else:
		selected = hot_index
		_refresh()
		var target := inventory_slots[selected]
		if target.visible:
			target.grab_focus()
		else:
			filter.grab_focus()

func _close() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focused:
		focused.release_focus()
	pause_panel.hide()
	item_panel.hide()
	screen = &""
	get_tree().paused = false

func _exit_tree() -> void:
	if screen != &"":
		get_tree().paused = false

func _go_to_menu() -> void:
	_close()
	SceneFlow.go_to(&"menu")

signal use_requested(index: int)

func _use_slot(index: int) -> void:
	use_requested.emit(index)

func _use_selected() -> void:
	_use_slot(selected)

func _refresh() -> void:
	if not inventory:
		return
	%BagCount.text = "%d objetos" % inventory.total()
	for i in InventoryComponent.CAPACITY:
		var slot := inventory.slots[i]
		var data := ItemCatalog.find(slot.get("item_id", ""))
		var button := inventory_slots[i]
		button.visible = filter.selected == 0 or (data != null and filter.get_item_text(filter.selected) == data.category)
		button.present(slot, i == selected)
	for i in 5:
		hot_slots[i].present(inventory.slots[i], i == hot_index)
		var tag := hot_slots[i].text
		hot_slots[i].text = "%d   %s" % [i + 1, tag]
	if not inventory_slots[selected].visible:
		for button in inventory_slots:
			if button.visible:
				selected = button.index
				break
	_details()

func _details() -> void:
	if not inventory:
		return
	var slot := inventory.slots[selected]
	var item := ItemCatalog.find(slot.get("item_id", "")) if inventory_slots[selected].visible else null
	%ItemTitle.text = item.title if item else "Ranura vacía"
	%Description.text = item.description if item else "Selecciona una ranura para ver sus detalles."
	%ItemMeta.text = "%s   ·   %d / %d" % [item.category, int(slot.quantity), item.max_stack] if item else ""
	use_button.disabled = not item or item.category == "Llave"

func _display_health(current: float, maximum: float) -> void:
	%Health.max_value = maximum
	%Health.value = current
	%HealthText.text = "Vida  %d / %d" % [current, maximum]

func _display_score() -> void:
	%Score.text = "Puntos  %d" % GameState.score

func checkpoint(text: String) -> void:
	%Checkpoint.text = text

func notify(message: String) -> void:
	if notice_tween:
		notice_tween.kill()
	%Notice.text = message
	%Notice.modulate.a = 1.0
	notice_tween = create_tween()
	notice_tween.tween_interval(2.1)
	notice_tween.tween_property(%Notice, "modulate:a", 0.0, 0.35)
