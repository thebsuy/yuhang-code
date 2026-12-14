extends Control

@onready var _status: Label = %Status
@onready var _details: RichTextLabel = %Details
@onready var _metrics: GridContainer = %Metrics
@onready var _item_count: Label = %ItemCount
@onready var _module_count: Label = %ModuleCount
@onready var _location_count: Label = %LocationCount
@onready var _route_count: Label = %RouteCount


func _ready() -> void:
	OptionHighlight.attach($Inset/Layout/BackToMenu)
	if GameSession.state == null:
		_status.text = "内容校验失败"
		_status.theme_type_variation = &"AlertLabel"
		_metrics.hide()
		_details.text = "\n".join(GameSession.content_errors)
		_details.show()
		return

	_status.text = "工程已启动 · 模拟步 %d" % GameSession.state.simulation_tick
	var content: ContentRegistry = GameSession.content
	_item_count.text = str(content.count(&"item"))
	_module_count.text = str(content.count(&"module"))
	_location_count.text = str(content.count(&"location"))
	_route_count.text = str(content.count(&"route"))


func _on_back_to_menu_pressed() -> void:
	get_tree().change_scene_to_file("res://views/menu/main_menu.tscn")
