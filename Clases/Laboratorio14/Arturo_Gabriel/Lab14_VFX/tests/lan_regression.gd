extends SceneTree

var failures := 0
var role: String
var port: int
var folder: String
var network: Node
var players: Node2D

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, text: String) -> void:
	print("PASS " if ok else "FAIL ", text)
	if not ok:
		failures += 1

func wait_until(condition: Callable, seconds := 10.0) -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if condition.call():
			return true
	return false

func mark(id: String) -> void:
	var file := FileAccess.open(folder.path_join(id), FileAccess.WRITE)
	file.store_string("ok")

func seen(id: String) -> bool:
	return FileAccess.file_exists(folder.path_join(id))

func by_label(value: String) -> PlayerNet:
	for actor: PlayerNet in players.get_children():
		if actor.player_name == value:
			return actor
	return null

func moved_up(label_name: String) -> bool:
	var actor := by_label(label_name)
	if not actor:
		return false
	var origin: Marker2D = current_scene.get_node("GameLAN/SpawnPoints").get_child(actor.slot)
	return actor.global_position.y < origin.position.y - 49.0

func move(action: StringName) -> void:
	Input.action_press(action)
	await create_timer(0.48).timeout
	Input.action_release(action)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3:
		quit(2)
		return
	role = args[0]
	port = int(args[1])
	folder = args[2]
	change_scene_to_file("res://multiplayer/network_menu.tscn")
	await scene_changed
	await process_frame
	network = root.get_node("NetworkManager")
	players = current_scene.get_node("GameLAN/Players")

	if role == "missing":
		check(not network.join("no-es-ip", port, "Prueba"), "invalid address rejected")
		check(not network.join("127.0.0.1", 12, "Prueba"), "invalid port rejected")
		check(network.join("127.0.0.1", port, "Prueba"), "connection attempt accepted with valid address")
		check(await wait_until(func(): return network.state == network.State.OFFLINE, 7.0), "unavailable host returns to menu")
		check(current_scene.get_node("%Menu").visible and not network.message.is_empty(), "connection error is visible")
		quit(1 if failures else 0)
		return

	if role == "Host":
		check(network.host(port, role), "host starts ENet")
		if failures:
			quit(1)
			return
		check(players.has_node("1"), "host actor created")
		mark("host-bound")
	else:
		check(await wait_until(func(): return seen("host-bound")), "host is ready")
		check(network.join("127.0.0.1", port, role), "join via localhost")
		check(await wait_until(func(): return network.state == network.State.CLIENT), "connected as client")

	check(await wait_until(func(): return players.get_child_count() == 4), "four participants replicated")
	if failures:
		quit(1)
		return
	var ids := {}
	var slots := {}
	var cameras := 0
	for actor: PlayerNet in players.get_children():
		ids[actor.peer_id] = true
		slots[actor.slot] = true
		var expected := actor.peer_id == current_scene.multiplayer.get_unique_id()
		var camera: Camera2D = actor.get_node("Camera2D")
		cameras += int(camera.enabled)
		check(actor.local == expected and actor.is_physics_processing() == expected and camera.enabled == expected, "owner controls actor and camera %s" % actor.name)
	check(ids.size() == 4 and slots.size() == 4 and cameras == 1, "unique peer IDs and spawn slots")
	mark(role + "-ready")
	if role == "Host":
		check(await wait_until(func(): return seen("ClientA-ready") and seen("ClientB-ready") and seen("ClientC-ready")), "clients see complete roster")
		Input.action_press("move_right")
		await create_timer(0.30).timeout
		mark("host-live")
		await create_timer(0.59).timeout
		Input.action_release("move_right")
		check(await wait_until(func(): return seen("ClientA-host-moved") and seen("ClientB-host-moved") and seen("ClientC-host-moved")), "all clients see host displacement")
		mark("move-clients")
		check(await wait_until(func():
			return moved_up("ClientA") and moved_up("ClientB") and moved_up("ClientC")
		), "host sees movement from all clients")
		check(await wait_until(func(): return seen("ClientA-moved") and seen("ClientB-moved") and seen("ClientC-moved")), "clients finished their input")
		mark("leave-one")
		check(await wait_until(func(): return players.get_child_count() == 3 and by_label("ClientA") == null), "host despawns disconnected client")
		mark("server-stopping")
		network.disconnect_session()
		await create_timer(0.2).timeout
	else:
		check(await wait_until(func(): return seen("host-live") and by_label("Host").global_position.x > 269), "client observes replicated host movement")
		mark(role + "-host-moved")
		check(await wait_until(func(): return seen("move-clients")), "host finished first movement")
		await move("move_up")
		mark(role + "-moved")
		check(await wait_until(func(): return seen("leave-one")), "host confirmed client movement")
		if role == "ClientA":
			network.disconnect_session()
			check(await wait_until(func(): return players.get_child_count() == 0), "client clears actors on manual disconnect")
		else:
			check(await wait_until(func(): return seen("server-stopping") and network.state == network.State.OFFLINE), "client detects host shutdown")
			check(current_scene.get_node("%Menu").visible, "client returns to connection menu")
	quit(1 if failures else 0)

