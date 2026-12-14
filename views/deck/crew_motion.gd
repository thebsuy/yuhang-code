class_name CrewMotion
extends RefCounted

## Pose tracks only. One shared library; simulation controls phase and time.
static var _library: AnimationLibrary


static func library() -> AnimationLibrary:
	if _library != null:
		return _library
	_library = AnimationLibrary.new()
	_make(&"idle", 2.9, [0, 0, 0, 0, 0], [0, -0.8, -1.5, -0.9, 0], [0, 0, 0, 0, 0])
	_make(&"walk", 1.0, [0, 1, 0, -1, 0], [-3, 0, -3, 0, -3], [0, 0, 0, 0, 0])
	_make(&"carry", 1.0, [0, 0.82, 0, -0.82, 0], [-1.7, 0, -1.7, 0, -1.7], [1, 1, 1, 1, 1])
	_make(&"operate", 1.3, [0, 0, 0, 0, 0], [0, 1, 0, 0.8, 0], [0.55, 0.92, 0.67, 0.83, 0.55])
	_make(&"repair", 0.72, [0, 0, 0, 0, 0], [1, 4, 5, 2, 1], [0.47, 0.85, 1, 0.49, 0.47])
	_make(&"lift", 0.65, [0, 0, 0, 0, 0], [0, 7, 9, 3, 0], [0.4, 0.85, 1, 1, 0.4])
	_make(&"rest", 3.0, [0, 0, 0, 0, 0], [7, 8, 9, 8, 7], [0.16, 0.18, 0.2, 0.18, 0.16])
	return _library


static func _make(clip: StringName, seconds: float, steps: Array, bobs: Array, hands: Array) -> void:
	var animation := Animation.new()
	animation.length = seconds
	animation.loop_mode = Animation.LOOP_LINEAR
	var poses := {^":stride": steps, ^":bob": bobs, ^":reach": hands}
	for track_path: NodePath in poses:
		var track := animation.add_track(Animation.TYPE_VALUE)
		animation.track_set_path(track, track_path)
		animation.track_set_interpolation_type(track, Animation.INTERPOLATION_CUBIC)
		for k in 5:
			animation.track_insert_key(track, seconds * 0.25 * k, float(poses[track_path][k]))
	_library.add_animation(clip, animation)


static func select(member: CrewMember) -> StringName:
	if member.carrying:
		return &"carry"
	if member.phase == &"walk" and member.moving():
		return &"walk"
	if member.phase != &"work":
		return &"idle"
	match member.job:
		&"engine": return &"repair"
		&"loading", &"cargo": return &"lift"
		&"bunk": return &"rest"
	return &"operate"
