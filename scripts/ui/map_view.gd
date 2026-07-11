extends Control
## Map scene (Task 16) — a thin view over RunState.map. Renders the node DAG
## produced by MapGenerator as a scrollable vertical layout, layer 0 at top,
## boss at bottom. Connection lines are drawn behind the node buttons via a
## custom Control's _draw(). All run-affecting logic (encounter building,
## node resolution) delegates to EncounterBuilder / RunState — this script
## only wires clicks to state changes and rebuilds the view.

const COMBAT_SCENE := "res://scenes/combat.tscn"
const REST_SCENE := "res://scenes/rest.tscn"
const SHOP_SCENE := "res://scenes/shop.tscn"
const TREASURE_SCENE := "res://scenes/treasure.tscn"
const EVENT_SCENE := "res://scenes/event.tscn"

const NODE_CLEAR_XP := 15

const TYPE_ICONS := {
	"combat": "⚔",       # crossed swords
	"elite": "☠",        # skull and crossbones
	"rest": "\U0001F525",     # fire
	"event": "?",
	"shop": "\U0001F6D2",     # shopping cart
	"treasure": "\U0001F4B0", # money bag
	"boss": "\U0001F451",     # crown
}

const TYPE_TINTS := {
	"combat": Color(0.45, 0.25, 0.22),
	"elite": Color(0.35, 0.12, 0.12),
	"rest": Color(0.20, 0.38, 0.20),
	"event": Color(0.25, 0.25, 0.42),
	"shop": Color(0.42, 0.36, 0.14),
	"treasure": Color(0.55, 0.46, 0.10),
	"boss": Color(0.55, 0.08, 0.08),
}

const LAYER_HEIGHT := 110
const TOP_MARGIN := 60
const BOTTOM_MARGIN := 60
const NODE_WIDTH := 90
const NODE_HEIGHT := 60
const COLUMN_WIDTH := 140

var _line_layer: Control
var _node_layer: Control
var _sidebar: VBoxContainer
var _node_buttons := {}  # node id -> Button
var _node_positions := {}  # node id -> Vector2 (centre)


func _ready() -> void:
	theme = UITheme.build()
	_debug_boot_if_needed()
	_build_ui()
	_refresh()


# --- Boot ---------------------------------------------------------------

func _debug_boot_if_needed() -> void:
	if not RunState.map.is_empty():
		return
	# Running the scene directly (F6/CLI) or map somehow empty: start a
	# default Warrior run with a legally-spent stat budget so the scene has
	# something to render.
	var sb := StatBlock.new()
	sb.strength = 8
	sb.dexterity = 8
	sb.endurance = 7
	sb.arcana = 1
	sb.resolve = 1
	RunState.start_run("warrior", sb)


# --- UI construction ------------------------------------------------------

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = UITheme.COLOR_BACKGROUND
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root := HBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 12
	root.offset_top = 12
	root.offset_right = -12
	root.offset_bottom = -12
	root.add_theme_constant_override("separation", 12)
	add_child(root)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)

	var map_root := Control.new()
	map_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(map_root)
	_map_root = map_root

	_line_layer = Control.new()
	_line_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_line_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line_layer.draw.connect(_draw_lines)
	map_root.add_child(_line_layer)

	_node_layer = Control.new()
	_node_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_node_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	map_root.add_child(_node_layer)

	var sidebar_panel := PanelContainer.new()
	sidebar_panel.custom_minimum_size = Vector2(240, 0)
	root.add_child(sidebar_panel)

	_sidebar = VBoxContainer.new()
	_sidebar.add_theme_constant_override("separation", 6)
	sidebar_panel.add_child(_sidebar)


var _map_root: Control


# --- Layout -----------------------------------------------------------------

func _layers() -> Array:
	if RunState.map.is_empty() or not RunState.map.has("layers"):
		return []
	return RunState.map["layers"]


