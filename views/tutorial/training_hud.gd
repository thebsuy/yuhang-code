class_name TrainingHud
extends Control

const CYAN := Color("41f2ff")
const PALE := Color("ccf7ff")
const FAINT := Color(0.25, 0.83, 0.93, 0.34)
const HUD_ORIGIN := Vector2(21,19)
const GROUP_EDIT := 2
const GROUP_AREAS := [Rect2(13,260,73,24), Rect2(92,260,73,24), Rect2(13,232,152,25)]
var flight: TrainingFlight
var expanded := false:
	set(value):
		expanded = value
		dash.visible = not expanded
		queue_redraw()
var motion := true
var ui_scale := 1.0
var dash := FlightDash.new()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(dash)


func sync(state: TrainingFlight) -> void:
	flight = state
	if expanded:
		queue_redraw()
		return
	dash.sync(state, motion)
	var factor := minf(size.x / 1672.0, size.y / 941.0) * ui_scale
	dash.scale = Vector2.ONE * factor
	dash.position = Vector2((size.x - dash.size.x * factor) * 0.5, size.y - dash.size.y * factor)
	queue_redraw()


func _label(at: Vector2, value: String, height := 13, tint := Color.WHITE, centered := true) -> void:
	var font := get_theme_default_font()
	var w := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
	var p := at + Vector2(-w / 2.0 if centered else 0.0, height * 0.36)
	draw_string_outline(font, p, value, HORIZONTAL_ALIGNMENT_LEFT, -1, height, 3, Color(0,0.03,0.08,0.8))
	draw_string(font, p, value, HORIZONTAL_ALIGNMENT_LEFT, -1, height, tint)


func group_at(point: Vector2) -> int:
	if expanded or flight.ship_id != TrainingFlight.PATROL:
		return -1
	for i in GROUP_AREAS.size():
		if GROUP_AREAS[i].has_point((point - HUD_ORIGIN) / ui_scale):
			return i
	return -1


func _draw() -> void:
	if flight == null:
		return
	if expanded:
		_map()
		return
	draw_set_transform(HUD_ORIGIN, 0, Vector2.ONE * ui_scale)
	var guided := flight.lesson < TrainingFlight.Lesson.DONE
	draw_rect(Rect2(0, 0, 2, 37), CYAN)
	_label(Vector2(13, 8), "驾驶训练" if guided else "自由驾驶", 18, Color.WHITE, false)
	if guided:
		_label(Vector2(99, 10), "0%d / 05" % (flight.lesson + 1), 12, CYAN, false)
	_label(Vector2(13, 31), flight.guidance(), 14, Color.WHITE, false)
	for i in 6 if guided else 5:
		var key: String = ["W","S","A","D","Esc","G"][i]
		var p := Vector2(26 + (i % 2) * 77, 56 + floori(i / 2.0) * 23)
		var active := Input.is_physical_key_pressed([KEY_W,KEY_S,KEY_A,KEY_D,KEY_ESCAPE,KEY_G][i])
		draw_rect(Rect2(p - Vector2(13,8),Vector2(26,16)), Color(0.03,0.49,0.61,0.9) if active else Color(0,0.035,0.07,0.7))
		draw_rect(Rect2(p - Vector2(13,8),Vector2(26,16)), CYAN if active else PALE, false, 1.0)
		_label(p, key, 11)
		_label(p + Vector2(20,0), ["前进","减速 / 倒车","左转","右转","暂停","跳过"][i], 12, Color.WHITE, false)
	var key_pos := Vector2(26, 125)
	var tint := Color("ffbc76") if flight.braking else PALE
	draw_rect(Rect2(key_pos - Vector2(13,8),Vector2(26,16)), tint, false, 1.0)
	_label(key_pos, "C", 11)
	_label(key_pos + Vector2(20, 0), "按住减速", 12, tint, false)
	if flight.ship_id == TrainingFlight.PATROL:
		var sim := flight.range_state
		_label(Vector2(13,153), "陨石靶场    击碎 %02d" % sim.destroyed, 14, CYAN, false)
		_label(Vector2(13,175), "左键 射击    空格 正前方", 12, Color.WHITE, false)
		_label(Vector2(13,195), "R 换舱    T 布靶    滚轮 缩放", 12, PALE, false)
		_label(Vector2(13,215), "%d°   /   %d U     F 运输舰" % [sim.spec.arc_degrees, sim.spec.distance], 12, PALE, false)
		var hovered := group_at(get_local_mouse_position())
		if hovered >= 0:
			draw_rect(GROUP_AREAS[hovered].grow(2), Color("39768d"))
		_label(Vector2(13,244), "B    武器编组", 14, CYAN, false)
		for index in 2:
			var active := index == sim.active_group
			var area: Rect2 = GROUP_AREAS[index]
			var ink := Color("ffcf83") if active else (PALE if sim.groups.has(index) else Color("758b97"))
			draw_rect(area, Color("082332e0"))
			draw_rect(area, ink, false)
			_label(area.get_center(), "%d   %s" % [index + 1, sim.group_label(index)], 12, ink)
	else:
		_label(Vector2(13,151), "F    " + TrainingFlight.PATROL_NAME + " · 陨石靶场", 13, CYAN, false)
	var origin := Vector2(size.x - 85 * ui_scale, 89 * ui_scale)
	draw_set_transform(origin, 0, Vector2.ONE * ui_scale)
	_radar(67.0, false)
	_label(Vector2(0,82), "%d°    %d U" % [flight.radar.arc_degrees, flight.radar.radius], 13)
	_label(Vector2(0,102), "Tab   展开地图", 12, PALE)


