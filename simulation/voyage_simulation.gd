class_name VoyageSimulation
extends RefCounted

## Commands and completion checks are independent of which view is on screen.
const DURATIONS := {&"loading": 0.65, &"cargo": 0.55, &"engine": 3.5, &"medical": 3.0, &"bunk": 4.0}
const FEEDBACK := {
	&"helm": "驾驶台已接管", &"power": "配电台有人值守 · 推进效率提升",
	&"engine": "推进器修复 · 已使用 1 份备件", &"medical": "治疗完成",
	&"bunk": "休整完成 · 移动效率暂时提高", &"cargo": "货舱已收到 1 份备件",
}
var state: GameState
var grid: DeckGrid


func _init(session: GameState) -> void:
	state = session
	grid = DeckGrid.new(state.ship, state.stations)
	_update_propulsion()


func tick(dt: float) -> void:
	if state.paused:
		return
	state.simulation_tick += 1
	state.sim_time += dt
	for member in state.crew:
		member.rested_for = maxf(member.rested_for - dt, 0.0)
		if member.phase == &"walk":
			_walk(member, dt)
		elif member.phase == &"work":
			_work(member, dt)
	_update_propulsion()
	if not state.on_chart:
		var thrust := state.flight.speed_limit / state.ship.cruise_au_per_second
		state.local_flight.advance(dt, state.flight.helm_online, thrust)
	elif state.flight.advance(dt):
		var message := "已抵达 " + state.site_name(state.flight.docked_id)
		if state.flight.fuel == state.ship.tank_units:
			message += " · 燃料已补满"
		state.notify(message)


func set_chart(active: bool) -> void:
	state.on_chart = active
	state.local_flight.controls = Vector2.ZERO
	if active:
		state.notify("星图航程已继续" if state.flight.underway else "选择地点或点击空白处设定航点")
	else:
		state.notify("星际航程已暂挂 · 本地机动不耗燃料" if state.flight.underway else "本地机动不消耗航行燃料")


func _update_propulsion() -> void:
	var pilot := state.operator_at(&"helm")
	state.flight.helm_online = pilot != null
	var maximum := state.ship.cruise_au_per_second * state.stations[&"engine"].health()
	if pilot != null and pilot.spec.role != &"pilot":
		maximum *= 0.8
	if state.operator_at(&"power") != null:
		maximum *= 1.18
	state.flight.speed_limit = maximum


func fly_to(point: Vector2, site: LocationDefinition = null) -> bool:
	if not state.on_chart:
		return _reject("请在星图上设定航点")
	var error := state.flight.order(site.position_au if site else point, site.content_id if site else &"")
	if not error.is_empty():
		return _reject(error)
	if state.flight.helm_online:
		state.notify("航向 " + state.site_name(state.flight.destination_id))
	else:
		state.notify("航点已记录 · 请派人到驾驶台")
	return true


func move_member(member: CrewMember, target: Vector2i) -> bool:
	if not grid.walkable(target):
		return _reject("请选择舱内通道或可操作的设备")
	if target == state.stations[&"helm"].cell:
		return assign(member, &"helm")
	return _send(member, target, &"move")


func assign(member: CrewMember, kind: StringName) -> bool:
	if not state.stations.has(kind):
		return _reject("未知设备")
	if kind == &"cargo":
		kind = &"loading"
	match kind:
		&"loading":
			if state.loose_crates < 1:
				return _reject("装卸台已清空 · 备件 %d" % state.spares())
			if member.left_arm == CrewMember.Arm.MISSING:
				return _reject("搬运需要双臂")
			if _claimed(state.stations[&"cargo"].cell, member):
				return _reject("货舱入库位已被占用")
		&"engine":
			if state.stations[&"engine"].health() >= 1.0:
				return _reject("推进器已满耐久")
			if state.spares() < 1:
				return _reject("先从装卸台搬一箱备件到货舱")
		&"medical":
			if member.left_arm != CrewMember.Arm.BANDAGED:
				return _reject("该船员当前无需治疗")
	return _send(member, state.stations[kind].cell, kind)


