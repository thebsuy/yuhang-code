class_name DeckGrid
extends RefCounted

var _paths := AStarGrid2D.new()
var _modules: Dictionary[Vector2i, StringName] = {}


func _init(ship: ShipDefinition, stations: Dictionary[StringName, ShipStation]) -> void:
	_paths.region = Rect2i(Vector2i.ZERO, ship.deck_size())
	_paths.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	_paths.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	_paths.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	_paths.update()
	for x in ship.deck_size().x:
		for y in ship.deck_size().y:
			var cell := Vector2i(x, y)
			_paths.set_point_solid(cell, not ship.is_floor(cell))
	for kind in stations:
		var area := stations[kind].area
		_paths.fill_solid_region(area)
		for x in range(area.position.x, area.end.x):
			for y in range(area.position.y, area.end.y):
				_modules[Vector2i(x, y)] = kind


func module_at(cell: Vector2i) -> StringName:
	return _modules.get(cell, &"")


func walkable(cell: Vector2i) -> bool:
	return _paths.region.has_point(cell) and not _paths.is_point_solid(cell)


## Reserve both ends of a moving segment. All queries run on the simulation thread.
## A temporary blockage never invalidates the underlying deck graph.
func plan(start: Vector2i, goal: Vector2i, avoid: Array[Vector2i]) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if not walkable(start) or not walkable(goal) or goal in avoid:
		return result
	for cell in avoid:
		_paths.set_point_solid(cell)
	result = _paths.get_id_path(start, goal)
	for cell in avoid:
		_paths.set_point_solid(cell, false)
	if not result.is_empty():
		result.pop_front()
	return result
