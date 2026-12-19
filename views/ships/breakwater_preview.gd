extends Control

## F6 shows the layered art at a common pixel scale, independent of GameSession.
enum Sheet { SHIP, MOUNTS, SCALE }
const INK := Color("e6eee9")
const MUTED := Color("91a7b5")
const TINT := {"L": Color("ffb569"), "M": Color("89e7f2"), "S": Color("e5e6db")}
var sheet := Sheet.SHIP
@onready var ship: Sprite2D = $Breakwater
@onready var lantern: Sprite2D = $Lantern


func _ready() -> void:
	resized.connect(_layout)
	_layout()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	match (event as InputEventKey).keycode:
		KEY_1: sheet = Sheet.SHIP
		KEY_2: sheet = Sheet.MOUNTS
		KEY_3: sheet = Sheet.SCALE
		KEY_TAB: sheet = (sheet + 1) % Sheet.size() as Sheet
		KEY_ESCAPE:
			get_tree().quit()
			return
		_: return
	get_viewport().set_input_as_handled()
	_layout()


func _layout() -> void:
	lantern.visible = sheet == Sheet.SCALE
	var height := size.y * (0.565 if lantern.visible else 0.845)
	var factor := minf(size.x * 0.95 / ship.texture.get_width(), height / ship.texture.get_height())
	ship.scale = Vector2.ONE * factor
	ship.position = Vector2(size.x * 0.5, size.y * (0.35 if lantern.visible else 0.5))
	lantern.scale = ship.scale
	var inset := (ship.texture.get_width() - lantern.texture.get_width()) * factor * 0.5
	lantern.position = Vector2(ship.position.x - inset, size.y * 0.758)
	queue_redraw()


func _label(words: String, at: Vector2, pixels: int, color: Color) -> void:
	var font := get_theme_default_font()
	var offset := Vector2(-font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x * 0.5,
			(font.get_ascent(pixels) - font.get_descent(pixels)) * 0.5)
	draw_string(font, (at + offset).round(), words, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, color)


func _mount_label(mount: Sprite2D) -> void:
	# Put the identifier beside the recess so even the smallest socket stays visible.
	var pos := get_global_transform().affine_inverse() * mount.global_position
	var accent: Color = TINT[String(mount.name).left(1)]
	var outward := Vector2.RIGHT if pos.x > ship.position.x else Vector2.LEFT
	var edge := pos + outward * (mount.texture.get_width() * 0.5 * ship.scale.x + 2.0)
	var tag := edge + outward * 31.0
	draw_line(edge, tag, Color("060b11"), 3.0, true)
	draw_line(edge, tag, accent, 1.0, true)
	draw_circle(edge, 1.9, accent, true, -1.0, true)
	draw_rect(Rect2(tag - Vector2(14, 10), Vector2(28, 20)), Color("050c14f0"))
	_label(mount.name, tag, 13, accent)


func _draw() -> void:
	_label("镇澜号", Vector2(70, 32), 26, INK)
	_label("战列舰", Vector2(151, 34), 14, MUTED)
	_label("大型  × 2", Vector2(size.x - 240, 33), 15, TINT.L)
	_label("中型  × 3", Vector2(size.x - 151, 33), 15, TINT.M)
	_label("小型  × 8", Vector2(size.x - 62, 33), 15, TINT.S)
	var tabs := ["1   整舰", "2   回转座", "3   同比例对照"]
	for i in tabs.size():
		var x := 54.0 + i * 85.0 + (18.0 if i == 2 else 0.0)
		_label(tabs[i], Vector2(x, size.y - 26), 14, TINT.M if i == sheet else MUTED)
	_label("舰艏   →", Vector2(size.x - 62, size.y - 26), 14, MUTED)
	if sheet == Sheet.MOUNTS:
		for mount: Sprite2D in $Breakwater/Mounts.get_children():
			_mount_label(mount)
	elif sheet == Sheet.SCALE:
		var caption_y := size.y * 0.898
		_label("舷灯号", Vector2(lantern.position.x, caption_y), 13, INK)
		var start := lantern.position.x + lantern.texture.get_width() * ship.scale.x * 0.5
		var step := (size.x - start - 0.06 * size.x) / 3.0
		var examples := [$Breakwater/Mounts/L1, $Breakwater/Mounts/M1, $Breakwater/Mounts/S1]
		for i in examples.size():
			var mount: Sprite2D = examples[i]
			var center := Vector2(start + (i + 0.5) * step, lantern.position.y)
			var extent := mount.texture.get_size() * ship.scale
			draw_texture_rect(mount.texture, Rect2(center - extent * 0.5, extent), false)
			_label(["大型", "中型", "小型"][i], Vector2(center.x, caption_y), 13, INK)
