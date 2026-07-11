extends Control
## Main menu (Task 15) — entry point of the game. Lets the player start a
## new run (optionally with a fixed seed) or quit.

const CHARACTER_CREATION_SCENE := "res://scenes/character_creation.tscn"

var _seed_edit: LineEdit


func _ready() -> void:
	theme = UITheme.build()
	_build_ui()


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = UITheme.COLOR_BACKGROUND
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var centre := VBoxContainer.new()
	centre.set_anchors_preset(Control.PRESET_CENTER)
	centre.grow_horizontal = Control.GROW_DIRECTION_BOTH
	centre.grow_vertical = Control.GROW_DIRECTION_BOTH
	centre.add_theme_constant_override("separation", 14)
	centre.custom_minimum_size = Vector2(360, 0)
	add_child(centre)

	var title := Label.new()
	title.text = "DUNGEON DESCENT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", UITheme.COLOR_ACCENT_BRIGHT)
	title.add_theme_font_size_override("font_size", 40)
	centre.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Descend. Fight. Fracture. Few climb back out whole."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_color_override("font_color", UITheme.COLOR_TEXT_DIM)
	centre.add_child(subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 10)
	centre.add_child(spacer)

	var seed_row := HBoxContainer.new()
	seed_row.add_theme_constant_override("separation", 8)
	seed_row.alignment = BoxContainer.ALIGNMENT_CENTER
	centre.add_child(seed_row)

	var seed_label := Label.new()
	seed_label.text = "Seed:"
	seed_row.add_child(seed_label)

	_seed_edit = LineEdit.new()
	_seed_edit.placeholder_text = "blank = random"
	_seed_edit.custom_minimum_size = Vector2(180, 0)
	seed_row.add_child(_seed_edit)

	var new_run_btn := Button.new()
	new_run_btn.text = "New Run"
	new_run_btn.custom_minimum_size = Vector2(0, 40)
	new_run_btn.pressed.connect(_on_new_run_pressed)
	centre.add_child(new_run_btn)

	var quit_btn := Button.new()
	quit_btn.text = "Quit"
	quit_btn.custom_minimum_size = Vector2(0, 40)
	quit_btn.pressed.connect(_on_quit_pressed)
	centre.add_child(quit_btn)


func _on_new_run_pressed() -> void:
	var seed_text := _seed_edit.text.strip_edges()
	RunState.pending_seed = int(seed_text) if seed_text.is_valid_int() else -1
	if FileAccess.file_exists(CHARACTER_CREATION_SCENE):
		RunState.goto_scene(CHARACTER_CREATION_SCENE)
	else:
		push_warning("MainMenu: character_creation.tscn not found.")


func _on_quit_pressed() -> void:
	get_tree().quit()
