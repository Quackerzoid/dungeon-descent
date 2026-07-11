extends Resource
class_name AbilityData

@export var id: String
@export var display_name: String
@export var description: String
@export var level_req := 1
@export var is_passive := false
@export var is_bonus_action := false
@export var slot_cost := 0
@export var refund_on_miss := false
@export var effect_id: String
@export var once_per_combat := false
