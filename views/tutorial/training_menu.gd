class_name TrainingMenu
extends ColorRect

signal resumed
signal replaced(flight: TrainingFlight)
signal options_changed

enum Page { PAUSE, SAVE, LOAD, OPTIONS, FINISHED, EXIT, OVERWRITE, REPLACE, SHIPS, GROUPS }
const GroupPanel := preload("res://views/tutorial/group_panel.gd")
const CONFIG := "user://flight_settings.cfg"
var config_path := CONFIG
var options := ConfigFile.new()
var flight: TrainingFlight
var store: TrainingStore
var registry: ContentRegistry
var page := Page.PAUSE
var _box := VBoxContainer.new()
var _hint: Label
var _exit_target := ""
var _slot := 0
var _groups_from_pause := false


func _ready() -> void:
	hide()
	color = Color(0.004, 0.024, 0.05, 0.76)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	center.add_child(panel)
	panel.custom_minimum_size.x = 398
	var style := get_theme_stylebox("panel", "PanelContainer").duplicate() as StyleBoxFlat
	style.bg_color = Color("061823f7")
	style.border_color = Color("3193a6")
	style.shadow_color = Color(0.0, 0.7, 1.0, 0.13)
	style.shadow_size = 13
	panel.add_theme_stylebox_override("panel", style)
	panel.add_child(_box)
	_box.add_theme_constant_override("separation", 8)
	options.load(config_path)


func option(key: String, fallback: float) -> float:
	return float(options.get_value("training", key, fallback))


func _label(text_value: String, variation := &"MutedLabel") -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.text = text_value
	_box.add_child(label)
	return label


func _button(title: String, action: Callable, disabled := false) -> Button:
	var button := Button.new()
	button.text = title
	button.disabled = disabled
	button.pressed.connect(action)
	_box.add_child(button)
	OptionHighlight.attach(button)
	return button


func _open(new_page: Page, title: String, caption: String) -> void:
	page = new_page
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	show()
	_label(title, &"HeadingLabel")
	_hint = _label(caption)
	var line := ColorRect.new()
	line.color = Color("287285")
	line.custom_minimum_size.y = 1
	_box.add_child(line)


func pause(message := "飞行已暂停    /    Esc 返回驾驶") -> void:
	_exit_target = ""
	_open(Page.PAUSE, "系统暂停", message)
	_button("保存游戏", slots.bind(true)).grab_focus()
	_button("加载游戏", slots.bind(false))
	if flight.ship_id == TrainingFlight.PATROL:
		_button("武器编组     B", weapon_groups)
	_button("退出至标题", confirm_exit.bind("title"))
	_button("退出游戏", confirm_exit.bind("quit"))
	_button("设置", settings)
	_button("继续驾驶", resume)


func weapon_groups() -> void:
	_groups_from_pause = visible
	_open(Page.GROUPS, "武器编组", "点击菱形分配炮座，点击组号选择当前组。每座炮只属于一组。")
	var panel := GroupPanel.new(flight.range_state)
	panel.applied.connect(back)
	panel.cancelled.connect(back)
	_box.add_child(panel)


func resume() -> void:
	if flight.lesson == TrainingFlight.Lesson.DONE:
		finish()
		return
	hide()
	resumed.emit()


func finish() -> void:
	_open(Page.FINISHED, "驾驶训练完成", "已掌握起步、巡航、转向和停车。")
	_button("继续自由驾驶", free_flight).grab_focus()
	_button("重新训练", _restart)
	_button("返回标题界面", confirm_exit.bind("title"))


func free_flight() -> void:
	flight.lesson = TrainingFlight.Lesson.FREE
	resume()


func _restart() -> void:
	flight = TrainingFlight.new(registry, flight.ship_id)
	replaced.emit(flight)
	resume()


func confirm_exit(target: String) -> void:
	_exit_target = target
	var name_text := "标题" if target == "title" else "桌面"
	_open(Page.EXIT, "是否保存当前游戏？", "即将返回%s，未保存的训练进度将丢失。" % name_text)
	_button("保存并退出", slots.bind(true)).grab_focus()
	_button("不保存退出", _leave)
	_button("取消", back)


func _leave() -> void:
	if _exit_target == "quit":
		get_tree().quit()
	else:
		if get_tree().change_scene_to_file("res://views/menu/main_menu.tscn") != OK:
			_hint.text = "返回标题失败，训练进度已保留。"


static func slot_text(slot: int, data: Dictionary, exists: bool) -> String:
	if data.is_empty():
		return "训练 %02d     %s" % [slot, "损坏或版本不兼容" if exists else "空存档"]
	var ship := "运输舰" if data.ship == String(TrainingFlight.FREIGHTER) else TrainingFlight.PATROL_NAME + "·巡逻舰"
	return "%02d    %s    %s    %03d U/s" % [slot, ship, str(data.time).substr(5,11), TrainingFlight.indicated_speed(data.speed)]


