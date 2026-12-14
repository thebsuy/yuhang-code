class_name ShipStation
extends RefCounted

var spec: ModuleDefinition
var area: Rect2i
var cell: Vector2i
var facing: Vector2i
var durability: int


func _init(mount: DeckInstallation, definition: ModuleDefinition) -> void:
	spec = definition
	area = Rect2i(mount.origin, spec.footprint)
	cell = mount.station
	durability = roundi(mount.initial_condition * spec.max_durability)
	for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if area.has_point(cell + direction):
			facing = direction
			break


func health() -> float:
	return float(durability) / spec.max_durability
