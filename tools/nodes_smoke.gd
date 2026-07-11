extends SceneTree
## Headless smoke test for the rest/shop/treasure/event scenes (Task 17).
## Run: godot --headless -s res://tools/nodes_smoke.gd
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


func _new_run(run_state: Node, seed_value: int, class_id: String = "warrior") -> void:
	var sb := StatBlock.new()
	sb.strength = 6
	sb.dexterity = 6
	sb.endurance = 6
	sb.arcana = 6
	sb.resolve = 6
	run_state.start_run(class_id, sb, seed_value)


func _run_smoke() -> void:
	var run_state: Node = root.get_node("RunState")

	_test_rest(run_state)
	_test_rest_priest(run_state)
	_test_shop(run_state)
	_test_treasure(run_state)
	_test_event(run_state)

	if _fails == 0:
		print("NODES SMOKE PASS")
	else:
		printerr("NODES SMOKE FAIL (%d)" % _fails)
	quit(1 if _fails > 0 else 0)


# --- Rest ---------------------------------------------------------------

func _test_rest(run_state: Node) -> void:
	print("Nodes smoke: rest (HP choice)")
	_new_run(run_state, 1, "warrior")
	run_state.hp = 1
	run_state.spell_slots = 0
	var scene: Control = load("res://scenes/rest.tscn").instantiate()
	root.add_child(scene)
	scene._choose_hp()
	var expected := int(run_state.max_hp * 50 / 100.0)
	_check(run_state.hp == 1 + expected, "HP restored by 50%% (got %d, want %d)" % [run_state.hp, 1 + expected])
	_check(run_state.spell_slots == run_state.max_slots, "spell slots refilled")
	scene.free()

	print("Nodes smoke: rest (Resolve choice)")
	_new_run(run_state, 2, "warrior")
	run_state.resolve.value = 0
	run_state.spell_slots = 0
	scene = load("res://scenes/rest.tscn").instantiate()
	root.add_child(scene)
	scene._choose_resolve()
	var expected_resolve := int(run_state.resolve.max_value * 50 / 100.0)
	_check(run_state.resolve.value == expected_resolve, "Resolve restored by 50%% (got %d, want %d)" % [run_state.resolve.value, expected_resolve])
	_check(run_state.spell_slots == run_state.max_slots, "spell slots refilled")
	scene.free()


func _test_rest_priest(run_state: Node) -> void:
	print("Nodes smoke: rest (Priest/Shepherd bonus)")
	_new_run(run_state, 3, "priest")
	run_state.hp = 1
	var scene: Control = load("res://scenes/rest.tscn").instantiate()
	root.add_child(scene)
	scene._choose_hp()
	var expected := int(run_state.max_hp * 60 / 100.0)
	_check(run_state.hp == 1 + expected, "Priest gets 60%% HP restore (got %d, want %d)" % [run_state.hp, 1 + expected])
	scene.free()


# --- Shop -----------------------------------------------------------------

func _test_shop(run_state: Node) -> void:
	print("Nodes smoke: shop")
	_new_run(run_state, 4, "warrior")
	run_state.gold = 30
	var scene: Control = load("res://scenes/shop.tscn").instantiate()
	root.add_child(scene)
	_check(scene._stock.size() > 0, "stock rolled")

	# Sufficient gold: purchase should succeed and grant the item.
	var idx := 0
	var item: Dictionary = scene._stock[idx]
	var gold_before: int = run_state.gold
	scene._on_buy(idx)
	_check(run_state.gold == gold_before - item["price"], "gold decremented by item price")
	match item["kind"]:
		"weapon":
			_check(run_state.weapon_id == item["id"], "weapon auto-equipped")
		"armour":
			_check(run_state.armour_id == item["id"], "armour auto-equipped")
		"consumable":
			_check(run_state.consumables.has(item["id"]), "consumable granted")
	scene.free()

	# Insufficient gold: purchase should be refused.
	_new_run(run_state, 5, "warrior")
	run_state.gold = 0
	scene = load("res://scenes/shop.tscn").instantiate()
	root.add_child(scene)
	var gold_before2: int = run_state.gold
	scene._on_buy(0)
	_check(run_state.gold == gold_before2, "purchase refused when gold insufficient")
	_check(not scene._bought.get(0, false), "item not marked bought when refused")
	var btn: Button = scene._stock_buttons.get(0)
	_check(btn != null and btn.disabled, "buy button disabled when unaffordable")
	scene.free()

	# Stock must never contain duplicate ids of the same kind (sampled
	# without replacement), across many seeds.
	for i in 50:
		_new_run(run_state, 400 + i, "warrior")
		scene = load("res://scenes/shop.tscn").instantiate()
		root.add_child(scene)
		var seen := {}
		var dup_found := false
		for stock_item in scene._stock:
			var key: String = "%s:%s" % [stock_item["kind"], stock_item["id"]]
			if seen.has(key):
				dup_found = true
			seen[key] = true
		_check(not dup_found, "shop stock has no duplicate ids (seed %d)" % (400 + i))
		scene.free()


