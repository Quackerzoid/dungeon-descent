extends Control
## Character creation (Task 15) — pick a class, allocate stats within a fixed
## budget, name the character, then begin the run.
##
## Stat allocation is fully free: every class starts all five stats at 1 and
## the player distributes the entire budget. ClassData.fixed_stats is purely
## advisory — a "suggested" starting point shown on each class card and
## optionally applied in one click via the "Use suggested" button — it never
## locks a stat from being edited.

const MAP_SCENE := "res://scenes/map_view.tscn"
const TOTAL_BUDGET := 25
const STAT_MIN := 1
const STAT_MAX := 10

## Stat codes in display order, matching StatBlock._field() abbreviations.
const STAT_CODES := ["str", "dex", "end", "arc", "res"]
const STAT_LABELS := {
	"str": "Strength",
	"dex": "Dexterity",
	"end": "Endurance",
	"arc": "Arcana",
	"res": "Resolve",
}
const STAT_FIELDS := {
	"str": "strength",
	"dex": "dexterity",
	"end": "endurance",
	"arc": "arcana",
	"res": "resolve",
}

var _class_ids: Array[String] = []
var _selected_class_id: String = ""
var _allocated: Dictionary = {}  # stat_code -> int
var _suggested_stats: Dictionary = {}  # stat_code -> int, advisory hint for the selected class

var _name_edit: LineEdit
var _class_list_box: VBoxContainer
var _allocator_panel: Control
var _budget_label: Label
var _preview_label: Label
var _begin_btn: Button
var _stat_value_labels: Dictionary = {}  # stat_code -> Label
var _stat_minus_buttons: Dictionary = {}
var _stat_plus_buttons: Dictionary = {}


func _ready() -> void:
	theme = UITheme.build()
	_collect_classes()
	_build_ui()
	if not _class_ids.is_empty():
		_select_class(_class_ids[0])


func _collect_classes() -> void:
	_class_ids = []
	for id in ContentDB.classes:
		_class_ids.append(id)
	_class_ids.sort()


# --- UI construction ---------------------------------------------------------

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = UITheme.COLOR_BACKGROUND
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 16
	root.offset_top = 16
	root.offset_right = -16
	root.offset_bottom = -16
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	var title := Label.new()
	title.text = "CREATE YOUR CHARACTER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", UITheme.COLOR_ACCENT_BRIGHT)
	title.add_theme_font_size_override("font_size", 28)
	root.add_child(title)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	name_row.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(name_row)
	var name_label := Label.new()
	name_label.text = "Name:"
	name_row.add_child(name_label)
	_name_edit = LineEdit.new()
	_name_edit.text = "Adventurer"
	_name_edit.custom_minimum_size = Vector2(220, 0)
	name_row.add_child(_name_edit)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	root.add_child(body)

	# Class cards (left)
	var class_scroll := ScrollContainer.new()
	class_scroll.custom_minimum_size = Vector2(320, 0)
	body.add_child(class_scroll)
	_class_list_box = VBoxContainer.new()
	_class_list_box.add_theme_constant_override("separation", 8)
	_class_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	class_scroll.add_child(_class_list_box)
	_rebuild_class_cards()

	# Allocator (right)
	_allocator_panel = PanelContainer.new()
	_allocator_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(_allocator_panel)

	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 16)
	root.add_child(bottom)

	_begin_btn = Button.new()
	_begin_btn.text = "Begin Descent"
	_begin_btn.custom_minimum_size = Vector2(200, 44)
	_begin_btn.disabled = true
	_begin_btn.pressed.connect(_on_begin_pressed)
	bottom.add_child(_begin_btn)


func _rebuild_class_cards() -> void:
	for child in _class_list_box.get_children():
		child.queue_free()
	for id in _class_ids:
		var cd: ClassData = ContentDB.get_class_data(id)
		if cd == null:
			continue
		_class_list_box.add_child(_make_class_card(cd))


func _make_class_card(cd: ClassData) -> Control:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.gui_input.connect(_on_class_card_input.bind(cd.id))

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	card.add_child(v)

	var name_label := Label.new()
	name_label.text = cd.display_name
	if cd.id == _selected_class_id:
		name_label.add_theme_color_override("font_color", UITheme.COLOR_ACCENT_BRIGHT)
	v.add_child(name_label)

	var desc_label := Label.new()
	desc_label.text = cd.description
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.add_theme_color_override("font_color", UITheme.COLOR_TEXT_DIM)
	v.add_child(desc_label)

	if not cd.fixed_stats.is_empty():
		var suggested_bits: Array[String] = []
		for code in STAT_CODES:
			if cd.fixed_stats.has(code):
				suggested_bits.append("%s %d" % [code.to_upper(), int(cd.fixed_stats[code])])

		var suggest_label := Label.new()
		suggest_label.text = "Suggested: " + ", ".join(suggested_bits)
		suggest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		suggest_label.add_theme_color_override("font_color", UITheme.COLOR_TEXT_DIM)
		suggest_label.add_theme_font_size_override("font_size", 12)
		v.add_child(suggest_label)

		var suggest_btn := Button.new()
		suggest_btn.text = "Use suggested"
		suggest_btn.add_theme_font_size_override("font_size", 12)
		suggest_btn.pressed.connect(_on_use_suggested_pressed.bind(cd.id))
		v.add_child(suggest_btn)

	return card


func _on_class_card_input(event: InputEvent, class_id: String) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select_class(class_id)


# --- Class selection / stat allocation ---------------------------------------

