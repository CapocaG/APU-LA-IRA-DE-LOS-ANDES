class_name CombatPlayer
extends CharacterBody2D
enum PlayerState {
IDLE,
RUN,
JUMP,
FALL,
WALL_SLIDE,
DASH,
ATTACK,
HURT,
DEAD
}
var current_state: PlayerState = PlayerState.IDLE


@onready var animated_sprite: AnimatedSprite2D = (
	$Visuals/AnimatedSprite2D
	)
@export var stats: CharacterStats
@export var heavy_attack: AttackData

@export_category("Jump")
@export var gravity: float = 1500.0
@export var jump_velocity: float = -520.0
@export var jump_cut_multiplier: float = 0.45
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.12

@export_category("Wall")
@export var wall_slide_speed: float = 110.0
@export var wall_jump_horizontal_speed: float = 320.0
@export var wall_jump_vertical_speed: float = -480.0

@export_category("Dash")
@export var dash_speed: float = 650.0
@export var dash_duration: float = 0.16
@export var dash_cooldown: float = 0.45

signal defeated
signal landed(position: Vector2, downward_speed: float)
signal dash_feedback_changed(active: bool, direction: float)

@export var blink_on_damage: bool = true

@onready var movement: MovementComponent = $MovementComponent
@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var sword_hitbox: HitboxComponent = $AttackOrigin/SwordHitbox
@onready var attack_origin: Node2D = $AttackOrigin
@onready var animation_player: AnimationPlayer = $AnimationPlayer

var hurt_remaining: float = 0.0
var basic_attack: AttackData
var attack_animation: StringName = &"attack"

var jump_buffer_timer: float = 0.0
var coyote_timer: float = 0.0
var is_dashing: bool = false
var dash_timer: float = 0.0
var dash_cooldown_timer: float = 0.0
var facing_direction: float = 1.0

func _ready() -> void:
	basic_attack = sword_hitbox.attack_data
	if stats:
		health.configure_from_stats(stats)
		movement.configure(stats)
		if stats.basic_attack:
			basic_attack = stats.basic_attack
	sword_hitbox.attack_data = basic_attack
	health.died.connect(_on_died)
	hurtbox.hit_received.connect(_on_hit_received)
	animation_player.animation_finished.connect(_on_animation_finished)
	animated_sprite.play("idle")

func _physics_process(delta: float) -> void:
	if current_state == PlayerState.DEAD:
		return
	$Visuals.visible = not blink_on_damage or int(ceil(hurtbox.invulnerability_remaining / 0.06)) % 2 == 0
	if current_state == PlayerState.HURT:
		hurt_remaining -= delta
		_apply_gravity(delta)
		_move_with_landing_feedback()
		if hurt_remaining <= 0.0:
			_update_state()
		return
	if current_state == PlayerState.ATTACK:
		_apply_gravity(delta)
		_move_with_landing_feedback()
		return

	_update_coyote_time(delta)
	_update_jump_buffer(delta)
	_update_dash(delta)
	if not is_dashing:
		_apply_gravity(delta)
		_update_horizontal_movement(delta)
		_try_jump()
		_try_wall_jump()
		_apply_jump_cut()
		_apply_wall_slide()
		_update_facing(facing_direction)
		if _try_attack():
			return
	_try_start_dash()
	_move_with_landing_feedback()
	_update_state()

func _move_with_landing_feedback() -> void:
	var was_grounded := is_on_floor()
	var downward_speed := velocity.y
	move_and_slide()
	if not was_grounded and is_on_floor() and downward_speed > 0.0:
		landed.emit(global_position + Vector2(0.0, 16.0), downward_speed)

func _try_attack() -> bool:
	var heavy := Input.is_action_just_pressed("heavy_attack")
	if not heavy and not Input.is_action_just_pressed("attack"):
		return false
	attack_animation = &"heavy_attack" if heavy else &"attack"
	if heavy and heavy_attack:
		sword_hitbox.attack_data = heavy_attack
	else:
		sword_hitbox.attack_data = basic_attack
	attack_origin.scale.x = facing_direction
	_change_state(PlayerState.ATTACK)
	return true

func _enable_attack_hitbox() -> void:
	if current_state == PlayerState.ATTACK:
		$AttackOrigin/SwordArc.show()
		sword_hitbox.begin_attack()

func _disable_attack_hitbox() -> void:
	$AttackOrigin/SwordArc.hide()
	sword_hitbox.end_attack()

func _on_animation_finished(animation: StringName) -> void:
	if animation == attack_animation and current_state == PlayerState.ATTACK:
		_update_state()

func _on_hit_received(attack: AttackData, direction: Vector2) -> void:
	is_dashing = false
	velocity = direction * attack.knockback_force
	hurt_remaining = attack.hitstun_time
	_change_state(PlayerState.HURT)

