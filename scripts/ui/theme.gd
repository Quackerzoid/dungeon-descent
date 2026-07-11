extends RefCounted
class_name UITheme
## Paper UI theme foundation for Dungeon Descent (Task 24).
## Aged-parchment panels from ToffeeCraft's Paper UI System, kept dark and
## grim: paper sprites are modulated down toward desaturated parchment so the
## overall frame stays near-black with muted paper surfaces. Polymath (dice
## font) is registered as the named theme fonts "dice" / "dice_bold".
##
## Sprite geometry (measured from the source pixels):
## - Panel paper  : Paper UI Pack/Plain/5 Mini Map/1.png (224x224). Front
##   sheet spans 32..191, ornate inner frame at 39..184, corner flourishes
##   reach ~57px in — texture margins 60 keep every corner intact.
## - Log scroll   : Paper UI Pack/Plain/7 Dialogue Box/1.png (656x224),
##   cropped via region_rect to the front sheet band (8,40,640,144) so the
##   tall skewed backing does not eat log space; corner flourishes inside the
##   region reach ~32px — margins 36.
## - Buttons      : Content/4 Buttons/Sliced 10+11+12 (raised) and 13+14+15
##   (pressed) are horizontal 3-slices; they are composed into 48x16 textures
##   at build time. Border is a 1px accent line, drop shadow rows 13..15.
## - Progress bars: Content/3 Progress Bars 2 (red), 5 (orange), 8 (empty
##   track); the 8px bar strip lives at rows 4..11 of the 16px tile, exposed
##   via region_rect(0,4,16,8) with the 1px border lines as margins.
## - Item holder  : Content/5 Holders/5.png (32x32), corner knots reach 10px
##   in — texture margins 10.
## - Header banner: Paper UI Pack/Plain/2 Headers/4.png (448x128); chevron
##   tails end at column 80 from either side, straight body rows 25..96.

# --- Base palette (dark background world, unchanged from Task 14) ---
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

# --- Ink: dark text for use ON paper surfaces ---
const COLOR_INK := Color("2a2118")
const COLOR_INK_DIM := Color("52432f")

# --- Paper modulate tints (multiply cream #ece0c0 down to grim parchment) ---
const TINT_PANEL := Color(0.55, 0.50, 0.44)       # default panels: dark parchment
const TINT_PAPER := Color(0.76, 0.70, 0.60)       # PaperPanel: readable parchment
const TINT_HOLDER := Color(0.62, 0.57, 0.50)      # item cells: slightly inset
const TINT_BTN_NORMAL := Color(0.74, 0.68, 0.58)
const TINT_BTN_HOVER := Color(0.88, 0.82, 0.72)
const TINT_BTN_PRESSED := Color(0.60, 0.55, 0.48)
const TINT_BTN_DISABLED := Color(0.40, 0.39, 0.37)
const TINT_LOG := Color(0.34, 0.31, 0.30)         # combat log: shadowed scroll
const TINT_BAR_BG := Color(0.55, 0.55, 0.55)
const TINT_BAR_HP := Color(0.82, 0.72, 0.72)      # arcade red -> blood red
const TINT_BAR_RESOLVE := Color(0.80, 0.80, 0.78) # orange -> ember amber
const TINT_BANNER := Color(0.70, 0.64, 0.55)

# --- Asset paths ---
const _SPRITES := "res://assets/Paper UI System v1.1/Sprites/"
const PATH_PAPER_PANEL := _SPRITES + "Paper UI Pack/Plain/5 Mini Map/1.png"
const PATH_LOG_PAPER := _SPRITES + "Paper UI Pack/Plain/7 Dialogue Box/1.png"
const PATH_HOLDER := _SPRITES + "Content/5 Holders/5.png"
const PATH_BUTTON_SLICE := _SPRITES + "Content/4 Buttons/Sliced/%d.png"
const PATH_BAR_FILL_HP := _SPRITES + "Content/3 Progress Bars/2.png"
const PATH_BAR_FILL_RESOLVE := _SPRITES + "Content/3 Progress Bars/5.png"
const PATH_BAR_BG := _SPRITES + "Content/3 Progress Bars/8.png"
const PATH_BANNER := _SPRITES + "Paper UI Pack/Plain/2 Headers/4.png"
const PATH_FONT_DICE := "res://assets/Dice Font/Polymath.otf"
const PATH_FONT_DICE_BOLD := "res://assets/Dice Font/Polymath-Bold.otf"

