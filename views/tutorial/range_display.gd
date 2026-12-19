class_name RangeDisplay
extends Node2D

const ROCKS := [preload("res://assets/art/sector/rock_a.svg"),
	preload("res://assets/art/sector/rock_b.svg"), preload("res://assets/art/sector/rock_c.svg")]
const PulseTrail := preload("res://views/tutorial/pulse_trail.gd")
const SHARDS := preload("res://assets/art/effects/rock_shards.svg")
const DUST := preload("res://assets/art/effects/rock_dust.svg")
const MINERALS := [Color("ebe4de"), Color("a5c6df"), Color("edb78a")]
const FLARE := preload("res://assets/art/effects/forward_flare.svg")
const RETICLE := preload("res://assets/art/ui/flight_reticle.svg")
const GOLD := Color("ffce72")
const ICE := Color("7befff")
var flight: TrainingFlight
var aim := Vector2(0, -112)
var show_reticle := true
var debris: Array[Fragment] = []
var trails: Dictionary[PatrolRange.Pulse, PulseTrail] = {}
var rng := RandomNumberGenerator.new()

class Fragment:
	var origin: Vector2
	var velocity: Vector2
	var start: float
	var life: float
	var size: float
	var phase: float
	var spin: float
	var tint: Color
	var tile: int
	var dust: bool


func bind(state: TrainingFlight) -> void:
	if flight:
		flight.range_state.impact.disconnect(_impact)
		flight.range_state.placed.disconnect(_clear_effects)
	flight = state
	_clear_effects()
	flight.range_state.impact.connect(_impact)
	flight.range_state.placed.connect(_clear_effects)


func sync_trails() -> void:
	var sim := flight.range_state
	for shot in sim.pulses:
		if not trails.has(shot):
			var trail := PulseTrail.new(rng.randf_range(0, 100))
			add_child(trail)
			trails[shot] = trail
	for shot: PatrolRange.Pulse in trails.keys():
		var trail := trails[shot]
		if not trail.sync(shot, flight, sim.pulses.has(shot), scale.x):
			trails.erase(shot)
			trail.hide()
			trail.queue_free()


func _impact(point: Vector2, rock: PatrolRange.Rock) -> void:
	var broken := rock.hp == 0
	var mineral: Color = MINERALS[flight.range_state.rocks.find(rock) % MINERALS.size()]
	var normal := (point - rock.point).normalized()
	var radius := rock.radius if broken else 3.0
	var clouds := 9 if broken else 1
	var count := 96 if broken else 8
	for i in count:
		var piece := Fragment.new()
		piece.start = flight.elapsed
		piece.dust = i < clouds
		piece.tile = rng.randi_range(0, 3)
		piece.phase = rng.randf_range(-PI, PI)
		piece.spin = rng.randf_range(-4.5, 4.5)
		var axis := Vector2.from_angle(rng.randf_range(-PI, PI)) if broken else normal.rotated(rng.randf_range(-1.35, 1.35))
		piece.origin = (rock.point if broken else point) + axis * radius * rng.randf_range(0.1, 0.79)
		var drift := rng.randf_range(12.0, 40.0)
		if piece.dust:
			piece.size = radius * rng.randf_range(1.4, 2.8)
			piece.spin *= 0.08
			piece.life = rng.randf_range(1.0, 1.9) if broken else 0.34
			piece.tint = Color(mineral, 0.72)
		else:
			var large := broken and i < clouds + 10
			piece.size = radius * rng.randf_range(0.34, 0.85) if large else rng.randf_range(0.7, 3.5)
			piece.life = rng.randf_range(1.65, 2.65) if large else rng.randf_range(0.5, 1.45)
			if not large:
				drift *= rng.randf_range(1.5, 3.8)
				piece.spin *= 2.0
			if not broken:
				piece.life *= 0.36
			var light := rng.randf_range(0.7, 1.35)
			piece.tint = mineral * Color(light, light, light)
		# Keep the parent body's motion. No drag or gravity in the range.
		piece.velocity = rock.velocity + axis * drift
		debris.append(piece)


func _draw() -> void:
	if not flight:
		return
	var sim := flight.range_state
	var pixel := 1.0 / scale.x
	var on_target := false
	var half := deg_to_rad(sim.spec.arc_degrees) * 0.5
	for side in [-1, 1]:
		var ray := Vector2.from_angle(flight.heading + half * side)
		draw_dashed_line(ray * 45, ray * minf(160.0, sim.spec.distance), Color(ICE, 0.23), pixel, 6 * pixel, true, true)
	draw_arc(Vector2.ZERO, sim.spec.distance, flight.heading - half, flight.heading + half, 120, Color(ICE,0.45), pixel, true)
	for i in sim.rocks.size():
		var rock := sim.rocks[i]
		if rock.hp == 0:
			continue
		var p := rock.point - flight.center
		var r := rock.radius
		var extent := Vector2.ONE * r * 1.15
		draw_texture_rect(ROCKS[i % 3], Rect2(p - extent, extent * 2), false, Color.WHITE * (1.0 + rock.flare * 2.0))
		if p.length() > sim.spec.distance + r:
			continue
		var focused := aim.distance_to(p) <= r
		on_target = on_target or focused
		var tint := GOLD if focused else Color(ICE, 0.6)
		var radius := r + 4 * pixel
		for n in 4:
			var a := PI * 0.5 * n + PI * 0.25
			draw_arc(p, radius, a - 0.16, a + 0.16, 8, tint, 1.4 * pixel, true)
		if focused or (rock.hp < rock.max_hp and scale.x > 0.5):
			_health(rock, p - Vector2.DOWN * radius, pixel, focused)
	_draw_mounts(sim)
	_particles()
	if show_reticle:
		var pen := GOLD if on_target else ICE
		if sim.outside or aim.length() > sim.spec.distance:
			pen = Color("ff795c")
		draw_set_transform(aim, 0, Vector2.ONE * pixel)
		draw_texture_rect(RETICLE, Rect2(-17,-17,34,34), false, pen)
		if sim.reload_left > 0:
			var progress := 1.0 - sim.reload_left / sim.spec.reload_seconds
			draw_arc(Vector2.ZERO, 18, -PI/2, -PI/2 + TAU * progress, 48, GOLD, 1.6, true)
		draw_set_transform(Vector2.ZERO)


