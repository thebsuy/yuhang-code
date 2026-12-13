class_name CrewRig
extends Node2D

## Each slot in the original SVG is 160 x 160 texture pixels / 80 rig units.
## Left/right always mean the wearer's own left/right.
const PARTS := preload("res://assets/art/crew/crew_parts.svg")
const CRATE := preload("res://assets/art/interior/cargo_crate.tres")
const HAIR := {"crop": 3, "knot": 4, "wave": 5, "buzz": 6}
const TILE := 160
static var _textures: Array[AtlasTexture] = []

class Limb:
	var shoulder: Node2D
	var upper: Sprite2D
	var stripe: Sprite2D
	var forearm: Node2D
	var sleeve: Sprite2D
	var hand: Sprite2D
	var bandage: Sprite2D
	var cuff: Sprite2D
	var leg: Node2D
	var boot: Sprite2D

var stride: float = 0.0
var bob: float = 0.0
var reach: float = 0.0
var clip: StringName = &""
var arms: Array[Limb] = []
var _body: Node2D
var _jacket: Sprite2D
var _gear: Sprite2D
var _head: Node2D
var _face: Sprite2D
var _hair: Sprite2D
var _bun: Sprite2D
var _tool: Sprite2D
var _parcel: Sprite2D
var _last_look: Array = []
var _last_sample: float = -1.0
@onready var _player: AnimationPlayer = $PosePlayer


func _ready() -> void:
	if _textures.is_empty():
		for index in 24:
			var texture := AtlasTexture.new()
			texture.atlas = PARTS
			texture.region = Rect2((index % 8) * TILE, floori(index / 8.0) * TILE, TILE, TILE)
			texture.filter_clip = true
			_textures.append(texture)
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_player.add_animation_library(&"", CrewMotion.library())
	_body = _joint(self, "Spine", Vector2.ZERO)
	_jacket = _part(_body, "Jacket", 8, Vector2.ZERO, 3)
	_gear = _part(_body, "Vest", 9, Vector2.ZERO, 4)
	_head = _joint(_body, "Head", Vector2(0, -35))
	_head.z_index = 9
	_face = _part(_head, "Face", 0, Vector2.ZERO)
	_hair = _part(_head, "Hair", 3, Vector2.ZERO)
	_bun = _part(_head, "Bun", 23, Vector2(-10, -23))
	for index in 2:
		var limb := Limb.new()
		var side := "Left" if index == 0 else "Right"
		limb.leg = _joint(self, side + "Hip", Vector2.ZERO)
		_part(limb.leg, "Pants", 16, Vector2(0, 12))
		limb.boot = _part(limb.leg, "Boot", 17, Vector2(0, 31))
		limb.shoulder = _joint(_body, side + "Shoulder", Vector2.ZERO)
		limb.upper = _part(limb.shoulder, "Upper", 12, Vector2(0, 9))
		limb.stripe = _part(limb.shoulder, "ShoulderPatch", 15, Vector2(0, 9))
		limb.cuff = _part(limb.shoulder, "Fold", 19, Vector2(0, 3))
		limb.forearm = _joint(limb.shoulder, "Elbow", Vector2(0, 19))
		limb.sleeve = _part(limb.forearm, "Cuff", 13, Vector2(0, 6))
		limb.hand = _part(limb.forearm, "Hand", 14, Vector2(0, 21))
		limb.bandage = _part(limb.forearm, "Bandage", 18, Vector2(0, 7))
		arms.append(limb)
	_tool = _part(arms[0].forearm, "Wrench", 21, Vector2(6, 18))
	_tool.rotation = -1.2
	_parcel = Sprite2D.new()
	_parcel.name = "Parcel"
	_parcel.texture = CRATE
	_parcel.scale = Vector2.ONE * 46.0 / CRATE.get_width()
	_body.add_child(_parcel)


func _joint(parent: Node, label: String, point: Vector2) -> Node2D:
	var joint := Node2D.new()
	joint.name = label
	joint.position = point
	parent.add_child(joint)
	return joint


func _part(parent: Node, label: String, index: int, point: Vector2, layer: int = 0) -> Sprite2D:
	var piece := Sprite2D.new()
	piece.name = label
	piece.texture = _textures[index]
	piece.scale = Vector2.ONE * 0.5
	piece.position = point
	piece.z_index = layer
	parent.add_child(piece)
	return piece


func _draw() -> void:
	draw_set_transform(Vector2(0, 53), 0.0, Vector2(1, 0.38))
	draw_circle(Vector2.ZERO, 43, Color(0.01, 0.025, 0.05, 0.52), true, -1, true)


