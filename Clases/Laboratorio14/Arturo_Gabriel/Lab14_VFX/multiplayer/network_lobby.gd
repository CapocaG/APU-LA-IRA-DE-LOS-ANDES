extends Node2D

@onready var game: Node2D = $GameLAN
@onready var address: LineEdit = %Address
@onready var port: SpinBox = %Port
@onready var player_name: LineEdit = %PlayerName

func _ready() -> void:
	%Host.pressed.connect(func(): NetworkManager.host(int(port.value), player_name.text))
	%Join.pressed.connect(func(): NetworkManager.join(address.text, int(port.value), player_name.text))
	%Disconnect.pressed.connect(func(): NetworkManager.disconnect_session())
	%Cancel.pressed.connect(func(): NetworkManager.disconnect_session("Conexión cancelada."))
	%Campaign.pressed.connect(func(): SceneFlow.go_to(&"menu"))
	NetworkManager.status_changed.connect(_refresh)
	game.roster_changed.connect(_refresh)
	_refresh()
	%Host.grab_focus()

func _refresh() -> void:
	if not is_inside_tree() or not %Host.is_inside_tree():
		return
	var online := NetworkManager.is_playing()
	var connecting := NetworkManager.state == NetworkManager.State.CONNECTING
	%Menu.visible = not online
	%ArenaHUD.visible = online
	%Status.text = NetworkManager.message
	%Host.disabled = connecting
	%Join.disabled = connecting
	%Campaign.disabled = connecting
	%Cancel.visible = connecting
	if not online:
		if not connecting and get_viewport().gui_get_focus_owner() == null:
			%Host.grab_focus()
		return
	var focus_owner := get_viewport().gui_get_focus_owner()
	if focus_owner:
		focus_owner.release_focus()
	%Role.text = "%s   ·   Peer #%d" % [NetworkManager.role_name(), multiplayer.get_unique_id()]
	var actors := game.get_node("Players").get_children()
	actors.sort_custom(func(a: PlayerNet, b: PlayerNet): return a.slot < b.slot)
	var entries := PackedStringArray()
	for actor: PlayerNet in actors:
		entries.append("%s  #%d" % [actor.player_name, actor.peer_id])
	%Roster.text = "Jugadores %d / %d\n%s" % [actors.size(), NetworkManager.MAX_PLAYERS, "\n".join(entries)]

func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and (event.physical_keycode == KEY_ESCAPE or event.keycode == KEY_ESCAPE):
		if NetworkManager.state != NetworkManager.State.OFFLINE:
			NetworkManager.disconnect_session()
			get_viewport().set_input_as_handled()

func _exit_tree() -> void:
	if NetworkManager.state != NetworkManager.State.OFFLINE:
		NetworkManager.disconnect_session()
