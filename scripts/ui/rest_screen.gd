extends Control
## Rest scene (Task 17) — choose to restore 50% max HP or 50% max Resolve.
## Shepherd (priest) passive grants +10% on whichever is chosen. Either
## choice also refills spell slots to max. Continue returns to the map.

const MAP_SCENE := "res://scenes/map_view.tscn"
const NODE_CLEAR_XP := 15
const SHEPHERD_CLASS_ID := "priest"
const BASE_PERCENT := 50
const SHEPHERD_BONUS_PERCENT := 10

var _result_label: Label
var _choice_box: VBoxContainer
var _continue_btn: Button
var _choice_made := false


func _ready() -> void:
	theme = UITheme.build()
	_debug_boot_if_needed()
	_build_ui()


# --- Boot -------------------------------------------------------------------

func _debug_boot_if_needed() -> void:
	if RunState.class_id != "":
		return
	var sb := StatBlock.new()
	sb.strength = 6
	sb.dexterity = 2
	sb.endurance = 6
	sb.arcana = 4
	sb.resolve = 7
	RunState.start_run("paladin", sb)
	RunState.hp = max(1, int(RunState.max_hp * 0.4))
	if RunState.resolve != null:
		RunState.resolve.value = int(RunState.resolve.max_value * 0.4)


# --- UI -----------------------------------------------------------------

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = UITheme.COLOR_BACKGROUND
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Centered paper sheet (Task 27).
	var panel := PaperUI.sheet_panel()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)

	v.add_child(PaperUI.banner_label("A quiet place to rest.", 20))

	# Campfire vignette + current HP/resolve in ink, icons attached.
	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", 18)
	status_row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(status_row)
	var fire := PaperUI.make_icon("node_rest", 32)
	if fire != null:
		status_row.add_child(fire)
	status_row.add_child(PaperUI.icon_row("hp", "%d / %d" % [RunState.hp, RunState.max_hp], 22, true))
	status_row.add_child(PaperUI.icon_row("resolve", "%d / %d" % [
		RunState.resolve.value if RunState.resolve != null else 0,
		RunState.resolve.max_value if RunState.resolve != null else 0], 22, true))

	_choice_box = VBoxContainer.new()
	_choice_box.add_theme_constant_override("separation", 8)
	v.add_child(_choice_box)

	var hp_btn := PaperUI.paper_button(
		"Restore %d%% max HP" % _percent_for(), _choose_hp, Vector2(340, 44))
	var hp_icon: Texture2D = IconDB.get_icon("hp", 32)
	if hp_icon != null:
		hp_btn.icon = hp_icon
		hp_btn.expand_icon = false
	_choice_box.add_child(hp_btn)

	var resolve_btn := PaperUI.paper_button(
		"Restore %d%% max Resolve" % _percent_for(), _choose_resolve, Vector2(340, 44))
	var resolve_icon: Texture2D = IconDB.get_icon("resolve", 32)
	if resolve_icon != null:
		resolve_btn.icon = resolve_icon
		resolve_btn.expand_icon = false
	_choice_box.add_child(resolve_btn)

	var slots_note := PaperUI.ink_label("Either choice also refills your spell slots.", true)
	slots_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(slots_note)

	_result_label = PaperUI.ink_label("")
	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_label.custom_minimum_size = Vector2(340, 0)
	v.add_child(_result_label)

	_continue_btn = PaperUI.paper_button("Continue", _on_continue, Vector2(180, 40))
	_continue_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_continue_btn.disabled = true
	v.add_child(_continue_btn)


func _percent_for() -> int:
	return BASE_PERCENT + (SHEPHERD_BONUS_PERCENT if RunState.class_id == SHEPHERD_CLASS_ID else 0)


# --- Choices --------------------------------------------------------------

func _choose_hp() -> void:
	if _choice_made:
		return
	_choice_made = true
	var pct := _percent_for()
	var amount := int(RunState.max_hp * pct / 100.0)
	RunState.heal(amount)
	_refill_slots()
	_result_label.text = "You rest and tend your wounds. Restored %d HP (%d%%)." % [amount, pct]
	_finish_choice()


func _choose_resolve() -> void:
	if _choice_made:
		return
	_choice_made = true
	var pct := _percent_for()
	if RunState.resolve != null:
		var amount := int(RunState.resolve.max_value * pct / 100.0)
		RunState.resolve.restore(amount)
		_result_label.text = "You steady your mind. Restored %d Resolve (%d%%)." % [amount, pct]
	else:
		_result_label.text = "You steady your mind."
	_refill_slots()
	_finish_choice()


func _refill_slots() -> void:
	RunState.spell_slots = RunState.max_slots


func _finish_choice() -> void:
	for child in _choice_box.get_children():
		child.disabled = true
	_continue_btn.disabled = false


# --- Continue -----------------------------------------------------------

func _on_continue() -> void:
	RunState.gain_xp(NODE_CLEAR_XP)
	RunState.goto_scene(MAP_SCENE)
