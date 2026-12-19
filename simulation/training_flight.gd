class_name TrainingFlight
extends LocalFlight

## Training uses local U, never AU or deck cells. +X is east, north is -Y.
enum Lesson { START, COAST, TURN, FULL, STOP, DONE, FREE }
const MAX_SPEED := 100.0
const MAX_REVERSE := MAX_SPEED * REVERSE_RATIO
const ACCELERATION := 20.0
const BRAKING := 25.0
const MAX_TURN := PI / 6.0
const SIGHT := 250.0
const RADARS := {&"training.freighter": &"radar.civilian", &"training.patrol": &"radar.patrol"}
const FREIGHTER := &"training.freighter"
const PATROL := &"training.patrol"
const PATROL_NAME := "望潮号"
# A repeating field of fixed training beacons keeps long free flights useful.
const SPACING := 2800.0
const MARKS := [Vector2(-530, -880), Vector2(680, -630), Vector2(160, 430),
	Vector2(-870, 690), Vector2(1280, 170), Vector2(320, -1360)]

var ship_id := FREIGHTER
var radar: RadarDefinition
var range_state: PatrolRange
var speed := 0.0
var braking := false
var elapsed := 0.0
var acceleration := 0.0
var lesson := Lesson.START
var coast := 0.0
var left := 0.0
var right := 0.0
var hull_integrity := 100
var engine_integrity := 100
var contacts: Array[Vector2] = []
var visible_marks: Array[Vector2] = []
var _scan_in := 0.0


func _init(registry: ContentRegistry, ship: StringName = FREIGHTER) -> void:
	super(Vector2i.ONE)
	range_state = PatrolRange.new(registry)
	heading = -PI / 2
	set_ship(registry, ship)


func set_ship(registry: ContentRegistry, ship: StringName) -> void:
	ship_id = ship
	radar = registry.get_definition(RADARS[ship]) as RadarDefinition
	if ship == PATROL and range_state.rocks.is_empty():
		range_state.place(center, heading)
	if ship == PATROL:
		resolve_contacts()
	scan()


static func indicated_speed(value: float) -> int:
	if value == 0.0:
		return 0
	return int(signf(value)) * maxi(1, roundi(absf(value)))


func step(dt: float, input: Vector2, response: float, brake_held := false) -> void:
	if dt <= 0.0 or lesson == Lesson.DONE:
		return
	# Bound translation and rotation together, even on a long physics tick.
	var count := maxi(1, ceili(dt * 60.0 - 0.00001)) if ship_id == PATROL else 1
	if ship_id == PATROL:
		for rock in range_state.rocks:
			rock.previous = rock.point
	for i in count:
		_move(dt / count, input, response, brake_held)
		if lesson == Lesson.DONE:
			break


func _move(dt: float, input: Vector2, response: float, brake_held: bool) -> void:
	elapsed += dt
	var before := speed
	var demand := -signf(speed) if brake_held else -input.y
	# Always land exactly on zero before changing direction, including the stop lesson.
	if demand * speed < 0.0:
		speed = move_toward(speed, 0.0, BRAKING * dt)
	elif demand != 0.0:
		speed = move_toward(speed, MAX_SPEED if demand > 0 else -MAX_REVERSE, ACCELERATION * dt)
	if absf(speed) < 0.0001:
		speed = 0.0
	turn_rate = move_toward(turn_rate, input.x * MAX_TURN, dt * response * 2.0)
	var angle := turn_rate * dt
	heading = wrapf(heading + angle, -PI, PI)
	var old_velocity := velocity
	var target_course := heading + (PI if speed < 0.0 else 0.0)
	var course := target_course if velocity.is_zero_approx() else lerp_angle(velocity.angle(), target_course, 1.0 - exp(-6.0 * dt))
	# Without steering or thrust, preserve the outgoing course after a glancing hit.
	if ship_id == PATROL and turn_rate == 0.0 and (brake_held or input.y == 0.0):
		if brake_held:
			velocity = old_velocity.normalized() * absf(speed)
	else:
		velocity = Vector2.from_angle(course) * absf(speed)
	center += (old_velocity + velocity) * (0.5 * dt)
	if ship_id == PATROL:
		range_state.drift(dt)
		resolve_contacts()
	braking = brake_held and speed != 0.0
	acceleration = signf(absf(speed) - absf(before))
	_scan_in -= dt
	if _scan_in <= 0:
		scan()
	_teach(dt, demand, angle, brake_held)


