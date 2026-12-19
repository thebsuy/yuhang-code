extends SceneTree

## Run with --script res://tools/test_exhaust.gd; add -- --capture for GPU stills.
const STEP := 1.0 / 60.0
var _failed := false
var _demo: EnginePreview


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failed = true
		printerr("FAIL ", message)


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _run_frames(count: int) -> void:
	for i in count:
		_demo._physics_process(STEP)


func _snap(label: String) -> void:
	if not OS.get_cmdline_user_args().has("--capture") or DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var path := "res://.godot/exhaust_%s.png" % label
	_check(root.get_texture().get_image().save_png(path) == OK, path)


func _run() -> void:
	var menu := (load("res://views/menu/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	var flybys := menu.get_node("ShipFlybys") as MenuShipFlybys
	flybys.set_motion_enabled(true)
	flybys._on_next_pass_timeout()
	flybys._flight.pause()
	flybys._place_ship(0.5)
	flybys._process(0.3)
	_check(flybys._exhaust.jets[0].is_visible_in_tree(), "menu cruise")
	await _snap("menu")
	flybys.set_motion_enabled(false)
	_check(not flybys._exhaust.is_visible_in_tree(), "menu motion disabled")
	(menu.get_node("%NewVoyage") as Button).pressed.emit()
	await scene_changed
	var app := current_scene
	_demo = app.find_child("PreviewStage") as EnginePreview
	_demo.set_physics_process(false)
	await process_frame
	var jets := _demo.exhaust.jets
	var port := jets[0].position
	_key(KEY_W, true)
	_run_frames(12)
	var ignition := jets[0].scale.x
	_run_frames(48)
	_check(not _demo.automatic and jets[0].visible and jets[1].visible, "manual acceleration")
	var boost := jets[0].scale
	var plume := jets[0].material as ShaderMaterial
	var hot: Color = plume.get_shader_parameter(&"mantle_tint")
	_check(ignition < boost.x and boost.x < 200.0, "speed controls length during launch")
	await _snap("boost")
	_key(KEY_W, false)
	_run_frames(50)
	var cold: Color = plume.get_shader_parameter(&"mantle_tint")
	_check(is_equal_approx(boost.x, jets[0].scale.x) and boost.y > jets[0].scale.y and cold != hot, "same speed, thinner and cooler")
	await _snap("coast")
	_key(KEY_C, true)
	_run_frames(30)
	_check(_demo.braking and is_equal_approx(_demo.throttle, 0.25), "preview brakes while held")
	_key(KEY_C, false)
	_run_frames(30)
	_check(not _demo.braking and is_equal_approx(_demo.throttle, 0.25), "preview coasts on release")
	_key(KEY_C, true)
	_run_frames(36)
	_key(KEY_C, false)
	_check(not _demo.braking and _demo.flight.velocity == Vector2.ZERO and not jets[0].visible, "preview stopped")
	_key(KEY_W, true)
	_run_frames(150)
	_key(KEY_W, false)
	_run_frames(50)
	var cruise := jets[0].scale
	var start := _demo.exhaust.phase
	_run_frames(60)
	_check(is_equal_approx(cruise.x, 2.0 * boost.x) and cruise == jets[0].scale, "steady speed-proportional cruise size")
	_check(_demo.exhaust.phase > start and is_equal_approx(_demo.throttle, 1.0), "cruise flow and speed limit")
	_key(KEY_SPACE, true)
	_key(KEY_SPACE, false)
	start = _demo.exhaust.phase
	_run_frames(10)
	_check(_demo.frozen and _demo.exhaust.phase == start, "pause")
	_key(KEY_SPACE, true)
	_key(KEY_SPACE, false)
	var freighter_tint: Color = plume.get_shader_parameter(&"mantle_tint")
	_key(KEY_TAB, true)
	_key(KEY_TAB, false)
	_check(plume.get_shader_parameter(&"mantle_tint") != freighter_tint, "colour tied to ship")
	_check(jets[0].position != port and _demo.hull.texture == EngineExhaust.PATROL, "patrol ports")
	await _snap("patrol")
	var neutral := jets[0].position
	for key: Key in [KEY_A, KEY_D]:
		_key(key, true)
		_run_frames(45)
		var left := key == KEY_A
		var target := EngineExhaust.MAX_DEFLECTION * (1.0 if left else -1.0)
		_check(jets.size() == 2, "only rear jets")
		_check(jets[0].scale == jets[1].scale and jets[0].position != neutral, "matched nozzles")
		_check(is_equal_approx(jets[0].rotation, target) and jets[1].rotation == jets[0].rotation, "gimbal")
		var mat := _demo.hull.material as ShaderMaterial
		_check(mat != null and is_equal_approx(mat.get_shader_parameter(&"gimbal"), target), "nozzle sync")
		await _snap("left" if left else "right")
		_key(key, false)
		_run_frames(60)
		_check(jets[0].position == neutral and is_zero_approx(jets[0].rotation), "recenter")
	for ship in ["patrol", "freighter"]:
		if ship == "freighter":
			_key(KEY_TAB, true)
			_key(KEY_TAB, false)
			_key(KEY_W, true)
			_run_frames(150)
			_key(KEY_W, false)
			_run_frames(30)
		var ports := [jets[0].position, jets[1].position]
		var length := jets[0].scale.x
		var intensity: float = (jets[0].material as ShaderMaterial).get_shader_parameter(&"thrust")
		_key(KEY_S, true)
		for sample in 3:
			_run_frames(30)
			_check(_demo.exhaust.get_child_count() == 2, "no additional jets during braking")
			for i in jets.size():
				var jet := jets[i]
				var power: float = (jet.material as ShaderMaterial).get_shader_parameter(&"thrust")
				_check(jet.visible and jet.position == ports[i] and jet.position.x < 0, "fixed rear port")
				_check(jet.scale.x < length and power < intensity, "shorter and dimmer")
			length = jets[0].scale.x
			intensity = (jets[0].material as ShaderMaterial).get_shader_parameter(&"thrust")
			if sample == 1:
				await _snap("brake_" + ship)
		_run_frames(30)
		for jet in jets:
			_check(not jet.visible, "idle")
		_run_frames(126)
		_key(KEY_S, false)
		_run_frames(12)
		_check(_demo.throttle == -1.0 and _demo.flight.velocity.dot(Vector2.from_angle(_demo.flight.heading)) < 0, "reverse cruise")
		_check(jets[0].visible and jets[1].visible, "fixed ports during reverse")
		await _snap("reverse_" + ship)
		_key(KEY_C, true)
		_run_frames(130)
		_key(KEY_C, false)
		_check(_demo.flight.velocity == Vector2.ZERO and not jets[0].visible, "stop from reverse")
	_key(KEY_R, true)
	_key(KEY_R, false)
	_run_frames(30)
	_check(_demo.automatic and jets[0].visible, "resume demo")
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	await scene_changed
	_check(current_scene.has_node("ShipFlybys"), "back to menu")
	if not _failed:
		print("Engine exhaust checks passed.")
	quit(1 if _failed else 0)
