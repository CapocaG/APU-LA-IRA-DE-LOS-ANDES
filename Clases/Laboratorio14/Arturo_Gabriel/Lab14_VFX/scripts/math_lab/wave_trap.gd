extends Node2D

@export_range(0.0, 160.0, 1.0) var amplitude := 48.0
@export_range(0.0, 10.0, 0.05) var frequency_hz := 1.1
@export var speed_x := 115.0
@export_range(0.0, 1200.0, 1.0) var travel_distance := 502.0

var elapsed := 0.0
var origin := Vector2.ZERO

func _ready() -> void:
	origin = global_position

func _physics_process(delta: float) -> void:
	elapsed += delta
	global_position = origin + offset_at(elapsed)

func offset_at(time: float) -> Vector2:
	var horizontal := fposmod(speed_x * time, travel_distance) if travel_distance > 0.0 else 0.0
	# TAU convierte ciclos por segundo a radianes por segundo.
	return Vector2(horizontal, amplitude * sin(TAU * frequency_hz * time))

func _draw() -> void:
	var shape := PackedVector2Array([Vector2(0, -10), Vector2(10, 0), Vector2(0, 10), Vector2(-10, 0)])
	draw_colored_polygon(shape, Color("#69e7cc"))
	draw_circle(Vector2.ZERO, 3.0, Color("#103334"), true, -1.0, true)