func resolve_contacts() -> void:
	# Split penetration and normal impulse by inverse mass. The pilot controls yaw.
	for pass_index in 4:
		var touching := range_state.resolve_rock_pairs()
		for i in range_state.rocks.size():
			var rock := range_state.rocks[i]
			if rock.hp == 0:
				continue
			var push := range_state.separation(i, center, heading)
			if push.is_zero_approx():
				continue
			touching = true
			var normal := push.normalized()
			var share := rock.mass / (1.0 + rock.mass)
			center += push * share
			rock.point -= push * (1.0 - share)
			var arm := rock.point - center
			var surface := velocity + Vector2(-arm.y, arm.x) * turn_rate
			var closing := (rock.velocity - surface).dot(normal)
			if closing <= 0.0:
				continue
			var change := normal * closing * (1.0 + PatrolRange.RESTITUTION)
			velocity += change * share
			rock.velocity = (rock.velocity - change * (1.0 - share)).limit_length(PatrolRange.MAX_DRIFT)
			var reverse := velocity.dot(Vector2.from_angle(heading)) < 0.0
			velocity = velocity.limit_length(MAX_REVERSE if reverse else MAX_SPEED)
			speed = -velocity.length() if reverse else velocity.length()
		if not touching:
			break


func _teach(dt: float, demand: float, angle: float, brake_held: bool) -> void:
	match lesson:
		Lesson.START:
			if speed >= 30.0:
				lesson = Lesson.COAST
		Lesson.COAST:
			coast = minf(coast + dt, 3.0) if demand == 0 and speed > 0 else 0.0
			if coast >= 2.99999:
				lesson = Lesson.TURN
		Lesson.TURN:
			left = minf(30.0, left + maxf(-rad_to_deg(angle), 0))
			right = minf(30.0, right + maxf(rad_to_deg(angle), 0))
			if minf(left, right) >= 29.9999:
				lesson = Lesson.FULL
		Lesson.FULL:
			if speed >= MAX_SPEED:
				lesson = Lesson.STOP
		Lesson.STOP:
			if speed == 0 and (brake_held or demand < 0):
				lesson = Lesson.DONE


func guidance() -> String:
	if braking:
		return "制动中，松开 C 保持当前航速"
	match lesson:
		Lesson.START: return "按住 W 加速至 30"
		Lesson.COAST:
			if speed <= 0.0:
				return "按 W 起步，松开后巡航"
			return "松开 W / S 巡航  %.1f 秒" % (3.0 - coast)
		Lesson.TURN:
			if left < 29.9999:
				return "按 A 左转  %02d / 30°" % int(left)
			return "按 D 右转  %02d / 30°" % int(right)
		Lesson.FULL: return "按住 W 加速至 100"
		Lesson.STOP: return "按住 C 停车，或按住 S 减速至 0"
		Lesson.DONE: return "训练完成"
	return "Tab 查看战术地图"


func scan() -> void:
	contacts.clear()
	visible_marks.clear()
	if radar == null:
		return
	_scan_in = radar.interval
	var tile := (center / SPACING).round()
	var reach := ceili(maxf(SIGHT, radar.radius) / SPACING)
	for x in range(-reach, reach + 1):
		for y in range(-reach, reach + 1):
			var origin := (tile + Vector2(x, y)) * SPACING
			for mark: Vector2 in MARKS:
				var point := origin + mark
				var delta := point - center
				var detected := radar.covers(delta, heading)
				if detected:
					contacts.append(point)
				if detected or delta.length_squared() <= SIGHT * SIGHT:
					visible_marks.append(point)


func bearing() -> int:
	return posmod(roundi(rad_to_deg(heading) + 90), 360)


func status() -> String:
	if speed == 0: return "待机"
	if braking: return "制动"
	if speed < 0: return "倒车"
	if acceleration > 0: return "加速"
	if acceleration < 0: return "减速"
	return "巡航"
