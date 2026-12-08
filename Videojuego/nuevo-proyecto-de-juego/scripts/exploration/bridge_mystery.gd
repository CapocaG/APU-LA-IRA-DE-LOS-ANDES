extends Node2D

const SOLVED_KEY := "bridge_decisions_solved"
const RELIC_KEY := "bridge_decisions_relic_collected"
const START_POSITION := Vector2(-1300, 760)
const SAFE_SIDES := [0, 1, 0]
const INSCRIPTION := "1. Donde el cóndor alza el vuelo, comienza el camino.\n2. Tras sus alas, la serpiene deja sus rastro.\n3. El sol aguarda para cerrar el ciclo."

@onready var entrance: Area2D = $Entrance
@onready var entrance_prompt: Label = $Entrance/Prompt
@onready var active_area: Area2D = $ActiveArea
@onready var stages: Array[Node2D] = [$Stage1, $Stage2, $Stage3]
@onready var mistake_flash: ColorRect = $ChallengeUI/MistakeFlash
@onready var inscription_panel: Panel = $ChallengeUI/InscriptionPanel
@onready var hint: Label = $ChallengeUI/InscriptionPanel/Hint
@onready var inscription_title: Label = $ChallengeUI/InscriptionPanel/Title
@onready var relic_area: Area2D = $HiddenRelic
@onready var relic_icon: Sprite2D = $HiddenRelic/Icon
@onready var relic_prompt: Label = $HiddenRelic/Prompt

var progress_by_player: Dictionary = {}
var read_by_player: Dictionary = {}
var falling_players: Dictionary = {}
var last_solved := false
var last_relic_collected := false
var nearby_entrance_player: CharacterBody2D
var nearby_relic_player: CharacterBody2D
var inscription_open := false
var relic_message_open := false
var hint_version := 0
var inventory_visibility: Dictionary = {}

func _ready() -> void:
	entrance.body_entered.connect(_on_entrance_entered)
	entrance.body_exited.connect(_on_entrance_exited)
	active_area.body_exited.connect(_on_active_area_exited)
	relic_area.body_entered.connect(_on_relic_entered)
	relic_area.body_exited.connect(_on_relic_exited)
	for index in stages.size():
		for side in 2:
			_mark_area(stages[index], side).body_entered.connect(_on_mark_entered.bind(index, side))
	mistake_flash.modulate.a = 0.0
	inscription_panel.hide()
	inscription_panel.visibility_changed.connect(_sync_quickbar_visibility)
	entrance_prompt.hide()
	last_solved = _is_solved()
	last_relic_collected = _is_relic_collected()
	_refresh_marks()
	_refresh_relic()

func _process(_delta: float) -> void:
	if LanSession.active and last_solved != _is_solved():
		last_solved = _is_solved()
		_refresh_marks()
		_refresh_relic()
	if LanSession.active and last_relic_collected != _is_relic_collected():
		last_relic_collected = _is_relic_collected()
		_refresh_relic()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.echo:
		return
	if not event.is_action_pressed(&"interact"):
		return
	if relic_message_open:
		relic_message_open = false
		hint_version += 1
		inscription_panel.hide()
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(nearby_relic_player) and _is_solved() and not _is_relic_collected():
		if nearby_relic_player.get("dialogue_active") == true or nearby_relic_player.get("inventory_active") == true:
			return
		if LanSession.active and not multiplayer.is_server():
			_request_relic.rpc_id(1)
		else:
			_collect_relic()
		_show_relic_message("¡Reliquia obtenida: Illa!\nDerrota a Illapa en el templo y a Amaru en el santuario para conseguir el fragmento y la escama.\nLleva ambas piezas al altar ancestral.")
		get_viewport().set_input_as_handled()
		return
	if not is_instance_valid(nearby_entrance_player) or _is_solved():
		return
	if nearby_entrance_player.get("dialogue_active") == true or nearby_entrance_player.get("inventory_active") == true:
		return
	inscription_open = not inscription_open
	hint_version += 1
	if inscription_open:
		read_by_player[nearby_entrance_player.get_instance_id()] = true
		inscription_title.text = "Inscripción ancestral"
		hint.text = INSCRIPTION
		inscription_panel.show()
	else:
		inscription_panel.hide()
	get_viewport().set_input_as_handled()

