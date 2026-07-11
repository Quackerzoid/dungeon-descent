extends Control
class_name InventoryPanel
## Pocket inventory overlay (Task 27) — a view-only paper panel opened from
## the map sidebar. Shows equipped gear (weapon / armour / shield) as holder
## cells with Fantasy Icons + dice info, and the consumable pouch as a grid
## of holder cells stacked by id. No equipping from the map in this slice.
## Built entirely in code, matching the other screens/overlays.

const GRID_COLUMNS := 6
const CELL_PX := 52

var _detail_label: Label


func _ready() -> void:
	# _ready runs after this node is already inside a sized parent, where
	# set_anchors_preset would preserve the current (empty) rect by writing
	# compensating offsets — the offsets must be reset too.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()


# --- UI -----------------------------------------------------------------

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel := PaperUI.sheet_panel()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(460, 0)
	add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)

	var banner := PaperUI.banner_label("Inventory", 22)
	v.add_child(banner)

	# --- Equipment ---------------------------------------------------------
	v.add_child(PaperUI.ink_label("Equipment", true))

	var weapon: WeaponData = ContentDB.get_weapon(RunState.weapon_id) if RunState.weapon_id != "" else null
	v.add_child(_equipment_row(
		RunState.weapon_id,
		weapon.display_name if weapon != null else "Bare hands",
		PaperUI.weapon_info(weapon)))

	var armour: ArmourData = ContentDB.get_armour(RunState.armour_id) if RunState.armour_id != "" else null
	v.add_child(_equipment_row(
		RunState.armour_id,
		armour.display_name if armour != null else "No armour",
		PaperUI.armour_info(armour)))

	if RunState.has_shield:
		v.add_child(_equipment_row("shield", "Shield", "+2 defence"))

	# --- Consumables ---------------------------------------------------------
	v.add_child(PaperUI.ink_label("Consumables (%d)" % RunState.consumables.size(), true))

	var stacks := _stacked_consumables()
	if stacks.is_empty():
		v.add_child(PaperUI.ink_label("Your pockets are empty.", true))
	else:
		var grid := GridContainer.new()
		grid.columns = GRID_COLUMNS
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		v.add_child(grid)
		for id in stacks:
			grid.add_child(_consumable_cell(id, stacks[id]))

	_detail_label = PaperUI.ink_label(" ")
	_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_label.custom_minimum_size = Vector2(380, 40)
	v.add_child(_detail_label)

	var close_btn := PaperUI.paper_button("Close", _on_close, Vector2(160, 40))
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(close_btn)


## Holder-cell row: [32px icon] [name in bold ink] ... [info in dim ink].
func _equipment_row(icon_id: String, name_text: String, info_text: String) -> Control:
	var cell := PaperUI.holder_panel()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	cell.add_child(row)

	var icon := PaperUI.make_icon(icon_id, 32)
	if icon != null:
		row.add_child(icon)

	var name_l := PaperUI.ink_bold_label(name_text)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(name_l)

	if info_text != "":
		var info_l := PaperUI.ink_label(info_text, true)
		info_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(info_l)
	return cell


## Consumables stacked by id, preserving first-seen order.
func _stacked_consumables() -> Dictionary:
	var stacks := {}
	for id in RunState.consumables:
		stacks[id] = stacks.get(id, 0) + 1
	return stacks


## Holder-cell grid button: icon + count badge; hover/press shows the ink
## label underneath (tooltip-ish detail line). View-only — no use/equip.
func _consumable_cell(id: String, count: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(CELL_PX, CELL_PX)
	b.add_theme_stylebox_override("normal", PaperUI.holder_row())
	b.add_theme_stylebox_override("hover", PaperUI.holder_row(PaperUI.TINT_ROW_HOVER))
	b.add_theme_stylebox_override("pressed", PaperUI.holder_row(PaperUI.TINT_ROW_PRESSED))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	var tex: Texture2D = IconDB.get_icon(id, 32)
	if tex != null:
		var icon := TextureRect.new()
		icon.texture = tex
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(icon)

	if count > 1:
		var badge := PaperUI.ink_bold_label("x%d" % count, 12)
		badge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		badge.grow_vertical = Control.GROW_DIRECTION_BEGIN
		badge.offset_right = -4
		badge.offset_bottom = -2
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(badge)

	b.mouse_entered.connect(_show_detail.bind(id, count))
	b.pressed.connect(_show_detail.bind(id, count))
	return b


func _show_detail(id: String, count: int) -> void:
	var c: ConsumableData = ContentDB.get_consumable(id)
	var name_text := c.display_name if c != null else id
	var desc := c.description if c != null else ""
	var line := "%s x%d" % [name_text, count]
	if desc != "":
		line += " — %s" % desc
	_detail_label.text = line


# --- Close ------------------------------------------------------------------

func _on_close() -> void:
	queue_free()
