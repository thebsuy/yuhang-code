extends Control

const SPACE := preload("res://assets/art/ui/sector_background.png")
const OCEAN := preload("res://assets/art/sector/ocean.tres")
var flight: TrainingFlight
var hud := TrainingHud.new()
var menu := TrainingMenu.new()
var field := RangeDisplay.new()
var zoom := 1.0
var firing := false
var tap := false
var cursor := Vector2.ZERO
var follow := 1.0
var response := 1.0
var offset := Vector2.ZERO
var pointer_active := false
var _was_auto_quit := true
var _world_scale := 1.0
var _stars := PackedVector3Array()
@onready var hull: Sprite2D = $Hull
@onready var exhaust: EngineExhaust = $Hull/Exhaust


func _ready() -> void:
	_was_auto_quit = get_tree().auto_accept_quit
	get_tree().auto_accept_quit = false
	GameSession.running = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 723
	for i in 255:
		_stars.append(Vector3(rng.randf(), rng.randf(), rng.randf_range(0.2, 1.0)))
	add_child(field)
	add_child(hud)
	add_child(menu)
	menu.registry = GameSession.content
	menu.store = GameSession.training_store
	menu.resumed.connect(_resume)
	menu.replaced.connect(_replace)
	menu.options_changed.connect(_options)
	menu.visibility_changed.connect(_update_pointer)
	exhaust.deflection_limit = deg_to_rad(10)
	_replace(GameSession.training if GameSession.training else TrainingFlight.new(GameSession.content))
	resized.connect(_layout)
	if flight.lesson == TrainingFlight.Lesson.DONE:
		menu.finish()


func _replace(state: TrainingFlight) -> void:
	zoom = 1.0
	field.bind(state)
	flight = state
	GameSession.training = flight
	menu.flight = flight
	offset = Vector2.ZERO
	pointer_active = false
	hud.expanded = false
	_options()
	exhaust.phase = flight.elapsed
	exhaust.drive(0.4, absf(flight.speed) / TrainingFlight.MAX_SPEED, 0, flight.turn_rate / TrainingFlight.MAX_TURN)
	_layout()


func _exit_tree() -> void:
	_show_pointer()
	get_tree().auto_accept_quit = _was_auto_quit
	GameSession.training = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		menu.confirm_exit("quit")
	elif what == NOTIFICATION_WM_MOUSE_EXIT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		pointer_active = false
		firing = false
		tap = false
		_show_pointer()


func _show_pointer() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _aiming_with_mouse() -> bool:
	return pointer_active and cursor.y < hud.dash.position.y and not hud.expanded and hud.group_at(cursor) < 0


func _update_pointer() -> void:
	if not flight or not is_inside_tree():
		return
	var aiming := flight.ship_id == TrainingFlight.PATROL and not hud.expanded and not menu.visible
	field.show_reticle = aiming and (_aiming_with_mouse() or Input.is_physical_key_pressed(KEY_SPACE))
	if field.show_reticle:
		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	else:
		_show_pointer()
	field.queue_redraw()


func _options() -> void:
	firing = false
	tap = false
	hud.motion = menu.option("motion", 1.0) > 0
	hud.ui_scale = clampf(menu.option("scale", 1.0), 0.85, 1.1)
	hud.modulate.a = clampf(menu.option("opacity", 1.0), 0.5, 1.0)
	follow = clampf(menu.option("follow", 1.0), 0.5, 2.0)
	response = clampf(menu.option("response", 1.0), 0.5, 2.0)
	hull.texture = EngineExhaust.PATROL if flight.ship_id == TrainingFlight.PATROL else EngineExhaust.FREIGHTER
	_layout()