func _layout_nodes() -> void:
	_node_positions.clear()
	var layers := _layers()
	var max_count := 1
	for layer in layers:
		max_count = max(max_count, layer.size())
	var total_width: float = max(max_count * COLUMN_WIDTH, 400)
	var total_height: float = TOP_MARGIN + BOTTOM_MARGIN + LAYER_HEIGHT * max(layers.size() - 1, 0)
	if _map_root != null:
		_map_root.custom_minimum_size = Vector2(total_width, total_height)

	for li in range(layers.size()):
		var layer: Array = layers[li]
		var count: int = layer.size()
		var y: float = TOP_MARGIN + li * LAYER_HEIGHT
		for idx in range(count):
			var node: Dictionary = layer[idx]
			# Centre nodes within the row, spaced by COLUMN_WIDTH.
			var row_width: float = count * COLUMN_WIDTH
			var x: float = (total_width - row_width) / 2.0 + idx * COLUMN_WIDTH + COLUMN_WIDTH / 2.0
			_node_positions[node["id"]] = Vector2(x, y)


# --- Refresh ------------------------------------------------------------

func _refresh() -> void:
	_layout_nodes()
	_rebuild_nodes()
	_rebuild_sidebar()
	if _line_layer != null:
		_line_layer.queue_redraw()


func _rebuild_nodes() -> void:
	for child in _node_layer.get_children():
		child.queue_free()
	_node_buttons.clear()

	var available_ids := {}
	for n in RunState.available_nodes():
		available_ids[n["id"]] = true

	for layer in _layers():
		for node in layer:
			var btn := _make_node_button(node, available_ids)
			_node_layer.add_child(btn)
			_node_buttons[node["id"]] = btn


func _make_node_button(node: Dictionary, available_ids: Dictionary) -> Button:
	var btn := Button.new()
	var node_type: String = node["type"]
	btn.text = TYPE_ICONS.get(node_type, "?")
	btn.custom_minimum_size = Vector2(NODE_WIDTH, NODE_HEIGHT)
	var pos: Vector2 = _node_positions.get(node["id"], Vector2.ZERO)
	btn.position = pos - Vector2(NODE_WIDTH, NODE_HEIGHT) / 2.0
	btn.size = Vector2(NODE_WIDTH, NODE_HEIGHT)
	btn.tooltip_text = node_type.capitalize()

	var is_current: bool = node["id"] == RunState.current_node_id
	var is_visited: bool = RunState.visited_node_ids.has(node["id"])
	var is_available: bool = available_ids.has(node["id"])

	var tint: Color = TYPE_TINTS.get(node_type, Color(0.3, 0.3, 0.3))
	btn.add_theme_color_override("font_color", Color.WHITE)
	var sb := StyleBoxFlat.new()
	sb.bg_color = tint
	sb.set_corner_radius_all(6)
	sb.set_border_width_all(2)

	if is_current:
		sb.border_color = Color(1.0, 0.9, 0.3)
		sb.set_border_width_all(3)
	elif is_available:
		sb.border_color = Color.WHITE
	else:
		sb.border_color = Color(0, 0, 0, 0.4)

	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	var disabled_sb := sb.duplicate()
	btn.add_theme_stylebox_override("disabled", disabled_sb)

	if is_visited and not is_current:
		btn.modulate = Color(1, 1, 1, 0.45)
	elif not is_available and not is_current:
		btn.modulate = Color(1, 1, 1, 0.55)

	btn.disabled = not is_available
	if is_available:
		btn.pressed.connect(_on_node_pressed.bind(node))

	return btn


func _draw_lines() -> void:
	for layer in _layers():
		for node in layer:
			var from_pos: Vector2 = _node_positions.get(node["id"], Vector2.ZERO)
			var reachable_from_current: bool = node["id"] == RunState.current_node_id
			for next_id in node["next"]:
				var to_pos: Vector2 = _node_positions.get(next_id, Vector2.ZERO)
				var colour := Color(0.55, 0.53, 0.5) if reachable_from_current else Color(0.32, 0.30, 0.30)
				_line_layer.draw_line(from_pos, to_pos, colour, 2.0 if reachable_from_current else 1.0)


