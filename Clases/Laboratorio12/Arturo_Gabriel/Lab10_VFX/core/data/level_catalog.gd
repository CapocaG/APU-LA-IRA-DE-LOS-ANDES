class_name LevelCatalog
extends RefCounted

const FIRST := &"level_01"
const LEVELS := {
	&"level_01": preload("res://resources/levels/level_01.tres"),
	&"level_02": preload("res://resources/levels/level_02.tres"),
	&"level_03": preload("res://resources/levels/level_03.tres"),
}

static func find(id: StringName) -> LevelData:
	return LEVELS.get(id) as LevelData
