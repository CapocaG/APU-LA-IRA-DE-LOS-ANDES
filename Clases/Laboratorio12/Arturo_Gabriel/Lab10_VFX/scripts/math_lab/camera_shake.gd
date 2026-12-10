class_name MathCamera
extends Camera2D

@export_range(0.1, 35.0, 0.1) var decay_rate := 8.0
@export_range(0.1, 80.0, 0.1) var shake_frequency_x := 22.0
@export_range(0.1, 80.0, 0.1) var shake_frequency_y := 31.0

var shake_time := 0.0
var shake_strength := 0.0

func trigger_shake(strength: float) -> void:
	if strength <= 0.0:
		return
	if is_zero_approx(shake_strength):
		shake_time = 0.0
	shake_strength = maxf(shake_strength, strength)

func _process(delta: float) -> void:
	if shake_strength == 0.0:
		return
	shake_time += delta
	# El producto de factores exponenciales conserva el decaimiento al dividir el tiempo.
	shake_strength *= exp(-decay_rate * delta)
	if shake_strength < 0.05:
		shake_strength = 0.0
		offset = Vector2.ZERO
		return
	offset = Vector2(
		sin(shake_time * shake_frequency_x), sin(shake_time * shake_frequency_y)
	) * shake_strength
