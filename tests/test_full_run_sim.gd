extends TestBase
## Task 19: full-run headless simulation + balance smoke.
##
## Simulates complete Floor 1 runs at the logic layer (RunState autoload is
## not available in `-s` test mode) using MapGenerator / EncounterBuilder /
## CombatEngine / Progression directly, mirroring the reward math in
## combat_screen.gd (_show_victory) and rest_screen.gd.
##
## Policy ("dumb bot"): Warrior, basic attack vs first living enemy every
## turn; drink a healing potion as a bonus action when below 30% HP (starts
## with one Health Potion); rest nodes heal 50% max HP; treasure grants gold;
## shop/event nodes are skipped. Victory drops mirror combat_screen._roll_drop
## (30%: random consumable added, or random weapon auto-equipped). Path
## choice: always the first node (layer 0 node 0, then next[0] each step).

const MAX_COMBAT_TURNS := 200
const NODE_CLEAR_XP := 15          # mirrors combat_screen.gd NODE_CLEAR_XP
const DROP_CHANCE_PERCENT := 30    # mirrors combat_screen.gd DROP_CHANCE_PERCENT
const REST_HEAL_PERCENT := 50      # mirrors rest_screen.gd BASE_PERCENT
const POTION_THRESHOLD_PERCENT := 30
const WARRIOR_SLOT_LEVELS: Array = [5, 9]
const WARRIOR_CHOICE_LEVELS: Array = [4, 6]


func _load_db():
	var db = load("res://scripts/run/content_db.gd").new()
	db.reload()
	return db


## Warrior point-buy: STR 8 / END 7 fixed by class; remaining 10 points
## (TOTAL_BUDGET 25, STAT_MIN 1) spent as DEX 7 / ARC 1 / RES 2 — defence
## (half DEX mod) matters more to a potion-less bot than a deep resolve pool.
func _warrior_stats() -> StatBlock:
	var s := StatBlock.new()
	s.strength = 8
	s.dexterity = 7
	s.endurance = 7
	s.arcana = 1
	s.resolve = 2
	return s


func _build_player(state: Dictionary, db) -> Combatant:
	var p := Combatant.new()
	p.display_name = "Player"
	p.is_player = true
	p.stats = state["stats"]
	p.max_hp = state["max_hp"]
	p.hp = state["hp"]
	p.weapon = db.get_weapon(state["weapon_id"])
	p.armour = db.get_armour("medium_armour")
	p.has_shield = true
	p.spell_slots = state["spell_slots"]
	p.max_slots = state["max_slots"]
	p.resolve = state["resolve"]
	var traumas: Array[String] = []
	traumas.assign(state["traumas"])
	p.traumas = traumas
	return p


func _first_living(engine: CombatEngine) -> Combatant:
	for e in engine.enemies:
		if e.is_alive():
			return e
	return null


func _first_heal_consumable(state: Dictionary, db) -> String:
	for id in state["consumables"]:
		var c: ConsumableData = db.get_consumable(id)
		if c != null and c.effect_id == "heal":
			return id
	return ""


## Mirrors combat_screen._roll_drop(): 30% chance per victory of a random
## consumable (added to the pack) or weapon. Divergence from the real screen:
## combat_screen auto-equips ANY weapon drop, including strict downgrades
## (a STR warrior ends up swinging a dropped Wand); the sim only equips
## upgrades a sane player would take. See the task 19 report — the blind
## auto-equip is flagged as a design concern.
func _roll_drop(state: Dictionary, db) -> void:
	var dice: Dice = state["dice"]
	if dice.range_int(1, 100) > DROP_CHANCE_PERCENT:
		return
	var pool: Array = []
	for id in db.consumables:
		pool.append({"kind": "consumable", "id": id})
	for id in db.weapons:
		pool.append({"kind": "weapon", "id": id})
	if pool.is_empty():
		return
	var drop: Dictionary = dice.pick(pool)
	if drop["kind"] == "consumable":
		state["consumables"].append(drop["id"])
	else:
		var w: WeaponData = db.get_weapon(drop["id"])
		var current: WeaponData = db.get_weapon(state["weapon_id"])
		if w != null and _warrior_weapon_score(w) > _warrior_weapon_score(current):
			state["weapon_id"] = drop["id"]


## Expected damage of a weapon in a STR-warrior's hands (STR mod +3);
## weapons the warrior can't aim with STR score 0 so they are never equipped.
func _warrior_weapon_score(w: WeaponData) -> float:
	if w == null:
		return 0.0
	if not (w.hit_stat in ["str", "best_str_dex"]):
		return 0.0
	var avg := w.dice_count * (w.dice_sides + 1) / 2.0 + w.flat_bonus
	if w.damage_stat == "str":
		avg += 3.0
	return avg


