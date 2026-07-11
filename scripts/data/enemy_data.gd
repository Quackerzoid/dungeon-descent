extends Resource
class_name EnemyData

@export var id: String
@export var display_name: String
@export var max_hp := 10
@export var strength := 10
@export var dexterity := 10
@export var endurance := 10
@export var arcana := 10
@export var resolve := 10
@export var attack_dice_count := 1
@export var attack_dice_sides := 6
@export var attack_flat := 0
@export var damage_type := "slash"
@export var dr := 0
@export var xp := 0
@export var gold_min := 0
@export var gold_max := 0
@export var on_hit_status: String
@export var special_id: String
@export var is_elite := false
@export var is_boss := false
@export var category: String
