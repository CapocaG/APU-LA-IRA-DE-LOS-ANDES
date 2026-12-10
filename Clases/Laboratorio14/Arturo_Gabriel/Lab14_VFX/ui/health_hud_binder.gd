extends Node

@export var health: HealthComponent
@export var hud: HealthHUD

func _ready() -> void:
	if hud:
		hud.bind_health(health)
