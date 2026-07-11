extends Control
## Combat scene (Task 14; paper reskin Task 26) — a thin view over
## CombatEngine. All rules live in the engine; this script builds the UI,
## drives the turn loop, and prints engine.log_lines into the combat log.
## Visuals: Paper UI theme (UITheme), Fantasy Icons (IconDB), Polymath dice
## font. Battlefield sprites (Task 21) unchanged.

const MAP_SCENE := "res://scenes/map_view.tscn"
const MENU_SCENE := "res://scenes/main_menu.tscn"
const RUN_END_SCENE := "res://scenes/run_end.tscn"

# Preloaded (rather than relying on class_name resolution) so headless -s
# runs work before the editor has rebuilt the global class cache.
const Sprites := preload("res://scripts/ui/sprite_db.gd")

const NODE_CLEAR_XP := 15
const DROP_CHANCE_PERCENT := 30

const CATEGORY_TINTS := {
	"goblins": Color(0.24, 0.42, 0.20),
	"beasts": Color(0.42, 0.30, 0.17),
	"cultists": Color(0.36, 0.20, 0.42),
}
const BOSS_TINT := Color(0.38, 0.08, 0.08)
const PLAYER_TINT := Color(0.20, 0.32, 0.45)

# Ink accents for text sitting on paper (Task 26 paper reskin).
const INK_RED := UITheme.COLOR_ACCENT          # dark red ink (curses)
const INK_GREEN := Color("2f4c26")             # dark green ink (boons)
# Holder-row tints for popup entries (multiply the pack's cream paper).
const TINT_ROW_HOVER := Color(0.78, 0.72, 0.62)
const TINT_ROW_PRESSED := Color(0.50, 0.46, 0.40)
const TINT_ROW_DISABLED := Color(0.52, 0.49, 0.44)

# Battlefield sprites (Task 21): 32x32 pack art rendered at 3x, nearest-
# neighbour filtered. SpriteDB resolves textures; null falls back to the
# tinted ColorRect placeholders above.
const SPRITE_PX := 96  # 32 * 3
## id used for summoned enemies that carry no enemy_data (goblin_king summons
## plain Goblin Warriors — see CombatEngine._summon_goblin).
const SUMMON_FALLBACK_ID := "goblin_warrior"

## effect_ids that never need an enemy target (self/party or auto-targeted).
const SELF_TARGET_EFFECTS: Array[String] = [
	"war_cry", "iron_stance", "second_wind", "poisoned_arrows",
	"elemental_surge", "mana_shield", "mend", "soothe_mind", "sanctuary",
	"purge", "divine_intervention", "divine_shield", "consecrate",
	"lay_on_hands", "avatar_of_light",
]

var engine: CombatEngine
var dice: Dice

# Action economy for the current player turn.
var _action_used := false
var _bonus_used := false
var _turn_effect := ""
var _last_attacker: Combatant = null

# Target selection state.
var _selecting_target := false
var _pending_action: Dictionary = {}  # {"kind": "attack"|"ability"|"spell", "data": Resource}

# What to resume after the trauma modal closes.
var _resume_after_trauma := ""  # "" | "enemy_loop" | "auto_end"

# --- UI node refs -----------------------------------------------------------
var _enemy_row: HBoxContainer
var _log: RichTextLabel
var _player_hp_bar: ProgressBar
var _resolve_bar: ProgressBar
var _resolve_state_label: Label
var _slots_label: Label
var _player_status_label: Label
var _player_name_label: Label
var _turn_hint: Label
var _btn_attack: Button
var _btn_abilities: Button
var _btn_spells: Button
var _btn_items: Button
var _btn_end: Button
var _popup_panel: PanelContainer
var _popup_list: VBoxContainer
var _trauma_layer: Control
var _result_layer: Control


func _ready() -> void:
	theme = UITheme.build()
	_debug_boot_if_needed()
	_build_ui()
	_start_combat()


# --- Boot -------------------------------------------------------------------

func _debug_boot_if_needed() -> void:
	if RunState.class_id != "":
		return
	# Running the scene directly (F6/CLI): start a default Paladin vs a Goblin.
	var sb := StatBlock.new()
	sb.strength = 6
	sb.dexterity = 2
	sb.endurance = 6
	sb.arcana = 4
	sb.resolve = 7
	# Fixed seed: the debug boot is exercised headless by tools/ui_smoke.gd,
	# and an unseeded Dice made the smoke flaky (~1 in 4) when early fumbles/
	# crits changed the combat flow. Seed 42 keeps every boot deterministic.
	RunState.start_run("paladin", sb, 42)
	RunState.consumables = ["health_potion", "bandage"]
	var goblin: EnemyData = ContentDB.get_enemy("goblin_warrior")
	var encounter: Array[EnemyData] = []
	if goblin != null:
		encounter.append(goblin)
	RunState.pending_encounter = encounter
	RunState.pending_node_type = "combat"


