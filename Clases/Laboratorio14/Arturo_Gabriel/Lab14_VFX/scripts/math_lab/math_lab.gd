extends Node2D

const PROJECTILE_SCENE := preload("res://scenes/math_lab/ballistic_projectile.tscn")
const GOLD := Color("#f9c577")
const MINT := Color("#69e7cc")
const LILAC := Color("#a6b6ff")
const GRID := Color("#294159")
const PANEL := Color("#111f32")
const EDGE := Color("#263c54")
const SENSOR_AREA := Rect2(665.0, 151.0, 554.0, 201.0)

@export_range(1.0, 1300.0, 1.0) var projectile_speed := 550.0
@export_range(0.0, 2000.0, 1.0) var gravity_strength := 900.0
@export_range(0.0, 2000.0, 1.0) var low_gravity_strength := 280.0
@export_range(0.0, 24.0, 0.5) var shake_intensity := 9.0
@export var show_trajectory := true

@onready var launch_point: Marker2D = $LaunchPoint
@onready var game_camera: MathCamera = $Camera2D
@onready var orbit_center: Marker2D = $OrbitCenter
@onready var orbiter := $Orbiter
@onready var wave := $WaveTrap
@onready var sensor := $VisionGuard
@onready var launcher := $LaunchPoint/Launcher

var screen_pointer := Vector2.INF
var aimed_at := Vector2(978.0, 497.0)
var gravity_mode := 0
var orbit_mode := 0
var wave_mode := 0
var pulse: Tween

func _ready() -> void:
	$CanvasLayer/GravityButton.pressed.connect(_cycle_gravity)
	$CanvasLayer/TrajectoryButton.pressed.connect(_toggle_trajectory)
	_update_readouts()

func _process(_delta: float) -> void:
	if screen_pointer.is_finite():
		aimed_at = _screen_to_world(screen_pointer)
		if SENSOR_AREA.has_point(aimed_at):
			sensor.set_target(aimed_at)
	var aim := _initial_velocity(aimed_at)
	if aim != Vector2.ZERO:
		launcher.rotation = aim.angle()
	_update_readouts()
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		screen_pointer = event.position

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		screen_pointer = event.position
		_fire_at(_screen_to_world(event.position))
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode if event.physical_keycode != 0 else event.keycode:
			KEY_SPACE:
				game_camera.trigger_shake(shake_intensity)
			KEY_G:
				_cycle_gravity()
			KEY_T:
				_toggle_trajectory()
			KEY_O:
				_cycle_orbit()
			KEY_W:
				_cycle_wave()

