extends RefCounted
class_name PaperUI
## Shared Paper UI builders for the map / node / run-end screens (Task 27).
## Mirrors the conventions established in combat_screen.gd (Task 26): bright
## paper sheets with content margins trimmed to the ruled inner frame, ribbon
## banner headers in dice-bold ink, holder-cell rows with 32px Fantasy Icons,
## and dark ink text on paper surfaces.

const INK_RED := UITheme.COLOR_ACCENT   # dark red ink (traps, curses, defeat)
const INK_GREEN := Color("2f4c26")      # dark green ink (gains, boons)

const TINT_ROW_HOVER := Color(0.78, 0.72, 0.62)
const TINT_ROW_PRESSED := Color(0.50, 0.46, 0.40)
const TINT_ROW_DISABLED := Color(0.52, 0.49, 0.44)


## Bright paper sheet with content margins trimmed to the ruled inner frame
## (the stock 46px margins waste too much space on compact panels; the frame
## line sits at 39px, so 40/42 stays inside it). Same as combat's _paper_sheet.
static func paper_sheet() -> StyleBoxTexture:
	var sb := UITheme.paper_panel()
	sb.content_margin_left = 42
	sb.content_margin_right = 42
	sb.content_margin_top = 40
	sb.content_margin_bottom = 40
	return sb


## PanelContainer already dressed as a bright paper sheet.
static func sheet_panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", paper_sheet())
	return p


## Fantasy-Icons TextureRect at `px` square, or null when the id is unmapped.
static func make_icon(id: String, px: int) -> TextureRect:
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
static func banner_label(text: String, font_size: int = 20) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = "OnPaperLabel"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", UITheme.dice_bold_font())
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_stylebox_override("normal", UITheme.banner_stylebox())
	l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return l


## Dark-ink label for paper surfaces; `dim` uses the lighter sepia ink.
static func ink_label(text: String, dim: bool = false, font_size: int = 0) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = "OnPaperLabelDim" if dim else "OnPaperLabel"
	if font_size > 0:
		l.add_theme_font_size_override("font_size", font_size)
	return l


## Dice-bold ink label (names, numbers with weight).
static func ink_bold_label(text: String, font_size: int = 16) -> Label:
	var l := ink_label(text)
	l.add_theme_font_override("font", UITheme.dice_bold_font())
	l.add_theme_font_size_override("font_size", font_size)
	return l


static func paper_button(text: String, handler: Callable, min_size := Vector2.ZERO) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = "PaperButton"
	if min_size != Vector2.ZERO:
		b.custom_minimum_size = min_size
	if handler.is_valid():
		b.pressed.connect(handler)
	return b


## Holder-cell stylebox (32x32 paper item cell) with a row-friendly tint.
static func holder_row(tint: Color = UITheme.TINT_HOLDER) -> StyleBoxTexture:
	var sb := UITheme.holder_stylebox()
	sb.modulate_color = tint
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	return sb


## PanelContainer dressed as a holder cell (inset paper cell look).
static func holder_panel(tint: Color = UITheme.TINT_HOLDER) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", holder_row(tint))
	return p


## HBox of [32px icon] [ink text]; tolerates unmapped icon ids (text only).
static func icon_row(icon_id: String, text: String, px: int = 32, bold: bool = false) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var icon := make_icon(icon_id, px)
	if icon != null:
		row.add_child(icon)
	var l := ink_bold_label(text) if bold else ink_label(text)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	return row


## Full-screen dim + centered paper sheet; returns the content VBox.
## The overlay Control is added to `parent` and returned via `out_layer[0]`
## when a 1-element array is passed (so callers can free it later).
static func modal_sheet(parent: Control, out_layer: Array = []) -> VBoxContainer:
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	parent.add_child(layer)
	if out_layer.size() == 1:
		out_layer[0] = layer

	var panel := sheet_panel()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	layer.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	return v


## Weapon dice summary, e.g. "2d6+1 slash" / "1d8 pierce, ranged".
static func weapon_info(w: WeaponData) -> String:
	if w == null:
		return ""
	var dice := "%dd%d" % [w.dice_count, w.dice_sides]
	if w.flat_bonus != 0:
		dice += "%+d" % w.flat_bonus
	var bits: Array[String] = ["%s %s" % [dice, w.damage_type]]
	if w.two_handed:
		bits.append("two-handed")
	if w.ranged:
		bits.append("ranged")
	return ", ".join(bits)


## Armour summary, e.g. "DR 2, DEX -1".
static func armour_info(a: ArmourData) -> String:
	if a == null:
		return ""
	var s := "DR %d" % a.dr
	if a.dex_penalty != 0:
		s += ", DEX -%d" % a.dex_penalty
	return s
