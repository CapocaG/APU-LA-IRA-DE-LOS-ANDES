extends CharacterBody2D

@export var blink_on_damage: bool = true

@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var visuals: Node2D = $Visuals

var hurt_remaining: float = 0.0

func _ready() -> void:
	hurtbox.hit_received.connect(_on_hit_received)
	health.died.connect(_on_died)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += 1500.0 * delta
	hurt_remaining = maxf(0.0, hurt_remaining - delta)
	if hurt_remaining <= 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 850.0 * delta)
	move_and_slide()
	if blink_on_damage:
		visuals.modulate = Color.SALMON if hurt_remaining > 0.0 else Color.WHITE
		visuals.visible = int(ceil(hurtbox.invulnerability_remaining / 0.06)) % 2 == 0

func _on_hit_received(attack: AttackData, direction: Vector2) -> void:
	velocity = direction * attack.knockback_force
	hurt_remaining = attack.hitstun_time

func _on_died() -> void:
	set_physics_process(false)
	hurtbox.set_deferred("monitorable", false)
	velocity = Vector2.ZERO
	visuals.show()
	visuals.modulate = Color(0.55, 0.58, 0.66)
	var collapse := create_tween().set_parallel()
	collapse.tween_property(visuals, "rotation", PI / 2.0, 0.23)
	collapse.tween_property(visuals, "position:y", 10.0, 0.23)
