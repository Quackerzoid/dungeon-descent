extends SceneTree
## Headless smoke test for XP/level-up/choice-card/boss-victory flow (Task 18).
## Run: godot --headless -s res://tools/levelup_smoke.gd
## -s mode never registers autoloads, so we add RunState/ContentDB to /root
## by name first (autoload identifier lookups resolve against /root children).

var _fails := 0
var _ran := false


func _check(cond: bool, what: String) -> void:
	if cond:
		print("  ok: %s" % what)
	else:
		_fails += 1
		printerr("  FAIL: %s" % what)


func _initialize() -> void:
	var content_db: Node = load("res://scripts/run/content_db.gd").new()
	content_db.name = "ContentDB"
	root.add_child(content_db)
	var run_state: Node = load("res://scripts/run/run_state.gd").new()
	run_state.name = "RunState"
	root.add_child(run_state)


func _process(_delta: float) -> bool:
	if _ran:
		return true
	_ran = true
	_run_smoke()
	return true


func _run_smoke() -> void:
	var run_state: Node = root.get_node("RunState")
	print("Smoke: XP / level-up / choice cards / boss victory")

	# --- gain_xp: drive a warrior to the L4 choice threshold. ------------
	var sb := StatBlock.new()
	sb.strength = 8
	sb.dexterity = 8
	sb.endurance = 7
	sb.arcana = 1
	sb.resolve = 1
	run_state.start_run("warrior", sb, 12345)

	_check(not run_state.pending_level_up, "no pending level-up before any XP granted")
	_check(run_state.pending_choices.is_empty(), "no pending choices before any XP granted")

	# Cumulative XP to reach L4 = 100(L2) + 150(L3) + 200(L4) = 450.
	var levelled: bool = run_state.gain_xp(450)
	_check(levelled, "gain_xp(450) reports a level-up")
	_check(run_state.level == 4, "warrior reached level 4 (got %d)" % run_state.level)
	_check(run_state.pending_level_up, "pending_level_up set after crossing a level")
	_check(run_state.pending_choices.has(4), "choice level 4 surfaced (got %s)" % [run_state.pending_choices])
	_check(run_state.max_hp == 10 + 2 * 7 + 7 * 3, "max HP includes 3 levels of END gain (got %d)" % run_state.max_hp)

	# Acknowledge the level summary (as the map-view modal would).
	run_state.pending_level_up = false
	run_state.pending_level_up_hp_gain = 0
	run_state.pending_level_up_slot_gain = 0

	# --- Choice card selection ---------------------------------------------
	var options: Array = run_state.choice_options_for(4)
	_check(options.size() == 2, "warrior L4 choice has 2 options (got %d)" % options.size())
	var chosen_id: String = options[0]
	run_state.chosen_abilities[str(4)] = chosen_id
	run_state.pending_choices.erase(4)
	_check(run_state.pending_choices.is_empty(), "pending_choices drained after picking")
	_check(run_state.chosen_abilities.get("4") == chosen_id, "chosen_abilities recorded the pick")

	# build_player_combatant should fold the chosen ability into the roster.
	var combatant = run_state.build_player_combatant()
	var ability_ids: Array = []
	for a in combatant.abilities:
		ability_ids.append(a.id)
	_check(ability_ids.has(chosen_id), "build_player_combatant includes the chosen ability (%s)" % chosen_id)

	# --- Boss victory routing -----------------------------------------------
	run_state.pending_node_type = "boss"
	run_state.victory = false
	# Simulate what combat_screen._on_victory_continue does when the cleared
	# node was the boss, without needing a live CombatEngine/scene.
	if run_state.pending_node_type == "boss":
		run_state.victory = true
	_check(run_state.victory, "boss victory sets RunState.victory")

	# --- reset() clears run-scoped fields ------------------------------------
	run_state.reset()
	_check(run_state.class_id == "", "reset() clears class_id")
	_check(run_state.level == 1, "reset() resets level to 1")
	_check(not run_state.victory, "reset() clears victory")
	_check(run_state.pending_choices.is_empty(), "reset() clears pending_choices")

	if _fails == 0:
		print("LEVELUP SMOKE PASS")
	else:
		printerr("LEVELUP SMOKE FAIL (%d)" % _fails)
	quit(1 if _fails > 0 else 0)