# --- Clicking a node --------------------------------------------------------

func _on_node_pressed(node: Dictionary) -> void:
	RunState.current_node_id = node["id"]
	if not RunState.visited_node_ids.has(node["id"]):
		RunState.visited_node_ids.append(node["id"])

	var node_type: String = node["type"]
	match node_type:
		"combat", "elite", "boss":
			var layer_number: int = node["layer"] + 1  # RunState.map layers are 0-indexed.
			RunState.pending_encounter = EncounterBuilder.build(RunState.dice, node_type, layer_number)
			RunState.pending_node_type = node_type
			RunState.goto_scene(COMBAT_SCENE)
		"rest":
			_resolve_non_combat_node(node_type, REST_SCENE)
		"shop":
			_resolve_non_combat_node(node_type, SHOP_SCENE)
		"treasure":
			_resolve_non_combat_node(node_type, TREASURE_SCENE)
		"event":
			_resolve_non_combat_node(node_type, EVENT_SCENE)
		_:
			push_warning("MapView: unknown node type '%s'" % node_type)
			_refresh()


## rest/shop/treasure/event scenes don't exist yet (later tasks). Until then,
## warn and mark the node cleared so the run can keep moving — no gold/XP is
## granted here since node-clear rewards for these types are Task 18 scope.
## TODO(Task 18): replace this fallback with real rest/shop/treasure/event
## scenes and their proper reward hooks.
func _resolve_non_combat_node(node_type: String, scene_path: String) -> void:
	if FileAccess.file_exists(scene_path):
		RunState.goto_scene(scene_path)
		return
	push_warning("MapView: %s scene not built yet — auto-clearing node." % node_type)
	_refresh()


# --- Sidebar -----------------------------------------------------------------

func _rebuild_sidebar() -> void:
	for child in _sidebar.get_children():
		child.queue_free()

	var class_data: ClassData = ContentDB.get_class_data(RunState.class_id)
	var class_name_text: String = class_data.display_name if class_data != null else RunState.class_id

	_sidebar_label("%s" % (RunState.character_name if RunState.character_name != "" else "Adventurer"))
	_sidebar_label(class_name_text, UITheme.COLOR_TEXT_DIM)
	_sidebar_separator()

	_sidebar_label("HP: %d / %d" % [RunState.hp, RunState.max_hp])
	var hp_bar := _make_bar(RunState.max_hp, RunState.hp)
	_sidebar.add_child(hp_bar)

	if RunState.resolve != null:
		_sidebar_label("Resolve: %d / %d (%s)" % [RunState.resolve.value, RunState.resolve.max_value, RunState.resolve.state().capitalize()])
		var resolve_bar := _make_bar(RunState.resolve.max_value, RunState.resolve.value)
		UITheme.style_resolve_bar(resolve_bar)
		_sidebar.add_child(resolve_bar)

	_sidebar_separator()
	_sidebar_label("Gold: %d" % RunState.gold)

	var xp_needed: int = RunState.xp_needed(RunState.level)
	_sidebar_label("Level %d" % RunState.level)
	_sidebar_label("XP: %d / %d" % [RunState.xp, xp_needed], UITheme.COLOR_TEXT_DIM)
	var xp_bar := _make_bar(max(xp_needed, 1), RunState.xp)
	_sidebar.add_child(xp_bar)

	_sidebar_separator()
	_sidebar_label("Consumables: %d" % RunState.consumables.size())

	_sidebar_separator()
	_sidebar_label("Seed: %d" % RunState.seed, UITheme.COLOR_TEXT_DIM)


func _sidebar_label(text: String, colour: Color = UITheme.COLOR_TEXT) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", colour)
	_sidebar.add_child(l)


func _sidebar_separator() -> void:
	_sidebar.add_child(HSeparator.new())


func _make_bar(max_value: int, value: int) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 16)
	bar.show_percentage = false
	bar.max_value = max(max_value, 1)
	bar.value = value
	return bar
