class_name VFXBurst
extends Node2D

@export var emitters: Array[GPUParticles2D] = []
@export var flash_light: PointLight2D
@export var light_peak: float = 1.85

var critical := false

func _ready() -> void:
	var duration := 0.24
	for emitter in emitters:
		if critical:
			emitter.amount = roundi(emitter.amount * 1.65)
			emitter.modulate = Color("#ff935f")
		emitter.restart()
		emitter.emitting = true
		duration = maxf(duration, emitter.lifetime + 0.18)
	if flash_light:
		var peak := light_peak * (1.52 if critical else 1.0)
		flash_light.energy = 0.0
		flash_light.enabled = true
		var flash := create_tween()
		flash.tween_property(flash_light, "energy", peak, 0.045).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		flash.tween_property(flash_light, "energy", 0.0, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		flash.tween_property(flash_light, "enabled", false, 0.0)
	await get_tree().create_timer(duration, false).timeout
	queue_free()
