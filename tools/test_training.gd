extends SceneTree

## Run with --script res://tools/test_training.gd. Add -- --capture for GPU snapshots.
## The test isolates all saves from the player's slots.
var errors := PackedStringArray()
var session: Variant
var game: Variant


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if not ok and not errors.has(label):
		errors.append(label)
		printerr("FAIL ", label)


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(code: Key) -> void:
	_key(code, true)
	_key(code, false)


func _frames(count: int) -> void:
	for i in count:
		game._physics_process(1.0 / 60.0)


func _hold(code: Key, count: int) -> void:
	_key(code, true)
	_frames(count)
	_key(code, false)


func _snap(label: String) -> void:
	await process_frame
	if DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().has("--capture"):
		await RenderingServer.frame_post_draw
		var file := "res://.godot/training_%s.png" % label
		_check(root.get_texture().get_image().save_png(file) == OK, file)


func _hover(button: Button) -> void:
	await process_frame
	var pointer := InputEventMouseMotion.new()
	pointer.position = button.get_global_rect().get_center()
	pointer.global_position = pointer.position
	pointer.relative = Vector2.ONE
	root.push_input(pointer, true)
	await process_frame
	var decor := button.get_child(-1) as OptionHighlight
	_check(decor != null, "shared option highlight")
	if decor:
		decor._process(0.25)
		_check(decor._amount > 0.9, "mouse hover " + button.text)


