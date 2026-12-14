class_name OptionHighlight
extends Control

## A single noninteractive decoration, behind the native label and focus target.
const POINTER := preload("res://assets/art/ui/menu_pointer.svg")
static var _wash: GradientTexture2D
var _button: Button
var _amount := 0.0


static func attach(button: Button) -> void:
	var highlight := OptionHighlight.new()
	highlight._button = button
	highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	highlight.show_behind_parent = true
	button.add_child(highlight)
	highlight.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _ready() -> void:
	if not _wash:
		_wash = GradientTexture2D.new()
		_wash.width = 256
		_wash.height = 64
		_wash.fill = GradientTexture2D.FILL_RADIAL
		_wash.fill_from = Vector2(0.5, 0.5)
		_wash.fill_to = Vector2(1.0, 0.5)
		_wash.gradient = Gradient.new()
		_wash.gradient.offsets = PackedFloat32Array([0, 0.52, 1])
		_wash.gradient.colors = PackedColorArray([Color.WHITE, Color(1,1,1,0.55), Color(1,1,1,0)])
	_button.mouse_entered.connect(_hover)
	_button.mouse_exited.connect(_hover)
	_button.visibility_changed.connect(_hover)
	_button.focus_entered.connect(queue_redraw)
	_button.focus_exited.connect(queue_redraw)
	_button.item_rect_changed.connect(queue_redraw)
	set_process(false)


func _hover() -> void:
	if _button.is_hovered() and not _button.disabled and _button.focus_mode != FOCUS_NONE and _button.is_visible_in_tree():
		_button.grab_focus()
	set_process(true)


func _process(dt: float) -> void:
	var target := 1.0 if _button.is_hovered() and not _button.disabled and is_visible_in_tree() else 0.0
	_amount = move_toward(_amount, target, dt * 10.0)
	queue_redraw()
	if _amount == target:
		set_process(false)


func _draw() -> void:
	if _button.disabled:
		return
	var mid := size * 0.5
	var focus_glow := 0.1 if _button.has_focus() else 0.0
	var tint := Color(0.06, 0.66, 0.85, focus_glow + 0.32 * _amount)
	draw_texture_rect(_wash, Rect2(Vector2.ZERO, size), false, tint)
	if _amount <= 0.0:
		return
	var font := _button.get_theme_font("font")
	var pixels := _button.get_theme_font_size("font_size")
	var width := font.get_string_size(_button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x
	if _button.alignment == HORIZONTAL_ALIGNMENT_LEFT:
		mid.x = _button.get_theme_stylebox("normal").get_margin(SIDE_LEFT) + width / 2.0
	var space := minf(mid.x, size.x - mid.x) - width * 0.5
	var side := clampf(space - 4.0, 12.0, 21.0)
	var gap := minf(space - side, 9.0 + (1.0 - _amount) * 7.0)
	for sign_x in [1.0, -1.0]:
		draw_set_transform(mid, 0.0, Vector2(sign_x, 1))
		draw_texture_rect(POINTER, Rect2(-width * 0.5 - gap - side, -side * 0.5, side, side), false, Color(1,1,1,_amount))
