extends SceneTree
## Headless check of the paper UI theme foundation (Task 24): named dice
## fonts load, texture styleboxes are non-null with sane nine-patch geometry
## (nonzero margins, a positive stretchable centre region, region_rect inside
## the texture), and the paper type variations are registered.
## Run: godot --headless -s res://tools/theme_check.gd

var _fails := 0


func _check(cond: bool, what: String) -> void:
	if cond:
		print("  ok: %s" % what)
	else:
		_fails += 1
		printerr("  FAIL: %s" % what)


func _check_texture_box(sb: StyleBox, what: String) -> void:
	_check(sb != null, "%s stylebox is non-null" % what)
	if sb == null:
		return
	_check(sb is StyleBoxTexture, "%s is a StyleBoxTexture" % what)
	if not (sb is StyleBoxTexture):
		return
	var tb := sb as StyleBoxTexture
	_check(tb.texture != null, "%s texture loaded" % what)
	_check(tb.texture_margin_left > 0 and tb.texture_margin_right > 0
		and tb.texture_margin_top > 0 and tb.texture_margin_bottom > 0,
		"%s has nonzero texture margins" % what)
	if tb.texture == null:
		return
	# Distortion guard: the nine-patch centre region must be positive.
	var size := tb.region_rect.size
	if size == Vector2.ZERO:
		size = tb.texture.get_size()
	_check(size.x - tb.texture_margin_left - tb.texture_margin_right > 0,
		"%s has a positive horizontal stretch region" % what)
	_check(size.y - tb.texture_margin_top - tb.texture_margin_bottom > 0,
		"%s has a positive vertical stretch region" % what)
	if tb.region_rect.size != Vector2.ZERO:
		var full := Rect2(Vector2.ZERO, tb.texture.get_size())
		_check(full.encloses(tb.region_rect),
			"%s region_rect fits inside the texture" % what)


func _initialize() -> void:
	print("Theme check: paper UI foundation")

	var t: Theme = UITheme.build()
	_check(t != null, "UITheme.build() returns a Theme")

	# Named dice fonts.
	var dice: FontFile = UITheme.dice_font()
	var dice_bold: FontFile = UITheme.dice_bold_font()
	_check(dice != null, "dice_font() (Polymath) loads")
	_check(dice_bold != null, "dice_bold_font() (Polymath-Bold) loads")
	_check(t.has_font("dice", "Fonts") and t.get_font("dice", "Fonts") != null,
		"theme registers named font 'dice'")
	_check(t.has_font("dice_bold", "Fonts") and t.get_font("dice_bold", "Fonts") != null,
		"theme registers named font 'dice_bold'")

	# Panel + variation styleboxes.
	_check_texture_box(t.get_stylebox("panel", "Panel"), "Panel/panel")
	_check_texture_box(t.get_stylebox("panel", "PanelContainer"), "PanelContainer/panel")
	_check_texture_box(t.get_stylebox("panel", "PaperPanel"), "PaperPanel/panel")

	# Buttons: all four states.
	for state in ["normal", "hover", "pressed", "disabled"]:
		_check_texture_box(t.get_stylebox(state, "Button"), "Button/%s" % state)

	# Progress bars.
	_check_texture_box(t.get_stylebox("background", "ProgressBar"), "ProgressBar/background")
	_check_texture_box(t.get_stylebox("fill", "ProgressBar"), "ProgressBar/fill")

	# Type variations registered against the right base types.
	_check(t.get_type_variation_base("PaperPanel") == &"Panel",
		"PaperPanel is a Panel variation")
	_check(t.get_type_variation_base("PaperButton") == &"Button",
		"PaperButton is a Button variation")
	_check(t.get_type_variation_base("OnPaperLabel") == &"Label",
		"OnPaperLabel is a Label variation")
	_check(t.get_color("font_color", "OnPaperLabel") == UITheme.COLOR_INK,
		"OnPaperLabel uses dark ink text")

	# Screen-facing helpers.
	_check_texture_box(UITheme.paper_panel(), "paper_panel()")
	_check_texture_box(UITheme.holder_stylebox(), "holder_stylebox()")
	_check_texture_box(UITheme.banner_stylebox(), "banner_stylebox()")
	_check_texture_box(UITheme.combat_log_stylebox(), "combat_log_stylebox()")
	_check(UITheme.banner_texture() != null, "banner_texture() loads")

	# Combat log styling helper applies dice font + paper scroll.
	var log := RichTextLabel.new()
	UITheme.style_combat_log(log)
	_check(log.get_theme_font("normal_font") == dice,
		"style_combat_log applies the dice font")
	_check(log.get_theme_font("bold_font") == dice_bold,
		"style_combat_log applies the bold dice font")
	_check(log.get_theme_font_size("normal_font_size") >= 14,
		"combat log font size is readable (>= 14)")
	_check(log.has_theme_stylebox_override("normal"),
		"style_combat_log applies a background stylebox")
	log.free()

	# Resolve bar override keeps working.
	var bar := ProgressBar.new()
	UITheme.style_resolve_bar(bar)
	_check(bar.has_theme_stylebox_override("fill"), "style_resolve_bar overrides fill")
	bar.free()

	if _fails == 0:
		print("THEME CHECK PASS")
	else:
		printerr("THEME CHECK FAIL (%d)" % _fails)
	quit(1 if _fails > 0 else 0)
