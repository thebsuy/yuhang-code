class_name GameState
extends RefCounted

var simulation_tick: int = 0
var sim_time: float = 0.0
var paused: bool = false
var rate: int = 1
var ship: ShipDefinition
var stations: Dictionary[StringName, ShipStation] = {}
var crew: Array[CrewMember] = []
var locations: Array[LocationDefinition] = []
var flight: SectorFlight
var local_flight: LocalFlight
var on_chart: bool = false
var inventory: Dictionary[StringName, int] = {}
var loose_crates: int = 1
var notice: String = ""
var notice_time: float = -100.0


func _init(content: ContentRegistry, ship_id: StringName) -> void:
	ship = content.get_definition(ship_id) as ShipDefinition
	for mount in ship.installations:
		var station := ShipStation.new(mount, content.get_definition(mount.module_id) as ModuleDefinition)
		stations[station.spec.function_id] = station
	for i in ship.crew_ids.size():
		var spec := content.get_definition(ship.crew_ids[i]) as CrewDefinition
		var member := CrewMember.new(spec, ship.berths[i])
		if spec.role == &"security":
			member.left_arm = CrewMember.Arm.BANDAGED
		crew.append(member)
	var pilot := crew[ship.pilot_index]
	pilot.phase = &"work"
	pilot.job = &"helm"
	pilot.facing = stations[&"helm"].facing
	locations = content.locations()
	var route := content.get_definition(ship.start_route_id) as RouteDefinition
	flight = SectorFlight.new(ship, content.get_definition(route.from_location_id) as LocationDefinition, locations)
	local_flight = LocalFlight.new(ship.deck_size())
	inventory[ship.supply_id] = 0


func spares() -> int:
	return inventory[ship.supply_id]


func operator_at(kind: StringName) -> CrewMember:
	for member in crew:
		if member.phase == &"work" and member.job == kind and member.cell == stations[kind].cell:
			return member
	return null


func site_name(id: StringName) -> String:
	for site in locations:
		if site.content_id == id:
			return tr(site.name_key)
	return "自由航点"


func notify(message: String) -> void:
	notice = message
	notice_time = sim_time
