class_name SectorFlight
extends RefCounted

## One flat local star chart. Travel is measured in AU and game seconds.
## Course changes first brake on the old vector, then turn and accelerate.
const CHART := Rect2(0, 0, 0.54, 0.315)
const EPS := 0.000001
var ship: ShipDefinition
var position_au: Vector2
var heading: float = 0.0
var speed: float = 0.0
var fuel: float
var destination: Vector2
var destination_id: StringName = &""
var docked_id: StringName = &""
var underway: bool = false
var hold: bool = false
var helm_online: bool = false
var speed_limit: float = 0.0
var start_distance: float = 0.0
var distance_flown: float = 0.0
var _ports: Array[Vector2] = []


func _init(hull: ShipDefinition, origin: LocationDefinition, locations: Array[LocationDefinition]) -> void:
	ship = hull
	fuel = hull.tank_units
	position_au = origin.position_au
	destination = position_au
	docked_id = origin.content_id
	for site in locations:
		if site.location_type == &"station" or site.location_type == &"outpost":
			_ports.append(site.position_au)


func course_distance() -> float:
	return position_au.distance_to(destination)


func order(point: Vector2, site_id: StringName = &"") -> String:
	if not point.is_finite() or not CHART.has_point(point):
		return "航点在星图范围外"
	if position_au.distance_to(point) <= EPS and speed == 0.0:
		return "已在目标位置"
	# Include residual motion before the turn and keep a reachable refuelling port.
	var brake := speed * speed / (2.0 * ship.acceleration)
	var stop := position_au + Vector2.from_angle(heading) * brake
	var travel := brake + stop.distance_to(point)
	var reserve := INF
	for port in _ports:
		reserve = minf(reserve, point.distance_to(port))
	if (travel + reserve) * ship.fuel_per_au > fuel + 0.001:
		return "燃料不足以安全返航，请先前往维修站或前哨"
	destination = point
	destination_id = site_id
	start_distance = maxf(course_distance(), EPS)
	underway = true
	hold = false
	return ""


func eta() -> float:
	if not underway or hold or not helm_online or speed_limit <= 0.0:
		return -1.0
	var dist := course_distance()
	var angle := absf(angle_difference(heading, position_au.angle_to_point(destination)))
	var extra := 0.0
	var initial := speed
	var accel := ship.acceleration
	if angle > 0.001:
		var stop := position_au + Vector2.from_angle(heading) * speed * speed / (2.0 * accel)
		dist = stop.distance_to(destination)
		extra = speed / accel + absf(angle_difference(heading, stop.angle_to_point(destination))) / ship.turn_radians_per_second
		initial = 0.0
	var peak := minf(speed_limit, sqrt(accel * dist + 0.5 * initial * initial))
	var ramp_distance := (absf(peak * peak - initial * initial) + peak * peak) / (2.0 * accel)
	return extra + (absf(peak - initial) + peak) / accel + maxf(0.0, dist - ramp_distance) / maxf(peak, EPS)


func status() -> String:
	if not underway:
		return "已停靠" if not docked_id.is_empty() else "驻留"
	if hold:
		return "正在制动" if speed > 0.0 else "保持位置"
	if not helm_online:
		return "驾驶台离岗"
	if speed_limit <= 0.0:
		return "动力离线"
	if absf(angle_difference(heading, position_au.angle_to_point(destination))) > 0.001:
		return "转向中" if speed == 0.0 else "改道制动"
	if course_distance() <= speed * speed / (2.0 * ship.acceleration) + 0.0001:
		return "减速靠近"
	return "加速中" if speed < speed_limit - EPS else "巡航中"


## Returns true precisely on arrival.
func advance(dt: float) -> bool:
	if not underway:
		return false
	var remaining := course_distance()
	var bearing := position_au.angle_to_point(destination)
	var turning := absf(angle_difference(heading, bearing)) > 0.001
	var powered := not hold and helm_online and speed_limit > 0.0 and fuel > 0.0
	if speed == 0.0 and not powered:
		return false
	if turning and speed == 0.0:
		heading = rotate_toward(heading, bearing, ship.turn_radians_per_second * dt)
		return false
	var desired := 0.0
	if powered and not turning:
		heading = bearing
		desired = minf(speed_limit, sqrt(2.0 * ship.acceleration * remaining))
	var previous := speed
	speed = move_toward(speed, desired, ship.acceleration * dt)
	var step := (previous + speed) * 0.5 * dt
	if speed == 0.0:
		step = previous * previous / (2.0 * ship.acceleration)
	var arriving := not turning and step + EPS >= remaining
	if arriving:
		step = remaining
	if step > 0.0:
		docked_id = &""
		position_au += Vector2.from_angle(heading) * step
		distance_flown += step
		fuel = maxf(0.0, fuel - step * ship.fuel_per_au)
	if arriving:
		position_au = destination
		speed = 0.0
		underway = false
		hold = false
		docked_id = destination_id
		if position_au in _ports:
			fuel = ship.tank_units
		return true
	return false
