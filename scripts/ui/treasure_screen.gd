extends Control
## Treasure scene (Task 17) — rolls a rarity per the Floor 1 drop table
## (GDD §21: Common 55 / Uncommon 35 / Rare 8 / Epic 2), has a 10% chance
## of being trapped (1d6 damage, clamped so HP can't drop below 1, + 1-2
## resolve drain), then always grants 5-12 gold (GDD §28) plus loot: a
## random weapon/armour (auto-equipped) or a random consumable.

const MAP_SCENE := "res://scenes/map_view.tscn"
const NODE_CLEAR_XP := 15
const TRAP_CHANCE_PERCENT := 10
const GOLD_MIN := 5
const GOLD_MAX := 12

var _result_label: Label
var _open_btn: Button
var _continue_btn: Button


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
	title.text = "A treasure chest, half-buried in the dust."
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", UITheme.COLOR_ACCENT_BRIGHT)
	v.add_child(title)

	_open_btn = Button.new()
	_open_btn.text = "Open the chest"
	_open_btn.pressed.connect(_on_open)
	v.add_child(_open_btn)

	_result_label = Label.new()
	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_label.custom_minimum_size = Vector2(340, 0)
	v.add_child(_result_label)

	_continue_btn = Button.new()
	_continue_btn.text = "Continue"
	_continue_btn.disabled = true
	_continue_btn.pressed.connect(_on_continue)
	v.add_child(_continue_btn)


# --- Opening ------------------------------------------------------------

## Returns {"rarity": String, "trapped": bool, "damage": int, "resolve_drain": int,
##          "gold": int, "kind": "weapon"|"armour"|"consumable", "id": String}
## Split out from _on_open so the smoke test can drive it deterministically.
func roll_treasure() -> Dictionary:
	var dice: Dice = RunState.dice if RunState.dice != null else Dice.new()
	var result := {}

	result["rarity"] = _roll_rarity(dice)  # TODO: filter loot pool by rolled rarity once non-Common items exist

	var trapped: bool = dice.range_int(1, 100) <= TRAP_CHANCE_PERCENT
	result["trapped"] = trapped
	if trapped:
		var damage := dice.roll(1, 6)
		var resolve_drain := dice.range_int(1, 2)
		result["damage"] = damage
		result["resolve_drain"] = resolve_drain
		# Damage is clamped so HP cannot drop below 1 (same convention as
		# event_screen.gd's _apply_hp_delta — a trap should never kill outright).
		var new_hp: int = RunState.hp - damage
		RunState.hp = new_hp if new_hp >= 1 else 1
		if RunState.resolve != null:
			RunState.resolve.drain(resolve_drain)
	else:
		result["damage"] = 0
		result["resolve_drain"] = 0

	# Every treasure node grants gold in addition to the item (GDD §28).
	var gold := dice.range_int(GOLD_MIN, GOLD_MAX)
	result["gold"] = gold
	RunState.gold += gold

	var reward_roll := dice.range_int(1, 2)
	if reward_roll == 1:
		var gear_roll := dice.range_int(1, 2)
		if gear_roll == 1 and not ContentDB.weapons.is_empty():
			var id: String = dice.pick(ContentDB.weapons.keys())
			RunState.weapon_id = id
			result["kind"] = "weapon"
			result["id"] = id
		elif not ContentDB.armours.is_empty():
			var id: String = dice.pick(ContentDB.armours.keys())
			RunState.armour_id = id
			result["kind"] = "armour"
			result["id"] = id
		else:
			result["kind"] = ""
			result["id"] = ""
	else:
		# "scroll_elements" is a no-op pickup until the spell-select flow
		# exists (see data/consumables/scroll_elements.tres TODO) — excluded
		# until spell-select flow exists.
		var consumable_pool: Array = ContentDB.consumables.keys()
		consumable_pool.erase("scroll_elements")
		if not consumable_pool.is_empty():
			var id: String = dice.pick(consumable_pool)
			RunState.consumables.append(id)
			result["kind"] = "consumable"
			result["id"] = id
		else:
			result["kind"] = ""
			result["id"] = ""

	return result


func _roll_rarity(dice: Dice) -> String:
	var roll := dice.range_int(1, 100)
	if roll <= 55:
		return "Common"
	elif roll <= 90:
		return "Uncommon"
	elif roll <= 98:
		return "Rare"
	else:
		return "Epic"


func _on_open() -> void:
	_open_btn.disabled = true
	var result := roll_treasure()
	_result_label.text = _describe(result)
	_continue_btn.disabled = false


func _describe(result: Dictionary) -> String:
	var lines: Array[String] = []
	lines.append("Rolled rarity: %s" % result["rarity"])
	if result["trapped"]:
		lines.append("It's trapped! You take %d damage and lose %d resolve." % [result["damage"], result["resolve_drain"]])
	else:
		lines.append("No trap this time.")
	lines.append("You find %d gold." % result["gold"])
	var name_str := _reward_name(result)
	lines.append("You find: %s" % name_str)
	return "\n".join(lines)


func _reward_name(result: Dictionary) -> String:
	match result.get("kind", ""):
		"weapon":
			var w: WeaponData = ContentDB.get_weapon(result["id"])
			return "%s (equipped)" % (w.display_name if w != null else result["id"])
		"armour":
			var a: ArmourData = ContentDB.get_armour(result["id"])
			return "%s (equipped)" % (a.display_name if a != null else result["id"])
		"consumable":
			var c: ConsumableData = ContentDB.get_consumable(result["id"])
			return c.display_name if c != null else result["id"]
	return "nothing"


# --- Continue -----------------------------------------------------------

func _on_continue() -> void:
	RunState.gain_xp(NODE_CLEAR_XP)
	RunState.goto_scene(MAP_SCENE)
