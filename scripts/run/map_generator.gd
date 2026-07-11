extends RefCounted
class_name MapGenerator

const MAX_ATTEMPTS := 50

const TYPE_WEIGHTS := {
	"combat": 40,
	"event": 20,
	"elite": 15,
	"rest": 15,
	"treasure": 7,
	"shop": 3,
}

static func generate(dice: Dice, floor_num: int) -> Dictionary:
	var mins := {
		"combat": 8,
		"elite": 2,
		"rest": 3,
		"event": 4,
		"treasure": 2,
		"shop": 2,
	}

	var num_layers := 15
	var min_per_layer := 2
	var max_per_layer := 3

	var attempt := 0
	while attempt < MAX_ATTEMPTS:
		attempt += 1
		var layers = _try_build(dice, num_layers, min_per_layer, max_per_layer, mins)
		if layers != null:
			return {"layers": layers, "relaxed": false}

	push_warning("MapGenerator: exhausted %d attempts, relaxing minimums by 1" % MAX_ATTEMPTS)
	var relaxed_mins := {}
	for k in mins:
		relaxed_mins[k] = max(0, mins[k] - 1)

	attempt = 0
	while attempt < MAX_ATTEMPTS:
		attempt += 1
		var layers = _try_build(dice, num_layers, min_per_layer, max_per_layer, relaxed_mins)
		if layers != null:
			return {"layers": layers, "relaxed": true}

	# Last resort: return whatever the final attempt produced even if validation
	# technically failed (should not happen in practice).
	push_warning("MapGenerator: falling back to unvalidated map after exhausting all attempts")
	return {"layers": _try_build(dice, num_layers, min_per_layer, max_per_layer, relaxed_mins, false), "relaxed": true}

static func _try_build(dice: Dice, num_layers: int, min_per_layer: int, max_per_layer: int,
		mins: Dictionary, validate: bool = true):
	var next_id := 0
	var layers: Array = []

	# Build node shells (id, layer, index) for each content layer, then boss layer.
	for li in range(num_layers):
		var count := dice.range_int(min_per_layer, max_per_layer)
		var layer: Array = []
		for idx in range(count):
			layer.append({"id": next_id, "type": "", "layer": li, "index": idx, "next": []})
			next_id += 1
		layers.append(layer)

	# Boss layer
	var boss_layer: Array = [{"id": next_id, "type": "boss", "layer": num_layers, "index": 0, "next": []}]
	next_id += 1
	layers.append(boss_layer)

	# Connect each layer to the next with non-crossing windows, 1-3 outgoing each.
	for li in range(layers.size() - 1):
		_connect_layers(dice, layers[li], layers[li + 1])

	# Assign types.
	_assign_types(dice, layers, mins)

	if not validate:
		return layers

	if _validate(layers, mins):
		return layers
	return null

static func _connect_layers(dice: Dice, from_layer: Array, to_layer: Array) -> void:
	var from_count := from_layer.size()
	var to_count := to_layer.size()

	# Assign each "from" node a contiguous window of "to" indices, monotonic
	# non-inverting, guaranteeing no crossings and every "to" node reachable.
	# First ensure every to-node has at least one incoming connection by
	# distributing to-nodes across from-nodes in order.
	var base_targets: Array = []
	for i in range(from_count):
		base_targets.append([])

	# Distribute to_layer indices across from_layer nodes in sorted, monotonic order.
	for ti in range(to_count):
		var fi := int(float(ti) * from_count / to_count)
		fi = clamp(fi, 0, from_count - 1)
		base_targets[fi].append(ti)

	# Ensure every from-node has at least one target (adjacent-below only).
	for fi in range(from_count):
		if base_targets[fi].is_empty():
			# borrow the nearest neighbor's closest target index, keep monotonic order
			var nearest_idx: int = clamp(fi, 0, to_count - 1)
			base_targets[fi].append(nearest_idx)

	# Sort targets list per node and possibly extend (1-3 outgoing) using
	# adjacent indices while preserving monotonic non-crossing order.
	var prev_max := -1
	for fi in range(from_count):
		var targets: Array = base_targets[fi]
		targets.sort()
		# Extend up to 3 total by adding neighboring indices >= current max,
		# without exceeding what the next from-node "needs" (soft, best effort).
		var min_start = max(targets[0] if targets.size() > 0 else 0, prev_max)
		if targets.is_empty():
			targets.append(min_start)
		while targets.size() < min(3, to_count) and dice.range_int(0, 1) == 1:
			var last = targets[targets.size() - 1]
			var candidate = last + 1
			if candidate < to_count:
				targets.append(candidate)
			else:
				break
		targets.sort()
		# guarantee monotonic non-crossing: first target index >= prev_max
		if targets[0] < prev_max:
			targets[0] = prev_max
			targets.sort()
		prev_max = max(prev_max, targets[targets.size() - 1])

		var from_node = from_layer[fi]
		for ti in targets:
			from_node["next"].append(to_layer[ti]["id"])