func _resume() -> void:
	pointer_active = false
	_layout()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and not menu.visible:
		pointer_active = true
		cursor = event.position
	var patrol := flight.ship_id == TrainingFlight.PATROL
	if patrol and not menu.visible and not hud.expanded and event is InputEventMouseButton:
		cursor = event.position
		pointer_active = true
		if event.button_index == MOUSE_BUTTON_LEFT:
			var region := hud.group_at(cursor)
			if region >= 0:
				firing = false
				tap = false
				if event.pressed:
					if region == TrainingHud.GROUP_EDIT:
						menu.weapon_groups()
					else:
						flight.range_state.select_group(region)
				get_viewport().set_input_as_handled()
				return
			firing = event.pressed and cursor.y < hud.dash.position.y
			tap = tap or firing
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			zoom = clampf(zoom * (1.4 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.4), 0.115, 1.0)
			_layout()
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
		return
	match event.physical_keycode:
		KEY_B:
			if not patrol or hud.expanded:
				return
			if menu.visible and menu.page == TrainingMenu.Page.GROUPS:
				menu.back()
			elif not menu.visible or menu.page == TrainingMenu.Page.PAUSE:
				firing = false
				tap = false
				menu.weapon_groups()
			else:
				return
		KEY_1, KEY_2:
			if menu.visible or not patrol or hud.expanded:
				return
			flight.range_state.select_group(event.physical_keycode - KEY_1)
		KEY_F:
			if menu.visible:
				return
			flight.set_ship(menu.registry, TrainingFlight.FREIGHTER if patrol else TrainingFlight.PATROL)
			pointer_active = false
			zoom = 1.0
			_options()
		KEY_R, KEY_T:
			if menu.visible or not patrol or hud.expanded:
				return
			if event.physical_keycode == KEY_R:
				flight.range_state.reload()
			else:
				flight.range_state.place(flight.center, flight.heading)
				pointer_active = false
		KEY_ESCAPE:
			firing = false
			tap = false
			if menu.visible:
				menu.back()
			else:
				menu.pause()
		KEY_TAB:
			firing = false
			tap = false
			pointer_active = false
			if menu.visible:
				return
			hud.expanded = not hud.expanded
			_layout()
		KEY_G:
			if menu.visible or flight.lesson >= TrainingFlight.Lesson.DONE:
				return
			menu.free_flight()
		_:
			return
	get_viewport().set_input_as_handled()


func _physics_process(dt: float) -> void:
	if menu.visible:
		return
	var controls := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	flight.step(dt, controls, response, Input.is_physical_key_pressed(KEY_C))
	if flight.ship_id == TrainingFlight.PATROL:
		var mouse := _aiming_with_mouse()
		var target := (cursor - hull.position) / _world_scale if mouse else Vector2.from_angle(flight.heading) * 112.0
		var trigger := (mouse and (tap or firing)) or Input.is_physical_key_pressed(KEY_SPACE)
		if Input.is_physical_key_pressed(KEY_SPACE):
			target = Vector2.from_angle(flight.heading) * 112.0
		field.aim = target
		flight.range_state.step(dt, flight.center, flight.heading, target, trigger and not hud.expanded)
		tap = false
	exhaust.drive(dt, absf(flight.speed) / TrainingFlight.MAX_SPEED, flight.acceleration, flight.turn_rate / TrainingFlight.MAX_TURN)
	_frame(dt)
	if flight.lesson == TrainingFlight.Lesson.DONE:
		menu.finish()


func _layout() -> void:
	if flight:
		_frame(0.0)


