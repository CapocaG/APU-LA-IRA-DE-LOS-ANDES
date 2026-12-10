class_name VFXSpawner
extends Node

const HIT := preload("res://scenes/vfx/fx_hit.tscn")
const LAND := preload("res://scenes/vfx/fx_land_dust.tscn")
const DEATH := preload("res://scenes/vfx/fx_death.tscn")

func spawn_hit(position: Vector2, direction: Vector2, critical: bool) -> VFXBurst:
	return _spawn(HIT, position, direction.angle(), critical)

func spawn_dust(position: Vector2) -> VFXBurst:
	return _spawn(LAND, position, 0.0, false)

func spawn_death(position: Vector2) -> VFXBurst:
	return _spawn(DEATH, position, 0.0, false)

func _spawn(scene: PackedScene, position: Vector2, angle: float, critical: bool) -> VFXBurst:
	var effect := scene.instantiate() as VFXBurst
	effect.critical = critical
	# El spawner no aplica ninguna transformación, por lo que el efecto recibe
	# coordenadas de mundo antes de iniciar la emisión en _ready().
	effect.position = position
	effect.rotation = angle
	add_child(effect)
	return effect