func _run() -> void:
	session = root.get_node("GameSession")
	session.training_store.directory = "user://tests/training_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var store: TrainingStore = session.training_store
	var fuel: float = session.state.flight.fuel
	change_scene_to_file("res://views/menu/main_menu.tscn")
	await scene_changed
	var tutorial := current_scene.get_node("Menu/Stack/Actions/Tutorial") as Button
	await _hover(tutorial)
	await _snap("menu")
	tutorial.pressed.emit()
	await scene_changed
	game = current_scene
	game.set_physics_process(false)
	var f: TrainingFlight = game.flight
	var hud: TrainingHud = game.hud
	var menu: TrainingMenu = game.menu
	var config_path := store.directory + "_settings.cfg"
	menu.config_path = config_path
	DirAccess.make_dir_recursive_absolute(menu.config_path.get_base_dir())
	menu.options.set_value("training", "motion", 1.0)
	game._options()
	_tap(KEY_C)
	_check(not f.braking, "idle C does not latch")
	_check(f.radar.covers(Vector2.UP.rotated(deg_to_rad(75)) * 1500, f.heading), "75 degree limit")
	_check(not f.radar.covers(Vector2.UP.rotated(deg_to_rad(76)) * 1500, f.heading), "outside sector")
	_check(not f.radar.covers(Vector2.UP * 1501, f.heading), "outside range")
	_hold(KEY_W, 96)
	_frames(181)
	_check(f.lesson == TrainingFlight.Lesson.TURN and is_equal_approx(f.speed, 32), "coast")
	_tap(KEY_TAB)
	_check(hud.expanded and not hud.dash.visible and not game.hull.visible, "full map")
	_check(hud.size == game.size and is_equal_approx(hud.map_scale() * 1500, game.size.y * 0.427), "full bounds")
	await _snap("map")
	var initial := f.center
	_hold(KEY_A, 96)
	_check(f.center != initial and f.turn_rate < 0 and absf(f.turn_rate) <= deg_to_rad(30), "steer while map open")
	_check(is_equal_approx(game.exhaust.jets[0].rotation, deg_to_rad(10)), "ten degree gimbal")
	await _snap("turn")
	for i in 240:
		var aim := f.heading
		var half := deg_to_rad(75)
		var sweep := hud._sweep_angle(i * 0.05, aim, half)
		_check(absf(angle_difference(aim, sweep)) <= half + 0.00001, "scan follows bow")
	_hold(KEY_D, 104)
	_frames(24)
	_check(f.lesson == TrainingFlight.Lesson.FULL, "both turns")
	_tap(KEY_TAB)
	_check(not hud.expanded and hud.dash.visible and game.hull.visible, "return to flight")
	_hold(KEY_W, 99)
	var jet: Sprite2D = game.exhaust.jets[0]
	var boost := jet.scale
	var burn: float = (jet.material as ShaderMaterial).get_shader_parameter(&"heat")
	_check(burn > 0.95, "hot burn")
	await _snap("freighter_burn")
	_frames(45)
	_check(boost.x == jet.scale.x and boost.y > jet.scale.y, "constant length after release")
	_check(roundi(f.speed) == 65, "speed reading")
	await _snap("drive")
	var projection: float = hud.dash.plate.get_shader_parameter(&"phase")
	_frames(2)
	_check(hud.dash.plate.get_shader_parameter(&"phase") > projection, "moving light")
	projection = hud.dash.plate.get_shader_parameter(&"phase")
	_tap(KEY_ESCAPE)
	_tap(KEY_C)
	_check(not f.braking, "ignored C while paused")
	var position := f.center
	var phase: float = game.exhaust.phase
	_hold(KEY_W, 90)
	_check(menu.visible and f.center == position and game.exhaust.phase == phase, "pause")
	_check(hud.dash.plate.get_shader_parameter(&"phase") == projection, "paused projection")
	await _hover(menu._box.get_child(3))
	await _snap("pause")
	menu.settings()
	var toggle := menu._box.get_child(5) as CheckButton
	toggle.button_pressed = false
	_check(hud.dash.plate.get_shader_parameter(&"phase") == 0.0, "motion disabled")
	toggle.button_pressed = true
	await _hover(menu._box.get_child(5))
	await _snap("settings")
	menu._box.get_child(3).pressed.emit()
	await _hover(menu._box.get_child(4))
	menu._box.get_child(4).pressed.emit()
	_check(f.radar.covers(Vector2.DOWN * 2000, f.heading) and not f.radar.covers(Vector2.DOWN * 2001, f.heading), "full radar")
	menu.back()
	menu.slots(true)
	menu._select(1,true)
	_check(store.exists(1), "saved")
	menu.resume()
	_tap(KEY_TAB)
	await _snap("patrol")
	_tap(KEY_TAB)
	# Keep the acceleration and braking run clear of the new solid targets.
	f.range_state.place(f.center, f.heading + PI)
	_hold(KEY_W, 150)
	_check(f.speed == 100 and f.lesson == TrainingFlight.Lesson.STOP, "speed cap")
	_key(KEY_C, true)
	_frames(60)
	_check(f.braking and is_equal_approx(f.speed, 75), "held C slows forward")
	await _snap("brake")
	_tap(KEY_ESCAPE)
	_frames(60)
	_check(f.braking and is_equal_approx(f.speed, 75), "braking pauses")
	_key(KEY_C, false)
	_tap(KEY_ESCAPE)
	_check(store.save(2, f) == OK, "save while braking")
	var restored := store.restore(2)
	_check(restored != null and not restored.braking, "load without held input")
	restored.step(1.0, Vector2.ZERO, 1.0)
	_check(is_equal_approx(restored.speed, 75), "coast after load")
	DirAccess.remove_absolute(store.path(2))
	_frames(60)
	_check(not f.braking and is_equal_approx(f.speed, 75), "release during pause ends braking")
	_hold(KEY_C, 185)
	_check(f.speed == 0 and menu.visible and menu.page == TrainingMenu.Page.FINISHED, "completion")
	_check(not f.braking and not jet.visible and f.velocity == Vector2.ZERO, "fully stopped")
	await _snap("done")
	menu.free_flight()
	_hold(KEY_W, 90)
	_hold(KEY_S, 12)
	_frames(20)
	_check(roundi(f.speed) == 25 and not f.braking, "manual S still coasts on release")
	_tap(KEY_TAB)
	_key(KEY_C, true)
	_hold(KEY_A, 24)
	_check(f.braking and f.turn_rate < 0 and roundi(f.speed) == 15, "brake and steer on map")
	await _snap("map_brake")
	_tap(KEY_TAB)
	_frames(40)
	_key(KEY_C, false)
	_check(f.speed == 0 and not f.braking, "braking through chart transition")
	var parked := f.center
	var bow := Vector2.from_angle(f.heading)
	_hold(KEY_S, 60)
	_frames(30)
	_check(roundi(f.speed) == -20 and (f.center - parked).dot(bow) < -19, "reverse and coast")
	_check(f.status() == "倒车" and f.velocity.dot(bow) < 0.0, "negative speed without flipping heading")
	_hold(KEY_S, 150)
	_check(f.speed == -TrainingFlight.MAX_REVERSE and jet.visible, "reverse limit")
	await _snap("reverse")
	_check(store.save(2, f) == OK, "save reverse")
	var backward := store.restore(2)
	_check(backward != null and backward.speed == f.speed and backward.velocity.is_equal_approx(f.velocity), "restore reverse")
	DirAccess.remove_absolute(store.path(2))
	_tap(KEY_TAB)
	_hold(KEY_D, 30)
	_check(f.velocity.dot(Vector2.from_angle(f.heading)) < 0.0, "reverse turn")
	await _snap("reverse_map")
	_key(KEY_C, true)
	_frames(60)
	_check(f.braking and roundi(f.speed) == -33, "reverse C approaches zero")
	_key(KEY_C, false)
	_frames(30)
	_check(not f.braking and roundi(f.speed) == -33, "release preserves reverse speed")
	_tap(KEY_TAB)
	_hold(KEY_C, 90)
	_check(f.speed == 0.0 and not f.braking and not jet.visible, "reverse C stops without overshoot")
	_hold(KEY_W, 30)
	_hold(KEY_S, 54)
	_check(roundi(f.speed) == -10, "S through stop into reverse")
	_hold(KEY_W, 54)
	_check(roundi(f.speed) == 10, "W through stop into forward")
	_tap(KEY_ESCAPE)
	menu.slots(false)
	menu._select(1,false)
	menu._load_slot()
	f = game.flight
	_check(f.center.is_equal_approx(position) and f.ship_id == TrainingFlight.PATROL and roundi(f.speed) == 65, "restore")
	game.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_check(menu.page == TrainingMenu.Page.EXIT, "close confirmation")
	menu.back()
	menu.confirm_exit("title")
	menu.slots(true)
	menu._select(1,true)
	_check(menu.page == TrainingMenu.Page.OVERWRITE, "overwrite prompt")
	menu._save()
	await scene_changed
	_check(current_scene.has_node("ShipFlybys") and session.state.flight.fuel == fuel, "return without fuel cost")
	current_scene.get_node("Menu/Stack/Actions/LoadGame").pressed.emit()
	await _hover(current_scene.get("_slots").get_child(0))
	await _snap("slots")
	current_scene.get("_slots").get_child(0).pressed.emit()
	await scene_changed
	_check(current_scene.get("flight").ship_id == TrainingFlight.PATROL, "load from title")
	DirAccess.remove_absolute(store.path(1))
	DirAccess.remove_absolute(store.directory)
	DirAccess.remove_absolute(config_path)
	if errors.is_empty():
		print("Flight training checks passed.")
	quit(0 if errors.is_empty() else 1)
