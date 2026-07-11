extends Node
## Autoload: ContentDB
## Recursively loads every .tres resource under res://data/ at startup and
## indexes it by its `id` field, bucketed by resource type. Handles a
## missing/empty data/ directory gracefully (leaves dicts empty; no crash) —
## the data/ tree itself is populated by a later task.

var weapons: Dictionary = {}
var armours: Dictionary = {}
var enemies: Dictionary = {}
var classes: Dictionary = {}
var abilities: Dictionary = {}
var spells: Dictionary = {}
var consumables: Dictionary = {}

const DATA_ROOT := "res://data"


func _ready() -> void:
	reload()


## Clears and re-walks res://data/. Exposed so tests/tools can force a reload.
func reload() -> void:
	weapons = {}
	armours = {}
	enemies = {}
	classes = {}
	abilities = {}
	spells = {}
	consumables = {}
	_walk(DATA_ROOT)


func get_weapon(id: String) -> WeaponData:
	return weapons.get(id)


func get_armour(id: String) -> ArmourData:
	return armours.get(id)


func get_enemy(id: String) -> EnemyData:
	return enemies.get(id)


func get_class_data(id: String) -> ClassData:
	return classes.get(id)


func get_ability(id: String) -> AbilityData:
	return abilities.get(id)


func get_spell(id: String) -> SpellData:
	return spells.get(id)


func get_consumable(id: String) -> ConsumableData:
	return consumables.get(id)


## Returns a list of human-readable content errors: missing gear/spell/ability
## references, nonpositive enemy HP, abilities missing required fields.
func validate() -> Array[String]:
	var errors: Array[String] = []

	for class_id in classes:
		var c: ClassData = classes[class_id]
		if c.starting_weapon != "" and not weapons.has(c.starting_weapon):
			errors.append("Class '%s' references unknown starting_weapon '%s'" % [class_id, c.starting_weapon])
		if c.starting_armour != "" and not armours.has(c.starting_armour):
			errors.append("Class '%s' references unknown starting_armour '%s'" % [class_id, c.starting_armour])
		for ability_id in c.ability_ids:
			if not abilities.has(ability_id):
				errors.append("Class '%s' references unknown ability '%s'" % [class_id, ability_id])
		for spell_id in c.known_spells:
			if not spells.has(spell_id):
				errors.append("Class '%s' references unknown spell '%s'" % [class_id, spell_id])

	for enemy_id in enemies:
		var e: EnemyData = enemies[enemy_id]
		if e.max_hp <= 0:
			errors.append("Enemy '%s' has nonpositive max_hp (%d)" % [enemy_id, e.max_hp])

	for ability_id in abilities:
		var a: AbilityData = abilities[ability_id]
		if a.id == "":
			errors.append("Ability at key '%s' has empty id" % ability_id)
		if a.effect_id == "" and not a.is_passive:
			errors.append("Ability '%s' has no effect_id and is not passive" % ability_id)

	return errors


func _walk(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return  # data/ doesn't exist yet — nothing to load.

	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		if fname == "." or fname == "..":
			fname = dir.get_next()
			continue
		var full := path + "/" + fname
		if dir.current_is_dir():
			_walk(full)
		elif fname.ends_with(".tres"):
			_load_resource(full)
		fname = dir.get_next()
	dir.list_dir_end()


func _load_resource(path: String) -> void:
	var res := load(path)
	if res == null:
		push_warning("ContentDB: failed to load resource at %s" % path)
		return

	if res is WeaponData:
		weapons[res.id] = res
	elif res is ArmourData:
		armours[res.id] = res
	elif res is EnemyData:
		enemies[res.id] = res
	elif res is ClassData:
		classes[res.id] = res
	elif res is AbilityData:
		abilities[res.id] = res
	elif res is SpellData:
		spells[res.id] = res
	elif res is ConsumableData:
		consumables[res.id] = res
	else:
		push_warning("ContentDB: unrecognized resource type at %s" % path)
