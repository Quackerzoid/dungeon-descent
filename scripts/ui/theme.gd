extends RefCounted
class_name UITheme
## Programmatic dark theme for Dungeon Descent's UI (Task 14).
## Near-black background, parchment text, blood-red accents.

const COLOR_BACKGROUND := Color("141216")
const COLOR_PANEL := Color("1e1b21")
const COLOR_PANEL_LIGHT := Color("262229")
const COLOR_TEXT := Color("cdc6b8")
const COLOR_TEXT_DIM := Color("8a857a")
const COLOR_DISABLED := Color("5d5a54")
const COLOR_ACCENT := Color("7a2222")
const COLOR_ACCENT_BRIGHT := Color("a03030")
const COLOR_HP := Color("a03030")
const COLOR_HP_BG := Color("3a1616")
const COLOR_RESOLVE := Color("9db8cc")
const COLOR_RESOLVE_BG := Color("232c33")


static func build() -> Theme:
	var t := Theme.new()

	# Panels
	var panel := _flat(COLOR_PANEL, COLOR_ACCENT, 1)
	t.set_stylebox("panel", "Panel", panel)
	t.set_stylebox("panel", "PanelContainer", panel)

	# Buttons
	t.set_stylebox("normal", "Button", _flat(COLOR_PANEL_LIGHT, COLOR_ACCENT, 1))
	t.set_stylebox("hover", "Button", _flat(Color("332d38"), COLOR_ACCENT_BRIGHT, 1))
	t.set_stylebox("pressed", "Button", _flat(COLOR_ACCENT, COLOR_ACCENT_BRIGHT, 1))
	t.set_stylebox("disabled", "Button", _flat(Color("1a181d"), Color("39363c"), 1))
	t.set_color("font_color", "Button", COLOR_TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", COLOR_TEXT)
	t.set_color("font_disabled_color", "Button", COLOR_DISABLED)

	# Labels
	t.set_color("font_color", "Label", COLOR_TEXT)

	# RichTextLabel (combat log)
	t.set_color("default_color", "RichTextLabel", COLOR_TEXT)
	var log_bg := _flat(Color("100e12"), Color("2c2830"), 1)
	log_bg.content_margin_left = 8
	log_bg.content_margin_right = 8
	log_bg.content_margin_top = 6
	log_bg.content_margin_bottom = 6
	t.set_stylebox("normal", "RichTextLabel", log_bg)

	# Progress bars — HP by default; resolve bars override per-node.
	t.set_stylebox("background", "ProgressBar", _flat(COLOR_HP_BG, Color("000000"), 0))
	t.set_stylebox("fill", "ProgressBar", _flat(COLOR_HP, Color("000000"), 0))
	t.set_color("font_color", "ProgressBar", COLOR_TEXT)

	return t


static func style_resolve_bar(bar: ProgressBar) -> void:
	bar.add_theme_stylebox_override("background", _flat(COLOR_RESOLVE_BG, Color("000000"), 0))
	bar.add_theme_stylebox_override("fill", _flat(COLOR_RESOLVE, Color("000000"), 0))
	bar.add_theme_color_override("font_color", Color("18202a"))


static func _flat(bg: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_border_width_all(border_width)
	sb.border_color = border
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb
