extends Node2D

@onready var player: CombatPlayer = $Player
@onready var torch: PointLight2D = $MovingTorch
@onready var ambient: CanvasModulate = $CanvasModulate
@onready var trap: HitboxComponent = $Trap/Hitbox

var torch_follows_mouse := false
var night := true
var trap_remaining := 0.0

func _ready() -> void:
	player.defeated.connect(_on_player_defeated)
	_update_display()

func _process(_delta: float) -> void:
	if torch_follows_mouse:
		torch.global_position = get_global_mouse_position().clamp(Vector2(50, 205), Vector2(1230, 548))

func _physics_process(delta: float) -> void:
	trap_remaining -= delta
	if trap_remaining <= 0.0:
		trap_remaining += 1.15
		trap.begin_attack()
		$Trap/Rune.color = Color("#f18473")
	elif trap_remaining <= 0.96 and trap.active:
		trap.end_attack()
		$Trap/Rune.color = Color("#583a4b")

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	match event.physical_keycode if event.physical_keycode != 0 else event.keycode:
		KEY_L:
			torch_follows_mouse = not torch_follows_mouse
			if not torch_follows_mouse:
				torch.position = $TorchOrigin.position
			_update_display()
		KEY_N:
			night = not night
			ambient.color = Color("#536482") if night else Color.WHITE
			torch.enabled = night
			$FixedTorch.enabled = night
			_update_display()
		KEY_R:
			get_tree().reload_current_scene()

func _update_display() -> void:
	$HUD/Mode.text = "%s   ·   Luz %s" % [
		"Noche" if night else "Ambiente neutro", "al cursor" if torch_follows_mouse else "fija"
	]

func _on_player_defeated() -> void:
	$HUD/Status.text = "Pulsa R para reiniciar la arena"
