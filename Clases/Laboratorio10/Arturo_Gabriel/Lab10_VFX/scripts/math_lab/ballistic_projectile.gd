class_name BallisticProjectile
extends Node2D

@export_range(0.05, 10.0, 0.05) var lifetime := 3.0
@export_range(2.0, 24.0, 0.5) var debug_radius := 6.0

var origin := Vector2.ZERO
var initial_velocity := Vector2.ZERO
var acceleration := Vector2.ZERO
var age := 0.0
var tint := Color("#f9c577")

func launch(from_position: Vector2, velocity_at_start: Vector2, gravity_vector: Vector2) -> void:
	origin = from_position
	global_position = origin
	initial_velocity = velocity_at_start
	acceleration = gravity_vector
	age = 0.0

func _physics_process(delta: float) -> void:
	age += delta
	global_position = position_at(origin, initial_velocity, acceleration, age)
	if age >= lifetime:
		queue_free()

static func position_at(start: Vector2, speed: Vector2, gravity: Vector2, time: float) -> Vector2:
	# Aceleración constante integrada dos veces: p = p0 + v0·t + a·t²/2.
	return start + speed * time + 0.5 * gravity * time * time

func _draw() -> void:
	draw_circle(Vector2.ZERO, debug_radius, tint, true, -1.0, true)
	draw_circle(Vector2.ZERO, debug_radius * 0.34, Color.WHITE, true, -1.0, true)