func _start_combat() -> void:
	dice = RunState.dice if RunState.dice != null else Dice.new()
	var player := RunState.build_player_combatant()
	var foes: Array[Combatant] = []
	for data in RunState.pending_encounter:
		foes.append(EncounterBuilder.enemy_to_combatant(data))
	if foes.is_empty():
		# Nothing to fight — fall back to a bare goblin so the scene still works.
		var g: EnemyData = ContentDB.get_enemy("goblin_warrior")
		if g != null:
			foes.append(EncounterBuilder.enemy_to_combatant(g))
	engine = CombatEngine.new()
	engine.init(player, foes, dice)
	engine.start_combat()
	_print_log()
	_rebuild_enemy_row()
	_start_player_turn()


# --- UI construction --------------------------------------------------------

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = UITheme.COLOR_BACKGROUND
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 12
	root.offset_top = 12
	root.offset_right = -12
	root.offset_bottom = -12
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	# Battlefield (top): player anchored left-of-centre facing right, enemies
	# in a row right-of-centre facing left. Enemy panels keep their HP bars,
	# status tags and click-to-target behaviour.
	var battlefield := HBoxContainer.new()
	battlefield.custom_minimum_size = Vector2(0, 200)
	battlefield.add_theme_constant_override("separation", 10)
	root.add_child(battlefield)

	var left_pad := Control.new()
	left_pad.custom_minimum_size = Vector2(48, 0)
	battlefield.add_child(left_pad)

	battlefield.add_child(_make_player_battle_panel())

	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	battlefield.add_child(gap)

	_enemy_row = HBoxContainer.new()
	_enemy_row.add_theme_constant_override("separation", 10)
	_enemy_row.alignment = BoxContainer.ALIGNMENT_END
	battlefield.add_child(_enemy_row)

	var right_pad := Control.new()
	right_pad.custom_minimum_size = Vector2(24, 0)
	battlefield.add_child(right_pad)

	# Combat log (middle): dice font on the paper scroll (UITheme). BBCode is
	# enabled for dice-bold hit emphasis; every appended line is escaped via
	# _decorate_log_line / _log_line so literal '[' text survives.
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.focus_mode = Control.FOCUS_NONE
	UITheme.style_combat_log(_log)
	root.add_child(_log)

	_turn_hint = Label.new()
	_turn_hint.text = ""
	_turn_hint.add_theme_color_override("font_color", UITheme.COLOR_ACCENT_BRIGHT)
	root.add_child(_turn_hint)

	# Player status area (bottom): bright paper sheet with ink text, icon-led
	# HP/Resolve bars and the paper action bar.
	var player_panel := PanelContainer.new()
	player_panel.add_theme_stylebox_override("panel", _paper_sheet())
	root.add_child(player_panel)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 4)
	player_panel.add_child(pv)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 12)
	pv.add_child(top_row)

	_player_name_label = Label.new()
	_player_name_label.text = "Hero"
	_player_name_label.theme_type_variation = "OnPaperLabel"
	_player_name_label.add_theme_font_override("font", UITheme.dice_bold_font())
	_player_name_label.add_theme_font_size_override("font_size", 17)
	top_row.add_child(_player_name_label)

	_slots_label = Label.new()
	_slots_label.theme_type_variation = "OnPaperLabel"
	top_row.add_child(_slots_label)

	_player_status_label = Label.new()
	_player_status_label.theme_type_variation = "OnPaperLabelDim"
	top_row.add_child(_player_status_label)

	var hp_row := HBoxContainer.new()
	hp_row.add_theme_constant_override("separation", 8)
	pv.add_child(hp_row)
	var hp_icon := _make_icon("hp", 22)
	if hp_icon != null:
		hp_row.add_child(hp_icon)
	_player_hp_bar = _make_bar()
	_player_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_row.add_child(_player_hp_bar)

	var res_row := HBoxContainer.new()
	res_row.add_theme_constant_override("separation", 8)
	pv.add_child(res_row)
	var res_icon := _make_icon("resolve", 22)
	if res_icon != null:
		res_row.add_child(res_icon)
	_resolve_bar = _make_bar()
	_resolve_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_resolve_bar(_resolve_bar)
	res_row.add_child(_resolve_bar)
	_resolve_state_label = Label.new()
	_resolve_state_label.custom_minimum_size = Vector2(110, 0)
	_resolve_state_label.theme_type_variation = "OnPaperLabel"
	res_row.add_child(_resolve_state_label)

	# Action bar: paper buttons; Attack carries the equipped weapon's icon.
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	pv.add_child(actions)
	_btn_attack = _make_action_button(actions, "Attack", _on_attack_pressed)
	_btn_abilities = _make_action_button(actions, "Abilities", _on_abilities_pressed)
	_btn_spells = _make_action_button(actions, "Spells", _on_spells_pressed)
	_btn_items = _make_action_button(actions, "Items", _on_items_pressed)
	_btn_end = _make_action_button(actions, "End Turn", _on_end_turn_pressed)
	var weapon_icon: Texture2D = IconDB.get_icon(RunState.weapon_id, 16)
	if weapon_icon != null:
		_btn_attack.icon = weapon_icon
		_btn_attack.expand_icon = false

	# Popup list (abilities/spells/items) — paper sheet, hidden by default.
	_popup_panel = PanelContainer.new()
	_popup_panel.visible = false
	_popup_panel.add_theme_stylebox_override("panel", _paper_sheet())
	_popup_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_popup_panel.offset_top = -430
	_popup_panel.offset_bottom = -165
	_popup_panel.offset_left = -300
	_popup_panel.offset_right = 300
	add_child(_popup_panel)
	var popup_scroll := ScrollContainer.new()
	_popup_panel.add_child(popup_scroll)
	_popup_list = VBoxContainer.new()
	_popup_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_popup_list.add_theme_constant_override("separation", 6)
	popup_scroll.add_child(_popup_list)

	_trauma_layer = null
	_result_layer = null


