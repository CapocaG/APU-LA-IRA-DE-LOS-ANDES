extends Node2D

@onready var player: NavigationTarget = $PlayerTarget
@onready var portal: NavigationLink2D = $NavigationLink2D
@onready var enemies: Node2D = $Enemies

var show_paths := true
var use_avoidance := true

func _ready() -> void:
	player.defeated.connect(_on_player_defeated)

func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed("toggle_tracking"):
		player.tracking = not player.tracking
	if Input.is_action_just_pressed("threat"):
		player.threatening = not player.threatening
	if Input.is_action_just_pressed("toggle_paths"):
		show_paths = not show_paths
	if Input.is_action_just_pressed("toggle_avoidance"):
		use_avoidance = not use_avoidance
		for navigator: EnemyNavigator in enemies.get_children():
			navigator.agent.avoidance_enabled = use_avoidance and navigator.state != EnemyNavigator.State.DEAD
	if Input.is_action_just_pressed("take_link") and player.health.current_health > 0.0:
		_use_portal()
	_update_debug()
	queue_redraw()

func _use_portal() -> void:
	var entrance := portal.to_global(portal.start_position)
	var exit := portal.to_global(portal.end_position)
	if player.global_position.distance_to(entrance) < 45.0:
		player.warp(exit)
	elif player.global_position.distance_to(exit) < 45.0:
		player.warp(entrance)

func _on_player_defeated() -> void:
	await get_tree().create_timer(0.8).timeout
	player.respawn_at($PlayerSpawn.global_position)

func _update_debug() -> void:
	var mode := "Amenaza" if player.threatening else ("Objetivo visible" if player.tracking else "SeÃ±al apagada")
	$DebugUI/Mode.text = "%s    Â·    Avoidance %s    Â·    Rutas %s" % [
		mode, "activo" if use_avoidance else "apagado", "visibles" if show_paths else "ocultas"
	]
	$DebugUI/Readout.visible = show_paths
	if not show_paths:
		return
	var lines := PackedStringArray()
	for navigator: EnemyNavigator in enemies.get_children():
		lines.append("%s  %s  Â·  %d puntos  Â·  %d px  Â·  %d enlaces" % [
			navigator.name,
			EnemyNavigator.State.keys()[navigator.state],
			navigator.agent.get_current_navigation_path().size(),
			roundi(navigator.global_position.distance_to(navigator.route_target)),
			navigator.link_count
		])
	$DebugUI/Readout.text = "\n".join(lines)

func _draw() -> void:
	if not show_paths:
		return
	for navigator: EnemyNavigator in enemies.get_children():
		if navigator.state in [EnemyNavigator.State.DEAD, EnemyNavigator.State.IDLE]:
			continue
		var path := navigator.agent.get_current_navigation_path()
		var tint := navigator.sprite.modulate
		var start := navigator.agent.get_current_navigation_path_index()
		var remaining := PackedVector2Array([to_local(navigator.global_position)])
		for i in range(start, path.size()):
			remaining.append(to_local(path[i]))
		if remaining.size() > 1:
			draw_polyline(remaining, Color(tint, 0.50), 1.6, true)
			draw_circle(to_local(navigator.next_waypoint), 4.0, tint, true, -1.0, true)
			draw_arc(to_local(navigator.route_target), 8.0, 0.0, TAU, 20, tint, 1.5, true)
