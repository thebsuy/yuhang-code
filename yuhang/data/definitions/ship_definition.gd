class_name ShipDefinition
extends ContentDefinition

## A deck cell is local to the hull. '+' is a door, '=' a passage,
## '.' a cabin floor, '#' a bulkhead, and a space is outside the hull.
@export var deck: PackedStringArray
@export var installations: Array[DeckInstallation]
@export var crew_ids: Array[StringName]
@export var berths: Array[Vector2i]
@export var pilot_index: int
@export var start_route_id: StringName
@export var supply_id: StringName
@export var tank_units: float = 100.0
@export var fuel_per_au: float = 76.0
@export var cruise_au_per_second: float = 0.018
@export var acceleration: float = 0.006
@export var turn_radians_per_second: float = 1.5


func deck_size() -> Vector2i:
	return Vector2i(deck[0].length(), deck.size()) if not deck.is_empty() else Vector2i.ZERO


func tile(cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= deck.size() or cell.x < 0 or cell.x >= deck[cell.y].length():
		return " "
	return deck[cell.y][cell.x]


func is_floor(cell: Vector2i) -> bool:
	return tile(cell) in [".", "=", "+"]


func validate_layout(definitions: Dictionary[StringName, ContentDefinition]) -> String:
	if not definitions.get(start_route_id) is RouteDefinition or not definitions.get(supply_id) is ItemDefinition:
		return "起始航线或补给物品引用无效。"
	for value: float in [tank_units, fuel_per_au, cruise_au_per_second, acceleration, turn_radians_per_second]:
		if not is_finite(value) or value <= 0.0:
			return "航行与燃料参数必须为有限正数。"
	if deck.is_empty() or deck_size().x == 0:
		return "甲板不能为空。"
	for row in deck:
		if row.length() != deck_size().x:
			return "deck 每一行的宽度必须一致。"
		for symbol in row:
			if symbol not in " .#=+":
				return "未知的甲板格子 '%s'。" % symbol
	if crew_ids.size() != berths.size() or pilot_index < 0 or pilot_index >= crew_ids.size():
		return "船员、出生点或初始驾驶员索引无效。"
	var occupied: Dictionary[Vector2i, bool] = {}
	var stations: Dictionary[StringName, Vector2i] = {}
	for mount in installations:
		if mount == null or not definitions.get(mount.module_id) is ModuleDefinition:
			return "未找到安装位对应的模块。"
		var module := definitions[mount.module_id] as ModuleDefinition
		var area := Rect2i(mount.origin, module.footprint)
		if not is_finite(mount.initial_condition) or mount.initial_condition < 0.0 or mount.initial_condition > 1.0:
			return "%s 初始耐久比例越界。" % mount.module_id
		if stations.has(module.function_id) or mount.station in stations.values():
			return "%s 功能或操作位重复。" % mount.module_id
		var adjacent := false
		for direction: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			adjacent = adjacent or area.has_point(mount.station + direction)
		if not adjacent or not Rect2i(Vector2i.ZERO, deck_size()).encloses(area):
			return "%s 操作位不相邻或模块越界。" % mount.module_id
		for x in range(area.position.x, area.end.x):
			for y in range(area.position.y, area.end.y):
				var cell := Vector2i(x, y)
				if tile(cell) != "." or occupied.has(cell):
					return "%s 占地重叠或超出舱室。" % mount.module_id
				occupied[cell] = true
		stations[module.function_id] = mount.station
	for kind: StringName in [&"helm", &"engine", &"cargo", &"loading", &"power", &"medical", &"bunk"]:
		if not stations.has(kind):
			return "测试船缺少 %s 模块。" % kind
	if berths[pilot_index] != stations[&"helm"]:
		return "初始驾驶员必须位于驾驶台。"
	var goals: Array[Vector2i] = stations.values()
	for i in crew_ids.size():
		if not definitions.get(crew_ids[i]) is CrewDefinition or berths.find(berths[i]) != i:
			return "船员引用无效或出生点重叠。"
		goals.append(berths[i])
	var seen: Dictionary[Vector2i, bool] = {}
	var pending: Array[Vector2i] = [berths[pilot_index]]
	while not pending.is_empty():
		var cell: Vector2i = pending.pop_back()
		if not is_floor(cell) or occupied.has(cell) or seen.has(cell):
			continue
		seen[cell] = true
		for direction: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			pending.append(cell + direction)
	for goal in goals:
		if not seen.has(goal):
			return "出生点或操作位 %s 被遮挡或不可达。" % goal
	return ""