func slots(writing: bool) -> void:
	_open(Page.SAVE if writing else Page.LOAD, "保存游戏" if writing else "加载游戏", "驾驶训练    /    选择本地存档")
	var focus: Button
	for slot in range(1, TrainingStore.SLOTS + 1):
		var data := store.snapshot(slot)
		var b := _button(slot_text(slot, data, store.exists(slot)), _select.bind(slot, writing), data.is_empty() and not writing)
		if focus == null and not b.disabled:
			focus = b
	var cancel := _button("返回", back)
	(focus if focus != null else cancel).grab_focus()


func _select(slot: int, writing: bool) -> void:
	_slot = slot
	if writing and not store.exists(slot):
		_save()
		return
	if writing:
		_open(Page.OVERWRITE, "覆盖训练存档 %02d？" % slot, "此操作将替换该槽位的原有进度。")
		_button("确认覆盖", _save)
	else:
		_open(Page.REPLACE, "读取训练存档 %02d？" % slot, "当前未保存的训练进度将丢失。")
		_button("确认加载", _load_slot)
	_button("取消", back).grab_focus()


func _save() -> void:
	var error := store.save(_slot, flight)
	if error != OK:
		_hint.text = "保存失败，已保留当前进度。请检查存储空间。"
		return
	if not _exit_target.is_empty():
		_leave()
	else:
		pause("已保存到训练存档 %02d    /    Esc 返回驾驶" % _slot)


func _load_slot() -> void:
	var saved := store.restore(_slot)
	if saved == null:
		_hint.text = "读取失败，当前训练未改变。"
		return
	flight = saved
	replaced.emit(flight)
	resume()


func settings() -> void:
	_open(Page.OPTIONS, "驾驶设置", "更改立即生效    /    Esc 返回")
	var name_text := "运输舰" if flight.ship_id == TrainingFlight.FREIGHTER else TrainingFlight.PATROL_NAME + "·巡逻舰"
	_button("切换舰型     %s    %d°   %d U" % [name_text, flight.radar.arc_degrees, flight.radar.radius], _ships)
	var fullscreen := CheckButton.new()
	fullscreen.text = "全屏显示"
	fullscreen.button_pressed = get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	fullscreen.toggled.connect(_fullscreen)
	_box.add_child(fullscreen)
	OptionHighlight.attach(fullscreen)
	var motion := CheckButton.new()
	motion.text = "星尘与仪表动效"
	motion.button_pressed = option("motion", 1) > 0
	motion.toggled.connect(func(enabled: bool) -> void: _set_option(float(enabled), "motion"))
	_box.add_child(motion)
	OptionHighlight.attach(motion)
	_slider("仪表缩放", "scale", 0.85, 1.10, 0.05)
	_slider("仪表亮度", "opacity", 0.5, 1.0, 0.05)
	_slider("镜头跟随", "follow", 0.5, 2.0, 0.1)
	_slider("转向灵敏度", "response", 0.5, 2.0, 0.1)
	_button("返回", back).grab_focus()


func _fullscreen(enabled: bool) -> void:
	get_window().mode = Window.MODE_FULLSCREEN if enabled else Window.MODE_WINDOWED
	_set_option(float(enabled), "fullscreen")


func _ships() -> void:
	_open(Page.SHIPS, "选择训练舰型", "切换后保留当前航向、航速与训练进度。")
	for ship: StringName in TrainingFlight.RADARS:
		var radar := registry.get_definition(TrainingFlight.RADARS[ship]) as RadarDefinition
		var name_text := "运输舰" if ship == TrainingFlight.FREIGHTER else TrainingFlight.PATROL_NAME + "·巡逻舰"
		var label := "%s     %d°    %d U" % [name_text, radar.arc_degrees, radar.radius]
		var choice := _button(label, _select_ship.bind(ship))
		if ship == flight.ship_id:
			choice.grab_focus()
	_button("返回", settings)


func _select_ship(ship: StringName) -> void:
	flight.set_ship(registry, ship)
	options_changed.emit()
	settings()


func _slider(title: String, key: String, low: float, high: float, step_size: float) -> void:
	var row := HBoxContainer.new()
	_box.add_child(row)
	var label := Label.new()
	label.custom_minimum_size.x = 156
	label.add_theme_font_size_override("font_size", 14)
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step_size
	slider.value = option(key, 1.0)
	slider.size_flags_horizontal = SIZE_EXPAND_FILL
	slider.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(slider)
	label.text = "%s   %d%%" % [title, roundi(slider.value * 100)]
	slider.value_changed.connect(func(value: float) -> void:
		label.text = "%s   %d%%" % [title, roundi(value * 100)]
		_set_option(value, key))


func _set_option(value: float, key: String) -> void:
	options.set_value("training", key, value)
	if options.save(config_path) != OK:
		_hint.text = "当前设置生效，无法写入配置文件。"
	options_changed.emit()


func back() -> void:
	match page:
		Page.GROUPS:
			if _groups_from_pause:
				pause()
			else:
				resume()
		Page.PAUSE: resume()
		Page.FINISHED: pause()
		Page.EXIT:
			if flight.lesson == TrainingFlight.Lesson.DONE:
				finish()
			else:
				pause()
		Page.SAVE:
			if not _exit_target.is_empty():
				confirm_exit(_exit_target)
			else:
				pause()
		Page.OVERWRITE: slots(true)
		Page.SHIPS: settings()
		Page.REPLACE: slots(false)
		_: pause()
