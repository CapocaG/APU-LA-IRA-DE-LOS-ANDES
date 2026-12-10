class_name PlayerNet
extends CharacterBody2D

const SPEED := 235.0
const COLORS := [Color("#67e5cf"), Color("#fbb569"), Color("#aab9ff"), Color("#f28dac")]

var peer_id: int
var player_name: String
var slot: int
var running := false
var facing := Vector2.RIGHT
var local := false
var cadence := 0.0

func _ready() -> void:
	local = is_multiplayer_authority()
	$Camera2D.enabled = local
	if local:
		$Camera2D.global_position = Vector2(640, 360)
		$Camera2D.make_current()
	set_physics_process(local)
	$Name.text = "%s · tú" % player_name if local else player_name
	$Name.modulate = COLORS[slot]
	$Peer.text = "#%d" % peer_id

func _physics_process(_delta: float) -> void:
	if multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	running = direction != Vector2.ZERO
	if running:
		facing = direction
	velocity = direction * SPEED
	move_and_slide()

func _process(delta: float) -> void:
	if running:
		cadence += delta * 13.0
	queue_redraw()

func _draw() -> void:
	var color: Color = COLORS[slot]
	var drift := sin(cadence) * 2.4 if running else 0.0
	draw_circle(Vector2(0, 7), 18.0, Color(color, 0.14), true, -1.0, true)
	if local:
		draw_arc(Vector2.ZERO, 21.0, 0.0, TAU, 40, Color(color, 0.64), 1.4, true)
	var hull := PackedVector2Array([Vector2(-12,-9),Vector2(0,-15),Vector2(12,-9),Vector2(12,9),Vector2(0,15),Vector2(-12,9)])
	for i in hull.size():
		hull[i] += Vector2(0, drift)
	draw_colored_polygon(hull, color.darkened(0.30))
	draw_circle(Vector2(0, drift), 9.0, color, true, -1.0, true)
	draw_line(Vector2(0, drift), Vector2(0, drift) + facing * 13.0, Color("#f1faff"), 2.5, true)

