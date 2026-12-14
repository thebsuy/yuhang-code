class_name EnginePreview
extends Control

## Isolated flight rig. Never mutates GameSession, its course or its fuel.
const TOP_SPEED := 7.2
const LOOP_SECONDS := 13.0
var flight := LocalFlight.new(Vector2i(22, 12))
var automatic := true
var elapsed := 0.0
var throttle := 0.0
var frozen := false
var auto_braking := false
var _angle := 0.0
var _turn := 0.0
var _velocity_change := 0.0
var _star_drift := Vector2.ZERO
@onready var hull: Sprite2D = $Hull
@onready var exhaust: EngineExhaust = $Hull/Exhaust
@onready var _state: Label = $Status
@onready var _readout: Label = $Speed
@onready var _mode: Button = $Mode
@onready var _switch: Button = $ShipType


func _ready() -> void:
	OptionHighlight.attach(_switch)
	OptionHighlight.attach(_mode)
	_ship_layout()
	resized.connect(_ship_layout)
	_refresh()


func _ship_layout() -> void:
	var width := minf(size.x * 0.601, size.y * 1.12)
	hull.scale = Vector2.ONE * width / hull.texture.get_width()
	hull.position = size * 0.5 + Vector2(width * 0.155, 0.0)


func _switch_ship() -> void:
	hull.texture = EngineExhaust.PATROL if hull.texture == EngineExhaust.FREIGHTER else EngineExhaust.FREIGHTER
	_switch.text = "巡逻舰  ⇄" if hull.texture == EngineExhaust.PATROL else "运输舰  ⇄"
	_ship_layout()


func _toggle_mode() -> void:
	automatic = not automatic
	auto_braking = false
	elapsed = 0.0
	_refresh()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo or key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return
	match key.physical_keycode:
		KEY_W, KEY_S, KEY_A, KEY_D:
			automatic = false
		KEY_SPACE:
			frozen = not frozen
		KEY_R:
			_toggle_mode()
		KEY_TAB:
			_switch_ship()
		KEY_C:
			if frozen:
				return
			automatic = false
			auto_braking = throttle != 0.0 or not flight.velocity.is_zero_approx()
		KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			if self == get_tree().current_scene:
				get_tree().quit()
			else:
				get_tree().change_scene_to_file("res://views/menu/main_menu.tscn")
			return
		_:
			return
	get_viewport().set_input_as_handled()
	_refresh()


func _physics_process(dt: float) -> void:
	if frozen or not is_visible_in_tree():
		return
	var command := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	if automatic:
		elapsed = fposmod(elapsed + dt, LOOP_SECONDS)
		command = Vector2.ZERO
		if elapsed < 2.25:
			command.y = -1.0
		elif elapsed >= 4.5 and elapsed < 6.0:
			command.x = -1.0
		elif elapsed >= 7.0 and elapsed < 8.5:
			command.x = 1.0
		elif elapsed >= 9.5:
			command.y = 1.0
	step(dt, command)


func step(dt: float, command: Vector2) -> void:
	if dt <= 0.0:
		return
	var old_throttle := throttle
	if auto_braking or throttle * command.y > 0.0:
		throttle = move_toward(throttle, 0.0, dt * 0.5)
		if absf(throttle) < 0.00001:
			throttle = 0.0
	else:
		throttle = clampf(throttle - command.y * dt * 0.5, 0.0 if automatic else -1.0, 1.0)
	flight.controls = Vector2(command.x, -throttle)
	flight.advance(dt, true, 1.0)
	var speed := flight.velocity.length()
	if throttle == 0.0 and speed == 0.0:
		auto_braking = false
	# Remove the camera's follow rotation. A modest lead keeps the full hull
	# in frame, including the plume, even during a continuous turn.
	_turn = clampf(flight.turn_rate / 1.18, -1.0, 1.0)
	_angle = move_toward(_angle, _turn * 0.205, dt * 0.65)
	hull.rotation = _angle
	_star_drift -= flight.velocity.rotated(_angle - flight.heading) * dt * 13.0
	# Only throttle changes should affect the burn during a turn.
	_velocity_change = clampf((absf(throttle) - absf(old_throttle)) / (dt * 0.5), -1.0, 1.0)
	if absf(_velocity_change) < 0.01:
		_velocity_change = 0.0
	exhaust.drive(dt, speed / TOP_SPEED, _velocity_change, _turn)
	_refresh()
	queue_redraw()


func _refresh() -> void:
	var label := "恒速"
	if flight.velocity.is_zero_approx():
		label = "待机"
	if auto_braking:
		label = "自动制动"
	elif throttle < 0.0:
		label = "倒车"
	elif absf(_turn) > 0.05:
		label = "左转" if _turn < 0.0 else "右转"
	elif _velocity_change > 0.0:
		label = "加速"
	elif _velocity_change < 0.0:
		label = "减速"
	_state.text = "暂停" if frozen else label
	var speed := flight.velocity.length() * (-1.0 if throttle < 0.0 else 1.0)
	_readout.text = "航速   %03d" % TrainingFlight.indicated_speed(100.0 * speed / TOP_SPEED)
	_mode.text = "自动演示" if automatic else "手动操作"
	_mode.button_pressed = automatic


func _draw() -> void:
	if size.x < 1 or size.y < 1:
		return
	for i in 72:
		var layer := 0.35 + (i % 7) * 0.11
		var p := Vector2(i * 157.27, i * i * 17.13) + _star_drift * layer
		p = Vector2(fposmod(p.x, size.x), fposmod(p.y, size.y))
		draw_circle(p, layer * 1.05, Color(0.72, 0.9, 1.0, layer * 0.65))
