class_name RadarDefinition
extends ContentDefinition

@export var radius: float
@export_range(0, 360) var arc_degrees: float
@export var offset_degrees := 0.0
@export var interval := 0.2


func covers(relative: Vector2, heading: float) -> bool:
	if relative.length_squared() > radius * radius + 0.5:
		return false
	if arc_degrees >= 360.0 or relative.is_zero_approx():
		return true
	var angle := heading + deg_to_rad(offset_degrees)
	return absf(angle_difference(angle, relative.angle())) <= deg_to_rad(arc_degrees * 0.5) + 0.000001
