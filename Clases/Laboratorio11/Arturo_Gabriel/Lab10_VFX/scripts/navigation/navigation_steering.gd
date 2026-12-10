class_name NavigationSteering
extends RefCounted

static func seek(origin: Vector2, target: Vector2, speed: float) -> Vector2:
	return origin.direction_to(target) * speed

static func arrive(origin: Vector2, target: Vector2, speed: float, slow_radius: float) -> Vector2:
	var strength := clampf(origin.distance_to(target) / slow_radius, 0.15, 1.0)
	return seek(origin, target, speed * strength)

static func flee(origin: Vector2, threat: Vector2, speed: float) -> Vector2:
	return seek(threat, origin, speed)

static func wander_heading(heading: Vector2, turn: float) -> Vector2:
	return heading.rotated(turn)
