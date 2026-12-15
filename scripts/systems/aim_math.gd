class_name AimMath
extends RefCounted
## Attack aiming (locked decision "Attack aiming"): toward the mouse cursor with keyboard and mouse,
## the right stick on a controller, falling back to the facing direction.


## The normalized aim direction.
## With `use_stick`, `stick` is used when it is past `deadzone`; otherwise `fallback`.
## Without it, the direction from `origin` to `cursor`; `fallback` when the cursor is on the origin.
static func aim_direction(use_stick: bool, origin: Vector2, cursor: Vector2, stick: Vector2, fallback: Vector2, deadzone: float = 0.2) -> Vector2:
	if use_stick:
		if stick.length() > deadzone:
			return stick.normalized()
		return _safe(fallback)
	var to_cursor: Vector2 = cursor - origin
	if to_cursor.length() < 0.5:
		return _safe(fallback)
	return to_cursor.normalized()


## True if `point` lies within an arc of `arc_degrees` centered on `aim`, seen from `origin`.
static func in_arc(origin: Vector2, aim: Vector2, point: Vector2, arc_degrees: float) -> bool:
	var to_point: Vector2 = point - origin
	if to_point.length() < 0.5:
		return true
	return absf(aim.angle_to(to_point)) <= deg_to_rad(arc_degrees) * 0.5


## Controller aim assist: bends `aim` up to `max_bend_degrees` toward the nearest target that is
## within `max_range` and inside a cone of `cone_degrees` around the aim. Returns `aim` if none is.
static func assist(aim: Vector2, origin: Vector2, targets: Array[Vector2], cone_degrees: float, max_bend_degrees: float, max_range: float) -> Vector2:
	var best_distance: float = INF
	var best_angle: float = 0.0
	var found: bool = false
	for target: Vector2 in targets:
		var to_target: Vector2 = target - origin
		var distance: float = to_target.length()
		if distance < 0.5 or distance > max_range:
			continue
		var angle: float = aim.angle_to(to_target)
		if absf(angle) > deg_to_rad(cone_degrees) * 0.5:
			continue
		if distance < best_distance:
			best_distance = distance
			best_angle = angle
			found = true
	if not found:
		return aim
	var max_bend: float = deg_to_rad(max_bend_degrees)
	return aim.rotated(clampf(best_angle, -max_bend, max_bend)).normalized()


static func _safe(direction: Vector2) -> Vector2:
	return direction.normalized() if direction != Vector2.ZERO else Vector2.DOWN
