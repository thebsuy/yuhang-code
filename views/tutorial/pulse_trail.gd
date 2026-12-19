extends Polygon2D

## The flight path is straight and constant-speed. Reconstruct each point's
## passage time from its distance behind the tip, including after loading.
const LIFETIME := 0.11
static var white: ImageTexture
var ended_at := -1.0
var glow := ShaderMaterial.new()


func _init(variation: float) -> void:
	# Polygon2D submits its UV coordinates only when a texture is bound.
	if not white:
		var pixel := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		pixel.fill(Color.WHITE)
		white = ImageTexture.create_from_image(pixel)
	texture = white
	glow.shader = preload("res://assets/art/effects/pulse_trail.gdshader")
	glow.set_shader_parameter(&"seed", variation)
	material = glow
	show_behind_parent = true


func sync(shot: PatrolRange.Pulse, flight: TrainingFlight, flying: bool, world_scale: float) -> bool:
	if not flying and ended_at < 0.0:
		ended_at = flight.elapsed
	var fade := 0.0 if flying else flight.elapsed - ended_at
	if fade >= LIFETIME:
		return false
	var speed := flight.range_state.spec.pulse_speed
	var length_u := minf(shot.travel, (LIFETIME - fade) * speed)
	visible = length_u > 0.001
	if not visible:
		return true
	# The tip stays at the actual contact point as the oldest light dies away.
	position = shot.point - flight.center
	rotation = shot.direction.angle()
	var half := maxf(5.0, 3.5 / world_scale)
	polygon = PackedVector2Array([Vector2(0, -half), Vector2(0, half),
		Vector2(-length_u, half), Vector2(-length_u, -half)])
	var first := fade / LIFETIME
	var last := first + length_u / (speed * LIFETIME)
	uv = PackedVector2Array([Vector2(first, 0), Vector2(first, 1), Vector2(last, 1), Vector2(last, 0)])
	glow.set_shader_parameter(&"phase", shot.travel / speed + fade)
	glow.set_shader_parameter(&"alive", float(flying))
	return true
