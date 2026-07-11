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

	# --- Warrior: fixed str 8 + end 7 = 15, three free stats at min 1 = 18,
	# budget 25 -> 7 free points to distribute. ---
	scene._select_class("warrior")
	_check(scene._selected_class_id == "warrior", "warrior selected")
	_check(scene._allocated["str"] == 8, "warrior STR fixed at 8")
	_check(scene._allocated["end"] == 7, "warrior END fixed at 7")
	_check(scene._remaining() == 7, "warrior has 7 free points (got %d)" % scene._remaining())
	_check(scene._begin_btn.disabled, "Begin disabled before spending points")

	# Spend exactly 7 points across dex/arc/res (non-fixed stats).
	for i in 7:
		scene._on_stat_plus("dex")
	_check(scene._allocated["dex"] == 8, "dex raised to 8 (1 + 7)")
	_check(scene._remaining() == 0, "budget fully spent (got %d)" % scene._remaining())
	_check(not scene._begin_btn.disabled, "Begin enabled once budget is exactly spent")

	# Plus buttons should now refuse to go further (budget exhausted).
	scene._on_stat_plus("arc")
	_check(scene._allocated["arc"] == 1, "arc unchanged — no budget left")

	# Fixed stats can't be changed via +/-.
	scene._on_stat_plus("str")
	scene._on_stat_minus("end")
	_check(scene._allocated["str"] == 8, "fixed STR untouched by +")
	_check(scene._allocated["end"] == 7, "fixed END untouched by -")

	# Begin Descent -> RunState.start_run with correct derived stats.
	scene._name_edit.text = "Grondar"
	scene._on_begin_pressed()
	_check(run_state.class_id == "warrior", "RunState.class_id set to warrior")
	_check(run_state.character_name == "Grondar", "RunState.character_name set")
	_check(run_state.max_hp == 10 + 2 * 7, "warrior max HP correct (got %d)" % run_state.max_hp)
	_check(run_state.max_slots == 1, "warrior base_slots correct (got %d)" % run_state.max_slots)
	_check(run_state.stats.strength == 8, "allocated STR carried into StatBlock")
	_check(run_state.stats.dexterity == 8, "allocated DEX carried into StatBlock")

	# --- Mage: fixed arc 9, budget math on a fresh selection. ---
	var scene2: Control = load("res://scenes/character_creation.tscn").instantiate()
	root.add_child(scene2)
	scene2._select_class("mage")
	_check(scene2._allocated["arc"] == 9, "mage ARC fixed at 9")
	# spent = 9 (arc) + 1*4 (other stats) = 13; remaining = 25 - 13 = 12
	_check(scene2._remaining() == 12, "mage has 12 free points (got %d)" % scene2._remaining())
	_check(scene2._begin_btn.disabled, "mage Begin disabled before spending points")
	for i in 9:
		scene2._on_stat_plus("res")
	for i in 3:
		scene2._on_stat_plus("str")
	_check(scene2._remaining() == 0, "mage budget fully spent")
	_check(not scene2._begin_btn.disabled, "mage Begin enabled once budget spent")
	scene2._on_begin_pressed()
	_check(run_state.class_id == "mage", "RunState.class_id updated to mage")
	_check(run_state.max_slots == 4, "mage base_slots correct (got %d)" % run_state.max_slots)

	if _fails == 0:
		print("CREATION SMOKE PASS")
	else:
		printerr("CREATION SMOKE FAIL (%d)" % _fails)
	quit(1 if _fails > 0 else 0)