func _on_entrance_entered(body: Node2D) -> void:
	if not _is_local_player(body) or _is_solved():
		return
	nearby_entrance_player = body as CharacterBody2D
	entrance_prompt.show()

func _on_entrance_exited(body: Node2D) -> void:
	if body != nearby_entrance_player:
		return
	nearby_entrance_player = null
	entrance_prompt.hide()
	inscription_open = false
	hint_version += 1
	inscription_panel.hide()

func _on_active_area_exited(body: Node2D) -> void:
	if _is_local_player(body) and not relic_message_open:
		hint_version += 1
		inscription_panel.hide()

func _on_relic_entered(body: Node2D) -> void:
	if not _is_local_player(body):
		return
	nearby_relic_player = body as CharacterBody2D
	_refresh_relic()

func _on_relic_exited(body: Node2D) -> void:
	if body == nearby_relic_player:
		nearby_relic_player = null
		_refresh_relic()

func _mark_area(stage: Node2D, side: int) -> Area2D:
	return stage.get_node("LeftMark" if side == 0 else "RightMark") as Area2D

func _refresh_marks() -> void:
	for index in stages.size():
		for side in 2:
			var mark: Area2D = _mark_area(stages[index], side)
			var glow: PointLight2D = mark.get_node("Glow")
			var surface: Polygon2D = mark.get_node("StoneSurface")
			var outline: Line2D = mark.get_node("GlowOutline")
			mark.modulate = Color.WHITE
			surface.modulate = Color.WHITE
			outline.modulate.a = 0.0
			glow.energy = 0.0
			if _is_solved() and side == SAFE_SIDES[index]:
				surface.modulate = Color(1.28, 1.16, 0.82, 1.0)
				outline.modulate.a = 1.0
				glow.energy = 1.2

func _on_mark_entered(body: Node2D, index: int, side: int) -> void:
	if not _is_local_player(body) or _is_solved():
		return
	# Adjacent stones can both overlap the player's collision shape. Choose the nearer one.
	var selected_mark: Area2D = _mark_area(stages[index], side)
	var other_mark: Area2D = _mark_area(stages[index], 1 - side)
	if body.global_position.distance_squared_to(selected_mark.global_position) > body.global_position.distance_squared_to(other_mark.global_position):
		return
	var player_id: int = body.get_instance_id()
	if falling_players.has(player_id):
		return
	if not read_by_player.has(player_id):
		_show_brief_hint("Lee la inscripción al comienzo del puente antes de elegir.")
		return
	var progress: int = int(progress_by_player.get(player_id, 0))
	if index < progress:
		return
	if index != progress:
		_show_brief_hint("Primero resuelve el tramo %d." % (progress + 1))
		return
	if side != SAFE_SIDES[index]:
		progress_by_player[player_id] = 0
		falling_players[player_id] = true
		_show_brief_hint("La piedra cedió. Vuelve a deducir el camino desde el inicio.")
		call_deferred("_fall_and_retry", body, _mark_area(stages[index], side))
		return
	progress_by_player[player_id] = progress + 1
	var correct_mark: Area2D = _mark_area(stages[index], side)
	var surface: Polygon2D = correct_mark.get_node("StoneSurface")
	var outline: Line2D = correct_mark.get_node("GlowOutline")
	var glow: PointLight2D = correct_mark.get_node("Glow")
	create_tween().tween_property(surface, "modulate", Color(1.28, 1.16, 0.82, 1.0), 0.28)
	create_tween().tween_property(outline, "modulate:a", 1.0, 0.28)
	create_tween().tween_property(glow, "energy", 1.2, 0.28)
	if index == stages.size() - 1:
		_show_brief_hint("¡Cruzaste! Busca la reliquia sobre el cajón de madera de la plaza.")
		if LanSession.active and not multiplayer.is_server():
			_request_solve.rpc_id(1)
		else:
			_grant_reward()

func _show_relic_message(message: String) -> void:
	hint_version += 1
	relic_message_open = true
	hint.text = message
	inscription_title.text = "Reliquia descubierta"
	inscription_panel.show()