func _health(rock: PatrolRange.Rock, anchor: Vector2, pixel: float, focused: bool) -> void:
	draw_set_transform(anchor, 0, Vector2.ONE * pixel)
	var fraction := float(rock.hp) / rock.max_hp
	var color := GOLD if fraction > 0.25 else Color("ff795c")
	draw_rect(Rect2(-29,-7,58,5), Color("051221"))
	draw_rect(Rect2(-28,-6,56,3), Color("37515e"))
	draw_rect(Rect2(-28,-6,56 * fraction,3), color)
	if focused:
		var label := "%d / %d" % [rock.hp, rock.max_hp]
		var font := ThemeDB.fallback_font
		draw_string_outline(font, Vector2(-45,-11), label, HORIZONTAL_ALIGNMENT_CENTER, 90, 13, 4, Color("051221"))
		draw_string(font, Vector2(-45,-11), label, HORIZONTAL_ALIGNMENT_CENTER, 90, 13, Color.WHITE)
	draw_set_transform(Vector2.ZERO)


func _draw_mounts(sim: PatrolRange) -> void:
	# Cover the painted-in arms with recessed panels, then reuse the two
	# original texture strips as independent rotating sprites.
	for i in 2:
		var pivot: Vector2 = PatrolRange.MOUNTS[i].rotated(flight.heading)
		draw_set_transform(pivot, flight.heading)
		draw_rect(Rect2(-1.9,-1.7,10.6,3.4), Color("1c1919"))
		draw_line(Vector2(2,-1.6), Vector2(8,-1.6), Color("4a4545"), 0.25)
		draw_circle(Vector2.ZERO, 2.5, Color("12141c"))
		var angle := flight.heading + sim.angles[i]
		draw_set_transform(pivot, angle)
		var k := sim.flash[i] / PatrolRange.FLASH_TIME
		var y := 333 if i == 0 else 554
		for row in [-1,1]:
			var src := Rect2(920, y + row * 13 - 10, 128, 20)
			draw_texture_rect_region(EngineExhaust.PATROL, Rect2(1.22 - 0.9 * k, row * 0.74 - 0.56, 7.2, 1.12), src)
		draw_texture_rect_region(EngineExhaust.PATROL, Rect2(-2.02,-1.81,4.05,3.62), Rect2(862,y-32,72,64))
		draw_line(Vector2(-0.9,-1.1), Vector2(-0.9,1.1), Color("86e7ed"), 0.34)
		if k > 0.0:
			var mouth := Vector2(PatrolRange.TIP - 0.9 * k, 0)
			var age := 1.0 - k
			var width := 46.0 * (0.55 + 0.45 * smoothstep(0.0, 0.2, age)) * (1.0 - 0.4 * age * age)
			var height := 13.0 * (0.4 + 0.6 * k)
			var rect := Rect2(mouth.x - width / 30.0, -height * 0.5, width, height)
			draw_texture_rect(FLARE, rect, false, Color(Color.WHITE, 1.0 - smoothstep(0.25, 1.0, age)))
			for j in 6:
				var dir := Vector2.from_angle(sin(j * 7.3 + i) * 0.19)
				var p := mouth + dir * age * (26 + 3 * j)
				draw_line(p, p + dir * 4.0 * k, Color(GOLD, k), 0.6, true)
	draw_set_transform(Vector2.ZERO)


func _clear_effects() -> void:
	debris.clear()
	for trail: PulseTrail in trails.values():
		trail.hide()
		trail.queue_free()
	trails.clear()


func _particles() -> void:
	for i in range(debris.size() - 1, -1, -1):
		var piece := debris[i]
		var age := flight.elapsed - piece.start
		var t := age / piece.life
		if t >= 1.0:
			debris.remove_at(i)
			continue
		var p := piece.origin - flight.center + piece.velocity * age
		var angle := piece.phase + piece.spin * age
		var tint := piece.tint
		if piece.dust:
			var diameter := piece.size * (0.55 + t * 2.4)
			tint.a *= (1.0 - t) * (1.0 - t)
			draw_set_transform(p, angle, Vector2(diameter, diameter * 0.72))
			draw_texture_rect(DUST, Rect2(-0.5, -0.5, 1, 1), false, tint)
		else:
			var width := piece.size * (0.68 + 0.32 * cos(angle * 1.7))
			tint.a *= 1.0 - smoothstep(0.42, 1.0, t)
			if piece.size < 3.5:
				tint = tint.lerp(Color(3.4, 2.3, 1.4, tint.a), exp(-age * 19.0))
			draw_set_transform(p, angle, Vector2(width, piece.size))
			draw_texture_rect_region(SHARDS, Rect2(-0.5, -0.5, 1, 1), Rect2(piece.tile * 128, 0, 128, 128), tint)
	draw_set_transform(Vector2.ZERO)
