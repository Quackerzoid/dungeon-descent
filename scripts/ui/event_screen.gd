extends Control
## Event scene (Task 17) — picks a random event from EventsDB, renders its
## title/body/choices, and applies the chosen choice's outcome dicts to
## RunState. HP is clamped to a minimum of 1 from event effects — events
## never kill the player outright.

const MAP_SCENE := "res://scenes/map_view.tscn"
const NODE_CLEAR_XP := 10
const ABANDONED_CACHE_TRAP_CHANCE_PERCENT := 20  # see events_db.gd note on "abandoned_cache"

var _event: Dictionary
var _title_label: Label
var _body_label: Label
var _choice_box: VBoxContainer
var _result_label: Label
var _continue_btn: Button
var _choice_made := false


func _ready() -> void:
	theme = UITheme.build()
	_debug_boot_if_needed()
	_event = _pick_event()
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


func _pick_event() -> Dictionary:
	var dice: Dice = RunState.dice if RunState.dice != null else Dice.new()
	return dice.pick(EventsDB.EVENTS)


# --- UI -----------------------------------------------------------------

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = UITheme.COLOR_BACKGROUND
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Paper storybook page (Task 27): banner title, ink body, paper choices.
	var panel := PaperUI.sheet_panel()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)

	_title_label = PaperUI.banner_label(_event.get("title", ""), 20)
	v.add_child(_title_label)

	_body_label = PaperUI.ink_label(_event.get("body", ""))
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.custom_minimum_size = Vector2(420, 0)
	v.add_child(_body_label)

	_choice_box = VBoxContainer.new()
	_choice_box.add_theme_constant_override("separation", 8)
	v.add_child(_choice_box)

	var choices: Array = _event.get("choices", [])
	for choice in choices:
		var btn := PaperUI.paper_button("", _on_choice_pressed.bind(choice), Vector2(0, 40))
		btn.text = choice.get("label", "")
		btn.disabled = _choice_disabled(choice)
		if btn.disabled:
			btn.text += " (unavailable)"
		_choice_box.add_child(btn)

	# Outcome on paper, dim sepia ink to read as an aftermath note.
	_result_label = PaperUI.ink_label("", true)
	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_label.custom_minimum_size = Vector2(420, 0)
	v.add_child(_result_label)

	_continue_btn = PaperUI.paper_button("Continue", _on_continue, Vector2(180, 40))
	_continue_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_continue_btn.disabled = true
	v.add_child(_continue_btn)


func _choice_disabled(choice: Dictionary) -> bool:
	if choice.get("requires_consumable", false) and RunState.consumables.is_empty():
		return true
	var gold_req: int = choice.get("requires_gold", 0)
	if gold_req > 0 and RunState.gold < gold_req:
		return true
	return false


# --- Choosing -----------------------------------------------------------

func _on_choice_pressed(choice: Dictionary) -> void:
	if _choice_made:
		return
	_choice_made = true
	for child in _choice_box.get_children():
		child.disabled = true

	var lines: Array[String] = []
	var outcomes: Array = choice.get("outcomes", [])
	for outcome in outcomes:
		var line := _apply_outcome(outcome)
		if line != "":
			lines.append(line)

	# "abandoned_cache" is trapped 20% of the time; not expressible as a
	# static outcome dict, so it's resolved here with dice.range_int().
	if _event.get("id", "") == "abandoned_cache" and outcomes.size() > 0:
		var dice: Dice = RunState.dice if RunState.dice != null else Dice.new()
		if dice.range_int(1, 100) <= ABANDONED_CACHE_TRAP_CHANCE_PERCENT:
			var dmg := dice.roll(1, 4)
			var drain := dice.range_int(1, 2)
			var clamp_note := _apply_hp_delta(-dmg)
			if RunState.resolve != null:
				RunState.resolve.drain(drain)
			lines.append("It was trapped! You take %d damage and lose %d resolve." % [dmg, drain])
			if clamp_note != "":
				lines.append(clamp_note)

	if lines.is_empty():
		lines.append("Nothing happens.")
	_result_label.text = "\n".join(lines)
	_continue_btn.disabled = false


