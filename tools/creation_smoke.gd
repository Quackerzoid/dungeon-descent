extends SceneTree
## Headless UI smoke test for character creation (Task 15).
## Run: godot --headless -s res://tools/creation_smoke.gd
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
	var scene: Control = load("res://scenes/character_creation.tscn").instantiate()
	root.add_child(scene)

	print("UI smoke: character creation scene")
	_check(scene._class_ids.size() == 5, "5 classes loaded (got %d)" % scene._class_ids.size())

	# --- Warrior: all five stats start at 1 (5 points spent), leaving
	# 25 - 5 = 20 free points, and every stat is freely adjustable. ---
	scene._select_class("warrior")
	_check(scene._selected_class_id == "warrior", "warrior selected")
	_check(scene._allocated["str"] == 1, "warrior STR starts at 1 (not locked)")
	_check(scene._allocated["end"] == 1, "warrior END starts at 1 (not locked)")
	_check(scene._allocated["dex"] == 1 and scene._allocated["arc"] == 1 and scene._allocated["res"] == 1,
		"all other warrior stats start at 1")
	_check(scene._remaining() == 20, "warrior has 20 free points (got %d)" % scene._remaining())
	_check(scene._begin_btn.disabled, "Begin disabled before spending points")

	# Every stat, including the ones the warrior "suggests" (STR/END), must be
	# freely adjustable via +/-.
	scene._on_stat_plus("str")
	_check(scene._allocated["str"] == 2, "STR adjustable via + (got %d)" % scene._allocated["str"])
	scene._on_stat_minus("str")
	_check(scene._allocated["str"] == 1, "STR adjustable via - (got %d)" % scene._allocated["str"])
	scene._on_stat_plus("end")
	_check(scene._allocated["end"] == 2, "END adjustable via + (got %d)" % scene._allocated["end"])
	scene._on_stat_minus("end")
	_check(scene._allocated["end"] == 1, "END adjustable via - (got %d)" % scene._allocated["end"])

	# Spend the full 20 free points across dex/arc/res/str/end freely (not
	# restricted to "unlocked" stats — spend on str/end too).
	for i in 9:
		scene._on_stat_plus("dex")
	for i in 9:
		scene._on_stat_plus("arc")
	for i in 2:
		scene._on_stat_plus("res")
	_check(scene._allocated["dex"] == 10, "dex raised to 10 (1 + 9)")
	_check(scene._allocated["arc"] == 10, "arc raised to 10 (1 + 9)")
	_check(scene._allocated["res"] == 3, "res raised to 3 (1 + 2)")
	_check(scene._remaining() == 0, "budget fully spent (got %d)" % scene._remaining())
	_check(not scene._begin_btn.disabled, "Begin enabled once budget is exactly spent")

	# Plus buttons should now refuse to go further (budget exhausted), on any
	# stat — including ones that used to be "fixed".
	scene._on_stat_plus("str")
	_check(scene._allocated["str"] == 1, "str unchanged — no budget left")
	scene._on_stat_plus("end")
	_check(scene._allocated["end"] == 1, "end unchanged — no budget left")

	# Reset allocation via re-selecting warrior, then use the suggested-fill
	# button: it should apply the class's suggested stats (str 8, end 7) and
	# leave everything else at the floor, still fully editable afterwards.
	scene._select_class("warrior")
	_check(scene._remaining() == 20, "warrior reset to 20 free points after reselect")
	scene._apply_suggested_stats()
	_check(scene._allocated["str"] == 8, "suggested-fill sets STR to 8 (got %d)" % scene._allocated["str"])
	_check(scene._allocated["end"] == 7, "suggested-fill sets END to 7 (got %d)" % scene._allocated["end"])
	_check(scene._allocated["dex"] == 1 and scene._allocated["arc"] == 1 and scene._allocated["res"] == 1,
		"suggested-fill leaves non-suggested stats at 1")
	_check(scene._remaining() == 25 - (8 + 7 + 1 + 1 + 1), "budget math after suggested-fill (got %d)" % scene._remaining())
	# Still fully editable after suggested-fill.
	scene._on_stat_minus("str")
	_check(scene._allocated["str"] == 7, "STR still editable after suggested-fill")
	scene._on_stat_plus("str")
	_check(scene._allocated["str"] == 8, "STR editable back up after suggested-fill")

	# Spend the remaining points to enable Begin.
	var remaining: int = scene._remaining()
	for i in remaining:
		scene._on_stat_plus("dex")
	_check(scene._remaining() == 0, "budget fully spent after suggested-fill top-up")
	_check(not scene._begin_btn.disabled, "Begin enabled once budget is exactly spent (suggested-fill path)")

	# Begin Descent -> RunState.start_run with correct derived stats.
	scene._name_edit.text = "Grondar"
	scene._on_begin_pressed()
	_check(run_state.class_id == "warrior", "RunState.class_id set to warrior")
	_check(run_state.character_name == "Grondar", "RunState.character_name set")
	_check(run_state.max_hp == 10 + 2 * 7, "warrior max HP correct (got %d)" % run_state.max_hp)
	_check(run_state.max_slots == 1, "warrior base_slots correct (got %d)" % run_state.max_slots)
	_check(run_state.stats.strength == 8, "allocated STR carried into StatBlock")
	_check(run_state.stats.endurance == 7, "allocated END carried into StatBlock")
	_check(run_state.stats.dexterity == scene._allocated["dex"], "allocated DEX carried into StatBlock")

	# --- Mage: fresh selection, all stats start at 1, budget math holds. ---
	var scene2: Control = load("res://scenes/character_creation.tscn").instantiate()
	root.add_child(scene2)
	scene2._select_class("mage")
	_check(scene2._allocated["arc"] == 1, "mage ARC starts at 1 (not locked)")
	# spent = 1*5 = 5; remaining = 25 - 5 = 20
	_check(scene2._remaining() == 20, "mage has 20 free points (got %d)" % scene2._remaining())
	_check(scene2._begin_btn.disabled, "mage Begin disabled before spending points")

	# Suggested-fill for mage should set ARC to 9 (its only suggested stat).
	scene2._apply_suggested_stats()
	_check(scene2._allocated["arc"] == 9, "mage suggested-fill sets ARC to 9 (got %d)" % scene2._allocated["arc"])
	_check(scene2._remaining() == 25 - (9 + 1 + 1 + 1 + 1), "mage budget math after suggested-fill (got %d)" % scene2._remaining())

	# Spread the remaining 12 points across res (9, to its cap of 10) and dex
	# (3) so no stat exceeds STAT_MAX (10).
	for i in 9:
		scene2._on_stat_plus("res")
	for i in 3:
		scene2._on_stat_plus("dex")
	_check(scene2._remaining() == 0, "mage budget fully spent")
	_check(not scene2._begin_btn.disabled, "mage Begin enabled once budget spent")
	scene2._on_begin_pressed()
	_check(run_state.class_id == "mage", "RunState.class_id updated to mage")
	_check(run_state.max_slots == 4, "mage base_slots correct (got %d)" % run_state.max_slots)
	_check(run_state.stats.arcana == 9, "mage allocated ARC carried into StatBlock")

	if _fails == 0:
		print("CREATION SMOKE PASS")
	else:
		printerr("CREATION SMOKE FAIL (%d)" % _fails)
	quit(1 if _fails > 0 else 0)
