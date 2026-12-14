class_name TrainingStore
extends RefCounted

## Each slot is a versioned local training snapshot. Never deserialize objects.
const VERSION := 1
const SLOTS := 3
var directory := "user://saves/training"
var registry: ContentRegistry


func _init(content: ContentRegistry) -> void:
	registry = content


func path(slot: int) -> String:
	return directory.path_join("slot_%d.json" % slot)


func exists(slot: int) -> bool:
	return FileAccess.file_exists(path(slot)) or FileAccess.file_exists(path(slot) + ".bak")


func save(slot: int, flight: TrainingFlight) -> Error:
	if slot < 1 or slot > SLOTS:
		return ERR_INVALID_PARAMETER
	var error := DirAccess.make_dir_recursive_absolute(directory)
	if error != OK:
		return error
	var data := {
		"version": VERSION, "time": Time.get_datetime_string_from_system(false, true),
		"ship": flight.ship_id, "x": flight.center.x, "y": flight.center.y,
		"vx": flight.velocity.x, "vy": flight.velocity.y, "speed": flight.speed,
		"auto_braking": flight.auto_braking,
		"range": flight.range_state.snapshot(),
		"heading": flight.heading, "turn": flight.turn_rate, "elapsed": flight.elapsed,
		"lesson": flight.lesson, "coast": flight.coast, "left": flight.left, "right": flight.right,
		"hull": flight.hull_integrity, "engine": flight.engine_integrity,
	}
	var target := path(slot)
	var temp := target + ".tmp"
	var backup := target + ".bak"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var written := file.store_string(JSON.stringify(data, "", false, true))
	file.flush()
	error = file.get_error()
	file.close()
	if not written or error != OK or _read(temp).is_empty():
		return ERR_FILE_CANT_WRITE
	if FileAccess.file_exists(target):
		if FileAccess.file_exists(backup):
			error = DirAccess.remove_absolute(backup)
			if error != OK:
				return error
		error = DirAccess.rename_absolute(target, backup)
		if error != OK:
			return error
	error = DirAccess.rename_absolute(temp, target)
	if FileAccess.file_exists(backup):
		if error != OK:
			DirAccess.rename_absolute(backup, target)
		else:
			DirAccess.remove_absolute(backup)
	return error


func _read(source: String) -> Dictionary:
	if not FileAccess.file_exists(source):
		return {}
	var file := FileAccess.open(source, FileAccess.READ)
	if not file or file.get_length() > 16384:
		return {}
	var data: Variant = JSON.parse_string(file.get_as_text())
	if not data is Dictionary or data.get("version") != VERSION or not data.get("time") is String:
		return {}
	if not data.get("ship") is String or not TrainingFlight.RADARS.has(StringName(data.ship)):
		return {}
	if not data.get("auto_braking", false) is bool:
		return {}
	if data.has("range") and (not data.range is Dictionary or not PatrolRange.new(registry).restore(data.range)):
		return {}
	var limits := {
		"x": [-1e10, 1e10], "y": [-1e10, 1e10], "vx": [-101, 101], "vy": [-101, 101],
		"speed": [-TrainingFlight.MAX_REVERSE, TrainingFlight.MAX_SPEED], "heading": [-PI, PI], "turn": [-TrainingFlight.MAX_TURN, TrainingFlight.MAX_TURN],
		"elapsed": [0, 1e9], "lesson": [0, TrainingFlight.Lesson.FREE], "coast": [0, 3],
		"left": [0, 30], "right": [0, 30], "hull": [0, 100], "engine": [0, 100],
	}
	for key in limits:
		var value: Variant = data.get(key)
		if not (value is float or value is int) or not is_finite(value):
			return {}
		if value < limits[key][0] or value > limits[key][1]:
			return {}
	if data.lesson != int(data.lesson) or absf(Vector2(data.vx, data.vy).length() - absf(data.speed)) > 0.001:
		return {}
	return data


func snapshot(slot: int) -> Dictionary:
	var target := path(slot)
	return _read(target if FileAccess.file_exists(target) else target + ".bak")


func restore(slot: int) -> TrainingFlight:
	var data := snapshot(slot)
	if data.is_empty():
		return null
	var flight := TrainingFlight.new(registry, StringName(data.ship))
	flight.center = Vector2(data.x, data.y)
	flight.velocity = Vector2(data.vx, data.vy)
	flight.speed = data.speed
	if data.get("auto_braking", false):
		flight.brake_to_stop()
	flight.heading = data.heading
	if not flight.range_state.restore(data.get("range", {})):
		return null
	if flight.ship_id == TrainingFlight.PATROL and (not data.has("range") or flight.range_state.rocks.is_empty()):
		flight.range_state.place(flight.center, flight.heading)
	flight.turn_rate = data.turn
	flight.elapsed = data.elapsed
	flight.lesson = int(data.lesson) as TrainingFlight.Lesson
	flight.coast = data.coast
	flight.left = data.left
	flight.right = data.right
	flight.hull_integrity = int(data.hull)
	flight.engine_integrity = int(data.engine)
	flight.scan()
	return flight
