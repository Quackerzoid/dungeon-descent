extends Node
## Autoload: RunState
## Holds all mutable state for the current run (seed, map, player build,
## progression). Pure XP/level math lives in Progression (scripts/run/progression.gd)
## so it stays testable without autoloads.

const PALADIN_ID := "paladin"
const PALADIN_RESOLVE_BONUS_PERCENT := 10

var seed: int = -1
var dice: Dice
var pending_seed: int = -1
var character_name: String = "Adventurer"
var class_id: String = ""
var stats: StatBlock
var level: int = 1
var xp: int = 0
var max_hp: int = 1
var hp: int = 1
var resolve: ResolveMeter
var gold: int = 0
var weapon_id: String = ""
var armour_id: String = ""
var has_shield: bool = false
var consumables: Array[String] = []
var spell_slots: int = 0
var max_slots: int = 0
var traumas: Array[String] = []
var map: Dictionary = {}
var current_node_id: int = -1
var visited_node_ids: Array[int] = []
var chosen_abilities: Dictionary = {}
var pending_choices: Array[int] = []
var pending_encounter: Array[EnemyData] = []
var pending_node_type: String = "combat"
var defeat: bool = false
var victory: bool = false
var kills: int = 0

## Level-up state that survives the scene change from combat back to the map.
## `pending_choices` (above) already tracks which choice levels (4/6) were
## crossed and still need a card picked; these track the aggregate HP/slot
## gains from level-ups not yet acknowledged by the player via the modal.
var pending_level_up: bool = false
var pending_level_up_hp_gain: int = 0
var pending_level_up_slot_gain: int = 0


## Begins a new run: seeds dice, generates the floor-1 map, and derives the
## player's starting stats/HP/resolve/slots from `class_id` + `allocated_stats`.
func start_run(new_class_id: String, allocated_stats: StatBlock, seed_value: int = -1, floor_num: int = 1) -> void:
	class_id = new_class_id
	seed = seed_value if seed_value >= 0 else randi()
	dice = Dice.new(seed)
	stats = allocated_stats

	level = 1
	xp = 0
	gold = 0
	traumas = []
	chosen_abilities = {}
	pending_choices = []
	current_node_id = -1
	visited_node_ids = []
	kills = 0
	defeat = false
	victory = false
	pending_level_up = false
	pending_level_up_hp_gain = 0
	pending_level_up_slot_gain = 0
	pending_encounter = []
	pending_node_type = "combat"

	var class_data: ClassData = ContentDB.get_class_data(class_id)

	max_hp = 10 + 2 * stats.endurance
	hp = max_hp

	var bonus_percent := PALADIN_RESOLVE_BONUS_PERCENT if class_id == PALADIN_ID else 0
	resolve = ResolveMeter.new()
	resolve.init(stats.resolve, bonus_percent)

	if class_data != null:
		weapon_id = class_data.starting_weapon
		armour_id = class_data.starting_armour
		has_shield = class_data.starting_shield
		max_slots = class_data.base_slots
	else:
		weapon_id = ""
		armour_id = ""
		has_shield = false
		max_slots = 1
	spell_slots = max_slots
	consumables = []

	var map_result := MapGenerator.generate(dice, floor_num)
	map = map_result


## Assembles a Combatant for the player from current RunState + ContentDB.
## Tolerates missing content (data/ not populated yet) by leaving refs null.
func build_player_combatant() -> Combatant:
	var c := Combatant.new()
	c.display_name = "Player"
	c.is_player = true
	c.stats = stats
	c.max_hp = max_hp
	c.hp = hp
	c.weapon = ContentDB.get_weapon(weapon_id) if weapon_id != "" else null
	c.armour = ContentDB.get_armour(armour_id) if armour_id != "" else null
	c.has_shield = has_shield
	c.spell_slots = spell_slots
	c.max_slots = max_slots
	c.resolve = resolve
	c.traumas = traumas.duplicate()

	var class_data: ClassData = ContentDB.get_class_data(class_id)
	var ability_ids: Array = []
	if class_data != null:
		ability_ids.append_array(class_data.ability_ids)
	for level_key in chosen_abilities:
		var chosen = chosen_abilities[level_key]
		if chosen is Array:
			ability_ids.append_array(chosen)
		elif chosen != null and chosen != "":
			ability_ids.append(chosen)

	var abilities: Array[AbilityData] = []
	for ability_id in ability_ids:
		var a: AbilityData = ContentDB.get_ability(ability_id)
		if a != null:
			abilities.append(a)
	c.abilities = abilities

	var known_spells: Array[SpellData] = []
	if class_data != null:
		for spell_id in class_data.known_spells:
			var s: SpellData = ContentDB.get_spell(spell_id)
			if s != null:
				known_spells.append(s)
	c.known_spells = known_spells

	return c