func _make_bar() -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 20)
	bar.show_percentage = false
	# Bars never swallow clicks — enemy panels rely on gui_input reaching them.
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar


func _make_action_button(parent: Container, label: String, handler: Callable) -> Button:
	var b := Button.new()
	b.text = label
	b.theme_type_variation = "PaperButton"
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(handler)
	parent.add_child(b)
	return b


## Bright paper sheet with content margins trimmed to the ruled inner frame
## (the stock 46px margins waste too much height on compact combat panels;
## the frame line sits at 39px, so 40/42 stays inside it).
func _paper_sheet() -> StyleBoxTexture:
	var sb := UITheme.paper_panel()
	sb.content_margin_left = 42
	sb.content_margin_right = 42
	sb.content_margin_top = 40
	sb.content_margin_bottom = 40
	return sb


## Fantasy-Icons TextureRect at `px` square, or null when the id is unmapped.
func _make_icon(id: String, px: int) -> TextureRect:
	var tex: Texture2D = IconDB.get_icon(id, 32)
	if tex == null:
		return null
	var rect := TextureRect.new()
	rect.texture = tex
	rect.custom_minimum_size = Vector2(px, px)
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## Ribbon banner header label (dice-bold ink on the pack's straight banner).
func _banner_label(text: String, font_size: int = 20) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = "OnPaperLabel"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", UITheme.dice_bold_font())
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_stylebox_override("normal", UITheme.banner_stylebox())
	l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return l


func _rebuild_enemy_row() -> void:
	for child in _enemy_row.get_children():
		child.queue_free()
	for enemy in engine.enemies:
		_enemy_row.add_child(_make_enemy_panel(enemy))


func _make_enemy_panel(enemy: Combatant) -> Control:
	# Chromeless click target: the sprite floats on the dark battlefield with a
	# small paper nameplate (holder cell) underneath carrying name/HP/status.
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(160, 140)
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.gui_input.connect(_on_enemy_panel_input.bind(enemy))

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_child(v)

	# Sprite (faces LEFT, towards the player) or tinted placeholder.
	v.add_child(_make_portrait(_enemy_texture_id(enemy), false, _tint_for(enemy)))

	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", UITheme.holder_stylebox())
	plate.mouse_filter = Control.MOUSE_FILTER_PASS
	v.add_child(plate)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 2)
	pv.mouse_filter = Control.MOUSE_FILTER_PASS
	plate.add_child(pv)

	var name_label := Label.new()
	name_label.text = enemy.display_name
	name_label.theme_type_variation = "OnPaperLabel"
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(name_label)

	var hp_bar := _make_bar()
	hp_bar.custom_minimum_size = Vector2(0, 14)
	hp_bar.max_value = enemy.max_hp
	hp_bar.value = enemy.hp
	pv.add_child(hp_bar)

	var hp_label := Label.new()
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_label.theme_type_variation = "OnPaperLabelDim"
	hp_label.add_theme_font_size_override("font_size", 12)
	hp_label.text = "%d / %d HP" % [enemy.hp, enemy.max_hp]
	pv.add_child(hp_label)

	var statuses := _status_text(enemy)
	if statuses != "":
		var status_label := Label.new()
		status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status_label.theme_type_variation = "OnPaperLabelDim"
		status_label.add_theme_font_size_override("font_size", 12)
		status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		status_label.text = statuses
		pv.add_child(status_label)

	if not enemy.is_alive():
		panel.modulate = Color(0.45, 0.45, 0.45)
		name_label.text += " (slain)"
	return panel


