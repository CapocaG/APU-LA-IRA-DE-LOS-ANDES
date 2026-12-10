extends Node2D

@export var data: LevelData
@export var background: Color = Color("#13283d")
@export var accent: Color = Color("#ffc186")

@onready var player: CombatPlayer = $Player
@onready var default_spawn: Marker2D = $DefaultSpawn

var checkpoints: Dictionary = {}
var leaving := false
var inventory_use: InventoryUse
var trap_phase := 0.0
@onready var trap := get_node_or_null("Trap/Hitbox") as HitboxComponent

func _ready() -> void:
	if GameState.level_id != data.level_id:
		GameState.enter_level(data.level_id)
	for checkpoint: CampaignCheckpoint in $Checkpoints.get_children():
		if checkpoint.checkpoint_id.is_empty() or checkpoints.has(checkpoint.checkpoint_id):
			push_error("Duplicate or empty checkpoint in " + String(data.level_id))
			continue
		checkpoints[checkpoint.checkpoint_id] = checkpoint
		checkpoint.activated.connect(_activate)
	if not checkpoints.has(GameState.checkpoint_id):
		GameState.set_checkpoint(&"")
	$Exit.body_entered.connect(_on_exit)
	GameState.progress_changed.connect(_update_hud)
	SaveManager.save_finished.connect(_on_save_finished)
	player.defeated.connect(_queue_respawn)
	inventory_use = InventoryUse.new()
	inventory_use.inventory = GameState.inventory
	inventory_use.health = player.health
	add_child(inventory_use)
	$HUD.bind(player.health, data.title)
	$HUD.use_requested.connect(inventory_use.use)
	inventory_use.notice.connect($HUD.notify)
	_respawn()
	_update_hud()

func _physics_process(_delta: float) -> void:
	if trap:
		trap_phase -= _delta
		if trap_phase <= 0.0:
			trap_phase += 1.2
			trap.begin_attack()
			$Trap/Spikes.color = Color("#ff9e80")
		elif trap_phase < 0.98 and trap.active:
			trap.end_attack()
			$Trap/Spikes.color = Color("#6c485d")
	if not leaving and player.global_position.y > 755.0:
		_respawn()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo or leaving or SceneFlow.changing:
		return
	match event.physical_keycode if event.physical_keycode != 0 else event.keycode:
		KEY_R:
			_respawn()

func _queue_respawn() -> void:
	if not leaving:
		_respawn.call_deferred()

func _respawn() -> void:
	var checkpoint := checkpoints.get(GameState.checkpoint_id) as CampaignCheckpoint
	var position_to_use := checkpoint.spawn.global_position if checkpoint else default_spawn.global_position
	player.respawn_at(position_to_use)
	player.reset_physics_interpolation()

func _activate(id: StringName) -> void:
	if leaving or id == GameState.checkpoint_id:
		return
	GameState.set_checkpoint(id)
	SaveManager.save_game()

func _on_exit(body: Node2D) -> void:
	if body != player or leaving or player.health.current_health <= 0.0:
		return
	leaving = true
	_finish.call_deferred()

func _finish() -> void:
	if data.next_level_id != &"":
		GameState.enter_level(data.next_level_id)
		SaveManager.save_game()
		await SceneFlow.go_to(data.next_level_id)
	else:
		GameState.completed = true
		SaveManager.save_game()
		await SceneFlow.go_to(&"menu")

func _update_hud() -> void:
	$HUD.checkpoint("Inicio" if GameState.checkpoint_id.is_empty() else "Punto activo  " + String(GameState.checkpoint_id))
	for id: StringName in checkpoints:
		checkpoints[id].show_active(id == GameState.checkpoint_id)

func _on_save_finished(ok: bool) -> void:
	$HUD.notify("Progreso guardado" if ok else "No se pudo guardar")

func _draw() -> void:
	draw_rect(Rect2(-500, -300, 2300, 1500), background.darkened(0.58))
	draw_circle(Vector2(946, 267), 92.0, Color(accent, 0.16), true, -1.0, true)
	for ridge in range(4):
		var polygon := PackedVector2Array([Vector2(-200, 740)])
		for x in range(-200, 1500, 36):
			var wave := sin(x * 0.0041 + ridge * 0.9) * 71.0 + sin(x * 0.013 + ridge) * 38.0
			polygon.append(Vector2(x, 380.0 + ridge * 58.0 + wave))
		polygon.append(Vector2(1480, 740))
		draw_colored_polygon(polygon, background.lightened(ridge * 0.05))
