class_name RangeDefinition
extends ContentDefinition

@export var arc_degrees: float
@export var distance: float
@export var capacity: int
@export var reload_seconds: float
@export var interval: float
@export var pulse_speed: float
@export var slew_degrees: float


func validate() -> String:
	if capacity <= 0 or not (arc_degrees > 0.0 and arc_degrees <= 180.0):
		return "靶场弹舱或扇区角度无效。"
	for value: float in [distance, reload_seconds, interval, pulse_speed, slew_degrees]:
		if not is_finite(value) or value <= 0.0:
			return "靶场距离、时长和动画速度必须为有限正数。"
	return ""