func _claimed(target: Vector2i, member: CrewMember) -> bool:
	for other in state.crew:
		if member == other:
			continue
		if other.target == target:
			return true
		if other.job == &"loading" and target == state.stations[&"cargo"].cell:
			return true
	return false


func _send(member: CrewMember, goal: Vector2i, job: StringName) -> bool:
	if member.carrying:
		return _reject("正在搬运 · 入库后可重新派工")
	if _claimed(goal, member):
		return _reject("该位置已有船员或任务预留")
	if member.job == job and member.target == goal:
		return _reject("该船员正在执行这项任务")
	# New commands never snap a walker back to the previous tile.
	var path := grid.plan(member.next_cell, goal, _occupied(member))
	if path.is_empty() and member.next_cell != goal:
		if grid.plan(member.next_cell, goal, []).is_empty():
			return _reject("无法到达该位置")
	var leaving_helm := member.job == &"helm" and member.phase == &"work"
	_start_path(member, goal, job, path)
	if leaving_helm and state.flight.underway:
		state.notify("驾驶台离岗 · 飞船将减速，重新值守后续航")
	else:
		var label := "移动" if job == &"move" else tr(state.stations[job].spec.name_key)
		state.notify("%s  ·  %s" % [tr(member.spec.name_key), label])
	_update_propulsion()
	return true


func _start_path(member: CrewMember, goal: Vector2i, job: StringName, path: Array[Vector2i]) -> void:
	member.target = goal
	member.path = path
	member.job = job
	member.phase = &"walk"
	member.work_time = 0.0
	member.retry_in = 0.0
	if member.cell == goal and not member.moving():
		_arrive(member)


func _occupied(member: CrewMember) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for other in state.crew:
		if other != member:
			cells.append(other.cell)
			if other.moving():
				cells.append(other.next_cell)
	return cells


func _walk(member: CrewMember, dt: float) -> void:
	if not member.moving():
		member.retry_in -= dt
		if member.retry_in > 0.0:
			return
		var others := _occupied(member)
		if member.path.is_empty() or member.path[0] in others:
			member.path = grid.plan(member.cell, member.target, others)
		if member.path.is_empty():
			member.retry_in = 0.2
			return
		member.next_cell = member.path.pop_front()
		member.facing = member.next_cell - member.cell
	var prior := member.position
	member.position = prior.move_toward(Vector2(member.next_cell), member.walking_speed() * dt)
	member.distance_walked += prior.distance_to(member.position)
	if member.position == Vector2(member.next_cell):
		member.cell = member.next_cell
		if member.cell == member.target:
			_arrive(member)


func _arrive(member: CrewMember) -> void:
	if member.job == &"move":
		_idle(member)
		return
	member.phase = &"work"
	member.facing = state.stations[member.job].facing
	if member.job in [&"helm", &"power"]:
		state.notify(FEEDBACK[member.job])


func duration(member: CrewMember) -> float:
	var seconds: float = DURATIONS.get(member.job, 0.0)
	if member.job == &"engine" and member.spec.role == &"engineer":
		seconds *= 0.65
	return seconds


func _work(member: CrewMember, dt: float) -> void:
	member.work_time += dt
	var seconds := duration(member)
	if seconds <= 0.0 or member.work_time < seconds:
		return
	match member.job:
		&"loading":
			var goal := state.stations[&"cargo"].cell
			state.loose_crates -= 1
			member.carrying = true
			_start_path(member, goal, &"cargo", grid.plan(member.cell, goal, _occupied(member)))
			return
		&"cargo":
			member.carrying = false
			state.inventory[state.ship.supply_id] += 1
		&"engine":
			if state.spares() <= 0:
				_idle(member)
				return
			state.inventory[state.ship.supply_id] -= 1
			var engine := state.stations[&"engine"]
			engine.durability = engine.spec.max_durability
		&"medical":
			member.left_arm = CrewMember.Arm.HEALTHY
		&"bunk":
			member.rested_for = 60.0
	state.notify(FEEDBACK[member.job])
	_idle(member)


func _idle(member: CrewMember) -> void:
	member.job = &""
	member.phase = &"idle"
	member.work_time = 0.0


func _reject(message: String) -> bool:
	state.notify(message)
	return false