func _frame(dt: float) -> void:
	hud.size = size
	hud.sync(flight)
	hull.visible = not hud.expanded
	hull.rotation = flight.heading
	var patrol := flight.ship_id == TrainingFlight.PATROL
	var length_px := minf(size.x * 0.18, size.y * 0.285) * (zoom if patrol else 1.0)
	hull.scale = Vector2.ONE * length_px / hull.texture.get_width()
	_world_scale = length_px / 100.0
	# Translate world coordinates into a north-up screen, independently of HUD size.
	var anchor := Vector2(size.x * 0.5, hud.dash.position.y * 0.5)
	if patrol:
		anchor -= Vector2.from_angle(flight.heading) * hud.dash.position.y * 0.157
	var aim := Vector2.ZERO
	if pointer_active and not hud.expanded and (not patrol or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
		var pointer := get_local_mouse_position()
		var displacement := pointer - size * 0.5
		var radius := minf(size.x, size.y) * 0.1
		if pointer.y < hud.dash.position.y and displacement.length() > radius:
			displacement -= displacement.normalized() * radius
			aim = (displacement / (size * 0.5 - Vector2.ONE * radius)).clamp(-Vector2.ONE, Vector2.ONE)
			aim *= size * Vector2(0.30, 0.2)
	var tau := 0.4 if aim.is_zero_approx() else 0.25
	offset = offset.lerp(aim, 1 - exp(-dt * 3 * follow / tau))
	var pos := anchor - offset
	# Bound the rotated body and both live exhaust quads, including gimbal travel.
	var basis := Transform2D(hull.rotation, Vector2.ZERO).scaled(hull.scale)
	var bounds := basis * hull.get_rect()
	for jet in exhaust.jets:
		if jet.visible:
			bounds = bounds.merge((basis * jet.transform) * jet.get_rect())
	var margin := minf(size.x, size.y) * 0.065
	var low := Vector2.ONE * margin - bounds.position
	var high := Vector2(size.x, hud.dash.position.y) - Vector2.ONE * margin - bounds.end
	var edge := 169.0 * hud.ui_scale
	low.x = maxf(low.x, edge - bounds.position.x)
	high.x = minf(high.x, size.x - edge - bounds.end.x)
	hull.position = pos.clamp(low, high.max(low))
	offset = anchor - hull.position
	field.visible = patrol and not hud.expanded
	field.position = hull.position
	field.scale = Vector2.ONE * _world_scale
	if patrol:
		field.sync_trails()
	_update_pointer()
	queue_redraw()


func _draw() -> void:
	if not flight:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("030913"))
	var world := flight.center * _world_scale + (Vector2.ZERO if hud.expanded else offset)
	var star_camera := flight.center * hud.map_scale() if hud.expanded else world
	var stretch := maxf(size.x / SPACE.get_width(), size.y / SPACE.get_height()) * 1.13
	var extent := SPACE.get_size() * stretch
	var drift := Vector2(sin(world.x * 0.00012), sin(world.y * 0.00012)) * size * 0.045
	draw_texture_rect(SPACE, Rect2((size - extent) * 0.5 - drift, extent), false, Color(0.64,0.8,0.91))
	var diameter := minf(size.x * 0.59, size.y * 0.97)
	var planet := size * Vector2(0.855, -0.19) - world * 0.027
	draw_texture_rect(OCEAN, Rect2(planet - 0.5 * Vector2.ONE * diameter, Vector2.ONE * diameter), false)
	var drift_velocity := flight.velocity * 0.014
	for star in _stars:
		var p := Vector2(star.x, star.y) * size
		var layer := star.z * star.z
		p -= star_camera * (0.08 + layer * 0.92)
		p = Vector2(fposmod(p.x, size.x), fposmod(p.y, size.y))
		var c := Color(0.74,0.92,1.0,0.23 + 0.58 * layer)
		if not hud.expanded and hud.motion and layer > 0.5 and absf(flight.speed) > 15:
			draw_line(p, p - drift_velocity * layer * 2, c, 1.0, true)
		else:
			draw_circle(p, 0.35 + 0.62 * layer, c, true, -1, true)
	# In map view the HUD projects the same beacon coordinates at radar scale.
	if hud.expanded:
		return
	for point in flight.visible_marks:
		var p := hull.position + (point - flight.center) * _world_scale
		if not Rect2(Vector2.ZERO, size).has_point(p):
			continue
		var detected := flight.contacts.has(point)
		var color := Color("6eefff") if detected else Color("ffd195")
		draw_circle(p, 11, Color(color,0.09))
		draw_circle(p, 2.2, color)
		draw_polyline(PackedVector2Array([p+Vector2.UP*8,p+Vector2.RIGHT*8,p+Vector2.DOWN*8,p+Vector2.LEFT*8,p+Vector2.UP*8]),color,1.1,true)
		var label := "信标" if detected else "目视"
		draw_string(get_theme_default_font(), p + Vector2(14,4), "%s  %d U" % [label, point.distance_to(flight.center)], HORIZONTAL_ALIGNMENT_LEFT,-1,12,color)
