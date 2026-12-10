extends Button

var index := 0

func present(slot: Dictionary, selected: bool) -> void:
	var item := ItemCatalog.find(slot.get("item_id", ""))
	button_pressed = selected
	if not item:
		text = "–"
		tooltip_text = "Ranura vacía"
		remove_theme_color_override("font_color")
		return
	var emblem := "✚" if item.category == "Consumible" else "◆" if item.category == "Llave" else "◉"
	text = "%s   %d" % [emblem, int(slot.quantity)]
	tooltip_text = "%s\n%s\nMáximo por pila: %d" % [item.title, item.description, item.max_stack]
	add_theme_color_override("font_color", item.tint)
