class_name FlightDash
extends Control

## All readouts share one projection and the same simulation clock.
const DESIGN := Vector2(1480, 310)
const EMITTER := preload("res://assets/art/ui/flight_emitter.svg")
const ICE := Color("a6dcef")
const CYAN := Color("4de6ff")
const WHITE := Color("edfaff")
const DIM := Color("62caff55")
const MINT := Color("84ffdc")
const ORIGIN := Vector2(1132, 180)
const RADIUS := 94.0
const HALF := 1.36
var flight: TrainingFlight
var plate := ShaderMaterial.new()
var schematic := ShaderMaterial.new()
var silhouette := Sprite2D.new()
var digits := SystemFont.new()
var _readings := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = DESIGN
	var glass := ColorRect.new()
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glass.size = DESIGN
	glass.show_behind_parent = true
	plate.shader = preload("res://assets/art/effects/holo_dash.gdshader")
	glass.material = plate
	add_child(glass)
	schematic.shader = preload("res://assets/art/effects/holo_hull.gdshader")
	silhouette.material = schematic
	silhouette.rotation = -PI / 2
	silhouette.position = Vector2(159, 132)
	add_child(silhouette)
	digits.font_names = PackedStringArray(["Bahnschrift", "Segoe UI"])
	digits.font_weight = 600


func sync(state: TrainingFlight, motion: bool) -> void:
	flight = state
	var t := state.elapsed if motion else 0.0
	plate.set_shader_parameter(&"phase", t)
	schematic.set_shader_parameter(&"phase", t)
	plate.set_shader_parameter(&"velocity", absf(state.speed) / TrainingFlight.MAX_SPEED)
	var key := "%d/%d/%s/%s/%d/%d/%d" % [TrainingFlight.indicated_speed(state.speed), state.bearing(), state.status(),
		state.ship_id, state.hull_integrity, state.engine_integrity, signi(roundi(state.turn_rate * 10))]
	if state.ship_id == TrainingFlight.PATROL:
		key += "/%d/%d/%s" % [state.range_state.ammo, ceili(state.range_state.reload_left * 10), state.range_state.outside]
	if key != _readings:
		_readings = key
		silhouette.texture = EngineExhaust.FREIGHTER if state.ship_id == TrainingFlight.FREIGHTER else EngineExhaust.PATROL
		silhouette.scale = Vector2.ONE * 108.0 / silhouette.texture.get_width()
		queue_redraw()


func _text(x: float, y: float, value: String, height := 21, color := WHITE, numeric := false) -> void:
	var font := digits as Font if numeric else get_theme_default_font()
	var w := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
	var pos := Vector2(x - w * 0.5, y + height * 0.34)
	draw_string(font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, height, color)


func _draw() -> void:
	if flight == null:
		return
	draw_texture(EMITTER, Vector2(550, 250))
	_speed()
	_systems()
	_center_systems()


func _speed() -> void:
	var speed := TrainingFlight.indicated_speed(flight.speed)
	var fraction := absi(speed) / TrainingFlight.MAX_SPEED
	var reverse := speed < 0
	var amber := Color("ffbc76")
	var start := -PI / 2 - HALF
	var angle := start + 2 * HALF * fraction
	draw_arc(ORIGIN, RADIUS, start, start + 2 * HALF, 96, DIM, 3, true)
	if speed != 0:
		draw_arc(ORIGIN, RADIUS, start, angle, 96, amber if reverse else CYAN, 4, true)
		draw_arc(ORIGIN, RADIUS - 6, start, angle, 96, DIM, 2, true)
	for i in 51:
		var axis := Vector2.from_angle(start + 2 * HALF * i / 50.0)
		var major := i % 5 == 0
		var pen := ICE if major or i <= fraction * 50 else DIM
		draw_line(ORIGIN + axis * (RADIUS + 5), ORIGIN + axis * (RADIUS + (16 if major else 10)), pen, 1.9, true)
	var marker := Vector2.from_angle(angle)
	draw_line(ORIGIN + marker * (RADIUS - 8), ORIGIN + marker * (RADIUS + 11), WHITE, 3, true)
	draw_circle(ORIGIN + marker * RADIUS, 3, WHITE)
	_text(1132, 116, "航速   U/s", 18, ICE)
	_text(1132, 153, "%03d" % speed, 52, amber if reverse else WHITE, true)
	_text(1132, 188, flight.status(), 20, amber if reverse or flight.acceleration < 0 else MINT)
	_text(1305, 94, "航向", 20, ICE)
	_text(1305, 133, "%03d°" % flight.bearing(), 34, WHITE, true)
	var turn := signi(roundi(flight.turn_rate * 10))
	for side: int in [-1, 1]:
		var tip := Vector2(1305 + side * 56, 133)
		draw_polyline(PackedVector2Array([tip + Vector2(-side * 7, -8), tip, tip + Vector2(-side * 7, 8)]), CYAN if turn == side else DIM, 2, true)
	_text(1305, 174, "雷达 在线", 19, ICE)


