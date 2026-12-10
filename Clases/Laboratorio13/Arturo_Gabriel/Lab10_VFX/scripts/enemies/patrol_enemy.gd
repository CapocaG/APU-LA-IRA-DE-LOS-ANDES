class_name PatrolEnemy
extends CharacterBody2D

enum State { IDLE, PATROL, CHASE, ATTACK, HURT, RETURN, DEAD }

@export var patrol_points: Array[Marker2D] = []
@export var stats: CharacterStats
@export var chase_speed: float = 142.0
@export var idle_duration: float = 0.8
@export var lost_sight_grace_time: float = 0.85
@export var attack_cooldown: float = 0.95
@export var leash_distance: float = 300.0
@export var show_debug: bool = true

@onready var movement: MovementComponent = $MovementComponent
@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var hitbox: HitboxComponent = $HitboxComponent
@onready var detection: Area2D = $DetectionArea
@onready var attack_range: Area2D = $AttackRange
@onready var sight_ray: RayCast2D = $SightRay
@onready var floor_ray: RayCast2D = $FloorAheadRay
@onready var wall_ray: RayCast2D = $WallAheadRay
@onready var sprite: AnimatedSprite2D = $Visuals/AnimatedSprite2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var idle_timer: Timer = $Timers/IdleTimer
@onready var lost_sight_timer: Timer = $Timers/LostSightTimer
@onready var cooldown_timer: Timer = $Timers/AttackCooldownTimer
@onready var hurt_timer: Timer = $Timers/HurtTimer

var state: State = State.IDLE
var home_position: Vector2
var last_known_player_position: Vector2
var target: CombatPlayer
var patrol_index: int = 0
var facing: float = 1.0
var visual_color: Color
var has_line_of_sight: bool = false

func _ready() -> void:
	if stats:
		health.configure_from_stats(stats)
		movement.configure(stats)
		if stats.basic_attack:
			hitbox.attack_data = stats.basic_attack
	home_position = global_position
	visual_color = sprite.modulate
	$StateDebugLabel.visible = show_debug
	detection.body_entered.connect(_on_detection_entered)
	detection.body_exited.connect(_on_detection_exited)
	animation_player.animation_finished.connect(_on_animation_finished)
	lost_sight_timer.timeout.connect(_on_lost_sight_timeout)
	hurtbox.hit_received.connect(_on_hit_received)
	health.died.connect(_on_died)
	_enter_state()

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += 1500.0 * delta
	has_line_of_sight = _can_see_target()
	if has_line_of_sight:
		last_known_player_position = target.global_position

	match state:
		State.IDLE:
			if _can_start_chase():
				_change_state(State.CHASE)
			elif idle_timer.is_stopped() and not patrol_points.is_empty():
				_change_state(State.PATROL)
		State.PATROL:
			_update_patrol()
		State.CHASE:
			_update_chase()
		State.ATTACK:
			pass
		State.HURT:
			velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
			if hurt_timer.is_stopped():
				_choose_after_combat()
		State.RETURN:
			if _reached_x(home_position.x):
				_change_state(State.IDLE)
			else:
				_move_toward_x(home_position.x)
	move_and_slide()
	_update_feedback()

func _on_detection_entered(body: Node2D) -> void:
	if body is CombatPlayer:
		target = body

func _on_detection_exited(body: Node2D) -> void:
	if body == target:
		target = null

func _can_see_target() -> bool:
	if not is_instance_valid(target) or target.current_state == CombatPlayer.PlayerState.DEAD:
		return false
	sight_ray.target_position = sight_ray.to_local(target.global_position)
	sight_ray.force_raycast_update()
	return (
		sight_ray.get_collider() == target
		and sight_ray.get_collision_point().distance_to(target.global_position) <= 20.0
	)

func _can_start_chase() -> bool:
	return has_line_of_sight and _inside_leash(target.global_position.x)

func _inside_leash(target_x: float) -> bool:
	return absf(target_x - home_position.x) <= leash_distance

func _can_attack() -> bool:
	return has_line_of_sight and cooldown_timer.is_stopped() and attack_range.overlaps_body(target)

func _update_patrol() -> void:
	if _can_start_chase():
		_change_state(State.CHASE)
		return
	var point := patrol_points[patrol_index]
	if not is_instance_valid(point):
		_next_patrol_point()
		return
	if _reached_x(point.global_position.x) or not _move_toward_x(point.global_position.x):
		_next_patrol_point()

