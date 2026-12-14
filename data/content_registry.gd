class_name ContentRegistry
extends RefCounted

const CATEGORY_DIRECTORIES: Dictionary[StringName, String] = {
	&"item": "res://data/items",
	&"module": "res://data/modules",
	&"location": "res://data/locations",
	&"route": "res://data/routes",
	&"crew": "res://data/crew",
	&"ship": "res://data/ships",
	&"radar": "res://data/radars",
	&"training": "res://data/training",
}
const ID_PATTERN := "^[a-z][a-z0-9_]*\\.[a-z][a-z0-9_]*\\z"

var _definitions_by_id: Dictionary[StringName, ContentDefinition] = {}
var _counts: Dictionary[StringName, int] = {}


func refresh() -> PackedStringArray:
	var errors := PackedStringArray()
	var definitions: Dictionary[StringName, ContentDefinition] = {}
	var source_paths: Dictionary[StringName, String] = {}
	var counts: Dictionary[StringName, int] = {}
	var id_pattern := RegEx.create_from_string(ID_PATTERN)

	for category in CATEGORY_DIRECTORIES:
		counts[category] = 0
		var resource_paths := _list_definition_paths(CATEGORY_DIRECTORIES[category])
		resource_paths.sort()
		for path in resource_paths:
			var definition := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as ContentDefinition
			if not _matches_category(definition, category):
				errors.append("%s：资源类型与目录分类 %s 不匹配。" % [path, category])
				continue

			var content_id := definition.content_id
			if id_pattern.search(String(content_id)) == null or not String(content_id).begins_with("%s." % category):
				errors.append("%s：ID '%s' 应使用 %s.xxx 格式。" % [path, content_id, category])
				continue
			if definitions.has(content_id):
				errors.append("%s：ID '%s' 已在 %s 中使用。" % [path, content_id, source_paths[content_id]])
				continue

			definitions[content_id] = definition
			source_paths[content_id] = path
			counts[category] += 1

	for content_id in definitions:
		var field_error := _validate_definition(definitions[content_id], definitions)
		if not field_error.is_empty():
			errors.append("%s [%s]：%s" % [source_paths[content_id], content_id, field_error])

	if errors.is_empty():
		_definitions_by_id = definitions
		_counts = counts

	return errors


## Returns a shared definition. Callers treat its fields as read-only.
func get_definition(content_id: StringName) -> ContentDefinition:
	return _definitions_by_id.get(content_id)


func count(category: StringName) -> int:
	return _counts.get(category, 0)


func locations() -> Array[LocationDefinition]:
	var result: Array[LocationDefinition] = []
	for definition in _definitions_by_id.values():
		if definition is LocationDefinition:
			result.append(definition)
	return result


func _list_definition_paths(directory: String) -> PackedStringArray:
	var paths := PackedStringArray()
	for entry in ResourceLoader.list_directory(directory):
		if entry.ends_with("/"):
			paths.append_array(_list_definition_paths(directory.path_join(entry)))
		elif entry.ends_with(".tres"):
			paths.append(directory.path_join(entry))
	return paths


func _matches_category(definition: ContentDefinition, category: StringName) -> bool:
	match category:
		&"item":
			return definition is ItemDefinition
		&"module":
			return definition is ModuleDefinition
		&"location":
			return definition is LocationDefinition
		&"route":
			return definition is RouteDefinition
		&"crew":
			return definition is CrewDefinition
		&"ship":
			return definition is ShipDefinition
		&"radar":
			return definition is RadarDefinition
		&"training":
			return definition is RangeDefinition
	return false


func _validate_definition(
	definition: ContentDefinition,
	definitions: Dictionary[StringName, ContentDefinition],
) -> String:
	if definition.name_key.is_empty():
		return "缺少本地化名称键 name_key。"

	if definition is ItemDefinition:
		var item := definition as ItemDefinition
		if item.category.is_empty():
			return "category 不能为空。"
		if item.base_price_credits < 0 or item.stack_limit < 1 or not is_finite(item.mass_kg) or item.mass_kg < 0.0:
			return "基价与质量需为有限非负数，堆叠上限至少为 1。"
	elif definition is ModuleDefinition:
		var module := definition as ModuleDefinition
		if module.function_id.is_empty() or module.footprint.x < 1 or module.footprint.y < 1:
			return "模块缺少功能或占地尺寸无效。"
		if module.max_durability < 1 or not is_finite(module.mass_kg) or module.mass_kg < 0.0:
			return "最大耐久至少为 1，质量需为有限非负数。"
		if not is_finite(module.power_draw_kw) or module.power_draw_kw < 0.0:
			return "功耗需为有限非负数。"
	elif definition is LocationDefinition:
		var location := definition as LocationDefinition
		if not location.position_au.is_finite():
			return "星区坐标必须为有限数值。"
		if location.location_type.is_empty():
			return "location_type 不能为空。"
	elif definition is RouteDefinition:
		var route := definition as RouteDefinition
		if not is_finite(route.distance_au) or route.distance_au <= 0.0:
			return "航线距离需为有限正数。"
		if not definitions.get(route.from_location_id) is LocationDefinition:
			return "起点 '%s' 没有对应的地点定义。" % route.from_location_id
		if not definitions.get(route.to_location_id) is LocationDefinition:
			return "终点 '%s' 没有对应的地点定义。" % route.to_location_id
		var start := definitions[route.from_location_id] as LocationDefinition
		var end := definitions[route.to_location_id] as LocationDefinition
		if not is_equal_approx(start.position_au.distance_to(end.position_au), route.distance_au):
			return "直线航程与两端的星区坐标不符。"
	elif definition is CrewDefinition:
		var member := definition as CrewDefinition
		if member.role.is_empty() or not is_finite(member.walk_speed) or member.walk_speed <= 0.0:
			return "船员需要岗位和正数移动速度。"
	elif definition is RadarDefinition:
		var radar := definition as RadarDefinition
		if not is_finite(radar.radius) or radar.radius <= 0.0 or not is_finite(radar.offset_degrees):
			return "雷达半径或安装角无效。"
		if not (radar.arc_degrees > 0.0 and radar.arc_degrees <= 360.0 and radar.interval > 0.0 and is_finite(radar.interval)):
			return "雷达角度或扫描间隔无效。"
	elif definition is RangeDefinition:
		return (definition as RangeDefinition).validate()
	elif definition is ShipDefinition:
		return (definition as ShipDefinition).validate_layout(definitions)
	return ""
