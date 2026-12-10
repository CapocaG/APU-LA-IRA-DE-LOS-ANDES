extends Node2D

@export_range(1.0, 180.0, 1.0) var half_angle_degrees := 45.0
@export_range(16.0, 230.0, 1.0) var sight_range := 175.0
@export var facing := Vector2.RIGHT
@export_range(0.1, 25.0, 0.1) var reticle_smoothness := 9.0

var target_point := Vector2.ZERO
var displayed_target := Vector2.ZERO
var detected := false
var aim_dot := 0.0
var has_direction := false

func _ready() -> void:
	set_target(global_position + Vector2(118.0, -38.0))
	displayed_target = target_point

func set_target(world_position: Vector2) -> void:
	target_point = to_local(world_position)
	var look := facing.normalized()
	has_direction = target_point.length_squared() >= 0.0001
	# Para unitarios, el producto punto es el coseno del ángulo entre las direcciones.
	aim_dot = look.dot(target_point.normalized()) if has_direction else 1.0
	detected = target_point.length() <= sight_range and (
		not has_direction or (look != Vector2.ZERO and aim_dot >= cos(deg_to_rad(half_angle_degrees)))
	)
	queue_redraw()

func _process(delta: float) -> void:
	# El anillo visual se acerca al blanco con una fracción dependiente del tiempo.
	displayed_target = displayed_target.lerp(target_point, 1.0 - exp(-reticle_smoothness * delta))
	queue_redraw()

func _draw() -> void:
	var tint := Color("#83ead7") if detected else Color("#9aaff0")
	var angle := facing.angle()
	var half := deg_to_rad(half_angle_degrees)
	var fan := PackedVector2Array([Vector2.ZERO])
	for i in range(49):
		var theta := lerpf(angle - half, angle + half, float(i) / 48.0)
		fan.append(Vector2.from_angle(theta) * sight_range)
	draw_colored_polygon(fan, Color(tint, 0.13))
	draw_polyline(fan, Color(tint, 0.45), 1.25, true)
	draw_line(fan[-1], Vector2.ZERO, Color(tint, 0.45), 1.25, true)
	draw_dashed_line(Vector2.ZERO, facing.normalized() * sight_range, Color(tint, 0.30), 1.0, 6.0)
	draw_circle(Vector2.ZERO, 10, Color("#182c42"), true, -1, true)
	draw_circle(Vector2.ZERO, 10, tint, false, 1.5, true)
	draw_circle(Vector2.ZERO, 3.5, tint, true, -1, true)
	draw_line(Vector2.ZERO, target_point, Color(tint, 0.36), 1.0, true)
	draw_circle(target_point, 4.0, tint, true, -1, true)
	draw_arc(displayed_target, 10.0, 0.0, TAU, 32, tint, 1.3, true)
