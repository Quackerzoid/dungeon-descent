extends Control
## Map scene (Task 16) — a thin view over RunState.map. Renders the node DAG
## produced by MapGenerator as a scrollable vertical layout, layer 0 at top,
## boss at bottom. Connection lines are drawn behind the node buttons via a
## custom Control's _draw(). All run-affecting logic (encounter building,
## node resolution) delegates to EncounterBuilder / RunState — this script
## only wires clicks to state changes and rebuilds the view.
##
## Visuals (Task 27): the sidebar is a bright paper sheet — name banner,
## class sprite in a holder cell, HP/resolve/gold/XP rows with Fantasy Icons
## and paper bars, plus a pocket-inventory button (InventoryPanel overlay).
## Node buttons carry Fantasy Icons per type (IconDB "node_*"); the flat
## tinted boxes + border states are kept for availability readability.

const COMBAT_SCENE := "res://scenes/combat.tscn"
const REST_SCENE := "res://scenes/rest.tscn"
const SHOP_SCENE := "res://scenes/shop.tscn"
const TREASURE_SCENE := "res://scenes/treasure.tscn"
const EVENT_SCENE := "res://scenes/event.tscn"

const Sprites := preload("res://scripts/ui/sprite_db.gd")

## Emoji fallbacks, used only if a node icon texture is missing.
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
var _level_up_layer: Control = null
var _inventory_panel: Control = null


func _ready() -> void:
	theme = UITheme.build()
	_debug_boot_if_needed()
	_build_ui()
	_refresh()
	_advance_level_up_flow()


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
	# Debug-boot flavour so the sidebar/inventory have something to show.
	RunState.gold = 40
	RunState.consumables = ["health_potion", "health_potion", "antidote", "bomb"]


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

	# Sidebar: a bright paper sheet with dark-ink character summary.
	var sidebar_panel := PanelContainer.new()
	sidebar_panel.custom_minimum_size = Vector2(300, 0)
	sidebar_panel.add_theme_stylebox_override("panel", PaperUI.paper_sheet())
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
	# Fantasy-Icons node glyph (falls back to the emoji glyph if unmapped).
	var icon_tex: Texture2D = IconDB.get_icon("node_%s" % node_type, 32)
	if icon_tex != null:
		btn.icon = icon_tex
		btn.expand_icon = false
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		btn.text = TYPE_ICONS.get(node_type, "?")
	btn.custom_minimum_size = Vector2(NODE_WIDTH, NODE_HEIGHT)
	var pos: Vector2 = _node_positions.get(node["id"], Vector2.ZERO)
	btn.position = pos - Vector2(NODE_WIDTH, NODE_HEIGHT) / 2.0
	btn.size = Vector2(NODE_WIDTH, NODE_HEIGHT)
	btn.tooltip_text = node_type.capitalize()

	var is_current: bool = node["id"] == RunState.current_node_id
	var is_visited: bool = RunState.visited_node_ids.has(node["id"])
	var is_available: bool = available_ids.has(node["id"])

	# Flat tinted box (not a paper stylebox) is deliberate — see class docstring: it carries the current/available/locked availability language, not un-migrated legacy.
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


