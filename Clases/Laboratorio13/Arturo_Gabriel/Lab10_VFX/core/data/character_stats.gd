class_name CharacterStats
extends Resource

@export_range(1.0, 10000.0) var max_health := 100.0
@export_range(0.0, 1500.0) var move_speed := 260.0
@export_range(0.0, 10000.0) var acceleration := 1500.0
@export_range(0.0, 10000.0) var deceleration := 1900.0
@export var basic_attack: AttackData