static func _assign_types(dice: Dice, layers: Array, mins: Dictionary) -> void:
	var num_content_layers := layers.size() - 1  # exclude boss layer

	# Determine eligible slots per type based on placement rules.
	var slots: Array = []  # each: {layer_index, node_ref}
	for li in range(num_content_layers):
		for node in layers[li]:
			slots.append(node)

	# Reset types
	for n in slots:
		n["type"] = ""

	# Layer 0: combat/event only.
	for n in layers[0]:
		n["type"] = dice.pick(["combat", "event"])

	# Build eligibility helper.
	var eligible_slots := slots.filter(func(n): return n["type"] == "")

	# Place minimums first, into eligible & currently-unassigned slots, shuffled.
	var min_order := ["rest", "shop", "elite", "treasure", "event", "combat"]
	for type_name in min_order:
		var needed: int = mins[type_name]
		var candidates = eligible_slots.filter(func(n): return _is_eligible(n, type_name, layers))
		_shuffle(dice, candidates)
		var placed := 0
		for n in candidates:
			if placed >= needed:
				break
			if n["type"] != "":
				continue
			if type_name == "rest" and _layer_has_type(layers[n["layer"]], "rest"):
				continue
			if type_name == "shop" and _layer_has_type(layers[n["layer"]], "shop"):
				continue
			n["type"] = type_name
			placed += 1
		eligible_slots = slots.filter(func(n): return n["type"] == "")

	# Fill remainder with weighted random picks respecting bans.
	for n in eligible_slots:
		var choice = _weighted_pick(dice, n, layers)
		n["type"] = choice

	layers[layers.size() - 1][0]["type"] = "boss"

static func _is_eligible(node: Dictionary, type_name: String, layers: Array) -> bool:
	var li: int = node["layer"]
	if li == 0:
		return type_name == "combat" or type_name == "event"
	if type_name == "rest" and li < 3:
		return false
	if type_name == "shop" and li < 3:
		return false
	if type_name == "elite" and li < 2:
		return false
	return true

static func _layer_has_type(layer: Array, type_name: String) -> bool:
	for n in layer:
		if n["type"] == type_name:
			return true
	return false

static func _weighted_pick(dice: Dice, node: Dictionary, layers: Array) -> String:
	var pool: Array = []
	for type_name in TYPE_WEIGHTS:
		if not _is_eligible(node, type_name, layers):
			continue
		if type_name == "rest" and _layer_has_type(layers[node["layer"]], "rest"):
			continue
		if type_name == "shop" and _layer_has_type(layers[node["layer"]], "shop"):
			continue
		var weight: int = TYPE_WEIGHTS[type_name]
		for i in range(weight):
			pool.append(type_name)
	if pool.is_empty():
		return "combat"
	return dice.pick(pool)

