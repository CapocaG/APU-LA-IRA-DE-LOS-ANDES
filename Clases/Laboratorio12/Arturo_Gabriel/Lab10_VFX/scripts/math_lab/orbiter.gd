extends Node2D

@export var center: Marker2D
@export_range(20.0, 400.0, 1.0) var radius_x := 175.0
@export_range(20.0, 400.0, 1.0) var radius_y := 85.0
@export var angular_speed := 1.2
@export_range(0.0, 360.0, 1.0) var initial_phase_degrees := 0.0
@export var tint := Color("#f9c577")

var angle_radians := 0.0

func _ready() -> void:
	angle_radians = deg_to_rad(initial_phase_degrees)
	_update_position()

func _physics_process(delta: float) -> void:
	angle_radians = wrapf(angle_radians + angular_speed * delta, 0.0, TAU)
	_update_position()

func _update_position() -> void:
	if not is_instance_valid(center):
		return
	# Coseno y seno parametrizan el ancho y la altura de la órbita.
	global_position = center.global_position + Vector2(
		radius_x * cos(angle_radians), radius_y * sin(angle_radians)
	)

func _draw() -> void:
	draw_circle(Vector2.ZERO, 13.0, Color(tint, 0.13), true, -1.0, true)
	draw_arc(Vector2.ZERO, 10.0, 0.0, TAU, 32, tint, 1.5, true)
	draw_circle(Vector2.ZERO, 5.0, tint, true, -1.0, true)
