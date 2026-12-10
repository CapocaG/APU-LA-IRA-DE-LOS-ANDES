extends Node2D

@onready var player: CombatPlayer = $Player

func _ready() -> void:
	player.defeated.connect(_on_player_defeated)

func _physics_process(_delta: float) -> void:
	if player.global_position.y > 760.0:
		player.health.take_damage(player.health.current_health)

func _on_player_defeated() -> void:
	$HUD/Status.text = "Reapareciendo..."
	await get_tree().create_timer(0.80).timeout
	player.respawn_at($PlayerSpawn.global_position)
	$HUD/Status.text = ""
