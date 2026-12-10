class_name HealthHUD
extends Control

@export var health_component: HealthComponent

@onready var health_bar: ProgressBar = $HealthBar
@onready var readout: Label = get_node_or_null("Readout")

var observed: HealthComponent

func _ready() -> void:
	bind_health(health_component)

func bind_health(source: HealthComponent) -> void:
	if is_instance_valid(observed) and observed.health_changed.is_connected(_on_health_changed):
		observed.health_changed.disconnect(_on_health_changed)
	observed = source
	if not is_instance_valid(observed):
		_on_health_changed(0.0, 1.0)
		return
	observed.health_changed.connect(_on_health_changed)
	_on_health_changed(observed.current_health, observed.max_health)

func _on_health_changed(current: float, maximum: float) -> void:
	health_bar.max_value = maximum
	health_bar.value = current
	if readout:
		readout.text = "Vida  %d / %d" % [current, maximum]
