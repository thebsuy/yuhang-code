class_name EngineExhaust
extends Node2D

## Attach beneath a centered Sprite2D, nose facing +X. Coordinates use the
## source art, so resizing or rotating the ship also transforms the nozzles.
const PLUME := preload("res://assets/art/effects/engine_plume.gdshader")
const NOZZLE := preload("res://assets/art/effects/nozzle_gimbal.gdshader")
const MAX_DEFLECTION := 5.0 * PI / 180.0
const FREIGHTER := preload("res://assets/art/ships/cargo_hauler.png")
const PATROL := preload("res://assets/art/ships/patrol_ship.png")
# Only the two visible aft nozzles on each hull can emit exhaust.
const FREIGHTER_MOUNTS := [Vector2(51, 308), Vector2(51, 595)]
const PATROL_MOUNTS := [Vector2(53, 319), Vector2(53, 568)]
# In each temperature stop: halo, mantle, incandescent core.
const FREIGHTER_PLUME := [
	[Color("c25422"),Color("ffa652"),Color("fff0c6")],
	[Color("1167ce"),Color("2ce8ff"),Color("eeffff")],
	[Color("4635bb"),Color("789dff"),Color("f7faff")],
]
const PATROL_PLUME := [
	[Color("14555e"),Color("29cd92"),Color("c7ffe6")],
	[Color("086b92"),Color("33f1da"),Color("d9fffc")],
	[Color("3057c7"),Color("62c3ff"),Color("f0f7ff")],
]
const CHANNELS := [&"halo_tint", &"mantle_tint", &"core_tint"]

var jets: Array[Sprite2D] = []
var phase := 0.0
var deflection_limit := MAX_DEFLECTION
var _white := GradientTexture2D.new()
var _heat := 0.0
var _turn := 0.0
var _nozzles := ShaderMaterial.new()
var _ports: Array[Vector2] = []
var _arm := Vector2.ZERO


func _ready() -> void:
	show_behind_parent = true
	_white.width = 2
	_white.height = 2
	_white.gradient = Gradient.new()
	_white.gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE])
	for i in FREIGHTER_MOUNTS.size():
		var jet := Sprite2D.new()
		jet.texture = _white
		# Grow from the right-center pivot at each moving nozzle.
		jet.centered = false
		jet.offset = Vector2(-2, -1)
		jet.visible = false
		var mat := ShaderMaterial.new()
		mat.shader = PLUME
		mat.set_shader_parameter(&"seed", 1.7 + 2.39 * i)
		jet.material = mat
		add_child(jet)
		jets.append(jet)
	var hull := get_parent() as Sprite2D
	_nozzles.shader = NOZZLE
	hull.texture_changed.connect(_fit)
	_fit()


func _recolor() -> void:
	var ramp := PATROL_PLUME if (get_parent() as Sprite2D).texture == PATROL else FREIGHTER_PLUME
	var index := 0 if _heat < 0.5 else 1
	for i in CHANNELS.size():
		var cold: Color = ramp[index][i]
		var tint := cold.lerp(ramp[index + 1][i], _heat * 2.0 - index)
		for jet in jets:
			(jet.material as ShaderMaterial).set_shader_parameter(CHANNELS[i], tint)


func _fit() -> void:
	var hull := get_parent() as Sprite2D
	visible = hull.texture == FREIGHTER or hull.texture == PATROL
	if not visible:
		if hull.material == _nozzles:
			hull.material = null
		return
	var patrol := hull.texture == PATROL
	_recolor()
	var mounts := PATROL_MOUNTS if patrol else FREIGHTER_MOUNTS
	_nozzles.set_shader_parameter(&"patrol", patrol)
	_arm = Vector2(mounts[0].x - (188.0 if patrol else 116.0), 0.0)
	_ports.clear()
	for mount: Vector2 in mounts:
		_ports.append(hull.get_rect().position + mount)
	_steer()


func _steer() -> void:
	var hull := get_parent() as Sprite2D
	var angle := -_turn * deflection_limit
	# Keep straight-flying ships on the default material.
	if angle != 0.0 and hull.material == null:
		hull.material = _nozzles
	elif angle == 0.0 and hull.material == _nozzles:
		hull.material = null
	_nozzles.set_shader_parameter(&"gimbal", angle)
	var offset := _arm.rotated(angle) - _arm if hull.material == _nozzles else Vector2.ZERO
	for i in jets.size():
		jets[i].position = _ports[i] + offset
		jets[i].rotation = angle


## Speed 0..1, acceleration -1..1 (negative for braking), turn -1..1
## (positive clockwise). Feed simulation time only, including a zero dt on pause.
func drive(dt: float, speed: float, acceleration: float, turn: float) -> void:
	if dt <= 0.0 or not visible:
		return
	phase += dt
	var normalized_speed := clampf(speed, 0.0, 1.0)
	# Only speed determines length. Heat has its own ramp on throttle changes.
	var heating := clampf(acceleration, 0.0, 1.0)
	var target := lerpf(0.07 * normalized_speed, 1.0, heating)
	var last_heat := _heat
	_heat = move_toward(_heat, target, dt * (0.94 if heating > 0 else 1.65))
	if normalized_speed <= 0.0:
		_heat = 0.0
	if last_heat != _heat:
		_recolor()
	var previous := _turn
	_turn = move_toward(_turn, clampf(turn, -1.0, 1.0), 5.0 * dt)
	if _turn != previous:
		_steer()
	var root_speed := sqrt(normalized_speed)
	var intensity := (0.32 + 0.58 * root_speed + 0.19 * _heat) * (1.0 + 0.28 * minf(acceleration, 0.0))
	var length_px := 755.0 * normalized_speed
	var width_px := (103.0 + 102.0 * root_speed) * (1.0 + 0.46 * _heat)
	for jet in jets:
		jet.visible = normalized_speed > 0.0
		if jet.visible:
			jet.scale = Vector2(length_px, width_px) * 0.5
			var mat := jet.material as ShaderMaterial
			mat.set_shader_parameter(&"phase", phase)
			mat.set_shader_parameter(&"thrust", intensity)
			mat.set_shader_parameter(&"heat", _heat)
