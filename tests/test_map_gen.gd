extends TestBase

const NUM_LAYERS := 16
const MIN_COMBAT := 8
const MIN_ELITE := 2
const MIN_REST := 3
const MIN_EVENT := 4
const MIN_TREASURE := 2
const MIN_SHOP := 2

func _all_nodes(layers: Array) -> Array:
	var out: Array = []
	for layer in layers:
		for n in layer:
			out.append(n)
	return out

func _node_by_id(layers: Array, id: int) -> Dictionary:
	for n in _all_nodes(layers):
		if n.id == id:
			return n
	return {}

func _check_map(layers: Array, seed_value: int) -> void:
	assert_eq(layers.size(), NUM_LAYERS, "seed %d: layer count" % seed_value)

	# Layer 1 (index 0) combat/event only
	for n in layers[0]:
		assert_true(n.type == "combat" or n.type == "event",
			"seed %d: layer 0 node type %s" % [seed_value, n.type])

	# Rest/shop banned in layers 1-3 (indices 0-2), elite banned layers 1-2 (indices 0-1)
	for i in range(0, 3):
		for n in layers[i]:
			assert_true(n.type != "rest" and n.type != "shop",
				"seed %d: rest/shop banned layer idx %d" % [seed_value, i])
	for i in range(0, 2):
		for n in layers[i]:
			assert_true(n.type != "elite",
				"seed %d: elite banned layer idx %d" % [seed_value, i])

	# max one rest / one shop per layer
	for layer in layers:
		var rest_count := 0
		var shop_count := 0
		for n in layer:
			if n.type == "rest":
				rest_count += 1
			if n.type == "shop":
				shop_count += 1
		assert_true(rest_count <= 1, "seed %d: at most one rest per layer" % seed_value)
		assert_true(shop_count <= 1, "seed %d: at most one shop per layer" % seed_value)

	# final layer sole boss node
	var final_layer = layers[NUM_LAYERS - 1]
	assert_eq(final_layer.size(), 1, "seed %d: final layer size" % seed_value)
	assert_eq(final_layer[0].type, "boss", "seed %d: final layer node is boss" % seed_value)

	# every non-boss node has 1-3 outgoing connections; boss has none
	for li in range(layers.size()):
		var layer = layers[li]
		for n in layer:
			if li == NUM_LAYERS - 1:
				assert_eq(n.next.size(), 0, "seed %d: boss no outgoing" % seed_value)
			else:
				assert_true(n.next.size() >= 1 and n.next.size() <= 3,
					"seed %d: node %d outgoing count %d" % [seed_value, n.id, n.next.size()])
				# connections point only to adjacent layer below
				var below = layers[li + 1]
				var below_ids := {}
				for bn in below:
					below_ids[bn.id] = bn.index
				for target_id in n.next:
					assert_true(below_ids.has(target_id),
						"seed %d: node %d connects to non-adjacent layer" % [seed_value, n.id])

	# no crossings: for each layer, sort nodes by index, connections' target indices
	# must be non-decreasing as source index increases (monotonic, non-inverting windows)
	for li in range(NUM_LAYERS - 1):
		var layer = layers[li]
		var sorted_nodes = layer.duplicate()
		sorted_nodes.sort_custom(func(a, b): return a.index < b.index)
		var below = layers[li + 1]
		var below_index_by_id := {}
		for bn in below:
			below_index_by_id[bn.id] = bn.index
		var prev_max := -1
		for n in sorted_nodes:
			var target_indices: Array = []
			for tid in n.next:
				target_indices.append(below_index_by_id[tid])
			target_indices.sort()
			if target_indices.size() > 0:
				assert_true(target_indices[0] >= prev_max,
					"seed %d: crossing detected at layer idx %d" % [seed_value, li])
				prev_max = max(prev_max, target_indices[target_indices.size() - 1])

	# reachability from layer 0 (BFS forward)
	var all_ids := {}
	for n in _all_nodes(layers):
		all_ids[n.id] = n
	var reachable := {}
	var queue: Array = []
	for n in layers[0]:
		reachable[n.id] = true
		queue.append(n.id)
	while queue.size() > 0:
		var cur_id = queue.pop_front()
		var cur = all_ids[cur_id]
		for nxt in cur.next:
			if not reachable.has(nxt):
				reachable[nxt] = true
				queue.append(nxt)
	for n in _all_nodes(layers):
		assert_true(reachable.has(n.id), "seed %d: node %d reachable from start" % [seed_value, n.id])

	# every node reaches boss (reverse BFS from boss over reverse edges)
	var reverse_edges := {}
	for n in _all_nodes(layers):
		for nxt in n.next:
			if not reverse_edges.has(nxt):
				reverse_edges[nxt] = []
			reverse_edges[nxt].append(n.id)
	var boss_id = final_layer[0].id
	var reaches_boss := {}
	reaches_boss[boss_id] = true
	var rqueue: Array = [boss_id]
	while rqueue.size() > 0:
		var cur_id2 = rqueue.pop_front()
		if reverse_edges.has(cur_id2):
			for pred in reverse_edges[cur_id2]:
				if not reaches_boss.has(pred):
					reaches_boss[pred] = true
					rqueue.append(pred)
	for n in _all_nodes(layers):
		assert_true(reaches_boss.has(n.id), "seed %d: node %d reaches boss" % [seed_value, n.id])

	# at least 2 distinct paths from start to boss (GDD §10): layer 0 has >=2
	# nodes and no single-edge bottleneck between any two adjacent layers.
	assert_true(layers[0].size() >= 2, "seed %d: layer 0 has >=2 nodes for two-path guarantee" % seed_value)
	for li in range(NUM_LAYERS - 1):
		var edge_count := 0
		for n in layers[li]:
			edge_count += n.next.size()
		assert_true(edge_count >= 2, "seed %d: no single-edge bottleneck between layer idx %d and %d" % [seed_value, li, li + 1])

	# minimum counts (full minimums; seeds 0-29 must not need the relax fallback)
	var counts := {"combat": 0, "elite": 0, "rest": 0, "event": 0, "treasure": 0, "shop": 0, "boss": 0}
	for n in _all_nodes(layers):
		counts[n.type] += 1
	assert_true(counts["combat"] >= MIN_COMBAT, "seed %d: combat min" % seed_value)
	assert_true(counts["elite"] >= MIN_ELITE, "seed %d: elite min" % seed_value)
	assert_true(counts["rest"] >= MIN_REST, "seed %d: rest min" % seed_value)
	assert_true(counts["event"] >= MIN_EVENT, "seed %d: event min" % seed_value)
	assert_true(counts["treasure"] >= MIN_TREASURE, "seed %d: treasure min" % seed_value)
	assert_true(counts["shop"] >= MIN_SHOP, "seed %d: shop min" % seed_value)

func test_generated_maps_seeds_0_to_29():
	for seed_value in range(0, 30):
		var dice := Dice.new(seed_value)
		var result: Dictionary = MapGenerator.generate(dice, 1)
		assert_true(result.has("layers"), "seed %d: result has layers" % seed_value)
		assert_true(result.has("relaxed"), "seed %d: result has relaxed key" % seed_value)
		assert_true(not result["relaxed"], "seed %d: expected no relaxation" % seed_value)
		_check_map(result["layers"], seed_value)
