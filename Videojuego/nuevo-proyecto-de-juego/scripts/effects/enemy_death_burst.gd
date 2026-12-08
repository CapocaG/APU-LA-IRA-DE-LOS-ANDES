extends Node2D

@export var primary_color: Color = Color(0.48, 0.88, 1.0)
@export var secondary_color: Color = Color(1.0, 0.78, 0.38)

@onready var primary_sparks: GPUParticles2D = $PrimarySparks
@onready var secondary_sparks: GPUParticles2D = $SecondarySparks

func _ready() -> void:
	primary_sparks.modulate = primary_color
	secondary_sparks.modulate = secondary_color
	primary_sparks.restart()
	secondary_sparks.restart()
	await get_tree().create_timer(1.0).timeout
	queue_free()
