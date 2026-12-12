extends Node

var content: ContentRegistry = ContentRegistry.new()
var content_errors := PackedStringArray()
var state: GameState


func _ready() -> void:
	content_errors = content.refresh()
	start_new_voyage()


func start_new_voyage() -> void:
	if content_errors.is_empty():
		state = GameState.new()