func map_scale() -> float:
	return minf(size.x * 0.31, size.y * 0.427) / flight.radar.radius


func _map() -> void:
	# The entire viewport is the map. Keep the flight sky and ocean planet visible.
	var origin := size * 0.5
	var factor := map_scale()
	var sensor := flight.radar
	var r := factor * sensor.radius
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0,0.027,0.062,0.40))
	var grid := 250.0 * factor
	var corner := origin - flight.center * factor
	var x := fposmod(corner.x, grid)
	while x < size.x:
		draw_line(Vector2(x,0), Vector2(x,size.y), Color(0.2,0.74,0.89,0.095), 1)
		x += grid
	var y := fposmod(corner.y, grid)
	while y < size.y:
		draw_line(Vector2(0,y), Vector2(size.x,y), Color(0.2,0.74,0.89,0.095), 1)
		y += grid
	draw_set_transform(origin, 0)
	var shown := _radar(r, true)
	draw_set_transform(Vector2.ZERO)
	var kind := "运输舰" if flight.ship_id == TrainingFlight.FREIGHTER else TrainingFlight.PATROL_NAME + "·巡逻舰"
	var mode := "前向雷达" if sensor.arc_degrees < 360 else "全向雷达"
	draw_rect(Rect2(24, 23, 2, 43), CYAN)
	_label(Vector2(37,33), "战术地图", 20, Color.WHITE, false)
	_label(Vector2(37,58), kind + "   /   " + mode, 13, PALE, false)
	_label(Vector2(25,99), "%d U" % sensor.radius, 23, CYAN, false)
	_label(Vector2(25,124), "探测半径    ·    %d°" % sensor.arc_degrees, 13, PALE, false)
	_label(Vector2(size.x - 85,33), "Tab   收起地图", 14)
	_label(Vector2(24,size.y-54), "航向   %03d°" % flight.bearing(), 15, PALE, false)
	var caption := "倒车" if flight.speed < 0.0 else "航速"
	_label(Vector2(24,size.y-29), "%s   %03d U/s" % [caption, TrainingFlight.indicated_speed(flight.speed)], 15, Color.WHITE, false)
	_label(Vector2(172,size.y-29), "制动中" if flight.braking else "C   按住减速", 13, PALE, false)
	_label(Vector2(size.x-85,size.y-54), "探测信标   %02d" % shown, 14, CYAN)
	_label(Vector2(size.x-85,size.y-29), "每格   250 U", 12, PALE)


func _sweep_angle(time: float, aim: float, half: float) -> float:
	if not motion:
		return aim
	if half >= PI:
		return aim + fposmod(time * 1.35, TAU)
	# Oscillate inside the actual forward arc, including when crossing north.
	return aim + sin(time * 1.45) * half