# --- Treasure ---------------------------------------------------------------

func _test_treasure(run_state: Node) -> void:
	print("Nodes smoke: treasure (loop for both trapped and untrapped)")
	var saw_trapped := false
	var saw_untrapped := false
	var saw_grant := false
	for i in 200:
		if saw_trapped and saw_untrapped and saw_grant:
			break
		_new_run(run_state, 100 + i, "warrior")
		var scene: Control = load("res://scenes/treasure.tscn").instantiate()
		root.add_child(scene)
		var result: Dictionary = scene.roll_treasure()
		if result["trapped"]:
			saw_trapped = true
		else:
			saw_untrapped = true
		if result.get("kind", "") != "":
			saw_grant = true
		_check(result["gold"] >= 5 and result["gold"] <= 12, "treasure gold in range 5-12 (got %d)" % result["gold"])
		scene.free()
	_check(saw_trapped, "treasure produced a trapped outcome across seeds")
	_check(saw_untrapped, "treasure produced an untrapped outcome across seeds")
	_check(saw_grant, "treasure grants a reward")

	print("Nodes smoke: treasure trap can't reduce HP below 1")
	var saw_trap_at_low_hp := false
	for i in 200:
		if saw_trap_at_low_hp:
			break
		_new_run(run_state, 300 + i, "warrior")
		run_state.hp = 1
		var scene: Control = load("res://scenes/treasure.tscn").instantiate()
		root.add_child(scene)
		var result: Dictionary = scene.roll_treasure()
		if result["trapped"]:
			saw_trap_at_low_hp = true
			_check(run_state.hp >= 1, "trapped treasure never drops HP below 1 (got %d)" % run_state.hp)
		scene.free()
	_check(saw_trap_at_low_hp, "drove a trapped outcome starting from 1 HP")


# --- Event ------------------------------------------------------------------

func _test_event(run_state: Node) -> void:
	print("Nodes smoke: event outcomes (gold, hp, contest)")

	# Gold outcome: Gambling Ghost bet.
	_new_run(run_state, 6, "warrior")
	run_state.gold = 50
	var scene: Control = load("res://scenes/event.tscn").instantiate()
	root.add_child(scene)
	scene._event = EventsDB.EVENTS[3]  # gambling_ghost
	var gold_before: int = run_state.gold
	var line: String = scene._apply_outcome({"gold": -10})
	_check(run_state.gold == gold_before - 10, "gold outcome applies (-10)")
	_check(line.find("-10 gold") != -1, "gold outcome describes itself")
	scene.free()

	# HP outcome: Ancient Altar sacrifice, with min-1 clamp check.
	_new_run(run_state, 7, "warrior")
	run_state.hp = 3
	scene = load("res://scenes/event.tscn").instantiate()
	root.add_child(scene)
	scene._apply_outcome({"hp": -5})
	_check(run_state.hp == 1, "hp outcome clamps to minimum 1 (never kills)")
	scene.free()

	_new_run(run_state, 8, "warrior")
	run_state.hp = 5
	run_state.max_hp = 20
	scene = load("res://scenes/event.tscn").instantiate()
	root.add_child(scene)
	scene._apply_outcome({"hp": -2})
	_check(run_state.hp == 3, "hp outcome applies normally when not clamped")
	scene.free()

	# Contest outcome: force success and failure paths deterministically by
	# checking both are reachable for the Strange Inscription event across seeds.
	var saw_success := false
	var saw_failure := false
	for i in 100:
		if saw_success and saw_failure:
			break
		_new_run(run_state, 200 + i, "warrior")
		scene = load("res://scenes/event.tscn").instantiate()
		root.add_child(scene)
		var xp_before: int = run_state.xp
		var resolve_before: int = run_state.resolve.value
		scene._apply_outcome({"contest": {"stat": "arc", "dc": 12, "success": {"xp": 20}, "failure": {"resolve": -5}}})
		if run_state.xp > xp_before:
			saw_success = true
		if run_state.resolve.value < resolve_before:
			saw_failure = true
		scene.free()
	_check(saw_success, "contest outcome can succeed (grants xp)")
	_check(saw_failure, "contest outcome can fail (drains resolve)")
