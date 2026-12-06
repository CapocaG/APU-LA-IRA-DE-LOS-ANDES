extends CanvasLayer

const FRAGMENT := "FRAGMENTO_DE_ILLAPA"
const SCALE := "ESCAMA_DE_AMARU"
const MAX_PICKUP_NOTICES := 3

@onready var objective: PanelContainer = $Feedback/Objective
@onready var objective_label: Label = $Feedback/Objective/Text
@onready var notices: VBoxContainer = $Feedback/Notices

func _ready() -> void:
	PlayerData.item_added.connect(_show_pickup)
	PlayerData.inventory_changed.connect(_update_objective)

func reveal_altar_objective() -> void:
	objective.show()
	_update_objective(PlayerData.inventory)

func _update_objective(inventory: Dictionary) -> void:
	if not objective.visible:
		return
	if PlayerData.altar_restored:
		objective_label.text = "Altar ancestral restaurado"
		return

	var has_fragment := int(inventory.get(FRAGMENT, 0)) > 0
	var has_scale := int(inventory.get(SCALE, 0)) > 0
	if has_fragment and has_scale:
		objective_label.text = "Vuelve al altar ancestral y entrega las dos piezas"
	elif has_fragment:
		objective_label.text = "1/2 piezas · Busca la Escama de Amaru"
	elif has_scale:
		objective_label.text = "1/2 piezas · Busca el Fragmento de Illapa"
	else:
		objective_label.text = "0/2 piezas · Busca el Fragmento de Illapa y la Escama de Amaru"

func _show_pickup(item_id: String, amount: int) -> void:
	if not PlayerData.ITEM_NAMES.has(item_id) or amount <= 0:
		return
	while notices.get_child_count() >= MAX_PICKUP_NOTICES:
		var oldest := notices.get_child(0)
		notices.remove_child(oldest)
		oldest.queue_free()

	var notice := PanelContainer.new()
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.size_flags_horizontal = Control.SIZE_SHRINK_END
	notice.add_theme_stylebox_override("panel", objective.get_theme_stylebox("panel"))

	var label := Label.new()
	label.text = "%s +%d" % [PlayerData.ITEM_NAMES[item_id], amount]
	label.add_theme_color_override("font_color", Color(0.98, 0.87, 0.65))
	notice.add_child(label)
	notices.add_child(notice)

	notice.modulate.a = 0.0
	var fade := notice.create_tween()
	fade.tween_property(notice, "modulate:a", 1.0, 0.14)
	fade.tween_interval(2.0)
	fade.tween_property(notice, "modulate:a", 0.0, 0.25)
	fade.tween_callback(notice.queue_free)
