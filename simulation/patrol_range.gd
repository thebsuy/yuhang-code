class_name PatrolRange
extends RefCounted

## All distances are local training units. Only the view creates particles.
signal impact(point: Vector2, rock: Rock)
signal placed

const ID := &"training.patrol_range"
const MOUNTS := [Vector2(0.62, -6.23), Vector2(0.62, 6.23)]
const TIP := 8.4
const FORMATION := [Vector2(112, 0), Vector2(87, -61), Vector2(86, 62),
	Vector2(202, -139), Vector2(243, 112), Vector2(445, -82), Vector2(785, 247)]
const RADII := [16.0, 19.0, 15.0, 22.0, 26.0, 32.0, 40.0]
const LEGACY_HEALTH := 6
# Slots saved at 360 U/s can contain more simultaneous pulses.
const LEGACY_PULSE_LIMIT := 20
const FLASH_TIME := 0.12
const RESPAWN := 5.0
# Relative to a unit-mass patrol ship. All rocks use the same bulk density.
const EQUAL_MASS_RADIUS := 25.0
const RESTITUTION := 0.16
const MAX_DRIFT := 300.0
# Local outline of the 100 U patrol sprite, excluding exhaust.
const HULL := [Vector2(48,-2), Vector2(48,2), Vector2(19,8), Vector2(0,16),
	Vector2(-17,21), Vector2(-41,23.5), Vector2(-46,11), Vector2(-46,-11),
	Vector2(-41,-23.5), Vector2(-17,-21), Vector2(0,-16), Vector2(19,-8)]

class Rock:
	var point: Vector2
	var previous: Vector2
	var velocity := Vector2.ZERO
	var radius: float
	var mass: float
	var max_hp: int
	var hp: int
	var wait := 0.0
	var flare := 0.0

	func _init(index: int) -> void:
		radius = RADII[index]
		mass = pow(radius / EQUAL_MASS_RADIUS, 3)

	func spawn(spec: RangeDefinition) -> void:
		velocity = Vector2.ZERO
		previous = point
		max_hp = randi_range(spec.min_health, spec.max_health)
		hp = max_hp
		flare = 0.0

class Pulse:
	var point: Vector2
	var direction: Vector2
	var travel := 0.0

var spec: RangeDefinition
var rocks: Array[Rock] = []
var pulses: Array[Pulse] = []
var ammo: int
var next_side := 0
var groups: Array[int] = [0, 0]
var linked: Array[bool] = [false, false]
var active_group := 0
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
		var rock := Rock.new(rocks.size())
		rock.point = center + offset.rotated(heading)
		rock.spawn(spec)
		rocks.append(rock)
	placed.emit()


# Integrate on the same substeps as the hull, including when the chart is open.
func drift(dt: float) -> void:
	for rock in rocks:
		if rock.hp > 0:
			rock.point += rock.velocity * dt


func resolve_rock_pairs() -> bool:
	var touching := false
	for i in rocks.size():
		var a := rocks[i]
		if a.hp <= 0:
			continue
		for j in i:
			var b := rocks[j]
			if b.hp <= 0:
				continue
			var delta := a.point - b.point
			var gap := a.radius + b.radius
			if delta.length_squared() >= gap * gap:
				continue
			touching = true
			var distance := delta.length()
			var normal := delta / distance if distance > 0.0001 else Vector2.RIGHT
			var push := normal * (gap - distance + 0.001)
			var share := b.mass / (a.mass + b.mass)
			a.point += push * share
			b.point -= push * (1.0 - share)
			var closing := (b.velocity - a.velocity).dot(normal)
			if closing > 0:
				var change := normal * closing * (1.0 + RESTITUTION)
				a.velocity = (a.velocity + change * share).limit_length(MAX_DRIFT)
				b.velocity = (b.velocity - change * (1.0 - share)).limit_length(MAX_DRIFT)
	return touching


