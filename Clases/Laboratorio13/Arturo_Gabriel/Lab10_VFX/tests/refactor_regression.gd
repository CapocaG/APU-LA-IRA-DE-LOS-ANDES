extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run")

func _check(condition: bool, description: String) -> void:
	print("PASS " if condition else "FAIL ", description)
	if not condition:
		failures += 1

func _wait_for(predicate: Callable, frames: int = 100) -> bool:
	for i in range(frames):
		await physics_frame
		if predicate.call():
			return true
	return false

func _press(key: Key) -> void:
	var down := InputEventKey.new()
	down.physical_keycode = key
	down.pressed = true
	Input.parse_input_event(down)
	var up := InputEventKey.new()
	up.physical_keycode = key
	Input.parse_input_event(up)

func run() -> void:
	change_scene_to_file("res://scenes/levels/vfx_lab.tscn")
	await scene_changed
	await physics_frame
	var player := current_scene.get_node("Player") as CombatPlayer
	var bar := current_scene.get_node("HUD/HealthHUD/HealthBar") as ProgressBar
	var flow := root.get_node_or_null("SceneFlow")
	var initial_x := player.global_position.x
	Input.action_press(&"move_right")
	_check(await _wait_for(func(): return player.global_position.x > initial_x + 24.0), "player walks")
	Input.action_release(&"move_right")
	_check(await _wait_for(player.is_on_floor), "player is grounded before jumping")
	var floor_y := player.global_position.y
	Input.action_press(&"jump")
	_check(await _wait_for(func(): return player.global_position.y < floor_y - 35.0), "player jumps")
	Input.action_release(&"jump")
	_check(await _wait_for(player.is_on_floor), "player lands")
	Input.action_press(&"dash")
	_check(await _wait_for(func(): return player.is_dashing), "dash starts")
	Input.action_release(&"dash")
	var dash_steps := 0
	while player.is_dashing and dash_steps < 20:
		await physics_frame
		dash_steps += 1
	_check(dash_steps >= 9 and dash_steps <= 11 and not player.is_dashing, "dash lasts roughly 0.16 seconds")

	var attack := AttackData.new()
	attack.damage = 23.0
	player.hurtbox.receive_hit(attack, Vector2.LEFT)
	_check(player.health.current_health == 77.0 and bar.value == 77.0, "damage propagates to HUD")
	player.health.heal(8.0)
	_check(player.health.current_health == 85.0 and bar.value == 85.0, "healing propagates to HUD")

	if flow:
		var stats: CharacterStats = player.stats
		_check(stats.max_health == 100.0, "runtime damage leaves the shared template unchanged")
		_check(is_equal_approx(player.movement.horizontal_velocity(0.0, 1.0, 0.1), 150.0), "movement acceleration is independently testable")
		_check(is_equal_approx(player.movement.horizontal_velocity(150.0, 0.0, 0.05), 55.0), "movement deceleration is independently testable")
		var bus := root.get_node("EventBus")
		var events: Array[StringName] = []
		bus.connect("active_level_changed", func(id: StringName): events.append(id))
		_press(KEY_F2)
		_check(await _wait_for(func(): return flow.changing and flow.curtain.modulate.a > 0.0), "fade activates during transition")
		_check(await _wait_for(func(): return flow.active_level == &"ai" and not flow.changing), "F2 opens AI lab and completes fade")
		_check(events == [&"ai"] and current_scene.name == &"AILab", "EventBus publishes the new scene once")
		var scout := current_scene.get_node("EnemyEast") as PatrolEnemy
		_check(scout.stats.max_health == 45.0 and scout.health.current_health == 45.0, "scout stats initialized")
		_check(scout.movement.max_speed == 94.0 and scout.hitbox.attack_data.damage == 10.0, "scout preserves its previous speed and attack")
		_press(KEY_F1)
		_check(await _wait_for(func(): return flow.active_level == &"vfx" and not flow.changing), "F1 returns to VFX lab")
		_check(events == [&"ai", &"vfx"] and flow.curtain.modulate.a == 0.0, "transition leaves a clear screen and correct events")
		var fresh_bar := current_scene.get_node("HUD/HealthHUD/HealthBar") as ProgressBar
		_check(fresh_bar.value == 100.0, "new level binds a fresh player to the HUD")
	quit(1 if failures else 0)
