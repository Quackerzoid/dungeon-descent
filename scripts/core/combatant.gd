extends RefCounted
class_name Combatant
## A participant in combat — the player or an enemy. Pure data + small helpers;
## all rules live in CombatEngine.

var display_name := ""
var stats: StatBlock = StatBlock.new()
var max_hp := 1
var hp := 1
var dr := 0
var statuses: Dictionary = {}
var is_player := false
var weapon: WeaponData
var armour: ArmourData
var has_shield := false
var spell_slots := 0
var max_slots := 0
var resolve: ResolveMeter          # players only
var enemy_data: EnemyData          # enemies only
var abilities: Array[AbilityData] = []
var known_spells: Array[SpellData] = []
var used_once_abilities: Array[String] = []
var traumas: Array[String] = []
var temp: Dictionary = {}          # turn-scoped buffs/flags


func is_alive() -> bool:
	return hp > 0


func attack_mod() -> int:
	var stat := "str"
	if weapon != null and weapon.hit_stat != "":
		stat = weapon.hit_stat
	if stat == "best_str_dex":
		return maxi(stats.mod("str"), stats.mod("dex"))
	return stats.mod(stat)


func defence_mod() -> int:
	return stats.half("dex") + StatusEngine.stat_penalty(statuses, "dex")


func total_dr() -> int:
	# Enemy DR lives in `dr` (copied from EnemyData by
	# EncounterBuilder.enemy_to_combatant); adding enemy_data.dr here as well
	# double-counted it (e.g. Corrupted Knight DR 3 became 6 vs GDD §27).
	var total := dr
	if armour != null:
		total += armour.dr
	return total


## Applies raw damage to HP. Returns the amount actually removed.
func take_damage(n: int) -> int:
	var dealt := mini(n, hp)
	hp = maxi(0, hp - n)
	return dealt


func heal(n: int) -> int:
	var healed := mini(n, max_hp - hp)
	hp += healed
	return healed
