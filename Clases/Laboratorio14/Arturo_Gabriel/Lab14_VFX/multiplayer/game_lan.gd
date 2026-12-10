extends Node2D

const PLAYER := preload("res://multiplayer/player_net.tscn")

@onready var players: Node2D = $Players
@onready var spawner: MultiplayerSpawner = $MultiplayerSpawner
@onready var points: Node2D = $SpawnPoints

func _ready() -> void:
	spawner.spawn_function = _make_player
	NetworkManager.participant_registered.connect(_spawn_player)
	NetworkManager.participant_left.connect(_remove_player)
	NetworkManager.session_ended.connect(_clear_players)
	players.child_entered_tree.connect(_on_player_changed)
	players.child_exiting_tree.connect(_on_player_changed)

func _make_player(payload: Variant) -> Node:
	var actor := PLAYER.instantiate() as PlayerNet
	actor.peer_id = int(payload.peer_id)
	actor.name = str(actor.peer_id)
	actor.player_name = payload.display_name
	actor.slot = int(payload.slot)
	actor.position = points.get_child(actor.slot).position
	actor.set_multiplayer_authority(actor.peer_id)
	return actor

func _spawn_player(id: int, player_name: String) -> void:
	if not multiplayer.is_server() or players.has_node(str(id)):
		return
	var occupied: Array[int] = []
	for actor: PlayerNet in players.get_children():
		occupied.append(actor.slot)
	for i in points.get_child_count():
		if not i in occupied:
			spawner.spawn({"peer_id": id, "display_name": player_name, "slot": i})
			return

func _remove_player(id: int) -> void:
	var actor := players.get_node_or_null(str(id))
	if actor:
		actor.queue_free()

func _clear_players() -> void:
	for actor in players.get_children():
		actor.queue_free()

signal roster_changed

func _on_player_changed(_actor: Node) -> void:
	roster_changed.emit.call_deferred()
