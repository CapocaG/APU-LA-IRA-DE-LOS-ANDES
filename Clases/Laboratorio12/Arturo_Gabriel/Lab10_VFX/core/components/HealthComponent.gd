class_name HealthComponent
extends Node
signal health_changed(current: float, maximum: float)
signal damaged(amount: float)
signal healed(amount: float)
signal died
@export var max_health: float = 100.0
var current_health: float
func _ready() -> void:
	reset_health()

func configure_from_stats(stats: CharacterStats) -> void:
	max_health = maxf(1.0, stats.max_health)
	reset_health()
func take_damage(amount: float) -> void:
	if current_health <= 0.0 or amount <= 0.0:
		return
	var applied_damage := minf(amount, current_health)
	current_health -= applied_damage
	damaged.emit(applied_damage)
	health_changed.emit(current_health, max_health)
	if current_health <= 0.0:
		died.emit()
func heal(amount: float) -> void:
	if current_health <= 0.0 or amount <= 0.0:
		return
	var restored := minf(amount, max_health - current_health)
	if restored <= 0.0:
		return
	current_health += restored
	healed.emit(restored)
	health_changed.emit(current_health, max_health)


func reset_health() -> void:
	current_health = max_health
	health_changed.emit(current_health, max_health)