func _make_player_battle_panel() -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(150, 0)
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(v)
	# Player sprite faces RIGHT, towards the enemies.
	v.add_child(_make_portrait(RunState.class_id, true, PLAYER_TINT))
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", UITheme.holder_stylebox())
	v.add_child(plate)
	var name_label := Label.new()
	name_label.text = _player_display_name()
	name_label.theme_type_variation = "OnPaperLabel"
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate.add_child(name_label)
	return panel


## Builds a battlefield portrait: the SpriteDB texture for `texture_id` when
## available (scaled 3x with crisp nearest-neighbour pixels), otherwise the
## tinted ColorRect placeholder. `face_right` is the direction the combatant
## should look; SpriteDB.PACK_FACES_LEFT decides whether that needs a flip.
func _make_portrait(texture_id: String, face_right: bool, tint: Color) -> Control:
	var tex: Texture2D = Sprites.get_texture(texture_id)
	if tex != null:
		var rect := TextureRect.new()
		rect.texture = tex
		rect.custom_minimum_size = Vector2(SPRITE_PX, SPRITE_PX)
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		# Pack sprites face left natively (PACK_FACES_LEFT): flip only when the
		# wanted facing differs from the native one.
		rect.flip_h = (face_right == Sprites.PACK_FACES_LEFT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return rect
	var placeholder := ColorRect.new()
	placeholder.color = tint
	placeholder.custom_minimum_size = Vector2(SPRITE_PX, SPRITE_PX)
	placeholder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return placeholder


func _enemy_texture_id(enemy: Combatant) -> String:
	if enemy.enemy_data != null:
		return enemy.enemy_data.id
	# Summoned adds have no enemy_data — the only summon today is the goblin
	# king's Goblin Warrior reinforcement.
	return SUMMON_FALLBACK_ID


func _tint_for(enemy: Combatant) -> Color:
	if enemy.enemy_data != null and enemy.enemy_data.is_boss:
		return BOSS_TINT
	var cat := "" if enemy.enemy_data == null else enemy.enemy_data.category
	return CATEGORY_TINTS.get(cat, Color(0.3, 0.3, 0.3))


func _status_text(c: Combatant) -> String:
	var tags: Array[String] = []
	for status in c.statuses:
		var v = c.statuses[status]
		if v is Dictionary and v.has("turns"):
			tags.append("%s(%s)" % [status, v["turns"]])
		else:
			tags.append(str(status))
	return " ".join(tags)


# --- Refresh ----------------------------------------------------------------

func _refresh() -> void:
	_rebuild_enemy_row()

	var p := engine.player
	_player_name_label.text = "%s  —  %d / %d HP" % [_player_display_name(), p.hp, p.max_hp]
	_player_hp_bar.max_value = p.max_hp
	_player_hp_bar.value = p.hp

	if p.resolve != null:
		_resolve_bar.max_value = p.resolve.max_value
		_resolve_bar.value = p.resolve.value
		_resolve_state_label.text = "Resolve: %s" % p.resolve.state().capitalize()

	var pips := ""
	for i in p.max_slots:
		pips += "●" if i < p.spell_slots else "○"
	_slots_label.text = "Slots: %s" % pips

	var statuses := _status_text(p)
	_player_status_label.text = statuses if statuses != "" else ""

	_refresh_action_buttons()


func _player_display_name() -> String:
	var cd: ClassData = ContentDB.get_class_data(RunState.class_id)
	return cd.display_name if cd != null else "Hero"


func _refresh_action_buttons() -> void:
	var over := engine.is_over()
	var reckless := _turn_effect == "reckless"
	_btn_attack.disabled = over or _action_used
	_btn_abilities.disabled = over or reckless or (_action_used and _bonus_used)
	_btn_spells.disabled = over or reckless or _action_used or engine.player.known_spells.is_empty()
	_btn_items.disabled = over or reckless or (_action_used and _bonus_used) or RunState.consumables.is_empty()
	_btn_end.disabled = over


func _print_log() -> void:
	for line in engine.log_lines:
		_log.append_text(_decorate_log_line(line) + "\n")


## UI-side log line (threshold notes etc.) — BBCode-escaped, dim ink.
func _log_line(text: String) -> void:
	_log.append_text(text.replace("[", "[lb]") + "\n")


## Escapes literal '[' for BBCode and adds dice-bold emphasis to hit lines
## (style_combat_log wires Polymath-Bold as the log's bold font).
func _decorate_log_line(line: String) -> String:
	var safe := line.replace("[", "[lb]")
	if line.contains("critical hit"):
		return "[b][color=#c05050]%s[/color][/b]" % safe
	if line.contains(" hits "):
		return "[b]%s[/b]" % safe
	return safe


func _hint(text: String) -> void:
	_turn_hint.text = text


# --- Player turn loop -------------------------------------------------------

func _start_player_turn() -> void:
	var result := engine.begin_turn()
	_print_log()
	_turn_effect = str(result.get("effect", ""))
	_action_used = false
	_bonus_used = false
	_selecting_target = false
	_pending_action = {}

	# Enforce threshold effects the engine reports but leaves to the UI.
	match _turn_effect:
		"trembling":
			_bonus_used = true
			_log_line("[Trembling — no bonus action this turn.]")
		"reckless":
			_log_line("[Reckless — only basic attacks this turn.]")
		"paranoid":
			_log_line("[Paranoid — attacks strike a random enemy.]")
		"frenzied":
			_log_line("[Frenzied — attacks strike a random enemy.]")
		"fixated":
			_log_line("[Fixated — must target the last enemy to strike you.]")

	_refresh()

	if not engine.player.is_alive():
		_finish_combat()
		return

	if engine.pending_trauma:
		_resume_after_trauma = "auto_end" if result.get("skip", false) else ""
		_show_trauma_modal()
		return

	if result.get("skip", false):
		# Frozen or catatonic — the turn is lost.
		_log_line("[Turn skipped.]")
		call_deferred("_on_end_turn_pressed")
		return

	_hint("Your turn.")


func _on_end_turn_pressed() -> void:
	if engine.is_over():
		return
	_close_popup()
	_selecting_target = false
	_pending_action = {}
	engine.end_turn()
	_run_enemy_turns()


func _run_enemy_turns() -> void:
	while not engine.is_over() and engine.current_actor() != engine.player:
		var actor := engine.current_actor()
		var t := engine.begin_turn()
		_print_log()
		if not t.get("skip", false):
			engine.enemy_take_turn()
			_last_attacker = actor
			_print_log()
		engine.end_turn()
		_refresh()
		if engine.pending_trauma:
			_resume_after_trauma = "enemy_loop"
			_show_trauma_modal()
			return
	if engine.is_over():
		_finish_combat()
	else:
		_start_player_turn()


# --- Actions ----------------------------------------------------------------

func _on_attack_pressed() -> void:
	if _action_used:
		return
	_close_popup()
	_begin_target_selection({"kind": "attack"})


func _on_abilities_pressed() -> void:
	_open_popup("Abilities", _ability_entries())


func _on_spells_pressed() -> void:
	_open_popup("Spells", _spell_entries())


func _on_items_pressed() -> void:
	_open_popup("Items", _item_entries())


func _ability_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for a in engine.player.abilities:
		if a.is_passive:
			continue
		var cost_bits: Array[String] = []
		if a.slot_cost > 0:
			cost_bits.append("%d slot%s" % [a.slot_cost, "s" if a.slot_cost > 1 else ""])
		cost_bits.append("bonus action" if a.is_bonus_action else "action")
		var label := "%s (%s)" % [a.display_name, ", ".join(cost_bits)]
		var reason := _ability_block_reason(a)
		entries.append({"label": label, "disabled": reason != "", "reason": reason,
			"icon": "", "callback": _choose_ability.bind(a)})
	if entries.is_empty():
		entries.append({"label": "No abilities known", "disabled": true, "reason": "", "icon": "", "callback": Callable()})
	return entries


func _ability_block_reason(a: AbilityData) -> String:
	if a.level_req > RunState.level:
		return "requires level %d" % a.level_req
	if a.once_per_combat and a.id in engine.player.used_once_abilities:
		return "already used"
	if a.slot_cost > engine.player.spell_slots:
		return "not enough slots"
	if a.is_bonus_action and _bonus_used:
		return "bonus action spent"
	if not a.is_bonus_action and _action_used:
		return "action spent"
	return ""


func _spell_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for s in engine.player.known_spells:
		var reason := ""
		if s.slot_cost > engine.player.spell_slots:
			reason = "not enough slots"
		elif _action_used:
			reason = "action spent"
		var label := "%s (%d slot%s, action)" % [s.display_name, s.slot_cost, "s" if s.slot_cost > 1 else ""]
		entries.append({"label": label, "disabled": reason != "", "reason": reason,
			"icon": s.id, "callback": _choose_spell.bind(s)})
	if entries.is_empty():
		entries.append({"label": "No spells known", "disabled": true, "reason": "", "icon": "", "callback": Callable()})
	return entries


func _item_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for item_id in RunState.consumables:
		var c: ConsumableData = ContentDB.get_consumable(item_id)
		if c == null:
			continue
		var reason := ""
		if c.is_bonus_action and _bonus_used:
			reason = "bonus action spent"
		elif not c.is_bonus_action and _action_used:
			reason = "action spent"
		var label := "%s (%s)" % [c.display_name, "bonus action" if c.is_bonus_action else "action"]
		entries.append({"label": label, "disabled": reason != "", "reason": reason,
			"icon": c.id, "callback": _use_item.bind(c)})
	if entries.is_empty():
		entries.append({"label": "No items carried", "disabled": true, "reason": "", "icon": "", "callback": Callable()})
	return entries


func _open_popup(title: String, entries: Array[Dictionary]) -> void:
	for child in _popup_list.get_children():
		child.queue_free()
	var title_label := Label.new()
	title_label.text = title
	title_label.theme_type_variation = "OnPaperLabel"
	title_label.add_theme_font_override("font", UITheme.dice_bold_font())
	title_label.add_theme_font_size_override("font_size", 17)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_popup_list.add_child(title_label)
	for e in entries:
		_popup_list.add_child(_make_popup_row(e))
	var close := Button.new()
	close.text = "Close"
	close.theme_type_variation = "PaperButton"
	close.pressed.connect(_close_popup)
	_popup_list.add_child(close)
	_popup_panel.visible = true


## One popup entry as a holder-cell row: icon + name + cost, greyed with the
## blocking reason appended when unusable.
func _make_popup_row(e: Dictionary) -> Button:
	var b := Button.new()
	var text: String = e["label"]
	if e["disabled"] and e["reason"] != "":
		text += " — " + e["reason"]
	b.text = text
	b.disabled = e["disabled"]
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_stylebox_override("normal", _holder_row(UITheme.TINT_HOLDER))
	b.add_theme_stylebox_override("hover", _holder_row(TINT_ROW_HOVER))
	b.add_theme_stylebox_override("pressed", _holder_row(TINT_ROW_PRESSED))
	b.add_theme_stylebox_override("disabled", _holder_row(TINT_ROW_DISABLED))
	b.add_theme_color_override("font_disabled_color", UITheme.COLOR_INK_DIM)
	var icon_id: String = e.get("icon", "")
	if icon_id != "":
		var tex: Texture2D = IconDB.get_icon(icon_id, 32)
		if tex != null:
			b.icon = tex
			b.expand_icon = false
	if not e["disabled"] and e["callback"] is Callable and e["callback"].is_valid():
		b.pressed.connect(e["callback"])
	return b


func _holder_row(tint: Color) -> StyleBoxTexture:
	var sb := UITheme.holder_stylebox()
	sb.modulate_color = tint
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	return sb


func _close_popup() -> void:
	_popup_panel.visible = false


func _choose_ability(a: AbilityData) -> void:
	_close_popup()
	if a.effect_id in SELF_TARGET_EFFECTS:
		_execute_ability(a, engine.player)
	else:
		_begin_target_selection({"kind": "ability", "data": a})


func _choose_spell(s: SpellData) -> void:
	_close_popup()
	_begin_target_selection({"kind": "spell", "data": s})


func _use_item(c: ConsumableData) -> void:
	_close_popup()
	engine.player_use_consumable(c)
	RunState.consumables.erase(c.id)
	if c.is_bonus_action:
		_bonus_used = true
	else:
		_action_used = true
	_after_player_action()


# --- Targeting --------------------------------------------------------------

func _begin_target_selection(action: Dictionary) -> void:
	_pending_action = action
	_selecting_target = true
	_hint("Choose a target — click an enemy panel.")


func _on_enemy_panel_input(event: InputEvent, enemy: Combatant) -> void:
	if not _selecting_target:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_target_chosen(enemy)


func _target_chosen(enemy: Combatant) -> void:
	if not enemy.is_alive():
		_hint("That enemy is already slain — pick another.")
		return
	_selecting_target = false
	var target := _apply_target_overrides(enemy)
	var action := _pending_action
	_pending_action = {}
	match action.get("kind", ""):
		"attack":
			engine.player_attack(target)
			_action_used = true
			_after_player_action()
		"ability":
			_execute_ability(action["data"], target)
		"spell":
			engine.player_cast(action["data"], target)
			_action_used = true
			_after_player_action()


## Honours threshold effects that override targeting. Returns the actual target.
func _apply_target_overrides(chosen: Combatant) -> Combatant:
	match _turn_effect:
		"paranoid", "frenzied":
			var living: Array[Combatant] = []
			for e in engine.enemies:
				if e.is_alive():
					living.append(e)
			if not living.is_empty():
				var t: Combatant = dice.pick(living)
				if t != chosen:
					_log_line("[%s — the blow lands on %s instead.]" % [_turn_effect.capitalize(), t.display_name])
				return t
		"fixated":
			if _last_attacker != null and _last_attacker.is_alive() and _last_attacker != chosen:
				_log_line("[Fixated — forced to target %s.]" % _last_attacker.display_name)
				return _last_attacker
	return chosen


func _execute_ability(a: AbilityData, target: Combatant) -> void:
	var slots_before := engine.player.spell_slots
	engine.player_ability(a, target)
	# The engine refuses (and logs) unaffordable/used abilities without acting;
	# only consume the action if something actually happened.
	var acted: bool = slots_before != engine.player.spell_slots \
		or a.slot_cost == 0 or a.id in engine.player.used_once_abilities
	if acted:
		if a.is_bonus_action:
			_bonus_used = true
		else:
			_action_used = true
	_after_player_action()


func _after_player_action() -> void:
	_print_log()
	_refresh()
	_hint("")
	if not engine.player.is_alive():
		_finish_combat()
		return
	if engine.pending_trauma:
		_resume_after_trauma = ""
		_show_trauma_modal()
		return
	if engine.is_over():
		_finish_combat()


# --- Trauma modal -----------------------------------------------------------

func _show_trauma_modal() -> void:
	_close_popup()
	_trauma_layer = _make_overlay()

	var centre := VBoxContainer.new()
	centre.set_anchors_preset(Control.PRESET_CENTER)
	centre.grow_horizontal = Control.GROW_DIRECTION_BOTH
	centre.grow_vertical = Control.GROW_DIRECTION_BOTH
	centre.add_theme_constant_override("separation", 14)
	_trauma_layer.add_child(centre)

	centre.add_child(_banner_label(
		"Your resolve shatters — choose your scar.", 18))

	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 14)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	centre.add_child(cards)

	for trauma in Trauma.pick_three(dice):
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(250, 230)
		card.add_theme_stylebox_override("panel", UITheme.paper_panel())
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)
		var name_l := Label.new()
		name_l.text = trauma["name"]
		name_l.theme_type_variation = "OnPaperLabel"
		name_l.add_theme_font_override("font", UITheme.dice_bold_font())
		name_l.add_theme_font_size_override("font_size", 17)
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(name_l)
		var neg := Label.new()
		neg.text = "Curse: " + trauma["negative"]
		neg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		neg.size_flags_vertical = Control.SIZE_EXPAND_FILL
		neg.add_theme_color_override("font_color", INK_RED)
		cv.add_child(neg)
		var pos := Label.new()
		pos.text = "Boon: " + trauma["positive"]
		pos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pos.size_flags_vertical = Control.SIZE_EXPAND_FILL
		pos.add_theme_color_override("font_color", INK_GREEN)
		cv.add_child(pos)
		var accept := Button.new()
		accept.text = "Accept"
		accept.theme_type_variation = "PaperButton"
		accept.pressed.connect(_on_trauma_chosen.bind(trauma["id"]))
		cv.add_child(accept)
		cards.add_child(card)


