class_name NavigationTarget
extends CharacterBody2D

signal defeated

@export var tracking: bool = true
@export var threatening: bool = false

@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var hitbox: HitboxComponent = $AttackPivot/SwordHitbox

var facing := Vector2.RIGHT
var attack_left := 0.0
var hurt_left := 0.0

func _ready() -> void:
	health.died.connect(_on_died)
	hurtbox.hit_received.connect(_on_hit_received)

func _physics_process(delta: float) -> void:
	if health.current_health <= 0.0:
		return
	if hurt_left > 0.0:
		hurt_left -= delta
		move_and_slide()
		return

	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if attack_left > 0.0:
		attack_left = maxf(0.0, attack_left - delta)
		var active := attack_left > 0.12 and attack_left <= 0.29
		if active and not hitbox.active:
			hitbox.begin_attack()
		elif not active and hitbox.active:
			hitbox.end_attack()
		$AttackPivot/Arc.visible = active
		velocity = Vector2.ZERO
	else:
		if direction != Vector2.ZERO:
			facing = direction
			$AttackPivot.rotation = facing.angle()
		velocity = direction * 225.0
		if Input.is_action_just_pressed("attack"):
			attack_left = 0.40
			velocity = Vector2.ZERO
	move_and_slide()

func warp(destination: Vector2) -> void:
	global_position = destination
	reset_physics_interpolation()
	velocity = Vector2.ZERO

func respawn_at(destination: Vector2) -> void:
	warp(destination)
	hurt_left = 0.0
	hurtbox.invulnerability_remaining = 0.0
	$Hull.show()
	$AttackPivot.show()
	health.reset_health()

func _on_hit_received(attack: AttackData, direction: Vector2) -> void:
	_cancel_attack()
	hurt_left = attack.hitstun_time
	velocity = direction * attack.knockback_force

func _on_died() -> void:
	_cancel_attack()
	velocity = Vector2.ZERO
	$Hull.hide()
	$AttackPivot.hide()
	defeated.emit()

func _cancel_attack() -> void:
	attack_left = 0.0
	hitbox.end_attack()
	$AttackPivot/Arc.hide()
