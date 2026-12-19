extends Control

## Edit a draft while simulation is paused. Only Apply changes the live range.
signal applied
signal cancelled

const CYAN := Color("65efff")
const GOLD := Color("ffc375")
const TEXT := Color("d4ecf4")
const MUTED := Color("86a9b9")
const LINE := Color("235065")
var sim: PatrolRange
var groups: Array[int]
var linked: Array[bool]
var active: int
var headers: Array[Button] = []
var cells: Array[Button] = []
var modes: Array[Button] = []
var hover := -1


func _init(state: PatrolRange) -> void:
	sim = state
	groups = sim.groups.duplicate()
	linked = sim.linked.duplicate()
	active = sim.active_group
	custom_minimum_size = Vector2(616, 304)


func _ready() -> void:
	for group in 2:
		var x := 382 + group * 119
		headers.append(_button(Rect2(x, 0, 115, 36), "", _select.bind(group)))
		for side in 2:
			var cell := _button(Rect2(x, 40 + side * 43, 115, 39), "", _assign.bind(side, group))
			cell.add_theme_font_size_override("font_size", 23)
			cell.mouse_entered.connect(_highlight.bind(side))
			cell.mouse_exited.connect(_highlight.bind(-1))
			cell.tooltip_text = "%s双联炮移入第 %d 组" % ["左舷" if side == 0 else "右舷", group + 1]
			cells.append(cell)
		modes.append(_button(Rect2(x, 126, 115, 38), "", _mode.bind(group)))
	_button(Rect2(0, 264, 124, 38), "恢复默认", _reset)
	_button(Rect2(363, 264, 108, 38), "取消", cancelled.emit)
	var apply_button := _button(Rect2(479, 264, 137, 38), "应用编组", _apply)
	_paint(apply_button, true)
	_refresh()
	headers[active].grab_focus()


func _button(rect: Rect2, title: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = title
	b.position = rect.position
	b.size = rect.size
	b.add_theme_font_size_override("font_size", 15)
	b.pressed.connect(action)
	_paint(b, false)
	add_child(b)
	return b


func _paint(b: Button, on: bool) -> void:
	var base := StyleBoxFlat.new()
	base.bg_color = Color("114153") if on else Color("0b2432")
	base.border_color = Color("42cddd") if on else LINE
	base.set_border_width_all(1)
	var focus := base.duplicate() as StyleBoxFlat
	focus.bg_color = Color("1c485e")
	focus.border_color = CYAN
	for key in ["normal", "disabled"]:
		b.add_theme_stylebox_override(key, base)
	for key in ["hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(key, focus)


func _highlight(side: int) -> void:
	hover = side
	queue_redraw()


func _select(index: int) -> void:
	if groups.has(index):
		active = index
		_refresh()


func _assign(side: int, index: int) -> void:
	groups[side] = index
	if not groups.has(active):
		active = index
	_refresh()


func _mode(index: int) -> void:
	linked[index] = not linked[index]
	_refresh()


func _reset() -> void:
	groups.fill(0)
	linked.fill(false)
	active = 0
	_refresh()


func _apply() -> void:
	sim.groups.assign(groups)
	sim.linked.assign(linked)
	sim.select_group(active)
	applied.emit()


func _refresh() -> void:
	for group in 2:
		var count := groups.count(group)
		headers[group].disabled = count == 0
		headers[group].text = "%02d   %s" % [group + 1, "当前" if group == active else ("空组" if count == 0 else "切换")]
		_paint(headers[group], active == group)
		for side in 2:
			var cell := cells[group * 2 + side]
			var assigned := groups[side] == group
			cell.text = "◆" if assigned else "◇"
			for key in ["font_color", "font_focus_color", "font_hover_color"]:
				cell.add_theme_color_override(key, GOLD if assigned else MUTED)
			_paint(cell, assigned)
		modes[group].disabled = count != 2
		modes[group].text = ["—", "单座", "齐射" if linked[group] else "交替"][count]
		_paint(modes[group], count == 2)
	queue_redraw()


func _text(x: float, y: float, title: String, tint := TEXT, height := 14) -> void:
	draw_string(get_theme_default_font(), Vector2(x,y), title, HORIZONTAL_ALIGNMENT_LEFT, -1, height, tint)


func _draw() -> void:
	draw_rect(Rect2(0,0,210,236), Color("04111b"))
	for i in 11:
		draw_line(Vector2(5 + 20*i, 1), Vector2(5 + 20*i, 235), Color("0d2635"))
	for i in 12:
		draw_line(Vector2(1, 8 + 20*i), Vector2(209, 8 + 20*i), Color("0d2635"))
	draw_rect(Rect2(0,0,210,236), LINE, false)
	var center := Vector2(105, 117)
	draw_set_transform(center, -PI/2)
	draw_texture_rect(EngineExhaust.PATROL, Rect2(-86,-43,172,86), false)
	draw_set_transform(Vector2.ZERO)
	_text(10,20,TrainingFlight.PATROL_NAME, CYAN)
	_text(10,225,"巡逻舰   /   双联炮 × 2", MUTED, 13)
	_text(235,24,"武器挂点", MUTED)
	for side in 2:
		var y := 65 + side * 43
		var tint := GOLD if hover == side else (CYAN if groups[side] == active else MUTED)
		var p: Vector2 = center + PatrolRange.MOUNTS[side].rotated(-PI/2) * 1.72
		var sign_x := -1 if side == 0 else 1
		var end := p + Vector2(sign_x * 47,-22)
		draw_circle(p, 5, tint, false, 1.5, true)
		draw_polyline(PackedVector2Array([p, p + Vector2(sign_x*25,0), end]), tint, 1.3, true)
		_text(end.x - 13, end.y - 6, "左舷" if side == 0 else "右舷", tint, 13)
		_text(235,y,"左舷双联炮" if side == 0 else "右舷双联炮", tint, 16)
		draw_line(Vector2(235,y+16),Vector2(376,y+16),LINE)
	_text(235,150,"开火方式", MUTED)
	_text(235,192,"同组时点击开火方式，可在交替和齐射之间切换。", TEXT)
	_text(235,219,"1 / 2    切换编组       共用弹舱    %d / %d" % [sim.ammo, sim.spec.capacity], CYAN)
	draw_line(Vector2(0,250),Vector2(616,250),LINE)
