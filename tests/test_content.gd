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
	assert_true(db.enemies.size() > 0, "enemies loaded")
	assert_eq(db.enemies.size(), 21, "enemy count")
	db.free()


func test_enemy_categories_and_flags():
	var db = _load_db()
	var category_counts := {"goblins": 0, "beasts": 0, "cultists": 0}
	var elite_count := 0
	var boss_count := 0
	for enemy_id in db.enemies:
		var e: EnemyData = db.enemies[enemy_id]
		assert_true(e.category in category_counts, "enemy '%s' has known category '%s'" % [enemy_id, e.category])
		if not e.is_elite and not e.is_boss:
			category_counts[e.category] += 1
		if e.is_elite:
			elite_count += 1
		if e.is_boss:
			boss_count += 1
	for category in category_counts:
		assert_true(category_counts[category] >= 3, "category '%s' has >= 3 regulars (got %d)" % [category, category_counts[category]])
	assert_eq(elite_count, 3, "exactly 3 elites")
	assert_eq(boss_count, 4, "exactly 4 bosses")
	db.free()


func test_enemy_special_ids_are_known():
	var db = _load_db()
	for enemy_id in db.enemies:
		var e: EnemyData = db.enemies[enemy_id]
		if e.special_id != "":
			assert_true(e.special_id in CombatEngine.KNOWN_SPECIALS, "enemy '%s' special_id '%s' in KNOWN_SPECIALS" % [enemy_id, e.special_id])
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
