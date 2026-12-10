class_name ItemCatalog
extends RefCounted

const ITEMS := {
	"potion_small": preload("res://resources/items/potion_small.tres"),
	"key_blue": preload("res://resources/items/key_blue.tres"),
	"coin_bundle": preload("res://resources/items/coin_bundle.tres"),
}

static func find(id: String) -> ItemData:
	return ITEMS.get(id) as ItemData
