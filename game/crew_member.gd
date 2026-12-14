class_name CrewMember
extends RefCounted

enum Arm { HEALTHY, BANDAGED, MISSING, PROSTHETIC }

var spec: CrewDefinition
## Position and destinations are always in ship-local cells, never map pixels.
var position: Vector2
var cell: Vector2i
var next_cell: Vector2i
var target: Vector2i
var path: Array[Vector2i] = []
var facing := Vector2i.DOWN
var phase: StringName = &"idle"
var job: StringName = &""
var distance_walked: float = 0.0
var work_time: float = 0.0
var retry_in: float = 0.0
var carrying: bool = false
var rested_for: float = 0.0
var left_arm: Arm = Arm.HEALTHY
var field_suit: bool = false


func _init(definition: CrewDefinition, berth: Vector2i) -> void:
	spec = definition
	cell = berth
	position = Vector2(cell)
	target = cell
	next_cell = cell


func moving() -> bool:
	return next_cell != cell


func walking_speed() -> float:
	var speed := spec.walk_speed * (0.77 if carrying else 1.0)
	return speed * (1.15 if rested_for > 0.0 else 1.0)


func status_text() -> String:
	if phase == &"walk":
		if not moving() and path.is_empty() and target != cell:
			return "等待通行"
		if carrying:
			return "搬运备件"
		if job == &"loading":
			return "前往装卸台"
		return "移动中"
	match job:
		&"helm": return "驾驶值守"
		&"power": return "动力调配"
		&"engine": return "维修中"
		&"bunk": return "休整中"
		&"medical": return "治疗中"
		&"loading": return "取货中"
		&"cargo": return "入库中"
	return "待命" if rested_for <= 0.0 else "精力充沛"
