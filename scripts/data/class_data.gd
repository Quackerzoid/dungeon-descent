extends Resource
class_name ClassData

@export var id: String
@export var display_name: String
@export var description: String
@export var fixed_stats: Dictionary = {}
@export var base_slots := 1
@export var slot_levels: Array[int] = []
@export var ability_ids: Array[String] = []
@export var choice_levels: Dictionary = {}
@export var starting_weapon: String
@export var starting_armour: String
@export var starting_shield := false
@export var known_spells: Array[String] = []