func _systems() -> void:
	var mid := silhouette.position
	for i in 4:
		var a := PI * 0.5 * i
		draw_arc(mid, 66, a + 0.15, a + 1.42, 32, DIM, 1.6, true)
		draw_circle(mid + Vector2.from_angle(a) * 66, 2.5, CYAN)
	_text(338, 80, "舷灯号   /   运输舰" if flight.ship_id == TrainingFlight.FREIGHTER else TrainingFlight.PATROL_NAME + "   /   巡逻舰", 21, WHITE)
	for i in 2:
		var y := 117 + 33 * i
		var value := flight.hull_integrity if i == 0 else flight.engine_integrity
		_text(269, y, "船体" if i == 0 else "引擎", 20, ICE)
		draw_rect(Rect2(304, y - 2, 73, 4), DIM)
		draw_rect(Rect2(304, y - 2, 73 * value / 100.0, 4), CYAN if i == 0 else MINT)
		_text(416, y, "%d%%" % value, 21, WHITE, true)
	_text(338, 184, "护盾   未安装", 19, ICE)


func _center_systems() -> void:
	# No synthetic battery levels or ammunition in the civilian training rig.
	var core := Vector2(740, 127)
	for i in 60:
		var axis := Vector2.from_angle(i * TAU / 60)
		draw_line(core + axis * 48, core + axis * (56 if i % 5 == 0 else 51), ICE if i % 5 == 0 else DIM, 2.0, true)
	draw_arc(core, 41, 0, TAU, 72, DIM, 1.6, true)
	_text(567, 77, "能源系统", 25, WHITE)
	_text(913, 77, "武器系统", 25, WHITE)
	_text(567, 122, "在线", 30, MINT)
	_text(567, 170, "储备   —   EU", 20, ICE)
	if flight.ship_id == TrainingFlight.PATROL:
		var sim := flight.range_state
		var busy := sim.reload_left > 0.0
		var status := "射界外" if sim.outside else "双联舰炮"
		if busy:
			status = "换舱 %.1fs" % (ceili(sim.reload_left * 10) * 0.1)
		_text(913, 122, status, 25, Color("ffbc76") if busy or sim.outside else MINT)
		_text(913, 170, "%03d / %d   ∞" % [sim.ammo, sim.spec.capacity], 21, WHITE)
		if busy:
			draw_rect(Rect2(836, 190, 154 * (1.0 - sim.reload_left / sim.spec.reload_seconds), 3), CYAN)
	else:
		_text(913, 122, "未安装", 28, ICE)
		_text(913, 170, "弹药    —", 20, ICE)
	for side: int in [-1, 1]:
		for y in [98, 147]:
			var start := Vector2(740 + side * 86, y)
			draw_line(start, start + Vector2(side * 166, 0), DIM, 1.3, true)
			draw_line(start, start + Vector2(side * 22, 0), CYAN, 2.1, true)