func _show_brief_hint(message: String, duration: float = 2.2) -> void:
	hint_version += 1
	var this_version: int = hint_version
	hint.text = message
	inscription_panel.show()
	await get_tree().create_timer(duration).timeout
	if is_inside_tree() and this_version == hint_version:
		inscription_panel.hide()

func _fall_and_retry(body: Node2D, mark: Area2D) -> void:
	if not is_instance_valid(body) or not is_instance_valid(mark):
		return
	var player: CharacterBody2D = body as CharacterBody2D
	var player_id: int = player.get_instance_id()
	var old_modulate: Color = player.modulate
	var old_mark_modulate: Color = mark.modulate
	mark.modulate = Color(0.95, 0.55, 0.5, 1.0)
	var old_scale: Vector2 = mark.scale
	var old_physics: bool = player.is_physics_processing()
	var old_input: bool = player.is_processing_unhandled_input()
	player.velocity = Vector2.ZERO
	player.set_physics_process(false)
	player.set_process_unhandled_input(false)
	var crack := Line2D.new()
	crack.points = PackedVector2Array([Vector2(-24, -20), Vector2(-7, -5), Vector2(3, 4), Vector2(19, 19)])
	crack.width = 3.0
	crack.default_color = Color(0.05, 0.07, 0.10)
	crack.z_index = 5
	mark.add_child(crack)
	mistake_flash.modulate.a = 0.22
	var fall := create_tween()
	fall.tween_property(mark, "scale", Vector2(0.35, 0.35), 0.28)
	fall.parallel().tween_property(mark, "modulate:a", 0.0, 0.28)
	fall.parallel().tween_property(player, "global_position", player.global_position + Vector2(0, 28), 0.28)
	fall.parallel().tween_property(player, "modulate:a", 0.0, 0.28)
	fall.parallel().tween_property(mistake_flash, "modulate:a", 0.0, 0.28)
	await fall.finished
	crack.queue_free()
	mark.scale = old_scale
	mark.modulate = old_mark_modulate
	if is_instance_valid(player) and player.is_inside_tree():
		player.global_position = START_POSITION
		player.modulate = old_modulate
		player.set_physics_process(old_physics)
		player.set_process_unhandled_input(old_input)
	falling_players.erase(player_id)
	_refresh_marks()

func _is_local_player(body: Node2D) -> bool:
	return body is CharacterBody2D and body.is_in_group("player") and body.is_multiplayer_authority() and (not body.has_method("is_dead") or body.call("is_dead") == false)

func _is_solved() -> bool:
	return PlayerData.collected_pickups.has(SOLVED_KEY)

func _is_relic_collected() -> bool:
	return PlayerData.collected_pickups.has(RELIC_KEY)

func _refresh_relic() -> void:
	relic_icon.visible = _is_solved() and not _is_relic_collected()
	relic_prompt.visible = relic_icon.visible and is_instance_valid(nearby_relic_player)

@rpc("any_peer", "call_remote", "reliable")
func _request_solve() -> void:
	if LanSession.active and multiplayer.is_server():
		_grant_reward()

func _grant_reward() -> void:
	if _is_solved():
		return
	PlayerData.collected_pickups[SOLVED_KEY] = true
	SaveManager.save_game()
	last_solved = true
	_refresh_marks()
	_refresh_relic()

@rpc("any_peer", "call_remote", "reliable")
func _request_relic() -> void:
	if LanSession.active and multiplayer.is_server():
		_collect_relic()

func _collect_relic() -> void:
	if not _is_solved() or _is_relic_collected():
		return
	PlayerData.collected_pickups[RELIC_KEY] = true
	PlayerData.add_item("ILLA", 1)
	SaveManager.save_game()
	last_relic_collected = true
	_refresh_relic()
	
func _sync_quickbar_visibility() -> void:
	if inscription_panel.visible:
		inventory_visibility.clear()
		for bar in get_tree().get_nodes_in_group("inventory_bar"):
			if bar is Control:
				inventory_visibility[bar] = bar.visible
				bar.hide()
	else:
		_restore_quickbar_visibility()

func _restore_quickbar_visibility() -> void:
	for bar in inventory_visibility:
		if is_instance_valid(bar):
			bar.visible = (inventory_visibility[bar] == true)
	inventory_visibility.clear()

func _exit_tree() -> void:
	_restore_quickbar_visibility()
