class_name MenuShipFlybys
extends Control

const SHIPS: Array[Texture2D] = [
	preload("res://assets/art/ships/cargo_hauler.png"),
	preload("res://assets/art/ships/patrol_ship.png"),
]
const FIRST_PASS_DELAY := 2.6

var _motion_enabled := false
var _next_ship := 0
var _flight: Tween
var _entry := Vector2.ZERO
var _exit := Vector2.ZERO
var _ship_width_ratio := 0.28

@onready var _timer: Timer = $NextPass
@onready var _ship: Sprite2D = $Ship
@onready var _exhaust: EngineExhaust = $Ship/Exhaust


func _process(delta: float) -> void:
	if _motion_enabled and _ship.visible:
		_exhaust.drive(delta, 0.78, 0.0, 0.0)


func set_motion_enabled(enabled: bool) -> void:
	if _motion_enabled == enabled:
		return
	_motion_enabled = enabled
	if enabled:
		_timer.start(FIRST_PASS_DELAY)
		return

	_timer.stop()
	if _flight != null:
		_flight.kill()
		_flight = null
	_ship.hide()


func _on_next_pass_timeout() -> void:
	if not _motion_enabled:
		return

	_ship.texture = SHIPS[_next_ship]
	var right_edge := Vector2(1.24, randf_range(0.22, 0.43))
	var bottom_edge := Vector2(randf_range(0.28, 0.54), 1.23)
	_entry = right_edge
	_exit = bottom_edge
	if _next_ship == 1:
		_entry = bottom_edge
		_exit = right_edge
	_next_ship = (_next_ship + 1) % SHIPS.size()
	_ship_width_ratio = randf_range(0.22, 0.31)
	_place_ship(0.0)
	_ship.show()

	_flight = create_tween()
	_flight.tween_method(_place_ship, 0.0, 1.0, randf_range(4.8, 6.4))
	_flight.finished.connect(_on_flight_finished)


func _place_ship(progress: float) -> void:
	var width := size.x * _ship_width_ratio
	_ship.scale = Vector2.ONE * (width / _ship.texture.get_width())
	_ship.position = _entry.lerp(_exit, progress) * size
	_ship.rotation = ((_exit - _entry) * size).angle()
	_ship.modulate.a = 0.9 * smoothstep(0.0, 0.16, progress) * (1.0 - smoothstep(0.84, 1.0, progress))


func _on_flight_finished() -> void:
	_flight = null
	_ship.hide()
	if _motion_enabled:
		_timer.start(randf_range(5.0, 10.0))
