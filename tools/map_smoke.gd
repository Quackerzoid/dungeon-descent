extends SceneTree
## Headless UI smoke test for the map view (Task 16).
## Run: godot --headless -s res://tools/map_smoke.gd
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

	var sb := StatBlock.new()
	sb.strength = 8
	sb.dexterity = 8
	sb.endurance = 7
	sb.arcana = 1
	sb.resolve = 1
	run_state.start_run("warrior", sb, 12345)

	var scene: Control = load("res://scenes/map_view.tscn").instantiate()
	root.add_child(scene)

	print("UI smoke: map view scene")
	_check(not run_state.map.is_empty(), "map generated on start_run")

	var layer0: Array = run_state.map["layers"][0]
	_check(layer0.size() >= 2, "layer 0 has >= 2 nodes")

	# All layer-0 nodes should be enabled (available), everything else disabled.
	var all_layer0_enabled := true
	for node in layer0:
		var btn: Button = scene._node_buttons.get(node["id"])
		if btn == null or btn.disabled:
			all_layer0_enabled = false
	_check(all_layer0_enabled, "all layer-0 nodes are enabled buttons")

	var any_other_enabled := false
	for li in range(1, run_state.map["layers"].size()):
		for node in run_state.map["layers"][li]:
			var btn: Button = scene._node_buttons.get(node["id"])
			if btn != null and not btn.disabled:
				any_other_enabled = true
	_check(not any_other_enabled, "no nodes beyond layer 0 are enabled before any move")

	# Find a combat node in layer 0 to click (fall back to first node if none).
	var target_node: Dictionary = {}
	for node in layer0:
		if node["type"] == "combat":
			target_node = node
			break
	if target_node.is_empty():
		target_node = layer0[0]

	scene._on_node_pressed(target_node)

	_check(run_state.current_node_id == target_node["id"], "current_node_id updated after click")
	_check(run_state.visited_node_ids.has(target_node["id"]), "visited_node_ids records the clicked node")

	if target_node["type"] == "combat":
		_check(not run_state.pending_encounter.is_empty(), "pending_encounter populated for combat node")
		var categories := {}
		for enemy_data in run_state.pending_encounter:
			categories[enemy_data.category] = true
		_check(categories.size() <= 1, "pending_encounter is a single category (got %d)" % categories.size())
		_check(run_state.pending_node_type == "combat", "pending_node_type set to combat")

	# Available nodes should now reflect the clicked node's `next` list.
	var expected_next: Array = target_node["next"]
	var available: Array = run_state.available_nodes()
	var available_ids := {}
	for n in available:
		available_ids[n["id"]] = true
	var matches_next := available_ids.size() == expected_next.size()
	for nid in expected_next:
		if not available_ids.has(nid):
			matches_next = false
	_check(matches_next, "available_nodes() matches clicked node's next list")

	if _fails == 0:
		print("MAP SMOKE PASS")
	else:
		printerr("MAP SMOKE FAIL (%d)" % _fails)
	quit(1 if _fails > 0 else 0)