## Composed button textures, keyed by state; built once per session.
static var _tex_cache: Dictionary = {}


static func build() -> Theme:
	var t := Theme.new()

	# Named dice fonts (body text keeps the engine default font).
	t.set_font("dice", "Fonts", dice_font())
	t.set_font("dice_bold", "Fonts", dice_bold_font())

	# Panels: paper nine-patch, modulated to dark parchment.
	t.set_stylebox("panel", "Panel", _paper_box(TINT_PANEL))
	t.set_stylebox("panel", "PanelContainer", _paper_box(TINT_PANEL))

	# PaperPanel variation: brighter parchment surface for dark-ink content.
	t.set_type_variation("PaperPanel", "Panel")
	t.set_stylebox("panel", "PaperPanel", paper_panel())

	# Buttons: composed 3-slice paper buttons; ink text on parchment.
	t.set_stylebox("normal", "Button", _button_box(false, TINT_BTN_NORMAL))
	t.set_stylebox("hover", "Button", _button_box(false, TINT_BTN_HOVER))
	t.set_stylebox("pressed", "Button", _button_box(true, TINT_BTN_PRESSED))
	t.set_stylebox("disabled", "Button", _button_box(false, TINT_BTN_DISABLED))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", COLOR_INK)
	t.set_color("font_hover_color", "Button", COLOR_INK)
	t.set_color("font_pressed_color", "Button", COLOR_INK)
	t.set_color("font_focus_color", "Button", COLOR_INK)
	t.set_color("font_disabled_color", "Button", COLOR_TEXT_DIM)
	t.set_type_variation("PaperButton", "Button")

	# Labels: light text stays the default for the dark background world.
	t.set_color("font_color", "Label", COLOR_TEXT)

	# OnPaperLabel variation: dark-brown ink for labels sitting on paper.
	t.set_type_variation("OnPaperLabel", "Label")
	t.set_color("font_color", "OnPaperLabel", COLOR_INK)
	t.set_type_variation("OnPaperLabelDim", "Label")
	t.set_color("font_color", "OnPaperLabelDim", COLOR_INK_DIM)

	# RichTextLabel: keep the dark flat default (non-paper areas); the combat
	# log opts into the paper scroll via style_combat_log().
	t.set_color("default_color", "RichTextLabel", COLOR_TEXT)
	var log_bg := _flat(Color("100e12"), Color("2c2830"), 1)
	log_bg.content_margin_left = 8
	log_bg.content_margin_right = 8
	log_bg.content_margin_top = 6
	log_bg.content_margin_bottom = 6
	t.set_stylebox("normal", "RichTextLabel", log_bg)

	# Progress bars: paper-pack bar strips. HP (blood red) by default;
	# resolve bars override per-node via style_resolve_bar().
	t.set_stylebox("background", "ProgressBar", _bar_box(PATH_BAR_BG, TINT_BAR_BG))
	t.set_stylebox("fill", "ProgressBar", _bar_box(PATH_BAR_FILL_HP, TINT_BAR_HP))
	t.set_color("font_color", "ProgressBar", COLOR_TEXT)

	return t


# --- Named font helpers ---

static func dice_font() -> FontFile:
	return load(PATH_FONT_DICE) as FontFile


static func dice_bold_font() -> FontFile:
	return load(PATH_FONT_DICE_BOLD) as FontFile


# --- Stylebox helpers for screens ---

## Bright(er) parchment panel — pair with OnPaperLabel ink text.
static func paper_panel() -> StyleBoxTexture:
	return _paper_box(TINT_PAPER)


## Single inventory-grid cell (32x32 item holder with corner knots).
static func holder_stylebox() -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(PATH_HOLDER)
	sb.set_texture_margin_all(10)
	sb.modulate_color = TINT_HOLDER
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