func _on_trauma_chosen(id: String) -> void:
	engine.resolve_trauma(id)
	if not id in RunState.traumas:
		RunState.traumas.append(id)
	_print_log()
	if _trauma_layer != null:
		_trauma_layer.queue_free()
		_trauma_layer = null
	_refresh()
	var resume := _resume_after_trauma
	_resume_after_trauma = ""
	match resume:
		"enemy_loop":
			_run_enemy_turns()
		"auto_end":
			_on_end_turn_pressed()
		_:
			if engine.is_over():
				_finish_combat()


# --- Combat end -------------------------------------------------------------

func _finish_combat() -> void:
	_refresh()
	_selecting_target = false
	if engine.player_won():
		_show_victory()
	else:
		_show_defeat()


func _sync_run_state() -> void:
	RunState.hp = engine.player.hp
	RunState.spell_slots = engine.player.spell_slots
	for t in engine.player.traumas:
		if not t in RunState.traumas:
			RunState.traumas.append(t)


func _show_victory() -> void:
	_sync_run_state()
	var gold := EncounterBuilder.gold_reward(dice, RunState.pending_node_type)
	RunState.gold += gold

	var xp := NODE_CLEAR_XP
	for e in engine.enemies:
		if e.enemy_data != null:
			xp += e.enemy_data.xp
	RunState.gain_xp(xp)
	RunState.kills += engine.enemies.size()

	var drop: Dictionary = {}
	if dice.range_int(1, 100) <= DROP_CHANCE_PERCENT:
		drop = _roll_drop()

	_result_layer = _make_overlay()
	var centre := _overlay_centre_box(_result_layer)
	centre.add_child(_banner_label("Victory!", 22))
	centre.add_child(_reward_row("gold", "Gold earned: %d" % gold))
	centre.add_child(_reward_row("xp", "XP earned: %d  (level %d)" % [xp, RunState.level]))
	if not drop.is_empty():
		centre.add_child(_reward_row(drop["icon_id"], drop["line"]))
	var cont := Button.new()
	cont.text = "Continue"
	cont.theme_type_variation = "PaperButton"
	cont.pressed.connect(_on_victory_continue)
	centre.add_child(cont)