func _radar(r: float, large: bool) -> int:
	var center := Vector2.ZERO
	var sensor := flight.radar
	var half := deg_to_rad(sensor.arc_degrees * 0.5)
	var aim := flight.heading + deg_to_rad(sensor.offset_degrees)
	if not large:
		draw_circle(center, r + 3, Color(0,0.036,0.065,0.91))
	var fill := Color(0.02,0.7,0.82,0.17 if large else 0.22)
	if half >= PI:
		draw_circle(center, r, fill)
	else:
		var points := PackedVector2Array([center])
		for i in 97:
			points.append(Vector2.from_angle(aim - half + 2 * half * i / 96) * r)
		draw_colored_polygon(points, fill)
		for side in [-1,1]:
			draw_line(center, Vector2.from_angle(aim + half * side) * r, Color(0.2,0.96,1,0.67), 1.15, true)
	var rings := roundi(sensor.radius / 500.0) if large else 4
	for i in range(1, rings + 1):
		var radius := r * i / rings
		draw_arc(center, radius, 0, TAU, 160, FAINT, 1, true)
		if large:
			draw_arc(center, radius, aim-half, aim+half, 160, CYAN if i == rings else FAINT, 1.5, true)
			_label(Vector2(radius * 0.708, radius * 0.708 + 8), "%d U" % roundi(sensor.radius * i / rings), 11, PALE)
	for i in 72:
		var axis := Vector2.from_angle(i * PI / 36.0)
		var tick := 8 if i % 18 == 0 else (5 if i % 3 == 0 else 2)
		draw_line(axis * (r - tick), axis * r, PALE if tick == 8 else FAINT, 1.1, true)
	if large:
		for i in 4:
			_label(Vector2.UP.rotated(i * PI / 2) * (r + 16), ["北","东","南","西"][i], 13, PALE)
		draw_dashed_line(center, Vector2.from_angle(flight.heading) * r, Color(0.88,1,1,0.66), 1.2, 6, true, true)
	else:
		draw_arc(center,r+2,0,TAU,140,CYAN,1.1,true)
	var tip := Vector2.from_angle(_sweep_angle(flight.elapsed, aim, half)) * r
	if motion:
		var last := tip
		for i in range(1, 25):
			var p := Vector2.from_angle(_sweep_angle(flight.elapsed - i * 0.005, aim, half)) * r
			if absf(last.cross(p)) > 0.001:
				draw_colored_polygon(PackedVector2Array([center,last,p]), Color(0.04,0.94,1,0.29 * (1 - i / 25.0)))
			last = p
	draw_line(center, tip, Color(0,0.94,1,0.16), 5, true)
	draw_line(center, tip, CYAN, 1.5, true)
	if flight.ship_id == TrainingFlight.PATROL:
		var sim := flight.range_state
		var arc := deg_to_rad(sim.spec.arc_degrees) * 0.5
		var limit := r * sim.spec.distance / sensor.radius
		var gold := Color("ffbf68")
		draw_arc(center, limit, aim-arc, aim+arc, 48, gold, 1.3, true)
		for side in [-1,1]:
			draw_line(center, Vector2.from_angle(aim + side * arc) * limit, Color(gold,0.55), 1, true)
		for rock in sim.rocks:
			var delta := rock.point - flight.center
			if rock.hp > 0 and sensor.covers(delta, flight.heading):
				draw_circle(delta * (r / sensor.radius), 3.4 if large else 1.8, gold)
	var shown := 0
	for point in flight.contacts:
		var relative := point - flight.center
		if not sensor.covers(relative, flight.heading):
			continue
		shown += 1
		var p := relative * (r / sensor.radius)
		draw_circle(p, 7, Color(0,0.9,1,0.16))
		draw_circle(p, 3, CYAN)
		draw_circle(p, 1.5, Color.WHITE)
		if large:
			draw_arc(p, 8, 0, TAU, 24, CYAN, 1, true)
			_label(p + Vector2(0,-18), "%d U" % roundi(relative.length()), 12)
	var nose := Vector2.from_angle(flight.heading)
	if large:
		draw_circle(center, 17, Color("03121ded"))
		draw_arc(center, 17, 0, TAU, 64, PALE, 1, true)
		draw_set_transform(size * 0.5, flight.heading)
		var ship := EngineExhaust.PATROL if flight.ship_id == TrainingFlight.PATROL else EngineExhaust.FREIGHTER
		draw_texture_rect(ship, Rect2(-15,-7.5,30,15),false)
		draw_colored_polygon(PackedVector2Array([Vector2(26,0),Vector2(19,-4),Vector2(19,4)]), Color.WHITE)
	else:
		var wing := nose.orthogonal() * 5
		draw_colored_polygon(PackedVector2Array([nose*8, wing-nose*5, -nose*2, -wing-nose*5]), Color.WHITE)
	return shown
