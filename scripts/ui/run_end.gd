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

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.custom_minimum_size = Vector2(360, 0)
	panel.add_child(v)

	var title := Label.new()
	title.text = VICTORY_TITLE if RunState.victory else DEFEAT_TITLE
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_color_override("font_color", UITheme.COLOR_ACCENT_BRIGHT)
	title.add_theme_font_size_override("font_size", 26)
	v.add_child(title)

	v.add_child(HSeparator.new())

	_stat_label(v, "Nodes visited: %d" % RunState.visited_node_ids.size())
	_stat_label(v, "Kills: %d" % RunState.kills)
	_stat_label(v, "Gold: %d" % RunState.gold)
	_stat_label(v, "Level reached: %d" % RunState.level)

	v.add_child(HSeparator.new())

	var traumas_title := Label.new()
	traumas_title.text = "Traumas endured:"
	traumas_title.add_theme_color_override("font_color", UITheme.COLOR_TEXT_DIM)
	v.add_child(traumas_title)

	if RunState.traumas.is_empty():
		_stat_label(v, "None — a clean run.")
	else:
		for trauma_id in RunState.traumas:
			_stat_label(v, "• %s" % _trauma_display_name(trauma_id))

	v.add_child(HSeparator.new())

	var menu_btn := Button.new()
	menu_btn.text = "Return to Main Menu"
	menu_btn.custom_minimum_size = Vector2(0, 40)
	menu_btn.pressed.connect(_on_menu_pressed)
	v.add_child(menu_btn)


func _stat_label(parent: Container, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)


func _trauma_display_name(trauma_id: String) -> String:
	for trauma in Trauma.ALL:
		if trauma["id"] == trauma_id:
			return trauma["name"]
	return trauma_id


# --- Continue ---------------------------------------------------------------

func _on_menu_pressed() -> void:
	RunState.reset()
	RunState.goto_scene(MENU_SCENE)
