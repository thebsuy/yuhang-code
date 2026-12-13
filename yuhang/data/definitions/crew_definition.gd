class_name CrewDefinition
extends ContentDefinition

@export var role: StringName
@export_range(0.1, 8.0, 0.1) var walk_speed: float = 3.2
@export var skin: Color
@export var hair: Color
@export_enum("crop", "knot", "wave", "buzz") var haircut: String = "crop"
@export var uniform: Color
@export var trim: Color
