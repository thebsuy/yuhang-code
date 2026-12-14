extends Control

const VOYAGE_SCENE := "res://views/app/main.tscn"
const SETTINGS_PATH := "user://menu_settings.cfg"

var _config := ConfigFile.new()
var _return_focus: Control

@onready var _galaxy: TextureRect = $GalaxyBackdrop
@onready var _flybys: MenuShipFlybys = $ShipFlybys
@onready var _menu: CenterContainer = $Menu
@onready var _new_voyage: Button = %NewVoyage
@onready var _overlay: CenterContainer = $Overlay
@onready var _title: Label = %OverlayTitle
@onready var _detail: Label = %OverlayDetail
@onready var _motion: CheckButton = %BackgroundMotion
@onready var _close: Button = %CloseOverlay
var _slots := VBoxContainer.new()


func _ready() -> void:
	for action: Button in $Menu/Stack/Actions.get_children():
		OptionHighlight.attach(action)
	OptionHighlight.attach(_motion)
	OptionHighlight.attach(_close)
	_slots.hide()
	_close.add_sibling(_slots)
	_close.get_parent().move_child(_slots, _close.get_index())
	var display := ConfigFile.new()
	if display.load(TrainingMenu.CONFIG) == OK and display.get_value("training", "fullscreen", 0) == 1:
		get_window().mode = Window.MODE_FULLSCREEN
	_config.load(SETTINGS_PATH)
	var motion := bool(_config.get_value("display", "background_motion", true))
	_motion.set_pressed_no_signal(motion)
	_apply_motion(motion)
	_new_voyage.grab_focus()


func _unhandled_key_input(event: InputEvent) -> void:
	if _overlay.visible and event.is_action_pressed("ui_cancel"):
		_close_overlay()
		get_viewport().set_input_as_handled()


func _on_new_voyage_pressed() -> void:
	GameSession.start_new_voyage()
	if get_tree().change_scene_to_file(VOYAGE_SCENE) != OK:
		_show_notice("新航行", "航行原型加载失败。")


func _start_training(slot := 0) -> void:
	if GameSession.launch_training(slot) != OK:
		if _overlay.visible:
			_detail.text = "无法读取训练存档。"
			_detail.show()
		else:
			_show_notice("游戏教程", "训练场景加载失败，请检查游戏资源。")


func _show_training_slots() -> void:
	_open_overlay("载入游戏  /  驾驶训练")
	_detail.hide()
	_motion.hide()
	for child in _slots.get_children():
		_slots.remove_child(child)
		child.queue_free()
	_slots.show()
	for slot in range(1, TrainingStore.SLOTS + 1):
		var store := GameSession.training_store
		var data := store.snapshot(slot)
		var button := Button.new()
		button.text = TrainingMenu.slot_text(slot, data, store.exists(slot))
		button.disabled = data.is_empty()
		button.pressed.connect(_start_training.bind(slot))
		_slots.add_child(button)
		OptionHighlight.attach(button)
	_close.grab_focus()


func _show_settings() -> void:
	_open_overlay("游戏设置")
	_detail.hide()
	_motion.show()
	_motion.grab_focus()


func _show_notice(heading: String, message: String) -> void:
	_open_overlay(heading)
	_motion.hide()
	_detail.text = message
	_detail.show()
	_close.grab_focus()


func _open_overlay(heading: String) -> void:
	_return_focus = get_viewport().gui_get_focus_owner()
	_title.text = heading
	_menu.hide()
	_overlay.show()


func _close_overlay() -> void:
	_slots.hide()
	_overlay.hide()
	_menu.show()
	if is_instance_valid(_return_focus) and _return_focus.is_visible_in_tree():
		_return_focus.grab_focus()
	else:
		_new_voyage.grab_focus()
	_return_focus = null


func _on_background_motion_toggled(enabled: bool) -> void:
	_apply_motion(enabled)
	_config.set_value("display", "background_motion", enabled)
	if _config.save(SETTINGS_PATH) == OK:
		_detail.hide()
	else:
		_detail.text = "动效已切换。保存设置失败。"
		_detail.show()


func _apply_motion(enabled: bool) -> void:
	(_galaxy.material as ShaderMaterial).set_shader_parameter("motion_enabled", enabled)
	_flybys.set_motion_enabled(enabled)


func _on_quit_pressed() -> void:
	get_tree().quit()
