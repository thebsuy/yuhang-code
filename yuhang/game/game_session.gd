extends Node

var content: ContentRegistry = ContentRegistry.new()
var content_errors := PackedStringArray()
var state: GameState
var simulation: VoyageSimulation
var running: bool = false

const FIRST_SHIP := &"ship.lantern"


func _ready() -> void:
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