func _dress(member: CrewMember, facing: Vector2i) -> void:
	var spec := member.spec
	var side := facing.x != 0
	var back := facing.y < 0
	var color := Color("6c969a") if member.field_suit else spec.uniform
	_jacket.texture = _textures[11 if back else 8]
	_jacket.self_modulate = color
	_jacket.scale.x = 0.36 if side else 0.5
	_gear.visible = not back and spec.role != &"pilot"
	_gear.texture = _textures[22 if spec.role == &"medic" else (9 if spec.role == &"engineer" else 10)]
	_gear.position = Vector2(10 * facing.x, 3)
	_gear.scale = Vector2.ONE * (0.28 if spec.role == &"medic" else (0.37 if side else 0.5))
	_face.texture = _textures[2 if back else (1 if side else 0)]
	_face.self_modulate = spec.hair if back else spec.skin
	_hair.texture = _textures[7 if side else HAIR[spec.haircut]]
	_hair.visible = not back
	_hair.self_modulate = spec.hair
	_bun.visible = spec.haircut == "knot" and (side or back)
	_bun.self_modulate = spec.hair
	_bun.position = Vector2(-21, -20) if side else Vector2(0, -23)
	_head.scale.x = -0.93 if facing.x < 0 else 0.93
	for index in arms.size():
		var limb := arms[index]
		var missing := index == 0 and member.left_arm == CrewMember.Arm.MISSING
		var prosthetic := index == 0 and member.left_arm == CrewMember.Arm.PROSTHETIC
		limb.upper.visible = not missing
		limb.stripe.visible = not missing
		limb.cuff.visible = missing
		limb.forearm.visible = not missing
		limb.bandage.visible = index == 0 and member.left_arm == CrewMember.Arm.BANDAGED
		limb.upper.self_modulate = color
		limb.stripe.self_modulate = spec.trim
		limb.cuff.self_modulate = color
		limb.sleeve.texture = _textures[20 if prosthetic else 13]
		limb.sleeve.self_modulate = Color.WHITE if prosthetic else color
		limb.hand.self_modulate = Color("879baa") if prosthetic else spec.skin


## One animation sample per simulated pose. Changing clothing does not restart a clip.
func sync(member: CrewMember, time: float, face_override := Vector2i.ZERO) -> void:
	var facing: Vector2i = member.facing if face_override == Vector2i.ZERO else face_override
	var look := [member.spec, facing, member.field_suit, member.left_arm]
	if look != _last_look:
		_last_look = look
		_dress(member, facing)
		_last_sample = -1.0
	var requested := CrewMotion.select(member)
	var sample := time
	if requested == &"walk" or requested == &"carry":
		sample = member.distance_walked / 1.35
	elif member.phase == &"work":
		sample = member.work_time
	if requested != clip:
		_player.play(requested)
		clip = requested
	elif sample == _last_sample:
		return
	_last_sample = sample
	_player.seek(fposmod(sample, _player.current_animation_length), true)
	_pose(member, facing)


func _pose(member: CrewMember, facing: Vector2i) -> void:
	var side := facing.x != 0
	var back := facing.y < 0
	_body.position = Vector2(1.6 * stride + facing.x * reach * 3, bob)
	_head.position = Vector2(4 * facing.x, -35 + bob * 0.28)
	_head.rotation = stride * 0.042 + facing.x * reach * 0.09
	_tool.visible = clip == &"repair" and member.left_arm != CrewMember.Arm.MISSING
	_parcel.visible = member.carrying
	_parcel.position = Vector2(facing.x * 29, 12 + facing.y * 5)
	_parcel.z_index = 0 if back else 7
	for index in arms.size():
		var limb := arms[index]
		var local := 1 if index == 0 else -1
		var sign_x := -local if back else local
		var near := not side or local == -facing.x
		var step := stride * local
		limb.leg.position = Vector2(sign_x * (4 if side else 12), 21 + minf(step, 0.0) * 5)
		limb.leg.rotation = -step * facing.x * 0.55
		limb.leg.z_index = 1 if near else 0
		limb.boot.position = Vector2(facing.x * 2, 31 + step * facing.y * 8)
		limb.boot.flip_h = facing.x < 0
		limb.shoulder.z_index = 6 if near else 1
		limb.shoulder.position = Vector2(sign_x * (4 if side else 26), -13 - step * facing.y * 3)
		if side:
			limb.shoulder.rotation = facing.x * (step * 0.58 * (1.0 - reach) - reach * 0.84)
			limb.forearm.rotation = -facing.x * (0.28 + reach * 0.67)
		else:
			limb.shoulder.rotation = -sign_x * (0.17 + absf(step) * 0.1 - reach * 0.49)
			limb.forearm.rotation = sign_x * (0.20 + reach * 0.85)
			limb.shoulder.position.y += reach * facing.y * 6