## Runs one combat to completion with the dumb policy. Mutates `state`
## (hp/gold/xp/level/kills/defeat) and returns the number of turns taken.
func _run_combat(state: Dictionary, node_type: String, group: Array, db) -> int:
	var dice: Dice = state["dice"]
	var player := _build_player(state, db)
	var foes: Array[Combatant] = []
	for data in group:
		foes.append(EncounterBuilder.enemy_to_combatant(data))

	var engine := CombatEngine.new()
	engine.init(player, foes, dice)
	engine.start_combat()

	var turns := 0
	while not engine.is_over() and turns < MAX_COMBAT_TURNS:
		turns += 1
		var actor := engine.current_actor()
		var tick: Dictionary = engine.begin_turn()
		if engine.pending_trauma:
			# The UI opens a trauma-pick modal; the sim always takes the same
			# card (no mechanical engine effect — resolve resets to half).
			engine.resolve_trauma("battle_scarred")
		if engine.is_over():
			break
		if not actor.is_alive():
			engine.end_turn()
			continue
		if actor.is_player:
			if not tick["skip"]:
				# Bonus action: drink a healing potion when under 30% HP.
				if player.hp * 100 < player.max_hp * POTION_THRESHOLD_PERCENT:
					var potion_id := _first_heal_consumable(state, db)
					if potion_id != "":
						engine.player_use_consumable(db.get_consumable(potion_id))
						state["consumables"].erase(potion_id)
				# Action: basic attack on the first living enemy.
				var target := _first_living(engine)
				if target != null:
					engine.player_attack(target)
		else:
			if not tick["skip"]:
				engine.enemy_take_turn()
		if engine.pending_trauma:
			engine.resolve_trauma("battle_scarred")
		if engine.is_over():
			break
		engine.end_turn()

	# Sync persistent state back from the combatant.
	state["hp"] = player.hp
	state["spell_slots"] = player.spell_slots
	for t in player.traumas:
		if not state["traumas"].has(t):
			state["traumas"].append(t)

	if not engine.player_won():
		state["defeat"] = true
		return turns

	# Rewards — mirrors combat_screen._show_victory().
	state["gold"] += EncounterBuilder.gold_reward(dice, node_type)
	var xp_gain := NODE_CLEAR_XP
	for e in engine.enemies:
		if e.enemy_data != null:
			xp_gain += e.enemy_data.xp
			if e.enemy_data.is_boss:
				state["kills_boss"] += 1
			elif e.enemy_data.is_elite:
				state["kills_elite"] += 1
			else:
				state["kills_regular"] += 1
	state["combats_won"] += 1
	state["total_xp"] += xp_gain
	_roll_drop(state, db)

	var result := Progression.apply_xp(state["level"], state["xp"], xp_gain,
			state["stats"].endurance, WARRIOR_SLOT_LEVELS, WARRIOR_CHOICE_LEVELS)
	state["level"] = result["level"]
	state["xp"] = result["xp"]
	if result["levelled"]:
		state["max_hp"] += result["hp_gain"]
		state["hp"] += result["hp_gain"]
		state["max_slots"] += result["slot_gain"]
		state["spell_slots"] += result["slot_gain"]
	return turns


## Simulates a full Floor 1 run. Returns the final state dictionary.
func _simulate_run(seed_value: int, db) -> Dictionary:
	var dice := Dice.new(seed_value)
	var map: Dictionary = MapGenerator.generate(dice, 1)
	var layers: Array = map["layers"]

	var stats := _warrior_stats()
	var resolve := ResolveMeter.new()
	resolve.init(stats.resolve, 0)

	var state := {
		"dice": dice,
		"stats": stats,
		"level": 1,
		"xp": 0,
		"max_hp": 10 + 2 * stats.endurance,
		"hp": 10 + 2 * stats.endurance,
		"gold": 0,
		"min_gold": 0,
		"weapon_id": "shortsword",
		"consumables": ["health_potion"],
		"spell_slots": 1,
		"max_slots": 1,
		"traumas": [],
		"resolve": resolve,
		"kills_regular": 0,
		"kills_elite": 0,
		"kills_boss": 0,
		"combats_won": 0,
		"total_xp": 0,
		"max_combat_turns": 0,
		"victory": false,
		"defeat": false,
		"nodes_visited": 0,
	}

	var by_id := {}
	for layer in layers:
		for n in layer:
			by_id[n["id"]] = n

	var node: Dictionary = layers[0][0]
	var hops := 0
	while hops < 64:  # safety cap; a Floor 1 path is 16 nodes
		hops += 1
		state["nodes_visited"] += 1
		var ntype: String = node["type"]
		match ntype:
			"combat", "elite", "boss":
				var group: Array = EncounterBuilder.build(dice, ntype, int(node["layer"]) + 1, db)
				var turns := _run_combat(state, ntype, group, db)
				state["max_combat_turns"] = maxi(int(state["max_combat_turns"]), turns)
				if not state["defeat"] and ntype == "boss":
					state["victory"] = true
			"rest":
				var amount: int = int(state["max_hp"]) * REST_HEAL_PERCENT / 100
				state["hp"] = clampi(int(state["hp"]) + amount, 0, int(state["max_hp"]))
			"treasure":
				state["gold"] += EncounterBuilder.gold_reward(dice, "treasure")
			_:
				pass  # shop/event: skipped by the dumb policy

		state["min_gold"] = mini(int(state["min_gold"]), int(state["gold"]))
		if state["defeat"] or state["victory"]:
			break
		var nexts: Array = node["next"]
		if nexts.is_empty():
			break
		node = by_id[nexts[0]]

	return state