## Ribbon header banner (448x128, chevron tails kept in the side margins).
static func banner_stylebox() -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(PATH_BANNER)
	sb.texture_margin_left = 84
	sb.texture_margin_right = 84
	sb.texture_margin_top = 28
	sb.texture_margin_bottom = 34
	sb.modulate_color = TINT_BANNER
	sb.content_margin_left = 92
	sb.content_margin_right = 92
	sb.content_margin_top = 32
	sb.content_margin_bottom = 44
	return sb


static func banner_texture() -> Texture2D:
	return load(PATH_BANNER)


## Shadowed paper-scroll background for the combat log.
static func combat_log_stylebox() -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(PATH_LOG_PAPER)
	# Crop to the front sheet band; the full sprite carries a tall skewed
	# backing sheet that would waste vertical log space.
	sb.region_rect = Rect2(8, 40, 640, 144)
	sb.set_texture_margin_all(36)
	sb.modulate_color = TINT_LOG
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 20
	sb.content_margin_bottom = 20
	return sb


# --- Per-node styling helpers ---

static func style_resolve_bar(bar: ProgressBar) -> void:
	bar.add_theme_stylebox_override("fill", _bar_box(PATH_BAR_FILL_RESOLVE, TINT_BAR_RESOLVE))
	bar.add_theme_color_override("font_color", COLOR_TEXT)


## Applies the dice font and a subtle paper-scroll background to the combat
## log. Colours pushed via BBCode keep working against the dark scroll.
static func style_combat_log(log: RichTextLabel) -> void:
	var dice := dice_font()
	var dice_bold := dice_bold_font()
	if dice != null:
		log.add_theme_font_override("normal_font", dice)
	if dice_bold != null:
		log.add_theme_font_override("bold_font", dice_bold)
	log.add_theme_font_size_override("normal_font_size", 15)
	log.add_theme_font_size_override("bold_font_size", 15)
	log.add_theme_stylebox_override("normal", combat_log_stylebox())


# --- Internal builders ---

static func _paper_box(tint: Color) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(PATH_PAPER_PANEL)
	sb.set_texture_margin_all(60)
	sb.modulate_color = tint
	sb.content_margin_left = 46
	sb.content_margin_right = 46
	sb.content_margin_top = 46
	sb.content_margin_bottom = 46
	return sb


static func _bar_box(path: String, tint: Color) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(path)
	sb.region_rect = Rect2(0, 4, 16, 8)
	sb.texture_margin_left = 2
	sb.texture_margin_right = 2
	sb.texture_margin_top = 1
	sb.texture_margin_bottom = 1
	sb.modulate_color = tint
	return sb


static func _button_box(pressed: bool, tint: Color) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = _button_texture(pressed)
	sb.texture_margin_left = 6
	sb.texture_margin_right = 6
	sb.texture_margin_top = 4 if pressed else 2
	sb.texture_margin_bottom = 2 if pressed else 4
	sb.modulate_color = tint
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 7 if pressed else 5
	sb.content_margin_bottom = 5 if pressed else 7
	return sb


## The pack ships buttons as horizontal 3-slices (left cap / middle / right
## cap); compose them into one 48x16 nine-patch texture. 10+11+12 = raised
## (drop shadow under the face), 13+14+15 = pressed (face shifted down 2px).
static func _button_texture(pressed: bool) -> ImageTexture:
	var key := "btn_pressed" if pressed else "btn_normal"
	if _tex_cache.has(key):
		return _tex_cache[key]
	var slices := [13, 14, 15] if pressed else [10, 11, 12]
	var composed := Image.create(48, 16, false, Image.FORMAT_RGBA8)
	for i in slices.size():
		var tex: Texture2D = load(PATH_BUTTON_SLICE % slices[i])
		var src: Image = tex.get_image()
		if src.get_format() != Image.FORMAT_RGBA8:
			src.convert(Image.FORMAT_RGBA8)
		composed.blit_rect(src, Rect2i(0, 0, 16, 16), Vector2i(i * 16, 0))
	var out := ImageTexture.create_from_image(composed)
	_tex_cache[key] = out
	return out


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