func _on_died() -> void:
	is_dashing = false
	velocity = Vector2.ZERO
	_change_state(PlayerState.DEAD)
	$Visuals.show()
	defeated.emit()

func respawn_at(spawn_position: Vector2) -> void:
	global_position = spawn_position
	velocity = Vector2.ZERO
	jump_buffer_timer = 0.0
	coyote_timer = 0.0
	is_dashing = false
	dash_timer = 0.0
	dash_cooldown_timer = 0.0
	hurt_remaining = 0.0
	hurtbox.invulnerability_remaining = 0.0
	$Visuals.show()
	health.reset_health()
	_change_state(PlayerState.IDLE)
	$Camera2D.reset_smoothing()


func _try_start_dash() -> void:
	if Input.is_action_just_pressed("dash") and dash_cooldown_timer <= 0.0 and not is_dashing:
		is_dashing = true
		dash_timer = dash_duration
		dash_cooldown_timer = dash_cooldown


func _update_dash(delta: float) -> void:
	dash_cooldown_timer = max(dash_cooldown_timer - delta, 0.0)
	
	if not is_dashing:
		return
		
	dash_timer -= delta
	velocity.x = facing_direction * dash_speed
	velocity.y = 0.0
	
	if dash_timer <= 0.0:
		is_dashing = false


func _apply_wall_slide() -> void:
	if is_on_wall() and not is_on_floor() and velocity.y > 0.0:
		velocity.y = min(velocity.y, wall_slide_speed)

	
func _try_wall_jump() -> void:
	if Input.is_action_just_pressed("jump") and is_on_wall() and not is_on_floor():
		var wall_normal := get_wall_normal()
		velocity.x = wall_normal.x * wall_jump_horizontal_speed
		velocity.y = wall_jump_vertical_speed

	
func _apply_jump_cut() -> void:
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= jump_cut_multiplier


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta


func _update_horizontal_movement(delta: float) -> void:
	var direction := Input.get_axis("move_left", "move_right")
	if direction != 0.0:
		facing_direction = signf(direction)
	velocity.x = movement.horizontal_velocity(velocity.x, direction, delta)


func _update_coyote_time(delta: float) -> void:
	if is_on_floor():
		coyote_timer = coyote_time
	else:
		coyote_timer = max(coyote_timer - delta, 0.0)

		
func _update_jump_buffer(delta: float) -> void:
	if Input.is_action_just_pressed("jump"):
		jump_buffer_timer = jump_buffer_time
	else:
		jump_buffer_timer = max(jump_buffer_timer - delta, 0.0)


func _try_jump() -> void:
	if jump_buffer_timer > 0.0 and coyote_timer > 0.0:
		velocity.y = jump_velocity
		jump_buffer_timer = 0.0
		coyote_timer = 0.0

func _update_facing(direction: float) -> void:
	if direction == 0.0:
		return
	animated_sprite.flip_h = direction < 0.0

func _update_state() -> void:
	if is_dashing:
		_change_state(PlayerState.DASH)
		return
	if is_on_wall() and not is_on_floor() and velocity.y > 0.0:
		_change_state(PlayerState.WALL_SLIDE)
		return
	if not is_on_floor():
		if velocity.y < 0.0:
			_change_state(PlayerState.JUMP)
		else:
			_change_state(PlayerState.FALL)
		return
	if abs(velocity.x) > 10.0:
		_change_state(PlayerState.RUN)
	else:
		_change_state(PlayerState.IDLE)

func _change_state(new_state: PlayerState) -> void:
	if new_state == current_state:
		return
	_exit_state(current_state)
	current_state = new_state
	_enter_state(current_state)
func _enter_state(state: PlayerState) -> void:
	match state:
		PlayerState.ATTACK:
			velocity.x = 0.0
			animated_sprite.play(attack_animation)
			animation_player.play(attack_animation)
		PlayerState.DASH:
			_play_state_animation()
			dash_feedback_changed.emit(true, facing_direction)
		PlayerState.HURT:
			animated_sprite.play("hurt")
		PlayerState.DEAD:
			animated_sprite.play("dead")
		_:
			_play_state_animation()

func _exit_state(state: PlayerState) -> void:
	if state == PlayerState.DASH:
		dash_feedback_changed.emit(false, facing_direction)
	if state == PlayerState.ATTACK:
		_disable_attack_hitbox()
		animation_player.stop()

func _play_state_animation() -> void:
	match current_state:
		PlayerState.IDLE:
			animated_sprite.play("idle")
		PlayerState.RUN:
			animated_sprite.play("run")
		PlayerState.JUMP:
			animated_sprite.play("jump")
		PlayerState.FALL:
			animated_sprite.play("fall")
		PlayerState.WALL_SLIDE:
			animated_sprite.play("wall_slide")
		PlayerState.DASH:
			animated_sprite.play("dash")
