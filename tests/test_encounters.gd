extends TestBase
## Validates EncounterBuilder (Task 13): combat/elite/boss enemy selection,
## gold rewards per GDD §28, and Combatant assembly from EnemyData.

func _load_db():
	var db = load("res://scripts/run/content_db.gd").new()
	db.reload()
	return db


func _weakest_half_ids(db, category: String) -> Array:
	var regulars: Array = []
	for enemy_id in db.enemies:
		var e: EnemyData = db.enemies[enemy_id]
		if e.category == category and not e.is_elite and not e.is_boss:
			regulars.append(e)
	regulars.sort_custom(func(a, b): return a.max_hp < b.max_hp)
	var half_count := int(ceil(regulars.size() / 2.0))
	var ids: Array = []
	for i in half_count:
		ids.append(regulars[i].id)
	return ids


func test_combat_encounters_are_single_category():
	var db = _load_db()
	for seed_value in range(50):
		var dice := Dice.new(seed_value)
		var group: Array = EncounterBuilder.build(dice, "combat", 1, db)
		var categories := {}
		for e in group:
			categories[(e as EnemyData).category] = true
		assert_true(categories.size() == 1, "seed %d: combat group is single-category (got %s)" % [seed_value, str(categories.keys())])
	db.free()


func test_combat_encounter_counts_and_second_enemy_is_weak():
	var db = _load_db()
	var saw_two := false
	for seed_value in range(50):
		var dice := Dice.new(seed_value)
		var group_low: Array = EncounterBuilder.build(dice, "combat", 1, db)
		assert_true(group_low.size() == 1, "seed %d layer 1: combat group size is 1 (got %d)" % [seed_value, group_low.size()])

	for seed_value in range(50):
		var dice := Dice.new(seed_value)
		var group: Array = EncounterBuilder.build(dice, "combat", 6, db)
		assert_true(group.size() == 1 or group.size() == 2, "seed %d layer 6: combat group size is 1 or 2 (got %d)" % [seed_value, group.size()])
		if group.size() == 2:
			saw_two = true
			var category: String = (group[0] as EnemyData).category
			var weak_ids := _weakest_half_ids(db, category)
			var second: EnemyData = group[1]
			assert_true(second.id in weak_ids, "seed %d: second enemy '%s' drawn from weakest half of '%s' (%s)" % [seed_value, second.id, category, str(weak_ids)])
	assert_true(saw_two, "at least one seed at layer 6 produced a 2-enemy encounter")
	db.free()


func test_elite_returns_single_elite():
	var db = _load_db()
	for seed_value in range(20):
		var dice := Dice.new(seed_value)
		var group: Array = EncounterBuilder.build(dice, "elite", 1, db)
		assert_eq(group.size(), 1, "seed %d: elite group size 1" % seed_value)
		assert_true((group[0] as EnemyData).is_elite, "seed %d: enemy is_elite true" % seed_value)
	db.free()


func test_boss_returns_single_boss():
	var db = _load_db()
	for seed_value in range(20):
		var dice := Dice.new(seed_value)
		var group: Array = EncounterBuilder.build(dice, "boss", 1, db)
		assert_eq(group.size(), 1, "seed %d: boss group size 1" % seed_value)
		assert_true((group[0] as EnemyData).is_boss, "seed %d: enemy is_boss true" % seed_value)
	db.free()


func test_gold_reward_ranges():
	var dice := Dice.new(1)
	for i in 100:
		var g: int = EncounterBuilder.gold_reward(dice, "combat")
		assert_true(g >= 3 and g <= 8, "combat gold in [3,8] (got %d)" % g)
	for i in 100:
		var g: int = EncounterBuilder.gold_reward(dice, "elite")
		assert_true(g >= 10 and g <= 18, "elite gold in [10,18] (got %d)" % g)
	for i in 100:
		var g: int = EncounterBuilder.gold_reward(dice, "boss")
		assert_true(g >= 30 and g <= 50, "boss gold in [30,50] (got %d)" % g)
	for i in 100:
		var g: int = EncounterBuilder.gold_reward(dice, "treasure")
		assert_true(g >= 5 and g <= 12, "treasure gold in [5,12] (got %d)" % g)


func test_enemy_to_combatant_bear():
	var db = _load_db()
	var bear: EnemyData = db.get_enemy("bear")
	assert_true(bear != null, "bear enemy resource exists")
	var c: Combatant = EncounterBuilder.enemy_to_combatant(bear)
	assert_eq(c.max_hp, 20, "bear max_hp")
	assert_eq(c.hp, 20, "bear hp")
	assert_eq(c.dr, 1, "bear dr")
	assert_true(c.weapon != null, "bear combatant has weapon")
	assert_eq(c.weapon.dice_count, 1, "bear weapon dice count")
	assert_eq(c.weapon.dice_sides, 10, "bear weapon dice sides")
	assert_eq(c.weapon.flat_bonus, 2, "bear weapon flat bonus")
	assert_eq(c.weapon.damage_type, "slash", "bear weapon damage type")
	assert_eq(c.enemy_data, bear, "bear combatant enemy_data ref")
	assert_true(not c.is_player, "bear combatant is not player")
	db.free()