## rest/shop/treasure/event scenes now exist (Task 17) and are navigated to
## directly; their own scripts grant node-clear XP and return here. The
## file_exists guard is kept as a defensive fallback in case a scene file is
## ever missing (e.g. a stripped export), so the run doesn't hard-lock.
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

	# Character name on a ribbon banner (side content margins trimmed so the
	# narrow sidebar keeps a usable text area inside the chevron tails).
	var name_banner := PanelContainer.new()
	var banner_box := UITheme.banner_stylebox()
	banner_box.content_margin_left = 62
	banner_box.content_margin_right = 62
	banner_box.content_margin_top = 24
	banner_box.content_margin_bottom = 36
	name_banner.add_theme_stylebox_override("panel", banner_box)
	_sidebar.add_child(name_banner)
	var name_l := PaperUI.ink_bold_label(
		RunState.character_name if RunState.character_name != "" else "Adventurer", 16)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_banner.add_child(name_l)

	# Class sprite in a holder cell beside the class name.
	var class_row := HBoxContainer.new()
	class_row.add_theme_constant_override("separation", 10)
	_sidebar.add_child(class_row)
	var sprite_cell := PaperUI.holder_panel()
	class_row.add_child(sprite_cell)
	var sprite_tex: Texture2D = Sprites.get_texture(RunState.class_id)
	if sprite_tex != null:
		var sprite := TextureRect.new()
		sprite.texture = sprite_tex
		sprite.custom_minimum_size = Vector2(64, 64)
		sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.flip_h = Sprites.PACK_FACES_LEFT  # face right, into the map
		sprite_cell.add_child(sprite)
	var class_col := VBoxContainer.new()
	class_col.alignment = BoxContainer.ALIGNMENT_CENTER
	class_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	class_row.add_child(class_col)
	class_col.add_child(PaperUI.ink_bold_label(class_name_text, 16))
	class_col.add_child(PaperUI.ink_label("Level %d" % RunState.level, true))

	# HP row: heart icon + ink numbers + paper blood bar.
	_sidebar.add_child(PaperUI.icon_row("hp", "%d / %d" % [RunState.hp, RunState.max_hp], 22, true))
	_sidebar.add_child(_make_bar(RunState.max_hp, RunState.hp))

	# Resolve row: brain icon + ink numbers/state + amber bar.
	if RunState.resolve != null:
		_sidebar.add_child(PaperUI.icon_row("resolve", "%d / %d  (%s)" % [
			RunState.resolve.value, RunState.resolve.max_value,
			RunState.resolve.state().capitalize()], 22, true))
		var resolve_bar := _make_bar(RunState.resolve.max_value, RunState.resolve.value)
		UITheme.style_resolve_bar(resolve_bar)
		_sidebar.add_child(resolve_bar)

	# Gold row: coin icon + ink amount.
	_sidebar.add_child(PaperUI.icon_row("gold", "%d gold" % RunState.gold, 22, true))

	# Level/XP row: star icon + ink progress + paper bar.
	var xp_needed: int = RunState.xp_needed(RunState.level)
	_sidebar.add_child(PaperUI.icon_row("xp", "%d / %d XP" % [RunState.xp, xp_needed], 22, true))
	_sidebar.add_child(_make_bar(max(xp_needed, 1), RunState.xp))

	# Pocket inventory (view-only overlay panel).
	var inv_btn := PaperUI.paper_button(
		"Inventory (%d)" % RunState.consumables.size(), _on_inventory_pressed)
	inv_btn.custom_minimum_size = Vector2(0, 36)
	var inv_icon: Texture2D = IconDB.get_icon("node_shop", 16)
	if inv_icon != null:
		inv_btn.icon = inv_icon
		inv_btn.expand_icon = false
	_sidebar.add_child(inv_btn)

	# Seed in small dim ink at the bottom.
	var seed_l := PaperUI.ink_label("Seed: %d" % RunState.seed, true, 12)
	seed_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sidebar.add_child(seed_l)


func _make_bar(max_value: int, value: int) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 16)
	bar.show_percentage = false
	bar.max_value = max(max_value, 1)
	bar.value = value
	return bar


# --- Pocket inventory (Task 27) ----------------------------------------------

func _on_inventory_pressed() -> void:
	if _inventory_panel != null and is_instance_valid(_inventory_panel):
		_inventory_panel.queue_free()
		_inventory_panel = null
		return
	_inventory_panel = InventoryPanel.new()
	add_child(_inventory_panel)


# --- Level-up modal (Task 18) ------------------------------------------------
# Built as an overlay Control rather than a separate scene (scenes/level_up.tscn),
# matching the trauma-modal pattern already used in combat_screen.gd for this
# codebase. `RunState.pending_level_up` / `RunState.pending_choices` survive
# the combat->map scene change (they live on the RunState autoload), so this
# runs once per map load and drains them one card at a time.

