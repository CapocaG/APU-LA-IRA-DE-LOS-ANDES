class_name MovementComponent
extends Node

var max_speed := 260.0
var acceleration := 1500.0
var deceleration := 1900.0

func configure(stats: CharacterStats) -> void:
	max_speed = stats.move_speed
	acceleration = stats.acceleration
	deceleration = stats.deceleration

func horizontal_target(axis: float) -> float:
	return axis * max_speed

func horizontal_velocity(current: float, axis: float, delta: float) -> float:
	var rate := acceleration if not is_zero_approx(axis) else deceleration
	return move_toward(current, horizontal_target(axis), rate * delta)