func _screen_to_world(point: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * point

func _fire_at(target: Vector2) -> BallisticProjectile:
	var speed := _initial_velocity(target)
	if speed == Vector2.ZERO:
		return null
	var projectile := PROJECTILE_SCENE.instantiate() as BallisticProjectile
	projectile.tint = _gravity_color()
	$Projectiles.add_child(projectile)
	projectile.launch(launch_point.global_position, speed, Vector2(0.0, _gravity()))
	_flash_launcher()
	return projectile

func _initial_velocity(target: Vector2) -> Vector2:
	var displacement := target - launch_point.global_position
	if displacement.length_squared() < 0.0001:
		return Vector2.ZERO
	# La dirección unitaria desacopla la rapidez inicial de la distancia al cursor.
	return displacement.normalized() * projectile_speed

func _gravity() -> float:
	match gravity_mode:
		1:
			return low_gravity_strength
		2:
			return 0.0
		_:
			return gravity_strength

func _gravity_color() -> Color:
	return [GOLD, MINT, LILAC][gravity_mode]

func _cycle_gravity() -> void:
	gravity_mode = (gravity_mode + 1) % 3

func _toggle_trajectory() -> void:
	show_trajectory = not show_trajectory

func _cycle_orbit() -> void:
	orbit_mode = (orbit_mode + 1) % 3
	var parameters: Vector3 = [
		Vector3(175.0, 85.0, 1.2), Vector3(105.0, 105.0, 1.2), Vector3(200.0, 63.0, -1.2)
	][orbit_mode]
	for satellite: Node2D in [orbiter, $OrbiterB, $OrbiterC]:
		satellite.radius_x = parameters.x
		satellite.radius_y = parameters.y
		satellite.angular_speed = parameters.z

func _cycle_wave() -> void:
	wave_mode = (wave_mode + 1) % 3
	wave.amplitude = 0.0 if wave_mode == 2 else 48.0
	wave.frequency_hz = 2.2 if wave_mode == 1 else 1.1

func _flash_launcher() -> void:
	if pulse:
		pulse.kill()
	launcher.scale = Vector2.ONE
	pulse = create_tween()
	pulse.tween_property(launcher, "scale", Vector2(1.33, 1.33), 0.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	pulse.tween_property(launcher, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _update_readouts() -> void:
	$CanvasLayer/OrbitValues.text = "rx %.0f px    ry %.0f px    ω %+.1f rad/s" % [orbiter.radius_x, orbiter.radius_y, orbiter.angular_speed]
	$CanvasLayer/WaveValues.text = "A %.0f px    f %.2f Hz    vx %.0f px/s" % [wave.amplitude, wave.frequency_hz, wave.speed_x]
	$CanvasLayer/VisionValues.text = "Detectado" if sensor.detected else "Fuera del cono o del alcance"
	$CanvasLayer/VisionValues.modulate = MINT if sensor.detected else LILAC
	$CanvasLayer/DotValues.text = "dot %+.2f    alcance %.0f px    cono %.0f°" % [sensor.aim_dot, sensor.sight_range, sensor.half_angle_degrees * 2.0]
	var aim := _initial_velocity(aimed_at)
	$CanvasLayer/BallisticValues.text = "v₀ %.0f px/s    θ %+.0f°    g %.0f px/s²" % [
		projectile_speed, rad_to_deg(aim.angle()), _gravity()
	]
	$CanvasLayer/GravityButton.text = "G   Gravedad  %.0f" % _gravity()
	$CanvasLayer/TrajectoryButton.text = "T   Trayectoria  %s" % ("visible" if show_trajectory else "oculta")

func _draw() -> void:
	draw_rect(Rect2(-1500.0, -1500.0, 4400.0, 3800.0), Color("#0a1423"))
	_panel(Rect2(32, 74, 598, 310))
	_panel(Rect2(650, 74, 598, 310))
	_panel(Rect2(32, 400, 598, 264))
	_panel(Rect2(650, 400, 598, 264))
	if not is_instance_valid(orbiter):
		return
	_draw_orbit()
	_draw_wave()
	_draw_trajectory()

func _panel(rect: Rect2) -> void:
	draw_rect(rect, PANEL)
	draw_rect(rect, EDGE, false, 1.0)
	draw_line(rect.position, rect.position + Vector2(86, 0), Color("#385575"), 1.5, true)

func _draw_orbit() -> void:
	var center := to_local(orbit_center.global_position)
	var contour := PackedVector2Array()
	for i in range(97):
		var theta := i * TAU / 96.0
		contour.append(center + Vector2(orbiter.radius_x * cos(theta), orbiter.radius_y * sin(theta)))
	draw_dashed_line(center - Vector2(223, 0), center + Vector2(223, 0), GRID, 1.0, 5.0)
	draw_dashed_line(center - Vector2(0, 112), center + Vector2(0, 112), GRID, 1.0, 5.0)
	draw_polyline(contour, Color("#7086a7"), 1.55, true)
	for satellite: Node2D in [orbiter, $OrbiterB, $OrbiterC]:
		draw_line(center, to_local(satellite.global_position), Color(satellite.tint, 0.23), 1.0, true)
	draw_circle(center, 9.0, Color("#294159"), true, -1.0, true)
	draw_circle(center, 3.7, Color("#d2e3f1"), true, -1.0, true)

func _draw_wave() -> void:
	var origin := to_local(wave.origin)
	var end := origin + Vector2(wave.travel_distance, 0.0)
	draw_dashed_line(origin, end, GRID, 1.0, 6.0)
	if wave.speed_x <= 0.0 or wave.travel_distance <= 0.0:
		return
	var curve := PackedVector2Array()
	for i in range(121):
		var distance_x: float = wave.travel_distance * i / 120.0
		var time: float = distance_x / wave.speed_x
		curve.append(origin + Vector2(distance_x, wave.offset_at(time).y))
	draw_polyline(curve, Color(MINT, 0.50), 1.5, true)
	var current := to_local(wave.global_position)
	draw_line(Vector2(current.x, origin.y), current, Color(MINT, 0.55), 1.0, true)

func _draw_trajectory() -> void:
	if not show_trajectory:
		return
	var start := launch_point.global_position
	var speed := _initial_velocity(aimed_at)
	if speed == Vector2.ZERO:
		return
	draw_line(to_local(start), to_local(start + speed.normalized() * 53.0), _gravity_color(), 1.7, true)
	for i in range(1, 30):
		var time := i * 0.07
		var point := to_local(BallisticProjectile.position_at(start, speed, Vector2(0, _gravity()), time))
		if not Rect2(663, 480, 575, 143).has_point(point):
			break
		draw_circle(point, maxf(1.4, 3.2 - time), Color(_gravity_color(), 0.65), true, -1.0, true)
