extends RefCounted
class_name EncounterBuilder
## Builds enemy groups and gold rewards for run nodes (Task 13, GDD §27/§28).
## All methods are static and pure aside from RNG draws from the supplied
## Dice, so encounters are fully seed-deterministic and testable without a
## running scene tree.

const REGULAR_CATEGORIES: Array[String] = ["goblins", "beasts", "cultists"]

## Layer index (1-indexed) at or above which a combat node may spawn a 2nd
## enemy. layer 6 -> index 5 (0-indexed).
const SECOND_ENEMY_MIN_LAYER := 6


## Picks the enemy group for a node. `db` defaults to the ContentDB autoload;
## pass a manually-constructed instance in tests where autoloads aren't
## available (headless -s script mode). The autoload is looked up by name via
## the scene tree root rather than referenced as a bare `ContentDB` identifier,
## since `-s` headless test mode never registers autoloads and a compile-time
## reference to that identifier would fail to compile in that mode.
static func build(dice: Dice, node_type: String, layer: int, db = null) -> Array[EnemyData]:
	if db == null:
		db = Engine.get_main_loop().root.get_node("ContentDB")

	match node_type:
		"elite":
			var elites := _enemies_matching(db, func(e: EnemyData): return e.is_elite)
			var result: Array[EnemyData] = []
			if not elites.is_empty():
				result.append(dice.pick(elites))
			return result
		"boss":
			var bosses := _enemies_matching(db, func(e: EnemyData): return e.is_boss)
			var result: Array[EnemyData] = []
			if not bosses.is_empty():
				result.append(dice.pick(bosses))
			return result
		_:
			return _build_combat(dice, layer, db)


## Rolls gold reward for a node per GDD §28.
static func gold_reward(dice: Dice, node_type: String) -> int:
	match node_type:
		"elite":
			return dice.range_int(10, 18)
		"boss":
			return dice.range_int(30, 50)
		"treasure":
			return dice.range_int(5, 12)
		_:
			return dice.range_int(3, 8)


## Builds a Combatant from an EnemyData resource, wiring stats/hp/dr/weapon.
## on_hit_status/special_id are read by CombatEngine directly off enemy_data,
## so we only need to make sure enemy_data itself is set.
static func enemy_to_combatant(data: EnemyData) -> Combatant:
	var c := Combatant.new()
	c.display_name = data.display_name
	c.is_player = false
	c.enemy_data = data

	var stats := StatBlock.new()
	stats.strength = data.strength
	stats.dexterity = data.dexterity
	stats.endurance = data.endurance
	stats.arcana = data.arcana
	stats.resolve = data.resolve
	c.stats = stats

	c.max_hp = data.max_hp
	c.hp = data.max_hp
	c.dr = data.dr

	var weapon := WeaponData.new()
	weapon.dice_count = data.attack_dice_count
	weapon.dice_sides = data.attack_dice_sides
	weapon.flat_bonus = data.attack_flat
	weapon.damage_type = data.damage_type
	weapon.damage_stat = ""
	c.weapon = weapon

	return c


static func _build_combat(dice: Dice, layer: int, db) -> Array[EnemyData]:
	var result: Array[EnemyData] = []
	var category: String = dice.pick(REGULAR_CATEGORIES)
	var regulars := _enemies_matching(db, func(e: EnemyData): return e.category == category and not e.is_elite and not e.is_boss)
	if regulars.is_empty():
		return result

	var first: EnemyData = dice.pick(regulars)
	result.append(first)

	if layer >= SECOND_ENEMY_MIN_LAYER and dice.range_int(1, 100) <= 50:
		var weakest := _weakest_half(regulars)
		if not weakest.is_empty():
			result.append(dice.pick(weakest))

	return result


## Sorted ascending by max_hp, returns the weaker half (ties broken by list
## order; ceil() so an odd-sized category still yields at least one pick).
static func _weakest_half(regulars: Array[EnemyData]) -> Array[EnemyData]:
	var sorted := regulars.duplicate()
	sorted.sort_custom(func(a, b): return a.max_hp < b.max_hp)
	var half_count := int(ceil(sorted.size() / 2.0))
	var result: Array[EnemyData] = []
	for i in half_count:
		result.append(sorted[i])
	return result


static func _enemies_matching(db, predicate: Callable) -> Array[EnemyData]:
	var result: Array[EnemyData] = []
	for enemy_id in db.enemies:
		var e: EnemyData = db.enemies[enemy_id]
		if predicate.call(e):
			result.append(e)
	return result