## Grants `n` XP, applying as many level-ups as it supports. Returns true if
## the player levelled up at least once. Any choice levels crossed are
## appended to `pending_choices` (also returned via that member for callers).
func gain_xp(n: int) -> bool:
	var end_stat := stats.endurance if stats != null else 0
	var class_data: ClassData = ContentDB.get_class_data(class_id)
	var slot_levels: Array = class_data.slot_levels if class_data != null else []
	# choice_levels keys come back as Strings ("4", "6") from .tres serialisation;
	# Progression.apply_xp compares against int level numbers, so cast them.
	var choice_levels: Array = []
	if class_data != null:
		for key in class_data.choice_levels.keys():
			choice_levels.append(int(key))

	var result := Progression.apply_xp(level, xp, n, end_stat, slot_levels, choice_levels)

	level = result["level"]
	xp = result["xp"]
	if result["levelled"]:
		max_hp += result["hp_gain"]
		hp += result["hp_gain"]
		max_slots += result["slot_gain"]
		spell_slots += result["slot_gain"]
		pending_level_up = true
		pending_level_up_hp_gain += result["hp_gain"]
		pending_level_up_slot_gain += result["slot_gain"]
		for lvl in result["pending_choices"]:
			pending_choices.append(lvl)

	return result["levelled"]


## Returns the two choice ability ids for `level_num` (choice_levels keys are
## Strings from .tres serialisation), or an empty array if none/unknown.
func choice_options_for(level_num: int) -> Array:
	var class_data: ClassData = ContentDB.get_class_data(class_id)
	if class_data == null:
		return []
	var key := str(level_num)
	if class_data.choice_levels.has(key):
		return class_data.choice_levels[key]
	return []


## Clears all run-scoped state back to defaults, ready for a fresh run from
## the main menu.
func reset() -> void:
	seed = -1
	dice = null
	pending_seed = -1
	character_name = "Adventurer"
	class_id = ""
	stats = null
	level = 1
	xp = 0
	max_hp = 1
	hp = 1
	resolve = null
	gold = 0
	weapon_id = ""
	armour_id = ""
	has_shield = false
	consumables = []
	spell_slots = 0
	max_slots = 0
	traumas = []
	map = {}
	current_node_id = -1
	visited_node_ids = []
	chosen_abilities = {}
	pending_choices = []
	pending_encounter = []
	pending_node_type = "combat"
	defeat = false
	victory = false
	kills = 0
	pending_level_up = false
	pending_level_up_hp_gain = 0
	pending_level_up_slot_gain = 0


func xp_needed(level_num: int) -> int:
	return Progression.xp_needed(level_num)


func heal(n: int) -> void:
	hp = clampi(hp + n, 0, max_hp)


func full_heal() -> void:
	hp = max_hp


## Returns the nodes reachable from the current position: layer 0 if no node
## has been entered yet, otherwise the nodes listed in current node's `next`.
func available_nodes() -> Array:
	if map.is_empty() or not map.has("layers"):
		return []
	var layers: Array = map["layers"]

	if current_node_id == -1:
		return layers[0] if layers.size() > 0 else []

	var current := _find_node(layers, current_node_id)
	if current.is_empty():
		return []

	var next_ids: Array = current["next"]
	var result: Array = []
	for n in _all_nodes(layers):
		if next_ids.has(n["id"]):
			result.append(n)
	return result


func goto_scene(path: String) -> void:
	get_tree().change_scene_to_file(path)


func _find_node(layers: Array, id: int) -> Dictionary:
	for n in _all_nodes(layers):
		if n["id"] == id:
			return n
	return {}


func _all_nodes(layers: Array) -> Array:
	var out: Array = []
	for layer in layers:
		for n in layer:
			out.append(n)
	return out
