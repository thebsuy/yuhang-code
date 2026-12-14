class_name PatrolRange
extends RefCounted

## All distances are local training units. Only the view creates particles.
signal impact(point: Vector2, broken: bool)

const ID := &"training.patrol_range"
const MOUNTS := [Vector2(0.62, -6.23), Vector2(0.62, 6.23)]
const TIP := 8.4
const FORMATION := [Vector2(112, 0), Vector2(87, -61), Vector2(86, 62),
	Vector2(202, -139), Vector2(243, 112), Vector2(445, -82), Vector2(785, 247)]
const RADII := [16.0, 19.0, 15.0, 22.0, 26.0, 32.0, 40.0]
const HEALTH := 6
const RESPAWN := 5.0

class Rock:
	var point: Vector2
	var hp := HEALTH
	var wait := 0.0
	var flare := 0.0

class Pulse:
	var point: Vector2
	var direction: Vector2
	var travel := 0.0

var spec: RangeDefinition
var rocks: Array[Rock] = []
var pulses: Array[Pulse] = []
var ammo: int
var next_side := 0
var reload_left := 0.0
var cooldown := 0.0
var angles: Array[float] = [0.0, 0.0]
var flash: Array[float] = [0.0, 0.0]
var destroyed := 0
var outside := false


func _init(content: ContentRegistry) -> void:
	spec = content.get_definition(ID) as RangeDefinition
	ammo = spec.capacity


func place(center: Vector2, heading: float) -> void:
	rocks.clear()
	pulses.clear()
	for offset: Vector2 in FORMATION:
		var rock := Rock.new()
		rock.point = center + offset.rotated(heading)
		rocks.append(rock)


func reload() -> void:
	if reload_left <= 0.0 and ammo < spec.capacity:
		reload_left = spec.reload_seconds


func step(dt: float, center: Vector2, heading: float, aim: Vector2, trigger: bool) -> void:
	if dt <= 0.0:
		return
	if rocks.is_empty():
		place(center, heading)
	cooldown = maxf(0.0, cooldown - dt)
	if reload_left > 0.0:
		reload_left = maxf(0.0, reload_left - dt)
		if reload_left < 0.00001:
			reload_left = 0.0
			ammo = spec.capacity
	for rock in rocks:
		rock.flare = maxf(0.0, rock.flare - dt)
		if rock.hp == 0:
			rock.wait = maxf(0.0, rock.wait - dt)
			if rock.wait == 0.0:
				rock.hp = HEALTH
	_advance_pulses(dt)
	var half_arc := deg_to_rad(spec.arc_degrees) * 0.5
	var local := aim.rotated(-heading)
	outside = absf(local.angle()) > half_arc + 0.00001
	for side in 2:
		flash[side] = maxf(0.0, flash[side] - dt)
		var desired := clampf((local - MOUNTS[side]).angle(), -half_arc, half_arc)
		angles[side] = move_toward(angles[side], desired, dt * deg_to_rad(spec.slew_degrees))
	if not trigger or outside or ammo <= 0 or reload_left > 0.0 or cooldown > 0.00001:
		return
	var shot := Pulse.new()
	shot.direction = Vector2.from_angle(heading + angles[next_side])
	shot.point = center + MOUNTS[next_side].rotated(heading) + shot.direction * TIP
	pulses.append(shot)
	flash[next_side] = 0.105
	next_side = 1 - next_side
	ammo -= 1
	cooldown = spec.interval
	if ammo == 0:
		reload()


func _advance_pulses(dt: float) -> void:
	for i in range(pulses.size() - 1, -1, -1):
		var shot := pulses[i]
		var stride := minf(dt * spec.pulse_speed, spec.distance - shot.travel)
		var end := shot.point + shot.direction * stride
		var nearest := 2.0
		var hit: Rock = null
		for j in rocks.size():
			var rock := rocks[j]
			if rock.hp <= 0:
				continue
			var t := Geometry2D.segment_intersects_circle(shot.point, end, rock.point, RADII[j])
			if t >= 0.0 and t < nearest:
				nearest = t
				hit = rock
		if hit != null:
			hit.hp -= 1
			hit.flare = 0.14
			if hit.hp == 0:
				hit.wait = RESPAWN
				destroyed += 1
			impact.emit(shot.point.lerp(end, nearest), hit.hp == 0)
			pulses.remove_at(i)
		else:
			shot.point = end
			shot.travel += stride
			if shot.travel >= spec.distance:
				pulses.remove_at(i)


func snapshot() -> Dictionary:
	var targets: Array = []
	var flying: Array = []
	for rock in rocks:
		targets.append([rock.point.x, rock.point.y, rock.hp, rock.wait])
	for shot in pulses:
		flying.append([shot.point.x, shot.point.y, shot.direction.angle(), shot.travel])
	return {"ammo": ammo, "next": next_side, "reload": reload_left, "cooldown": cooldown,
		"angles": angles.duplicate(), "destroyed": destroyed, "rocks": targets, "pulses": flying}


static func _number(value: Variant, low: float, high: float, whole := false) -> bool:
	return (value is float or value is int) and is_finite(value) and value >= low and value <= high and (not whole or value == floor(value))


func restore(data: Dictionary) -> bool:
	if data.is_empty():
		return true
	if not _number(data.get("ammo"), 0, spec.capacity, true) or not _number(data.get("next"), 0, 1, true):
		return false
	if not _number(data.get("reload"), 0, spec.reload_seconds) or not _number(data.get("cooldown"), 0, spec.interval):
		return false
	if data.ammo == 0 and data.reload == 0:
		return false
	if not _number(data.get("destroyed"), 0, 1e9, true) or not data.get("angles") is Array or data.angles.size() != 2:
		return false
	var limit := deg_to_rad(spec.arc_degrees) * 0.5 + 0.00001
	for i in 2:
		if not _number(data.angles[i], -limit, limit):
			return false
		angles[i] = data.angles[i]
	if not data.get("rocks") is Array or data.rocks.size() not in [0, FORMATION.size()]:
		return false
	if not data.get("pulses") is Array or data.pulses.size() > ceili(spec.distance / spec.pulse_speed / spec.interval) + 1:
		return false
	rocks.clear()
	pulses.clear()
	for row: Variant in data.rocks + data.pulses:
		if not row is Array or row.size() != 4 or not _number(row[0], -2e10, 2e10) or not _number(row[1], -2e10, 2e10):
			return false
	for row: Array in data.rocks:
		if not _number(row[2], 0, HEALTH, true) or not _number(row[3], 0, RESPAWN):
			return false
		var rock := Rock.new()
		rock.point = Vector2(row[0], row[1])
		rock.hp = int(row[2])
		rock.wait = row[3]
		rocks.append(rock)
	for row: Array in data.pulses:
		if not _number(row[2], -PI - 0.00001, PI + 0.00001) or not _number(row[3], 0, spec.distance):
			return false
		var shot := Pulse.new()
		shot.point = Vector2(row[0], row[1])
		shot.direction = Vector2.from_angle(row[2])
		shot.travel = row[3]
		pulses.append(shot)
	ammo = int(data.ammo)
	next_side = int(data.next)
	reload_left = data.reload
	cooldown = data.cooldown
	destroyed = int(data.destroyed)
	return true
