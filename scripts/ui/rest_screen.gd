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

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)

	var title := Label.new()
	title.text = "A quiet place to rest."
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", UITheme.COLOR_ACCENT_BRIGHT)
	v.add_child(title)

	var status := Label.new()
	status.text = "HP: %d / %d   Resolve: %d / %d" % [
		RunState.hp, RunState.max_hp,
		RunState.resolve.value if RunState.resolve != null else 0,
		RunState.resolve.max_value if RunState.resolve != null else 0,
	]
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(status)

	_choice_box = VBoxContainer.new()
	_choice_box.add_theme_constant_override("separation", 6)
	v.add_child(_choice_box)

	var hp_btn := Button.new()
	hp_btn.text = "Restore %d%% max HP" % _percent_for()
	hp_btn.pressed.connect(_choose_hp)
	_choice_box.add_child(hp_btn)

	var resolve_btn := Button.new()
	resolve_btn.text = "Restore %d%% max Resolve" % _percent_for()
	resolve_btn.pressed.connect(_choose_resolve)
	_choice_box.add_child(resolve_btn)

	_result_label = Label.new()
	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_label.custom_minimum_size = Vector2(320, 0)
	v.add_child(_result_label)

	_continue_btn = Button.new()
	_continue_btn.text = "Continue"
	_continue_btn.disabled = true
	_continue_btn.pressed.connect(_on_continue)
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
