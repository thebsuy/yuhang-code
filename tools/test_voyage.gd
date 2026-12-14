extends SceneTree

const STEP := 1.0 / 60.0
var _registry := ContentRegistry.new()
var _state: GameState
var _sim: VoyageSimulation
var _failures := PackedStringArray()


func _initialize() -> void:
	_failures = _registry.refresh()
	if _failures.is_empty():
		_test_haul()
		_test_flight()
		_test_orders()
		_test_local_transform()
	if not _failures.is_empty():
		for message in _failures:
			printerr("FAIL ", message)
		quit(1)
	else:
		print("Voyage checks passed.")
		quit(0)


func _reset() -> void:
	_state = GameState.new(_registry, &"ship.lantern")
	_sim = VoyageSimulation.new(_state)


func _check(value: bool, label: String) -> void:
	if not value and not _failures.has(label):
		_failures.append(label)


func _advance(frames: int) -> void:
	for frame in frames:
		_sim.tick(STEP)
		var reserved: Dictionary[Vector2i, bool] = {}
		for member in _state.crew:
			_check(_sim.grid.walkable(member.cell) and _sim.grid.walkable(member.next_cell), "walked into obstacle")
			_check(not reserved.has(member.cell) and not reserved.has(member.next_cell), "crew overlap")
			_check(member.cell.distance_to(member.next_cell) <= 1.0, "diagonal/teleport")
			reserved[member.cell] = true
			reserved[member.next_cell] = true


func _test_haul() -> void:
	_reset()
	var engineer := _state.crew[1]
	_check(not _sim.move_member(engineer, Vector2i(0, 1)), "engine footprint")
	_check(not _sim.move_member(engineer, Vector2i(4, 2)), "wall")
	_check(not _sim.move_member(engineer, Vector2i(-1, -1)), "outside hull")
	_check(not _sim.assign(engineer, &"engine"), "repair without spares")
	_check(_sim.assign(engineer, &"loading"), "pickup")
	_check(not _sim.assign(_state.crew[2], &"loading"), "second pickup")
	_advance(30)
	_state.paused = true
	var point := engineer.position
	var tick := _state.simulation_tick
	_advance(180)
	_check(point == engineer.position and tick == _state.simulation_tick, "paused deck")
	_state.paused = false
	for frame in 300:
		_advance(1)
		if engineer.carrying:
			break
	_check(engineer.carrying and _state.loose_crates == 0 and _state.spares() == 0, "cargo in transit")
	_check(not _sim.move_member(engineer, Vector2i(10, 6)), "cargo reroute")
	_advance(480)
	_check(not engineer.carrying and _state.spares() == 1, "exactly one delivery")
	_check(not _sim.assign(engineer, &"loading"), "empty loading bay")
	var before := _state.flight.speed_limit
	_check(_sim.assign(engineer, &"engine"), "repair order")
	_advance(600)
	_check(_state.spares() == 0 and _state.flight.speed_limit > before, "repair changes thrust")
	_check(_state.flight.fuel == _state.ship.tank_units, "deck work used fuel")
	print("Deck: obstacles, pause, single transfer, repair, no fuel burn.")


func _test_flight() -> void:
	_reset()
	var port := _registry.get_definition(&"location.frontier_port") as LocationDefinition
	var mine := _registry.get_definition(&"location.mining_site") as LocationDefinition
	var ship := _state.flight
	_check(not _sim.fly_to(mine.position_au, mine), "chart orders outside chart")
	_sim.set_chart(true)
	_check(_sim.fly_to(mine.position_au, mine), "mine course")
	_advance(360)
	_check(ship.speed > 0.0 and ship.fuel < _state.ship.tank_units and ship.eta() > 0.0, "acceleration and fuel")
	var snapshot := [ship.position_au, ship.speed, ship.fuel, ship.heading, ship.destination, ship.distance_flown]
	_state.paused = true
	_advance(100)
	_state.paused = false
	_sim.set_chart(false)
	_state.local_flight.controls = Vector2(1, -1)
	_sim.assign(_state.crew[1], &"loading")
	_advance(520)
	_check(_state.spares() == 1, "local tasks frozen with chart")
	_check(snapshot == [ship.position_au, ship.speed, ship.fuel, ship.heading, ship.destination, ship.distance_flown], "chart snapshot drift")
	_check(_state.local_flight.center.length() > 0.1, "local ship did not move")
	var old_limit := ship.speed_limit
	_sim.assign(_state.crew[1], &"engine")
	_advance(600)
	_check(ship.fuel == snapshot[2] and ship.speed_limit > old_limit, "local repair and sector fuel")
	_sim.set_chart(true)
	_advance(30)
	_check(ship.fuel < snapshot[2] and ship.speed > snapshot[1], "resume and accelerate")
	_advance(2000)
	_check(not ship.underway and ship.position_au == mine.position_au and ship.speed == 0.0, "arrival")
	_check(absf(ship.fuel - (_state.ship.tank_units - 0.35 * _state.ship.fuel_per_au)) < 0.005, "actual distance fuel")
	_check(_sim.fly_to(port.position_au, port), "return to port")
	_advance(450)
	_check(_sim.fly_to(Vector2(0.36, 0.175)), "change heading")
	var from := ship.position_au
	_advance(1)
	_check(from.distance_to(ship.position_au) < 0.001, "jump on diversion")
	_advance(3000)
	_check(not ship.underway and ship.docked_id.is_empty(), "free waypoint")
	_check(_sim.fly_to(port.position_au, port), "replot return")
	_advance(3500)
	_check(ship.docked_id == port.content_id and ship.fuel == _state.ship.tank_units, "refuel")
	ship.fuel = 1.0
	_check(not _sim.fly_to(mine.position_au, mine), "unsafe range")
	print("Sector: actual distance, suspension, course change, return, reserve.")


func _test_orders() -> void:
	_reset()
	var pilot := _state.crew[0]
	var engineer := _state.crew[1]
	_sim.set_chart(true)
	_sim.fly_to(Vector2(0.46, 0.2))
	_advance(300)
	_sim.set_chart(false)
	_check(_sim.move_member(pilot, Vector2i(15, 5)), "pilot leaves helm")
	_check(_sim.move_member(engineer, Vector2i(18, 5)), "passing in corridor")
	_sim.set_chart(true)
	_advance(360)
	_check(_state.flight.speed == 0.0 and _state.flight.underway, "automatic braking")
	_check(pilot.cell == Vector2i(15, 5) and engineer.cell == Vector2i(18, 5), "corridor routing")
	_check(_sim.assign(pilot, &"helm"), "back to duty")
	_advance(300)
	_check(_state.flight.speed > 0.0, "helm resumes course")
	var before := _state.flight.speed_limit
	_check(_sim.assign(engineer, &"power"), "power duty")
	_advance(540)
	_check(_state.flight.speed_limit > before, "power boost")
	_check(_sim.assign(_state.crew[3], &"medical"), "medical treatment")
	_advance(720)
	_check(_state.crew[3].left_arm == CrewMember.Arm.HEALTHY, "bandage not cleared")
	_check(_sim.assign(_state.crew[2], &"bunk"), "rest")
	_advance(700)
	_check(_state.crew[2].rested_for > 0.0, "rest benefit")
	print("Crew: passing, off-duty brake, resume, power, treatment, bunk.")


func _test_local_transform() -> void:
	_reset()
	var local := _state.local_flight
	var pilot := _state.crew[0]
	var member := _state.crew[1]
	_sim.move_member(member, Vector2i(17, 6))
	local.controls = Vector2(0.8, -1)
	for i in 360:
		_advance(1)
		var pose := local.deck_to_world()
		var a := pose * pilot.position
		var b := pose * member.position
		_check(local.world_to_deck(a).distance_to(pilot.position) < 0.0001, "pilot slipped")
		_check(absf(a.distance_to(b) - pilot.position.distance_to(member.position)) < 0.0001, "nonrigid deck")
	_check(member.cell == Vector2i(17, 6) and _state.flight.fuel == _state.ship.tank_units, "local movement cost")
	_state.paused = true
	var frozen := local.deck_to_world()
	_advance(60)
	_check(frozen == local.deck_to_world(), "local paused")
	print("Local: rigid attachment during turn, deck movement, no fuel burn.")
