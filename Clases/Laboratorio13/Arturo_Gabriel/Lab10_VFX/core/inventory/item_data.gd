class_name ItemData
extends Resource

@export var item_id: String
@export var title: String
@export_multiline var description: String
@export var category: String
@export_range(1, 99) var max_stack := 1
@export var tint: Color = Color.WHITE
@export var value := 0
