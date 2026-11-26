class_name TraitDefinition
extends Resource

@export var trait_id: String = ""
@export_enum("external", "internal") var kind: String = "external"
@export var effects: Dictionary = {}
