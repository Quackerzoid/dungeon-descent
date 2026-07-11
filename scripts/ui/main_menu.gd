extends Control
## Main menu (Task 15, Paper UI reskin Task 25) — entry point of the game.
## Lets the player start a new run (optionally with a fixed seed) or quit.
## Visuals: near-black background, title on a paper ribbon banner, paper
## buttons, seed input on a small paper holder panel, and the five class
## sprites as a decorative row. Functionality unchanged.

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
	centre.custom_minimum_size = Vector2(420, 0)
	add_child(centre)

	# Title on the paper ribbon banner, dark ink + dice font.
	var banner := PanelContainer.new()
	banner.add_theme_stylebox_override("panel", UITheme.banner_stylebox())
	banner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	centre.add_child(banner)

	var title := Label.new()
	title.text = "DUNGEON DESCENT"
	title.theme_type_variation = "OnPaperLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", UITheme.dice_bold_font())
	title.add_theme_font_size_override("font_size", 36)
	banner.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Descend. Fight. Fracture. Few climb back out whole."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_color_override("font_color", UITheme.COLOR_TEXT_DIM)
	centre.add_child(subtitle)

	# Decorative row: the five playable class sprites (32rogues pack).
	centre.add_child(_make_class_sprite_row())

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	centre.add_child(spacer)

	# Seed input on a small paper holder panel.
	var seed_panel := PanelContainer.new()
	var seed_box := UITheme.holder_stylebox()
	seed_box.content_margin_left = 14
	seed_box.content_margin_right = 14
	seed_box.content_margin_top = 8
	seed_box.content_margin_bottom = 8
	seed_panel.add_theme_stylebox_override("panel", seed_box)
	seed_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	centre.add_child(seed_panel)

	var seed_row := HBoxContainer.new()
	seed_row.add_theme_constant_override("separation", 8)
	seed_row.alignment = BoxContainer.ALIGNMENT_CENTER
	seed_panel.add_child(seed_row)

	var seed_label := Label.new()
	seed_label.text = "Seed:"
	seed_label.theme_type_variation = "OnPaperLabel"
	seed_row.add_child(seed_label)

	_seed_edit = LineEdit.new()
	_seed_edit.placeholder_text = "blank = random"
	_seed_edit.custom_minimum_size = Vector2(180, 0)
	seed_row.add_child(_seed_edit)

	var new_run_btn := Button.new()
	new_run_btn.text = "New Run"
	new_run_btn.theme_type_variation = "PaperButton"
	new_run_btn.add_theme_font_override("font", UITheme.dice_bold_font())
	new_run_btn.add_theme_font_size_override("font_size", 18)
	new_run_btn.custom_minimum_size = Vector2(280, 44)
	new_run_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	new_run_btn.pressed.connect(_on_new_run_pressed)
	centre.add_child(new_run_btn)

	var quit_btn := Button.new()
	quit_btn.text = "Quit"
	quit_btn.theme_type_variation = "PaperButton"
	quit_btn.custom_minimum_size = Vector2(280, 40)
	quit_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quit_btn.pressed.connect(_on_quit_pressed)
	centre.add_child(quit_btn)


## Small decorative row of the five playable class sprites.
func _make_class_sprite_row() -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)

	var ids: Array[String] = []
	for id in ContentDB.classes:
		ids.append(id)
	ids.sort()

	for id in ids:
		var tex: Texture2D = SpriteDB.get_texture(id)
		if tex == null:
			continue
		var rect := TextureRect.new()
		rect.texture = tex
		rect.custom_minimum_size = Vector2(64, 64)
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rect.modulate = Color(0.88, 0.85, 0.82)  # dimmed: decoration, not focus
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(rect)
	return row


func _on_new_run_pressed() -> void:
	var seed_text := _seed_edit.text.strip_edges()
	RunState.pending_seed = int(seed_text) if seed_text.is_valid_int() else -1
	if FileAccess.file_exists(CHARACTER_CREATION_SCENE):
		RunState.goto_scene(CHARACTER_CREATION_SCENE)
	else:
		push_warning("MainMenu: character_creation.tscn not found.")


func _on_quit_pressed() -> void:
	get_tree().quit()