func test_full_run_seed_123_terminates_and_is_consistent():
	var db = _load_db()
	var s := _simulate_run(123, db)

	assert_true(bool(s["victory"]) or bool(s["defeat"]),
			"seed 123 run terminates in victory or defeat")
	assert_true(int(s["max_combat_turns"]) < MAX_COMBAT_TURNS,
			"seed 123: longest combat (%d turns) under cap %d" % [s["max_combat_turns"], MAX_COMBAT_TURNS])
	assert_true(int(s["min_gold"]) >= 0, "seed 123: gold never negative (min %d)" % s["min_gold"])
	assert_true(int(s["level"]) >= 1 and int(s["level"]) <= 10,
			"seed 123: level %d within 1-10" % s["level"])
	assert_true(int(s["hp"]) >= 0 and int(s["hp"]) <= int(s["max_hp"]),
			"seed 123: hp %d within 0..max_hp %d" % [s["hp"], s["max_hp"]])

	# XP totals: node clears + 10/regular + 25/elite + 100/boss (GDD §27/§28).
	var expected_xp: int = int(s["combats_won"]) * NODE_CLEAR_XP \
			+ int(s["kills_regular"]) * 10 \
			+ int(s["kills_elite"]) * 25 \
			+ int(s["kills_boss"]) * 100
	assert_eq(int(s["total_xp"]), expected_xp, "seed 123: XP total consistent with kills")

	# Level/xp remainder must agree with total XP through Progression math.
	if int(s["level"]) < Progression.MAX_LEVEL:
		assert_eq(Progression.cumulative_xp(int(s["level"])) + int(s["xp"]),
				int(s["total_xp"]), "seed 123: level+remainder matches total XP")
	db.free()


func test_seed_sweep_balance():
	var db = _load_db()
	var victories := 0
	var defeats := 0
	var below_half := 0

	print("--- Full-run sweep (warrior, dumb policy) ---")
	for seed_value in range(10):
		var s := _simulate_run(seed_value, db)
		assert_true(bool(s["victory"]) or bool(s["defeat"]),
				"seed %d run terminates" % seed_value)
		assert_true(int(s["max_combat_turns"]) < MAX_COMBAT_TURNS,
				"seed %d: combats under turn cap (max %d)" % [seed_value, s["max_combat_turns"]])
		assert_true(int(s["min_gold"]) >= 0, "seed %d: gold never negative" % seed_value)
		assert_true(int(s["level"]) >= 1 and int(s["level"]) <= 10,
				"seed %d: level within 1-10" % seed_value)

		if bool(s["victory"]):
			victories += 1
		else:
			defeats += 1
		if int(s["hp"]) * 2 < int(s["max_hp"]):
			below_half += 1
		print("seed %d: %s | HP %d/%d | level %d | gold %d | kills %d | longest combat %d turns" % [
			seed_value,
			"VICTORY" if bool(s["victory"]) else "DEFEAT",
			s["hp"], s["max_hp"], s["level"], s["gold"],
			int(s["kills_regular"]) + int(s["kills_elite"]) + int(s["kills_boss"]),
			s["max_combat_turns"],
		])

	print("sweep: %d victories, %d defeats, %d runs ended below 50%% HP" % [victories, defeats, below_half])
	assert_true(victories >= 3,
			"balance smoke: at least 3/10 victories (got %d)" % victories)
	# Crude difficulty floor: the floor must not be trivially easy.
	assert_true(defeats >= 1 or below_half >= 3,
			"balance smoke: at least 1 defeat or 3 runs below 50%% HP (defeats %d, below-half %d)" % [defeats, below_half])
	db.free()
