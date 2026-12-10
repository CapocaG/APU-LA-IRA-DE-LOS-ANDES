class_name EnemyNavigator
extends CharacterBody2D

enum State { IDLE, WANDER, CHASE, RETURN, FLEE, ATTACK, HURT, DEAD }

@export var navigation_speed: float = 136.0
@export var awareness_radius: float = 790.0
@export var wander_radius: float = 70.0
@export var target: NavigationTarget

@onready var agent: NavigationAgent2D = $NavigationAgent2D
@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var hitbox: HitboxComponent = $AttackPivot/HitboxComponent
@onready var sight: RayCast2D = $SightRay
@onready var sprite: AnimatedSprite2D = $Visuals/AnimatedSprite2D

var state: State = State.IDLE
var home_position: Vector2
var route_target: Vector2
var next_waypoint: Vector2
var desired_velocity: Vector2
var refresh_left: float = 0.0
var cooldown_left: float = 0.0
var action_left: float = 0.0
var awareness_left: float = 0.0
var last_known_target: Vector2
var wander_heading := Vector2.RIGHT
var link_count: int = 0
var link_flash: float = 0.0
var pending_exit := Vector2.INF

func _ready() -> void:
	home_position = global_position
	route_target = home_position
	next_waypoint = home_position
	wander_heading = Vector2.RIGHT.rotated(randf_range(-PI, PI))
	agent.link_reached.connect(_on_link_reached)
	agent.velocity_computed.connect(_on_safe_velocity)
	hurtbox.hit_received.connect(_on_hit_received)
	health.died.connect(_on_died)
	sprite.play("idle")

func _physics_process(delta: float) -> void:
	if NavigationServer2D.map_get_iteration_id(agent.get_navigation_map()) == 0:
		return
	if pending_exit.is_finite():
		_traverse_link()
		return

	refresh_left = maxf(0.0, refresh_left - delta)
	cooldown_left = maxf(0.0, cooldown_left - delta)
	action_left = maxf(0.0, action_left - delta)
	link_flash = maxf(0.0, link_flash - delta)
	if _target_detected():
		last_known_target = target.global_position
		awareness_left = 0.65
	else:
		awareness_left = maxf(0.0, awareness_left - delta)

	desired_velocity = Vector2.ZERO
	match state:
		State.HURT:
			desired_velocity = velocity.move_toward(Vector2.ZERO, 340.0 * delta)
			if action_left == 0.0:
				_change_state(_next_pursuit_state())
		State.ATTACK:
			_update_attack()
		_:
			_update_navigation()
	$StateLabel.text = "ENLACE" if link_flash > 0.0 else State.keys()[state]
	if state != State.ATTACK and desired_velocity != Vector2.ZERO:
		sprite.flip_h = desired_velocity.x < 0.0
	_submit_velocity()

func _target_detected() -> bool:
	return (
		is_instance_valid(target)
		and target.health.current_health > 0.0
		and (target.tracking or target.threatening)
		and global_position.distance_to(target.global_position) <= awareness_radius
	)

func _next_pursuit_state() -> State:
	if _target_detected() and target.threatening:
		return State.FLEE
	if awareness_left > 0.0:
		return State.CHASE
	return State.RETURN

func _update_navigation() -> void:
	var pursuit := _next_pursuit_state()
	if pursuit != State.RETURN:
		_change_state(pursuit)
	elif state == State.CHASE or state == State.FLEE:
		_change_state(State.RETURN)
	elif state == State.IDLE and action_left == 0.0:
		_change_state(State.WANDER)

	if state == State.IDLE:
		return

	if state == State.CHASE and _target_in_melee_range():
		if cooldown_left == 0.0:
			_change_state(State.ATTACK)
		return

	if refresh_left == 0.0:
		match state:
			State.CHASE:
				var close := global_position.distance_to(last_known_target) < 180.0
				refresh_left = 0.12 if close else 0.38
				_set_route(last_known_target)
			State.FLEE:
				refresh_left = 0.42
				_set_route(_escape_destination())
			State.WANDER:
				refresh_left = 1.6
				wander_heading = NavigationSteering.wander_heading(wander_heading, randf_range(-0.68, 0.68))
				_set_route(home_position + wander_heading * wander_radius)

	next_waypoint = agent.get_next_path_position()
	if pending_exit.is_finite():
		return
	if agent.is_navigation_finished():
		if state == State.RETURN:
			_change_state(State.IDLE)
		elif state == State.WANDER:
			_change_state(State.IDLE)
		return

	var speed := navigation_speed
	if state == State.WANDER:
		speed *= 0.48
	elif state == State.FLEE:
		speed *= 1.20
	elif state == State.RETURN:
		speed *= 0.86

	if agent.get_current_navigation_path_index() >= agent.get_current_navigation_path().size() - 1:
		desired_velocity = NavigationSteering.arrive(global_position, next_waypoint, speed, 76.0)
	else:
		desired_velocity = NavigationSteering.seek(global_position, next_waypoint, speed)

