extends Node

var content: ContentRegistry = ContentRegistry.new()
var content_errors := PackedStringArray()
var state: GameState
var simulation: VoyageSimulation
var running: bool = false
var training: TrainingFlight
var training_store := TrainingStore.new(content)


func launch_training(slot := 0) -> Error:
	if not content_errors.is_empty():
		return ERR_INVALID_DATA
	var flight := TrainingFlight.new(content) if slot == 0 else training_store.restore(slot)
	if flight == null or flight.radar == null:
		return ERR_FILE_CORRUPT
	training = flight
	running = false
	return get_tree().change_scene_to_file("res://views/tutorial/flight_training.tscn")

const FIRST_SHIP := &"ship.lantern"


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		Input.set_custom_mouse_cursor(preload("res://assets/art/ui/flight_pointer.svg"), Input.CURSOR_ARROW, Vector2(2,2))
	content_errors = content.refresh()
	start_new_voyage()


func start_new_voyage() -> void:
	running = false
	if content_errors.is_empty() and not content.get_definition(FIRST_SHIP) is ShipDefinition:
		content_errors.append("未找到初始船只 %s" % FIRST_SHIP)
	if content_errors.is_empty():
		state = GameState.new(content, FIRST_SHIP)
		simulation = VoyageSimulation.new(state)
	else:
		state = null
		simulation = null


func _physics_process(delta: float) -> void:
	if running and state != null and not state.paused:
		for tick in state.rate:
			simulation.tick(delta)
