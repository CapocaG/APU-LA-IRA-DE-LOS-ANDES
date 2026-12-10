class_name HurtboxComponent
extends Area2D

signal hit_received(attack: AttackData, direction: Vector2)
signal damage_applied(attack: AttackData, direction: Vector2)

@export var health_component: HealthComponent

var invulnerability_remaining: float = 0.0

func _physics_process(delta: float) -> void:
	invulnerability_remaining = maxf(0.0, invulnerability_remaining - delta)

func receive_hit(attack: AttackData, direction: Vector2) -> void:
	if invulnerability_remaining > 0.0 or attack == null:
		return
	if health_component == null or health_component.current_health <= 0.0:
		return
	invulnerability_remaining = maxf(0.0, attack.invulnerability_time)
	var old_health := health_component.current_health
	health_component.take_damage(attack.damage)
	if health_component.current_health < old_health:
		damage_applied.emit(attack, direction)
	if health_component.current_health > 0.0:
		hit_received.emit(attack, direction)