func _clear_to_spawn(index: int, center: Vector2, heading: float) -> bool:
	if not separation(index, center, heading).is_zero_approx():
		return false
	var rock := rocks[index]
	for other in rocks:
		if other.hp > 0 and rock.point.distance_to(other.point) < rock.radius + other.radius:
			return false
	return true


# Return the displacement needed to separate this hull from one circular rock.
func separation(index: int, center: Vector2, heading: float) -> Vector2:
	var local := (rocks[index].point - center).rotated(-heading)
	var radius := rocks[index].radius
	if local.length_squared() > (radius + 50.0) * (radius + 50.0):
		return Vector2.ZERO
	var nearest := Vector2.INF
	for i in HULL.size():
		var edge := Geometry2D.get_closest_point_to_segment(local, HULL[i-1], HULL[i])
		if edge.distance_squared_to(local) < nearest.distance_squared_to(local):
			nearest = edge
	var offset := nearest - local
	var distance := offset.length()
	# A switch back from the freighter or an older save can start inside a rock.
	if Geometry2D.is_point_in_polygon(local, HULL):
		offset = -offset
		distance = -distance
	if distance >= radius:
		return Vector2.ZERO
	var normal := offset.normalized() if offset.length_squared() > 0.000001 else -local.normalized()
	return normal.rotated(heading) * (radius - distance + 0.001)


func reload() -> void:
	if reload_left <= 0.0 and ammo < spec.capacity:
		reload_left = spec.reload_seconds


func select_group(index: int) -> void:
	if groups.has(index):
		active_group = index


func group_label(index: int) -> String:
	if not groups.has(index):
		return "空组"
	if groups[0] != groups[1]:
		return "左舷" if groups[0] == index else "右舷"
	return "齐射" if linked[index] else "交替"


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
	for i in rocks.size():
		var rock := rocks[i]
		rock.flare = maxf(0.0, rock.flare - dt)
		if rock.hp == 0:
			rock.wait = maxf(0.0, rock.wait - dt)
			if rock.wait == 0.0 and _clear_to_spawn(i, center, heading):
				rock.spawn(spec)
	_advance_pulses(dt)
	for rock in rocks:
		rock.previous = rock.point
	var half_arc := deg_to_rad(spec.arc_degrees) * 0.5
	var local := aim.rotated(-heading)
	outside = absf(local.angle()) > half_arc + 0.00001
	for side in 2:
		flash[side] = maxf(0.0, flash[side] - dt)
		var desired := clampf((local - MOUNTS[side]).angle(), -half_arc, half_arc)
		if outside:
			desired = signf(local.angle()) * half_arc
		angles[side] = move_toward(angles[side], desired, dt * deg_to_rad(spec.slew_degrees))
	if not trigger or ammo <= 0 or reload_left > 0.0 or cooldown > 0.00001:
		return
	# Both mounts share the magazine and timing budget, even across group changes.
	var count := mini(ammo, 2) if linked[active_group] and groups[0] == groups[1] else 1
	for i in count:
		if groups[next_side] != active_group:
			next_side = 1 - next_side
		var shot := Pulse.new()
		shot.direction = Vector2.from_angle(heading + angles[next_side])
		shot.point = center + MOUNTS[next_side].rotated(heading) + shot.direction * TIP
		pulses.append(shot)
		flash[next_side] = FLASH_TIME
		next_side = 1 - next_side
	ammo -= count
	cooldown = spec.interval * count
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
			# Sweep in the moving rock's frame, including a partial final tick.
			var fraction := stride / (dt * spec.pulse_speed)
			var relative_end := end - (rock.point - rock.previous) * fraction
			var t := Geometry2D.segment_intersects_circle(shot.point, relative_end, rock.previous, rock.radius)
			if t >= 0.0 and t < nearest:
				nearest = t
				hit = rock
		if hit != null:
			# Keep the exact end of the path available for the fading trail.
			shot.point = shot.point.lerp(end, nearest)
			shot.travel += stride * nearest
			hit.hp = maxi(0, hit.hp - spec.damage)
			hit.flare = 0.14
			if hit.hp == 0:
				hit.wait = RESPAWN
				destroyed += 1
			impact.emit(shot.point, hit)
			if hit.hp == 0:
				hit.velocity = Vector2.ZERO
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
		targets.append([rock.point.x, rock.point.y, rock.hp, rock.wait, rock.max_hp, rock.velocity.x, rock.velocity.y])
	for shot in pulses:
		flying.append([shot.point.x, shot.point.y, shot.direction.angle(), shot.travel])
	return {"ammo": ammo, "next": next_side, "reload": reload_left, "cooldown": cooldown,
		"groups": groups.duplicate(), "linked": linked.duplicate(), "active": active_group,
		"angles": angles.duplicate(), "destroyed": destroyed, "rocks": targets, "pulses": flying}