func _select_class(class_id: String) -> void:
	_selected_class_id = class_id
	var cd: ClassData = ContentDB.get_class_data(class_id)
	_suggested_stats = cd.fixed_stats.duplicate() if cd != null else {}

	# Stat allocation is fully free — every stat always starts at the floor,
	# regardless of the class's suggested stats.
	_allocated = {}
	for code in STAT_CODES:
		_allocated[code] = STAT_MIN

	_rebuild_class_cards()
	_build_allocator()
	_refresh()


func _on_use_suggested_pressed(class_id: String) -> void:
	if _selected_class_id != class_id:
		_select_class(class_id)
	_apply_suggested_stats()


func _apply_suggested_stats() -> void:
	for code in STAT_CODES:
		var suggested: int = int(_suggested_stats[code]) if _suggested_stats.has(code) else STAT_MIN
		_allocated[code] = clampi(suggested, STAT_MIN, STAT_MAX)
	_refresh()


func _spent() -> int:
	var total := 0
	for code in STAT_CODES:
		total += int(_allocated[code])
	return total


func _remaining() -> int:
	return TOTAL_BUDGET - _spent()


func _build_allocator() -> void:
	for child in _allocator_panel.get_children():
		child.queue_free()
	_stat_value_labels = {}
	_stat_minus_buttons = {}
	_stat_plus_buttons = {}

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_allocator_panel.add_child(v)

	var cd: ClassData = ContentDB.get_class_data(_selected_class_id)
	var heading := Label.new()
	heading.text = "%s — Allocate Stats" % (cd.display_name if cd != null else _selected_class_id)
	heading.add_theme_color_override("font_color", UITheme.COLOR_ACCENT_BRIGHT)
	v.add_child(heading)

	_budget_label = Label.new()
	v.add_child(_budget_label)

	for code in STAT_CODES:
		v.add_child(_make_stat_row(code))

	var sep := HSeparator.new()
	v.add_child(sep)

	_preview_label = Label.new()
	_preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_preview_label)


func _make_stat_row(code: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)

	var label := Label.new()
	label.text = STAT_LABELS[code]
	label.custom_minimum_size = Vector2(110, 0)
	row.add_child(label)

	var minus := Button.new()
	minus.text = "-"
	minus.custom_minimum_size = Vector2(32, 0)
	minus.pressed.connect(_on_stat_minus.bind(code))
	row.add_child(minus)
	_stat_minus_buttons[code] = minus

	var value_label := Label.new()
	value_label.custom_minimum_size = Vector2(30, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(value_label)
	_stat_value_labels[code] = value_label

	var plus := Button.new()
	plus.text = "+"
	plus.custom_minimum_size = Vector2(32, 0)
	plus.pressed.connect(_on_stat_plus.bind(code))
	row.add_child(plus)
	_stat_plus_buttons[code] = plus

	return row


func _on_stat_minus(code: String) -> void:
	if int(_allocated[code]) > STAT_MIN:
		_allocated[code] = int(_allocated[code]) - 1
		_refresh()


func _on_stat_plus(code: String) -> void:
	if int(_allocated[code]) < STAT_MAX and _remaining() > 0:
		_allocated[code] = int(_allocated[code]) + 1
		_refresh()


func _refresh() -> void:
	var remaining := _remaining()
	_budget_label.text = "Points remaining: %d / %d" % [remaining, TOTAL_BUDGET]
	_budget_label.add_theme_color_override("font_color",
		UITheme.COLOR_ACCENT_BRIGHT if remaining != 0 else UITheme.COLOR_RESOLVE)

	for code in STAT_CODES:
		_stat_value_labels[code].text = str(_allocated[code])
		_stat_minus_buttons[code].disabled = int(_allocated[code]) <= STAT_MIN
		_stat_plus_buttons[code].disabled = int(_allocated[code]) >= STAT_MAX or remaining <= 0

	_preview_label.text = _preview_text()
	_begin_btn.disabled = remaining != 0


func _preview_text() -> String:
	var end_val := int(_allocated["end"])
	var res_val := int(_allocated["res"])
	var max_hp := 10 + 2 * end_val

	var bonus_percent := RunState.PALADIN_RESOLVE_BONUS_PERCENT if _selected_class_id == RunState.PALADIN_ID else 0
	var base_resolve := 10 + 2 * res_val
	var max_resolve := base_resolve + int(base_resolve * bonus_percent / 100.0)

	var cd: ClassData = ContentDB.get_class_data(_selected_class_id)
	var slots := cd.base_slots if cd != null else 0

	var mods: Array[String] = []
	for code in STAT_CODES:
		mods.append("%s %+d" % [code.to_upper(), StatBlock.modifier(int(_allocated[code]))])

	var lines: Array[String] = []
	lines.append("Max HP: %d" % max_hp)
	lines.append("Max Resolve: %d%s" % [max_resolve, "  (+%d%% paladin bonus)" % bonus_percent if bonus_percent > 0 else ""])
	lines.append("Spell Slots: %d" % slots)
	lines.append("Modifiers: " + ", ".join(mods))
	return "\n".join(lines)


# --- Begin ---------------------------------------------------------------

func _on_begin_pressed() -> void:
	if _remaining() != 0 or _selected_class_id == "":
		return

	var sb := StatBlock.new()
	for code in STAT_CODES:
		sb.set(STAT_FIELDS[code], int(_allocated[code]))

	var char_name := _name_edit.text.strip_edges()
	RunState.character_name = char_name if char_name != "" else "Adventurer"

	var seed_value: int = RunState.pending_seed if RunState.pending_seed >= 0 else -1
	RunState.start_run(_selected_class_id, sb, seed_value)

	if FileAccess.file_exists(MAP_SCENE):
		RunState.goto_scene(MAP_SCENE)
	else:
		push_warning("CharacterCreation: map_view.tscn not built yet — staying on this scene.")
		print("Run started for %s (%s) — map_view.tscn not available yet." % [RunState.character_name, RunState.class_id])
