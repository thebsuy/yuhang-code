extends SceneTree

var failed := false
var game: Variant


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL ", label)


func key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func tap(code: Key) -> void:
	key(code, true)
	key(code, false)


func ticks(n: int) -> void:
	for i in n:
		game._physics_process(1.0 / 60.0)


func snap(label: String) -> void:
	if DisplayServer.get_name() == "headless" or not OS.get_cmdline_user_args().has("--capture"):
		return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/range_" + label + ".png")


func mouse(point: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.position = point
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	root.push_input(e, true)


func click(button: Button) -> void:
	var p := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = p
	root.push_input(motion, true)
	mouse(p, true)
	mouse(p, false)


func check_groups(sim: PatrolRange, registry: ContentRegistry) -> void:
	var clock: float = game.flight.elapsed
	tap(KEY_B)
	await process_frame
	await process_frame
	var panel: Variant = game.menu._box.get_child(3)
	check(game.menu.visible and not game.field.show_reticle, "group editor pointer")
	ticks(6)
	check(game.flight.elapsed == clock, "group editor pauses")
	await snap("groups")
	click(panel.cells[3])
	click(panel.headers[1])
	check(panel.active == 1 and panel.groups[1] == 1, "edit draft")
	await snap("split")
	tap(KEY_ESCAPE)
	check(not game.menu.visible and sim.groups[1] == 0, "cancel draft")
	tap(KEY_B)
	await process_frame
	await process_frame
	panel = game.menu._box.get_child(3)
	click(panel.modes[0])
	click(panel.get_child(-1))
	check(not game.menu.visible and sim.linked[0], "apply linked")
	key(KEY_SPACE,true)
	ticks(1)
	key(KEY_SPACE,false)
	check(sim.ammo == 148 and sim.pulses.size() == 2, "paired volley")
	var copy := PatrolRange.new(registry)
	check(copy.restore(sim.snapshot()) and copy.linked[0] and copy.cooldown > sim.spec.interval, "restore linked")
	copy.ammo = 1
	copy.step(0.4, Vector2.ZERO, 0, Vector2.RIGHT, true)
	check(copy.ammo == 0 and copy.reload_left > 0, "last round")
	ticks(20)
	tap(KEY_ESCAPE)
	tap(KEY_B)
	await process_frame
	await process_frame
	panel = game.menu._box.get_child(3)
	click(panel.cells[3])
	click(panel.get_child(-1))
	check(game.menu.page == TrainingMenu.Page.PAUSE and sim.groups[1] == 1, "return to pause")
	tap(KEY_ESCAPE)
	tap(KEY_2)
	key(KEY_SPACE,true)
	ticks(1)
	key(KEY_SPACE,false)
	check(sim.active_group == 1 and sim.flash[1] > 0 and sim.flash[0] == 0, "select right")
	tap(KEY_1)
	key(KEY_SPACE,true)
	ticks(1)
	check(sim.ammo == 147, "switch preserves cooldown")
	ticks(8)
	key(KEY_SPACE,false)
	check(sim.flash[0] > 0 and sim.ammo == 146, "select left")
	await snap("selected")
	var second := TrainingHud.HUD_ORIGIN + Vector2(128,272) * float(game.hud.ui_scale)
	mouse(second, true)
	mouse(second, false)
	ticks(12)
	check(sim.active_group == 1 and sim.ammo == 146 and not game.field.show_reticle, "HUD selection without firing")
	var edit := TrainingHud.HUD_ORIGIN + Vector2(45,244) * float(game.hud.ui_scale)
	mouse(edit, true)
	mouse(edit, false)
	await process_frame
	await process_frame
	check(game.menu.visible and game.menu.page == TrainingMenu.Page.GROUPS, "HUD opens editor")
	panel = game.menu._box.get_child(3)
	click(panel.get_child(-3))
	click(panel.get_child(-1))
	check(sim.groups[1] == 0 and not sim.linked[0], "restore defaults")
	ticks(20)
	for side in [-1, 1]:
		var point: Vector2 = game.hull.position + Vector2(side * 180, 0)
		var mount := sim.next_side
		var before := sim.ammo
		mouse(point, true)
		ticks(1)
		check(sim.outside and sim.ammo == before - 1, "click beyond arc while turning")
		var direction := Vector2.from_angle(game.flight.heading + sim.angles[mount])
		check(absf(sim.angles[mount]) < PI / 4 and sim.pulses.back().direction.is_equal_approx(direction), "current mount direction")
		ticks(36)
		mouse(point, false)
		var limit := Vector2.from_angle(game.flight.heading + side * PI / 4)
		check(sim.ammo == before - 5 and sim.pulses.back().direction.is_equal_approx(limit), "held fire at arc edge")
		await snap("outside_" + str(side))
		ticks(10)
	# Reset the entire test session before the damage/flight checks.
	game._replace(TrainingFlight.new(registry, TrainingFlight.PATROL))
	game.flight.lesson = TrainingFlight.Lesson.FREE
	ticks(12)


func check_contacts(registry: ContentRegistry) -> void:
	var f := TrainingFlight.new(registry, TrainingFlight.PATROL)
	f.lesson = TrainingFlight.Lesson.FREE
	var sim := f.range_state
	var first := sim.rocks[0]
	var initial := first.hp
	f.speed = 100.0
	f.velocity = Vector2.UP * f.speed
	f.step(1.5, Vector2.ZERO, 1.0)
	check(f.speed > 0 and f.speed < 100 and first.velocity.y < f.velocity.y, "bow impulse")
	check((f.velocity + first.velocity * first.mass).distance_to(Vector2.UP * 100) < 0.001, "momentum")
	print("Bow contact at 100 U/s: ship %.2f, rock %.2f U/s" % [f.speed, first.velocity.length()])
	check(first.hp == initial and f.hull_integrity == 100, "no contact damage")
	var coast := first.velocity
	var start := first.point
	f.step(1.0, Vector2.ZERO, 1.0, true)
	check(first.velocity == coast and first.point.distance_to(start + coast) < 0.002, "drift while ship brakes")
	var light_speed := coast.length()
	sim.place(Vector2(3000,3000), 0)
	var heavy := sim.rocks.back() as PatrolRange.Rock
	heavy.point = Vector2.UP * 112
	f.center = Vector2.ZERO
	f.speed = 100
	f.velocity = Vector2.UP * 100
	f.step(0.6, Vector2.ZERO, 1.0)
	check(f.speed > 0 and f.speed < 30 and heavy.velocity.length() < light_speed, "mass response")
	print("Heavy contact at 100 U/s: ship %.2f, rock %.2f U/s" % [f.speed, heavy.velocity.length()])
	f.heading = 0
	f.center = Vector2.ZERO
	sim.place(f.center, PI)
	f.speed = -58
	f.velocity = Vector2.LEFT * 58
	f.step(1.2, Vector2.ZERO, 1.0)
	check(f.speed < 0 and f.speed > -58 and sim.rocks[0].velocity.x < f.velocity.x, "stern impulse")
	sim.place(Vector2(3000,3000), 0)
	first = sim.rocks[0]
	first.point = Vector2.ZERO
	f.center = Vector2(-63, -8)
	f.velocity = Vector2.RIGHT * 90
	f.speed = 90
	f.step(0.03, Vector2.ZERO, 1.0)
	check(f.velocity.y < 0 and f.speed > 0 and f.speed < 90, "glancing slide")
	check(sim.separation(0, f.center, f.heading).is_zero_approx(), "slide clears rock")
	var slide := f.velocity
	f.step(0.2, Vector2.ZERO, 1.0)
	check(f.velocity.is_equal_approx(slide), "passive drift after side contact")
	first.velocity = Vector2.ZERO
	f.center = Vector2.ZERO
	f.velocity = Vector2.ZERO
	f.speed = 0
	first.hp = 0
	first.wait = 0.01
	sim.step(1, f.center, f.heading, Vector2.RIGHT, false)
	check(first.hp == 0, "defer occupied respawn")
	f.step(0.3, Vector2.UP, 1.0)
	check(f.center.x > 0 and f.center.x < 1, "broken rock is passable")
	sim.step(0.1, Vector2(200,0), f.heading, Vector2.RIGHT, false)
	check(first.hp == first.max_hp and first.hp >= 500 and first.hp <= 1000, "clear respawn")
	f.set_ship(registry, TrainingFlight.FREIGHTER)
	f.set_ship(registry, TrainingFlight.PATROL)
	check(sim.separation(0, f.center, f.heading).is_zero_approx(), "separate after ship switch")
	sim.place(Vector2(3000,3000), 0)
	var a := sim.rocks[0]
	var b := sim.rocks[1]
	a.point = Vector2(200,0)
	b.point = Vector2(245,0)
	a.velocity = Vector2.RIGHT * 40
	f.step(0.5, Vector2.ZERO, 1.0)
	check(b.velocity.x > a.velocity.x and a.point.distance_to(b.point) >= a.radius + b.radius, "rock chain collision")
	check(absf(a.velocity.x * a.mass + b.velocity.x * b.mass - 40 * a.mass) < 0.001, "rock pair momentum")
	f.center = Vector2.ZERO
	f.speed = 0
	f.velocity = Vector2.ZERO
	a.point = Vector2(66, 0)
	a.velocity = Vector2.LEFT * 40
	f.step(0.1, Vector2.ZERO, 1.0)
	check(f.speed < 0 and f.velocity.x < 0 and a.velocity.x > -40, "incoming rock moves stationary ship")


func check_trails() -> void:
	var sim: PatrolRange = game.flight.range_state
	key(KEY_SPACE, true)
	ticks(1)
	key(KEY_SPACE, false)
	var shot := sim.pulses[0]
	var trail: Polygon2D = game.field.trails[shot]
	var origin := shot.point
	ticks(4)
	check(trail.visible and trail.uv[0].x == 0 and trail.uv[2].x < 1, "trail grows from emission")
	check((shot.point + shot.direction * trail.polygon[2].x).is_equal_approx(origin), "tail anchored in space")
	await snap("trail")
	ticks(1)
	check(sim.pulses.is_empty() and game.field.trails.has(shot), "afterglow survives hit")
	check(absf(shot.point.distance_to(sim.rocks[0].point) - sim.rocks[0].radius) < 0.01, "exact contact point")
	ticks(2)
	check(trail.uv[0].x > 0 and trail.uv[2].x <= 1.00001, "afterglow ages")
	var paused := trail.uv
	await snap("afterglow")
	tap(KEY_ESCAPE)
	ticks(20)
	check(trail.uv == paused, "paused trail")
	tap(KEY_ESCAPE)
	ticks(6)
	check(game.field.trails.is_empty(), "afterglow expires")
	key(KEY_SPACE, true)
	ticks(2)
	key(KEY_SPACE, false)
	tap(KEY_T)
	check(game.field.trails.is_empty(), "reset clears trails")


func _run() -> void:
	var registry: ContentRegistry = root.get_node("GameSession").content
	check_contacts(registry)
	var sim := PatrolRange.new(registry)
	var dt := 1.0 / 60.0
	for i in 1360:
		var before := sim.ammo
		var side := sim.next_side
		sim.step(dt, Vector2.ZERO, 0, Vector2(112,0), true)
		if before != sim.ammo:
			check(sim.next_side == 1 - side and sim.flash[side] > 0, "alternation")
			if sim.ammo == 0:
				break
	check(sim.ammo == 0 and sim.reload_left == 9.0 and sim.destroyed > 0, "full magazine")
	for i in 539:
		sim.step(dt, Vector2.ZERO, 0, Vector2.UP, true)
	check(sim.ammo == 0 and absf(sim.angles[0] + PI/4) < 0.001, "arc and delay")
	sim.step(dt, Vector2.ZERO, 0, Vector2.UP, false)
	check(sim.ammo == 150 and sim.outside, "refill exactly at 9s")
	sim.place(Vector2(3000,3000), 0.0)
	sim.step(1, Vector2.ZERO, 0, Vector2.RIGHT * 900, true)
	sim.step(0.5, Vector2.ZERO, 0, Vector2.RIGHT, false)
	check(is_equal_approx(sim.pulses[0].travel, 540.0), "1080 U/s")
	sim.step(459.0 / sim.spec.pulse_speed, Vector2.ZERO, 0, Vector2.RIGHT, false)
	check(sim.pulses.size() == 1, "999 U")
	sim.step(dt, Vector2.ZERO, 0, Vector2.RIGHT, false)
	check(sim.pulses.is_empty(), "1000 U")
	change_scene_to_file("res://views/tutorial/flight_training.tscn")
	await scene_changed
	game = current_scene
	game.set_physics_process(false)
	tap(KEY_G)
	tap(KEY_F)
	ticks(12)
	await check_trails()
	game._replace(TrainingFlight.new(registry, TrainingFlight.PATROL))
	game.flight.lesson = TrainingFlight.Lesson.FREE
	ticks(12)
	await check_groups(game.flight.range_state, registry)
	var f: TrainingFlight = game.flight
	sim = f.range_state
	check(f.ship_id == TrainingFlight.PATROL and game.field.visible, "patrol")
	for rock in sim.rocks:
		check(rock.hp >= 500 and rock.hp <= 1000 and rock.hp == rock.max_hp, "spawn health")
	var legacy := sim.snapshot()
	for key_name in ["active", "groups", "linked"]:
		legacy.erase(key_name)
	for row: Array in legacy.rocks:
		row.resize(5)
	var old := PatrolRange.new(registry)
	check(old.restore(legacy) and old.rocks[0].velocity == Vector2.ZERO, "old stationary rocks")
	for row: Array in legacy.rocks:
		row.resize(4)
		row[2] = 3
	for i in 19:
		legacy.pulses.append([float(i * 54), 0, 0, i * 54])
	check(old.restore(legacy) and old.rocks[0].hp * 2 == old.rocks[0].max_hp, "legacy health")
	key(KEY_SPACE, true)
	ticks(11)
	await snap("flash")
	check(sim.rocks[0].max_hp - sim.rocks[0].hp == 30, "first hit")
	var hits := ceili(sim.rocks[0].max_hp / 30.0)
	ticks((hits - 1) * 9)
	key(KEY_SPACE, false)
	check(sim.destroyed == 1, "target break")
	check(game.field.debris.size() >= 96, "fracture particles")
	await snap("hit")
	ticks(15)
	await snap("shards")
	var point: Vector2 = game.hull.position + (sim.rocks[1].point - f.center) * game._world_scale
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion, true)
	ticks(20)
	check(game.field.show_reticle, "reticle in field")
	mouse(point, true)
	ticks(21)
	mouse(point, false)
	check(sim.rocks[1].hp < sim.rocks[1].max_hp and sim.angles[0] < -0.4, "mouse and swivel")
	await snap("side")
	tap(KEY_R)
	sim.rocks[6].velocity = Vector2(5, 12)
	ticks(60)
	var paused_at := sim.rocks[6].point
	tap(KEY_ESCAPE)
	ticks(90)
	check(sim.rocks[6].point == paused_at, "pause drift")
	check(is_equal_approx(sim.reload_left, 8), "pause")
	tap(KEY_ESCAPE)
	await snap("reload")
	var store := TrainingStore.new(registry)
	sim.groups[1] = 1
	sim.select_group(1)
	store.directory = "user://tests/range_%d" % Time.get_ticks_usec()
	check(store.save(1, f) == OK, "save")
	var loaded := store.restore(1)
	check(loaded != null and loaded.range_state.groups == sim.groups and loaded.range_state.active_group == 1, "save group assignment")
	check(loaded != null and loaded.range_state.ammo == sim.ammo and is_equal_approx(loaded.range_state.reload_left, 8), "load")
	check(loaded.range_state.rocks[1].hp == sim.rocks[1].hp and loaded.range_state.rocks[1].max_hp == sim.rocks[1].max_hp, "restore health")
	check(loaded.range_state.rocks[6].velocity == Vector2(5, 12) and loaded.range_state.rocks[6].point.is_equal_approx(paused_at), "restore drift")
	DirAccess.remove_absolute(store.path(1))
	DirAccess.remove_absolute(store.directory)
	tap(KEY_TAB)
	ticks(480)
	check(sim.ammo == 150 and not game.field.visible, "reload on map")
	check(sim.rocks[6].point.distance_to(paused_at + Vector2(40,96)) < 0.02, "drift on map")
	tap(KEY_TAB)
	tap(KEY_T)
	key(KEY_W, true)
	ticks(155)
	key(KEY_W, false)
	check(f.speed > 0 and f.speed < 51 and sim.rocks[0].velocity.y < -30 and f.center.distance_to(sim.rocks[0].point) >= 64, "scene collision")
	await snap("contact")
	tap(KEY_F)
	ticks(1)
	check(not game.field.visible, "freighter")
	if not failed:
		print("Patrol range checks passed.")
	quit(1 if failed else 0)
