class_name VFXActorFeedback
extends Node

const BASE_MATERIAL := preload("res://materials/actor_feedback.tres")
const DASH_TRAIL := preload("res://scenes/vfx/dash_trail.tscn")

@export var actor: Node2D
@export var visuals: CanvasItem
@export var hurtbox: HurtboxComponent
@export var health: HealthComponent
@export var spawner: VFXSpawner
@export var camera: MathCamera
@export var critical_damage: float = 30.0
@export var flash_time: float = 0.19
@export var dissolve_time: float = 0.61

var actor_material: ShaderMaterial
var flash_tween: Tween
var dissolve_tween: Tween
var dash_trail: GPUParticles2D
var dissolving := false

func _ready() -> void:
	if not actor or not visuals or not hurtbox or not health or not spawner:
		return
	actor_material = BASE_MATERIAL.duplicate() as ShaderMaterial
	actor_material.set_shader_parameter("hit_flash", 0.0)
	actor_material.set_shader_parameter("threshold", 0.0)
	actor_material.set_shader_parameter("use_local_noise", not actor is CombatPlayer)
	visuals.material = actor_material
	for child in visuals.get_children():
		if child is CanvasItem:
			child.use_parent_material = true
	hurtbox.damage_applied.connect(_on_damage)
	health.died.connect(_on_death)
	if actor is CombatPlayer:
		dash_trail = DASH_TRAIL.instantiate() as GPUParticles2D
		actor.add_child(dash_trail)
		actor.dash_feedback_changed.connect(_on_dash)
		actor.landed.connect(_on_land)

func _on_damage(attack: AttackData, direction: Vector2) -> void:
	var critical := attack.damage >= critical_damage
	spawner.spawn_hit(hurtbox.global_position, direction, critical)
	if camera:
		camera.trigger_shake(5.0 if critical else 2.6)
	if not dissolving:
		_flash()

func _flash() -> void:
	if flash_tween:
		flash_tween.kill()
	actor_material.set_shader_parameter("hit_flash", 0.94)
	flash_tween = create_tween()
	flash_tween.tween_method(_set_flash, 0.94, 0.0, flash_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _set_flash(value: float) -> void:
	actor_material.set_shader_parameter("hit_flash", value)

func _on_dash(active: bool, direction: float) -> void:
	if active:
		dash_trail.position = Vector2(-direction * 12.0, 6.0)
		dash_trail.rotation = 0.0 if direction < 0.0 else PI
	dash_trail.emitting = active

func _on_land(position: Vector2, strength: float) -> void:
	if strength >= 95.0:
		spawner.spawn_dust(position)

func _on_death() -> void:
	dissolving = true
	if flash_tween:
		flash_tween.kill()
	_set_flash(0.0)
	spawner.spawn_death(actor.global_position)
	dissolve_tween = create_tween()
	dissolve_tween.tween_method(_set_dissolve, 0.0, 1.0, dissolve_time)
	dissolve_tween.tween_callback(visuals.hide)

func _set_dissolve(value: float) -> void:
	actor_material.set_shader_parameter("threshold", value)