static func _shuffle(dice: Dice, arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := dice.range_int(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp

static func _validate(layers: Array, mins: Dictionary) -> bool:
	var num_layers := layers.size()

	# layer 0 combat/event only
	for n in layers[0]:
		if n["type"] != "combat" and n["type"] != "event":
			return false

	# bans
	for li in range(0, 3):
		for n in layers[li]:
			if n["type"] == "rest" or n["type"] == "shop":
				return false
	for li in range(0, 2):
		for n in layers[li]:
			if n["type"] == "elite":
				return false

	# max one rest / shop per layer
	for layer in layers:
		var rest_count := 0
		var shop_count := 0
		for n in layer:
			if n["type"] == "rest":
				rest_count += 1
			if n["type"] == "shop":
				shop_count += 1
		if rest_count > 1 or shop_count > 1:
			return false

	# final layer sole boss
	var final_layer = layers[num_layers - 1]
	if final_layer.size() != 1 or final_layer[0]["type"] != "boss":
		return false

	# outgoing counts + adjacency
	for li in range(num_layers):
		var layer = layers[li]
		for n in layer:
			if li == num_layers - 1:
				if n["next"].size() != 0:
					return false
			else:
				if n["next"].size() < 1 or n["next"].size() > 3:
					return false
				var below_ids := {}
				for bn in layers[li + 1]:
					below_ids[bn["id"]] = bn["index"]
				for tid in n["next"]:
					if not below_ids.has(tid):
						return false

	# no crossings
	for li in range(num_layers - 1):
		var layer = layers[li]
		var sorted_nodes = layer.duplicate()
		sorted_nodes.sort_custom(func(a, b): return a["index"] < b["index"])
		var below_index_by_id := {}
		for bn in layers[li + 1]:
			below_index_by_id[bn["id"]] = bn["index"]
		var prev_max := -1
		for n in sorted_nodes:
			var target_indices: Array = []
			for tid in n["next"]:
				target_indices.append(below_index_by_id[tid])
			target_indices.sort()
			if target_indices.size() > 0:
				if target_indices[0] < prev_max:
					return false
				prev_max = max(prev_max, target_indices[target_indices.size() - 1])

	# reachability from layer 0
	var all_nodes: Array = []
	for layer in layers:
		for n in layer:
			all_nodes.append(n)
	var by_id := {}
	for n in all_nodes:
		by_id[n["id"]] = n

	var reachable := {}
	var queue: Array = []
	for n in layers[0]:
		reachable[n["id"]] = true
		queue.append(n["id"])
	while queue.size() > 0:
		var cur_id = queue.pop_front()
		var cur = by_id[cur_id]
		for nxt in cur["next"]:
			if not reachable.has(nxt):
				reachable[nxt] = true
				queue.append(nxt)
	for n in all_nodes:
		if not reachable.has(n["id"]):
			return false

	# every node reaches boss
	var reverse_edges := {}
	for n in all_nodes:
		for nxt in n["next"]:
			if not reverse_edges.has(nxt):
				reverse_edges[nxt] = []
			reverse_edges[nxt].append(n["id"])
	var boss_id = final_layer[0]["id"]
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
	for n in all_nodes:
		if not reaches_boss.has(n["id"]):
			return false

	# at least 2 distinct paths from start to boss (GDD §10): require layer 0 to
	# have >=2 nodes and no single-edge bottleneck between any two adjacent
	# layers. This guarantees >=2 edge-distinct start->boss routes in the DAG.
	if layers[0].size() < 2:
		return false
	for li in range(num_layers - 1):
		var edge_count := 0
		for n in layers[li]:
			edge_count += n["next"].size()
		if edge_count < 2:
			return false

	# minimums
	var counts := {"combat": 0, "elite": 0, "rest": 0, "event": 0, "treasure": 0, "shop": 0, "boss": 0}
	for n in all_nodes:
		counts[n["type"]] += 1
	for type_name in mins:
		if counts[type_name] < mins[type_name]:
			return false

	return true