func _next_patrol_point() -> void:
	patrol_index = (patrol_index + 1) % patrol_points.size()
	_change_state(State.IDLE)

func _update_chase() -> void:
	if not _inside_leash(last_known_player_position.x):
		_change_state(State.RETURN)
		return
	if has_line_of_sight:
		lost_sight_timer.stop()
		if _can_attack():
			_face(target.global_position.x - global_position.x)
			_change_state(State.ATTACK)
			return
		if attack_range.overlaps_body(target):
			velocity.x = 0.0
			return
	else:
		if lost_sight_timer.is_stopped():
			lost_sight_timer.start(lost_sight_grace_time)
		if _reached_x(last_known_player_position.x):
			velocity.x = 0.0
			return
	_move_toward_x(last_known_player_position.x, true)

func _on_lost_sight_timeout() -> void:
	if state == State.CHASE and not _can_see_target():
		_change_state(State.RETURN)

func _choose_after_combat() -> void:
	if _can_start_chase():
		_change_state(State.CHASE)
	else:
		_change_state(State.RETURN)

func _reached_x(target_x: float) -> bool:
	return absf(target_x - global_position.x) <= 5.0

func _move_toward_x(target_x: float, pursuing: bool = false) -> bool:
	_face(target_x - global_position.x)
	floor_ray.force_raycast_update()
	wall_ray.force_raycast_update()
	if wall_ray.is_colliding() or (is_on_floor() and not floor_ray.is_colliding()):
		velocity.x = 0.0
		return false
	velocity.x = facing * chase_speed if pursuing else movement.horizontal_target(facing)
	return true

func _face(direction: float) -> void:
	if is_zero_approx(direction):
		return
	facing = signf(direction)
	sprite.flip_h = facing < 0.0
	floor_ray.position.x = 18.0 * facing
	wall_ray.target_position.x = 19.0 * facing
	hitbox.position.x = 31.0 * facing
	$AttackArc.scale.x = facing

func _change_state(next_state: State) -> void:
	if state == next_state or state == State.DEAD:
		return
	if state == State.ATTACK:
		_close_hitbox()
		animation_player.stop()
	if state == State.CHASE:
		lost_sight_timer.stop()
	state = next_state
	_enter_state()

func _enter_state() -> void:
	$StateDebugLabel.text = State.keys()[state]
	match state:
		State.IDLE:
			velocity.x = 0.0
			idle_timer.start(idle_duration)
			sprite.play("idle")
		State.PATROL, State.RETURN:
			sprite.play("walk")
		State.CHASE:
			sprite.play("run")
		State.ATTACK:
			velocity.x = 0.0
			cooldown_timer.start(attack_cooldown)
			sprite.play("attack")
			animation_player.play("strike")
		State.HURT:
			sprite.play("hurt")
		State.DEAD:
			velocity = Vector2.ZERO
			sprite.play("dead")
			set_physics_process(false)
			has_line_of_sight = false
			_update_feedback()
			target = null
			detection.set_deferred("monitoring", false)
			attack_range.set_deferred("monitoring", false)
			hurtbox.set_deferred("monitorable", false)
			for timer: Timer in $Timers.get_children():
				timer.stop()

func _open_hitbox() -> void:
	if state == State.ATTACK:
		$AttackArc.show()
		hitbox.begin_attack()

func _close_hitbox() -> void:
	$AttackArc.hide()
	hitbox.end_attack()

func _on_animation_finished(animation: StringName) -> void:
	if animation == &"strike" and state == State.ATTACK:
		_choose_after_combat()

func _on_hit_received(attack: AttackData, direction: Vector2) -> void:
	velocity = direction * attack.knockback_force
	hurt_timer.start(maxf(attack.hitstun_time, 0.01))
	_change_state(State.HURT)

func _on_died() -> void:
	_change_state(State.DEAD)

func _update_feedback() -> void:
	var flashing := int(ceil(hurtbox.invulnerability_remaining / 0.06)) % 2 == 1
	sprite.modulate = Color.SALMON if state != State.DEAD and flashing else visual_color
	$DetectionIndicator.visible = has_line_of_sight and state in [State.CHASE, State.ATTACK]
