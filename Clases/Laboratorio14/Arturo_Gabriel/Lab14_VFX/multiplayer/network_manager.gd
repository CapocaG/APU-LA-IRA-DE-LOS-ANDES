extends Node

signal status_changed
signal session_started
signal session_ended
signal participant_registered(peer_id: int, display_name: String)
signal participant_left(peer_id: int)

enum State { OFFLINE, CONNECTING, HOST, CLIENT }
const MAX_PLAYERS := 4
const DEFAULT_PORT := 7000
const TIMEOUT := 5.0

var state := State.OFFLINE
var message := "Crea una partida o conecta con un anfitrión."
var display_name := "Jugador"
var registered: Dictionary = {}
var transport: ENetMultiplayerPeer
var connection_generation := 0

func _ready() -> void:
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)

func host(port: int, requested_name: String) -> bool:
	if state != State.OFFLINE:
		return false
	if not _valid_port(port):
		_set_message("El puerto debe estar entre 1024 y 65535.")
		return false
	var new_transport := ENetMultiplayerPeer.new()
	var error := new_transport.create_server(port, MAX_PLAYERS - 1)
	if error != OK:
		_set_message("No se pudo abrir el puerto UDP %d (%s)." % [port, error_string(error)])
		return false
	display_name = _sanitize_name(requested_name)
	transport = new_transport
	multiplayer.multiplayer_peer = transport
	state = State.HOST
	session_started.emit()
	_register(1, display_name)
	_set_message("Anfitrión activo en UDP %d." % port)
	return true

func join(address: String, port: int, requested_name: String) -> bool:
	if state != State.OFFLINE:
		return false
	address = address.strip_edges()
	if not _valid_port(port) or (not address.is_valid_ip_address() and address != "localhost"):
		_set_message("Escribe una IP válida y un puerto entre 1024 y 65535.")
		return false
	var new_transport := ENetMultiplayerPeer.new()
	var error := new_transport.create_client(address, port)
	if error != OK:
		_set_message("No se pudo iniciar la conexión (%s)." % error_string(error))
		return false
	display_name = _sanitize_name(requested_name)
	transport = new_transport
	state = State.CONNECTING
	multiplayer.multiplayer_peer = transport
	_set_message("Conectando con %s:%d…" % [address, port])
	connection_generation += 1
	_wait_for_connection(connection_generation)
	return true

func _wait_for_connection(generation: int) -> void:
	await get_tree().create_timer(TIMEOUT).timeout
	if state == State.CONNECTING and generation == connection_generation:
		disconnect_session("Sin respuesta del anfitrión. Comprueba la IP y el puerto.")

func disconnect_session(reason: String = "Te desconectaste de la partida.") -> void:
	if state == State.OFFLINE:
		return
	connection_generation += 1
	state = State.OFFLINE
	if transport:
		transport.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	transport = null
	registered.clear()
	session_ended.emit()
	_set_message(reason)

func _on_connected() -> void:
	if state != State.CONNECTING:
		return
	state = State.CLIENT
	session_started.emit()
	_register_remote.rpc_id(1, display_name)
	_set_message("Conectado. Tu peer ID es %d." % multiplayer.get_unique_id())

func _on_connection_failed() -> void:
	if state == State.CONNECTING:
		disconnect_session("No se pudo conectar con el anfitrión.")

func _on_server_disconnected() -> void:
	if state != State.OFFLINE:
		disconnect_session("El anfitrión cerró la partida.")

func _on_peer_disconnected(id: int) -> void:
	if state == State.HOST and registered.erase(id):
		participant_left.emit(id)

@rpc("any_peer", "call_remote", "reliable")
func _register_remote(requested_name: String) -> void:
	if state != State.HOST:
		return
	var id := multiplayer.get_remote_sender_id()
	if id > 1 and multiplayer.get_peers().has(id):
		_register(id, _sanitize_name(requested_name))

func _register(id: int, user_name: String) -> void:
	if registered.has(id) or registered.size() >= MAX_PLAYERS:
		return
	registered[id] = true
	participant_registered.emit(id, user_name)

func _sanitize_name(value: String) -> String:
	var cleaned := ""
	for c in value.left(64):
		if c.unicode_at(0) >= 32 and c.unicode_at(0) != 127:
			cleaned += c
	cleaned = cleaned.strip_edges().left(18)
	return cleaned if not cleaned.is_empty() else "Jugador"

func _set_message(value: String) -> void:
	message = value
	status_changed.emit()

func _valid_port(port: int) -> bool:
	return port >= 1024 and port <= 65535

func is_playing() -> bool:
	return state in [State.HOST, State.CLIENT]

func role_name() -> String:
	return "Anfitrión" if state == State.HOST else "Cliente"