static func _number(value: Variant, low: float, high: float, whole := false) -> bool:
	return (value is float or value is int) and is_finite(value) and value >= low and value <= high and (not whole or value == floor(value))


func restore(data: Dictionary) -> bool:
	if data.is_empty():
		return true
	if not _number(data.get("ammo"), 0, spec.capacity, true) or not _number(data.get("next"), 0, 1, true):
		return false
	if not _number(data.get("reload"), 0, spec.reload_seconds) or not _number(data.get("cooldown"), 0, spec.interval * 2):
		return false
	var assignments: Variant = data.get("groups", [0, 0])
	var modes: Variant = data.get("linked", [false, false])
	var selected: Variant = data.get("active", 0)
	if not assignments is Array or assignments.size() != 2 or not modes is Array or modes.size() != 2:
		return false
	if not _number(selected, 0, 1, true):
		return false
	for i in 2:
		if not _number(assignments[i], 0, 1, true) or not modes[i] is bool:
			return false
		groups[i] = int(assignments[i])
		linked[i] = modes[i]
	active_group = int(selected)
	if not groups.has(active_group):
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
	if not data.get("pulses") is Array or data.pulses.size() > maxi(LEGACY_PULSE_LIMIT, ceili(spec.distance / spec.pulse_speed / spec.interval) + 1):
		return false
	rocks.clear()
	pulses.clear()
	for row: Variant in data.rocks + data.pulses:
		if not row is Array or row.size() not in [4,5,7] or not _number(row[0], -2e10, 2e10) or not _number(row[1], -2e10, 2e10):
			return false
	for row: Array in data.rocks:
		var legacy := row.size() == 4
		if not legacy and not _number(row[4], spec.min_health, spec.max_health, true):
			return false
		var hp_limit := LEGACY_HEALTH if legacy else int(row[4])
		if not _number(row[2], 0, hp_limit, true) or not _number(row[3], 0, RESPAWN):
			return false
		var rock := Rock.new(rocks.size())
		rock.point = Vector2(row[0], row[1])
		rock.previous = rock.point
		if row.size() == 7:
			if not _number(row[5], -MAX_DRIFT, MAX_DRIFT) or not _number(row[6], -MAX_DRIFT, MAX_DRIFT):
				return false
			rock.velocity = Vector2(row[5], row[6])
			if rock.velocity.length() > MAX_DRIFT + 0.001:
				return false
		# Old saves held six hit points. Preserve the fraction without rerolling on load.
		rock.max_hp = roundi((spec.min_health + spec.max_health) * 0.5) if legacy else hp_limit
		rock.hp = roundi(float(row[2]) / hp_limit * rock.max_hp)
		rock.wait = row[3]
		rocks.append(rock)
	for row: Array in data.pulses:
		if row.size() != 4 or not _number(row[2], -PI - 0.00001, PI + 0.00001) or not _number(row[3], 0, spec.distance):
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