## Icon + ink text reward line for the victory modal.
func _reward_row(icon_id: String, text: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var icon := _make_icon(icon_id, 24)
	if icon != null:
		row.add_child(icon)
	var l := Label.new()
	l.text = text
	l.theme_type_variation = "OnPaperLabel"
	row.add_child(l)
	return row


## Rolls the victory drop. Returns {} when the pool is empty, otherwise
## {"line": display text, "icon_id": IconDB id of the dropped item}.
func _roll_drop() -> Dictionary:
	var pool: Array = []
	# "scroll_elements" is a no-op drop until the spell-select flow exists
	# (see data/consumables/scroll_elements.tres TODO) — excluded until
	# spell-select flow exists.
	for id in ContentDB.consumables:
		if id == "scroll_elements":
			continue
		pool.append({"kind": "consumable", "id": id})
	for id in ContentDB.weapons:
		pool.append({"kind": "weapon", "id": id})
	if pool.is_empty():
		return {}
	var drop: Dictionary = dice.pick(pool)
	if drop["kind"] == "consumable":
		RunState.consumables.append(drop["id"])
		var c: ConsumableData = ContentDB.get_consumable(drop["id"])
		var line := "Found: %s" % (c.display_name if c != null else drop["id"])
		return {"line": line, "icon_id": drop["id"]}
	else:
		RunState.weapon_id = drop["id"]
		var w: WeaponData = ContentDB.get_weapon(drop["id"])
		var line := "Found and equipped: %s" % (w.display_name if w != null else drop["id"])
		return {"line": line, "icon_id": drop["id"]}


func _on_victory_continue() -> void:
	RunState.pending_encounter = []
	if RunState.pending_node_type == "boss":
		RunState.victory = true
		if FileAccess.file_exists(RUN_END_SCENE):
			RunState.goto_scene(RUN_END_SCENE)
		else:
			print("Boss defeated — run_end scene not built yet; quitting.")
			get_tree().quit()
		return
	if FileAccess.file_exists(MAP_SCENE):
		RunState.goto_scene(MAP_SCENE)
	elif FileAccess.file_exists(MENU_SCENE):
		RunState.goto_scene(MENU_SCENE)
	else:
		print("Combat over — no map or menu scene yet; quitting.")
		get_tree().quit()


func _show_defeat() -> void:
	_sync_run_state()
	RunState.defeat = true
	_result_layer = _make_overlay()
	var centre := _overlay_centre_box(_result_layer)
	centre.add_child(_banner_label("You have fallen.", 20))
	var cont := Button.new()
	cont.text = "Continue"
	cont.theme_type_variation = "PaperButton"
	cont.pressed.connect(_on_defeat_continue)
	centre.add_child(cont)


func _on_defeat_continue() -> void:
	if FileAccess.file_exists(RUN_END_SCENE):
		RunState.goto_scene(RUN_END_SCENE)
	else:
		print("Defeat — run_end scene not built yet; quitting.")
		get_tree().quit()


# --- Overlay helpers --------------------------------------------------------

func _make_overlay() -> Control:
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	add_child(layer)
	return layer


func _overlay_centre_box(layer: Control) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.paper_panel())
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	layer.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	return v
