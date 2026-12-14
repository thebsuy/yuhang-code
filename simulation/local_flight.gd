class_name LocalFlight
extends RefCounted

const REVERSE_RATIO := 0.58

## Tactical motion is measured in deck cells. This controller has no fuel or AU.
## The actual deck, stations, paths and actors share this one rigid transform.
var center := Vector2.ZERO
var velocity := Vector2.ZERO
var heading := 0.0
var turn_rate := 0.0
var controls := Vector2.ZERO
var pivot: Vector2


func _init(deck_size: Vector2i) -> void:
	pivot = (Vector2(deck_size) - Vector2.ONE) * 0.5


func deck_to_world() -> Transform2D:
	return Transform2D(heading, center).translated_local(-pivot)


func world_to_deck(point: Vector2) -> Vector2:
	return deck_to_world().affine_inverse() * point


func advance(dt: float, piloted: bool, thrust_ratio: float) -> void:
	var command := controls if piloted else Vector2.ZERO
	turn_rate = move_toward(turn_rate, command.x * 1.18, dt * 3.8)
	heading = wrapf(heading + turn_rate * dt, -PI, PI)
	var desired := -command.y * 7.2 * thrust_ratio * Vector2.from_angle(heading)
	if command.y > 0.0:
		desired *= REVERSE_RATIO
	var previous := velocity
	velocity = velocity.move_toward(desired, dt * 5.0)
	center += (velocity + previous) * (0.5 * dt)
