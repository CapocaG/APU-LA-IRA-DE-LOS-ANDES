extends Node2D

@onready var player: CombatPlayer = $Player
@onready var trap_hitbox: HitboxComponent = $Trap/HitboxComponent

var respawn_position: Vector2
var trap_time: float = 0.0

func _ready() -> void:
	respawn_position = $PlayerSpawn.global_position
	$Checkpoint.activated.connect(_on_checkpoint_activated)
	player.defeated.connect(_on_player_defeated)
	$HealingPickup.body_entered.connect(_on_healing_body_entered)

func _physics_process(delta: float) -> void:
	trap_time -= delta
	if trap_time <= 0.0:
		trap_time += 0.85
		trap_hitbox.begin_attack()
		$Trap/Spikes.modulate = Color.WHITE
	elif trap_time <= 0.67 and trap_hitbox.active:
		trap_hitbox.end_attack()
		$Trap/Spikes.modulate = Color(0.55, 0.62, 0.72)

func _on_checkpoint_activated(spawn_position: Vector2) -> void:
	respawn_position = spawn_position
	$Checkpoint/Flag.color = Color(0.39, 0.95, 0.73)
	$Checkpoint/Caption.text = "Checkpoint activo"

func _on_player_defeated() -> void:
	$HUD/Status.text = "Volviendo al checkpoint..."
	await get_tree().create_timer(0.8).timeout
	player.respawn_at(respawn_position)
	$HUD/Status.text = ""

func _on_healing_body_entered(body: Node2D) -> void:
	if body != player or player.health.current_health >= player.health.max_health:
		return
	if player.health.current_health > 0.0:
		player.health.heal(35.0)
		$HealingPickup.queue_free()