## Applies a single outcome dict to RunState, returning a human-readable
## description of the effect (empty string if nothing notable happened).
func _apply_outcome(outcome: Dictionary) -> String:
	var lines: Array[String] = []

	if outcome.has("gold"):
		var n: int = outcome["gold"]
		RunState.gold = max(0, RunState.gold + n)
		if n != 0:
			lines.append("%s%d gold" % ["+" if n > 0 else "", n])

	if outcome.has("hp"):
		var n: int = outcome["hp"]
		var clamp_note := _apply_hp_delta(n)
		if n != 0:
			lines.append("%s%d HP" % ["+" if n > 0 else "", n])
		if clamp_note != "":
			lines.append(clamp_note)

	if outcome.has("resolve") and RunState.resolve != null:
		var n: int = outcome["resolve"]
		if n >= 0:
			RunState.resolve.restore(n)
		else:
			RunState.resolve.drain(-n)
		if n != 0:
			lines.append("%s%d resolve" % ["+" if n > 0 else "", n])

	if outcome.has("consumable"):
		var value: String = outcome["consumable"]
		if value == "REMOVE_RANDOM":
			if not RunState.consumables.is_empty():
				var dice: Dice = RunState.dice if RunState.dice != null else Dice.new()
				var id: String = dice.pick(RunState.consumables)
				RunState.consumables.erase(id)
				lines.append("gave away a potion")
		elif value == "RANDOM":
			if not ContentDB.consumables.is_empty():
				var dice: Dice = RunState.dice if RunState.dice != null else Dice.new()
				var id: String = dice.pick(ContentDB.consumables.keys())
				RunState.consumables.append(id)
				var c: ConsumableData = ContentDB.get_consumable(id)
				lines.append("found: %s" % (c.display_name if c != null else id))
		else:
			RunState.consumables.append(value)
			var c: ConsumableData = ContentDB.get_consumable(value)
			lines.append("found: %s" % (c.display_name if c != null else value))

	if outcome.has("xp"):
		var n: int = outcome["xp"]
		if n > 0:
			RunState.gain_xp(n)
			lines.append("+%d XP" % n)

	if outcome.has("slots") and outcome["slots"] == "refill":
		RunState.spell_slots = RunState.max_slots
		lines.append("spell slots refilled")

	if outcome.has("contest"):
		var contest: Dictionary = outcome["contest"]
		var dice: Dice = RunState.dice if RunState.dice != null else Dice.new()
		var mod := 0
		if RunState.stats != null:
			mod = RunState.stats.mod(contest.get("stat", "arc"))
		var roll := dice.d20()
		var total := roll + mod
		var dc: int = contest.get("dc", 10)
		var won := total >= dc
		lines.append("[contest: d20(%d) + %d vs DC %d — %s]" % [roll, mod, dc, "success" if won else "failure"])
		var sub_outcome: Dictionary = contest.get("success", {}) if won else contest.get("failure", {})
		var sub_line := _apply_outcome(sub_outcome)
		if sub_line != "":
			lines.append(sub_line)

	return ", ".join(lines)


## Applies an HP delta but never lets an event kill the player outright —
## damage is clamped so HP cannot drop below 1. Returns a note string if the
## clamp kicked in, or "" otherwise.
func _apply_hp_delta(n: int) -> String:
	if n >= 0:
		RunState.heal(n)
		return ""
	var new_hp: int = RunState.hp + n
	if new_hp < 1:
		RunState.hp = 1
		return "You stagger to the brink, but endure."
	RunState.hp = new_hp
	return ""


# --- Continue -----------------------------------------------------------

func _on_continue() -> void:
	RunState.gain_xp(NODE_CLEAR_XP)
	RunState.goto_scene(MAP_SCENE)
