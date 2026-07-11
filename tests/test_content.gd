extends TestBase
## Validates the built content (Task 11) via ContentDB. Test-mode SceneTree
## scripts don't run autoloads, so ContentDB is instantiated manually and
## scanned via its reload() method rather than relying on _ready().

func _load_db():
	var db = load("res://scripts/run/content_db.gd").new()
	db.reload()
	return db


func test_content_db_loads_all_categories():
	var db = _load_db()
	assert_true(db.weapons.size() > 0, "weapons loaded")
	assert_true(db.armours.size() > 0, "armours loaded")
	assert_true(db.spells.size() > 0, "spells loaded")
	assert_true(db.abilities.size() > 0, "abilities loaded")
	assert_true(db.consumables.size() > 0, "consumables loaded")
	assert_true(db.classes.size() > 0, "classes loaded")
	assert_eq(db.weapons.size(), 16, "weapon count")
	assert_eq(db.armours.size(), 4, "armour count")
	assert_eq(db.spells.size(), 12, "spell count")
	assert_eq(db.consumables.size(), 7, "consumable count")
	assert_eq(db.classes.size(), 5, "class count")
	db.free()


func test_validate_returns_empty():
	var db = _load_db()
	var errors: Array = db.validate()
	assert_eq(errors.size(), 0, "validate() errors: %s" % str(errors))
	db.free()


func test_every_class_starting_gear_resolves():
	var db = _load_db()
	for class_id in db.classes:
		var c: ClassData = db.classes[class_id]
		assert_true(db.weapons.has(c.starting_weapon), "%s starting_weapon '%s' resolves" % [class_id, c.starting_weapon])
		assert_true(db.armours.has(c.starting_armour), "%s starting_armour '%s' resolves" % [class_id, c.starting_armour])
		assert_eq(c.ability_ids.size(), 8, "%s has 8 tree abilities" % class_id)
		assert_true(c.slot_levels.size() > 0, "%s has slot_levels" % class_id)
	assert_eq((db.classes["mage"] as ClassData).known_spells.size(), 12, "mage knows all 12 spells")
	assert_eq((db.classes["warrior"] as ClassData).slot_levels, Array([5, 9], TYPE_INT, "", null), "warrior slot levels")
	assert_true((db.classes["warrior"] as ClassData).starting_shield, "warrior starts with shield")
	db.free()


func test_every_active_ability_effect_id_known():
	var db = _load_db()
	for ability_id in db.abilities:
		var a: AbilityData = db.abilities[ability_id]
		if a.is_passive:
			continue
		assert_true(a.effect_id in CombatEngine.KNOWN_EFFECTS, "ability '%s' effect_id '%s' in KNOWN_EFFECTS" % [ability_id, a.effect_id])
	db.free()