func _set_route(destination: Vector2, force: bool = false) -> void:
	if not force and route_target.distance_to(destination) < 13.0:
		return
	route_target = destination
	agent.target_position = destination

func _escape_destination() -> Vector2:
	var threat := last_known_target
	var away := NavigationSteering.flee(global_position, threat, 170.0)
	if away == Vector2.ZERO:
		away = wander_heading * 170.0
	var map := agent.get_navigation_map()
	var best := NavigationServer2D.map_get_closest_point(map, global_position)
	var best_score := -INF
	for turn: float in [0.0, -0.72, 0.72, -1.42, 1.42]:
		var candidate := NavigationServer2D.map_get_closest_point(map, global_position + away.rotated(turn))
		var score := candidate.distance_to(threat)
		if score > best_score:
			best = candidate
			best_score = score
	return best

func _target_in_melee_range() -> bool:
	if not _target_detected() or global_position.distance_to(target.global_position) > 45.0:
		return false
	sight.target_position = sight.to_local(target.global_position)
	sight.force_raycast_update()
	return sight.get_collider() == target

func _update_attack() -> void:
	var active := action_left > 0.12 and action_left <= 0.29
	if active and not hitbox.active:
		hitbox.begin_attack()
	elif not active and hitbox.active:
		hitbox.end_attack()
	$AttackPivot/Arc.visible = active
	if action_left == 0.0:
		_change_state(_next_pursuit_state())

func _change_state(next_state: State) -> void:
	if state == next_state or state == State.DEAD:
		return
	if state == State.ATTACK:
		hitbox.end_attack()
		$AttackPivot/Arc.hide()
	state = next_state
	refresh_left = 0.0
	match state:
		State.IDLE:
			action_left = 0.60
			sprite.play("idle")
		State.WANDER, State.RETURN:
			sprite.play("walk")
			if state == State.RETURN:
				_set_route(home_position, true)
		State.CHASE, State.FLEE:
			sprite.play("run")
		State.ATTACK:
			action_left = 0.46
			cooldown_left = 0.98
			var angle := global_position.angle_to_point(target.global_position)
			$AttackPivot.rotation = angle
			sprite.flip_h = cos(angle) < 0.0
			sprite.play("attack")
		State.HURT:
			sprite.play("hurt")
		State.DEAD:
			velocity = Vector2.ZERO
			desired_velocity = Vector2.ZERO
			set_physics_process(false)
			agent.set_deferred("avoidance_enabled", false)
			hurtbox.set_deferred("monitorable", false)
			$StateLabel.text = "DEAD"
			sprite.play("dead")

func _submit_velocity() -> void:
	if agent.avoidance_enabled:
		agent.velocity = desired_velocity
	else:
		_apply_motion(desired_velocity)

func _apply_motion(motion: Vector2) -> void:
	velocity = motion
	move_and_slide()

func _on_safe_velocity(safe_velocity: Vector2) -> void:
	if state == State.DEAD or not agent.avoidance_enabled or pending_exit.is_finite():
		return
	if state == State.ATTACK or state == State.IDLE:
		return
	_apply_motion(safe_velocity)

func _on_hit_received(attack: AttackData, direction: Vector2) -> void:
	velocity = direction * attack.knockback_force
	action_left = attack.hitstun_time
	_change_state(State.HURT)

func _on_died() -> void:
	_change_state(State.DEAD)

func _on_link_reached(details: Dictionary) -> void:
	if details.get("owner") is NavigationLink2D:
		pending_exit = details.get("link_exit_position", Vector2.INF)

func _traverse_link() -> void:
	global_position = pending_exit
	reset_physics_interpolation()
	pending_exit = Vector2.INF
	velocity = Vector2.ZERO
	desired_velocity = Vector2.ZERO
	agent.set_velocity_forced(Vector2.ZERO)
	_set_route(route_target, true)
	link_count += 1
	link_flash = 0.70
