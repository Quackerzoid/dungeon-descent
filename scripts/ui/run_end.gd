extends Control
## RunEnd scene (Task 18) — the run's final screen. Shows a victory variant
## when the Floor 1 boss is defeated (RunState.victory) or a defeat variant
## when the player falls (RunState.defeat). Either way it summarises the run
## and returns to the main menu, resetting RunState for the next run.

const MENU_SCENE := "res://scenes/main_menu.tscn"

const VICTORY_TITLE := "Floor 1 cleared — the Caverns await..."
const DEFEAT_TITLE := "You have fallen in the Upper Dungeon..."


func _ready() -> void:
	theme = UITheme.build()
	_debug_boot_if_needed()
	_build_ui()


# --- Boot ---------------------------------------------------------------

## Lets this scene boot standalone (F6/CLI) without a live run: defaults to
## a victory summary so the scene can be inspected on its own.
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
	RunState.visited_node_ids = [1, 2, 3, 4, 5]
	RunState.kills = 7
	RunState.gold = 120
	RunState.traumas = []
	RunState.victory = true


# --- UI -------------------------------------------------------------------

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = UITheme.COLOR_BACKGROUND
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Run summary on a paper sheet (Task 27): banner verdict, icon stat rows.
	var panel := PaperUI.sheet_panel()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.custom_minimum_size = Vector2(420, 0)
	panel.add_child(v)

	var title := PaperUI.banner_label(VICTORY_TITLE if RunState.victory else DEFEAT_TITLE, 20)
	if not RunState.victory:
		title.add_theme_color_override("font_color", PaperUI.INK_RED)
	v.add_child(title)

	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", 4)
	v.add_child(stats)
	_stat_row(stats, "map", "Nodes visited: %d" % RunState.visited_node_ids.size())
	_stat_row(stats, "node_combat", "Kills: %d" % RunState.kills)
	_stat_row(stats, "gold", "Gold: %d" % RunState.gold)
	_stat_row(stats, "xp", "Level reached: %d" % RunState.level)

	v.add_child(HSeparator.new())

	v.add_child(PaperUI.icon_row("resolve", "Traumas endured:", 22, true))
	if RunState.traumas.is_empty():
		v.add_child(PaperUI.ink_label("None — a clean run.", true))
	else:
		for trauma_id in RunState.traumas:
			var t := PaperUI.ink_label("• %s" % _trauma_display_name(trauma_id))
			t.add_theme_color_override("font_color", PaperUI.INK_RED)
			v.add_child(t)

	var menu_btn := PaperUI.paper_button("Return to Main Menu", _on_menu_pressed, Vector2(240, 42))
	menu_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(menu_btn)


func _stat_row(parent: Container, icon_id: String, text: String) -> void:
	parent.add_child(PaperUI.icon_row(icon_id, text, 24, true))


func _trauma_display_name(trauma_id: String) -> String:
	for trauma in Trauma.ALL:
		if trauma["id"] == trauma_id:
			return trauma["name"]
	return trauma_id


# --- Continue ---------------------------------------------------------------

func _on_menu_pressed() -> void:
	RunState.reset()
	RunState.goto_scene(MENU_SCENE)