## Drives the level-up flow: first acknowledges any pending HP/slot gains,
## then walks through each pending choice level (4/6) one at a time. Closes
## the modal once both are empty.
func _advance_level_up_flow() -> void:
	if RunState.pending_level_up:
		_show_level_summary_modal()
		return
	if not RunState.pending_choices.is_empty():
		_show_choice_modal(RunState.pending_choices[0])
		return
	if _level_up_layer != null:
		_level_up_layer.queue_free()
		_level_up_layer = null


func _show_level_summary_modal() -> void:
	_clear_level_up_layer()
	_level_up_layer = _make_modal_overlay()
	var centre := _modal_centre_box(_level_up_layer)

	centre.add_child(PaperUI.banner_label("Level %d!" % RunState.level, 26))

	var gains := VBoxContainer.new()
	gains.add_theme_constant_override("separation", 4)
	gains.alignment = BoxContainer.ALIGNMENT_CENTER
	centre.add_child(gains)
	var hp_row := PaperUI.icon_row("hp",
		"Max HP: %d  (+%d)" % [RunState.max_hp, RunState.pending_level_up_hp_gain], 24, true)
	hp_row.alignment = BoxContainer.ALIGNMENT_CENTER
	gains.add_child(hp_row)
	if RunState.pending_level_up_slot_gain > 0:
		var slot_row := PaperUI.icon_row("scroll_elements",
			"Spell slots: %d  (+%d)" % [RunState.max_slots, RunState.pending_level_up_slot_gain], 24, true)
		slot_row.alignment = BoxContainer.ALIGNMENT_CENTER
		gains.add_child(slot_row)

	var cont := PaperUI.paper_button("Continue", _on_level_summary_ack, Vector2(180, 40))
	cont.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	centre.add_child(cont)


func _on_level_summary_ack() -> void:
	RunState.pending_level_up = false
	RunState.pending_level_up_hp_gain = 0
	RunState.pending_level_up_slot_gain = 0
	_advance_level_up_flow()


func _show_choice_modal(level_num: int) -> void:
	_clear_level_up_layer()
	_level_up_layer = _make_modal_overlay()
	var centre := _modal_centre_box(_level_up_layer)

	centre.add_child(PaperUI.banner_label("Level %d — choose your path" % level_num, 20))

	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 12)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	centre.add_child(cards)

	var options: Array = RunState.choice_options_for(level_num)
	for ability_id in options:
		var a: AbilityData = ContentDB.get_ability(ability_id)
		# Ability choice as a paper card: bold ink name, dim ink description.
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.paper_panel())
		card.custom_minimum_size = Vector2(250, 210)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)
		var name_l := PaperUI.ink_bold_label(a.display_name if a != null else ability_id, 17)
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(name_l)
		var desc := PaperUI.ink_label(a.description if a != null else "", true)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cv.add_child(desc)
		var pick := PaperUI.paper_button("Choose", _on_choice_picked.bind(level_num, ability_id))
		cv.add_child(pick)
		cards.add_child(card)

	if options.is_empty():
		# Class has no ability data for this choice level (content gap) —
		# don't hard-lock the run: drop the pending choice and move on.
		push_warning("MapView: no choice options for level %d; skipping." % level_num)
		RunState.pending_choices.erase(level_num)
		_advance_level_up_flow()


func _on_choice_picked(level_num: int, ability_id: String) -> void:
	RunState.chosen_abilities[str(level_num)] = ability_id
	RunState.pending_choices.erase(level_num)
	_advance_level_up_flow()


func _clear_level_up_layer() -> void:
	if _level_up_layer != null:
		_level_up_layer.queue_free()
		_level_up_layer = null


func _make_modal_overlay() -> Control:
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	add_child(layer)
	return layer


func _modal_centre_box(layer: Control) -> VBoxContainer:
	var panel := PaperUI.sheet_panel()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	layer.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	return v
