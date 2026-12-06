extends Node2D

const PICKUP_SCENE := preload("res://scenes/player/power_up.tscn")
const REWARD_ID := "level2_senda_tallada_illa"

@onready var reward_marker: Marker2D = $RewardPosition
@onready var discovery_label: Label = $DiscoveryLabel
@onready var reward_ring: Line2D = $RewardRing

var reward_spawned := false
var nearby_local_player: Node2D

func _ready() -> void:
	set_process(false)

func _on_reward_area_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player") or body.is_dead():
		return

	if not LanSession.active or body.is_multiplayer_authority():
		nearby_local_player = body
		discovery_label.show()
		_update_discovery()
		set_process(true)

	if reward_spawned or PlayerData.collected_pickups.has(REWARD_ID):
		return
	if LanSession.active and not multiplayer.is_server():
		return

	reward_spawned = true
	_spawn_reward.call_deferred()

func _on_reward_area_body_exited(body: Node2D) -> void:
	if body == nearby_local_player:
		_hide_discovery()

func _process(_delta: float) -> void:
	if not is_instance_valid(nearby_local_player):
		_hide_discovery()
		return
	_update_discovery()

func _update_discovery() -> void:
	var collected := PlayerData.collected_pickups.has(REWARD_ID)
	var text := "Senda Tallada\nIlla recogida" if collected else "Senda Tallada\nRecoge la Illa"
	if discovery_label.text != text:
		discovery_label.text = text
	reward_ring.visible = not collected

func _hide_discovery() -> void:
	nearby_local_player = null
	discovery_label.hide()
	reward_ring.hide()
	set_process(false)

func _spawn_reward() -> void:
	var pickup := PICKUP_SCENE.instantiate()
	pickup.name = "IllaSecreta"
	pickup.pickup_id = REWARD_ID
	pickup.power_type = pickup.PowerType.ILLA
	pickup.pickup_delay = 0.45
	pickup.position = reward_marker.position
	add_child(pickup)
