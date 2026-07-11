extends Control
## Shop scene (Task 17) — stocks 2 random weapons + 1 random armour + 3
## random consumables (rolled via RunState.dice), plus two paid services.
## All Floor-1 slice content is Common tier, so gear is priced flat until
## higher rarities exist (GDD §28: Uncommon 60g, Rare 140g).

const MAP_SCENE := "res://scenes/map_view.tscn"
const NODE_CLEAR_XP := 15
const GEAR_PRICE := 25  # TODO: rarity-based pricing (Uncommon 60, Rare 140) once higher tiers exist
const FULL_HEAL_PRICE := 40
const RESOLVE_RESTORE_PRICE := 50
const RESOLVE_RESTORE_PERCENT := 25

var _stock: Array[Dictionary] = []  # {"kind": "weapon"|"armour"|"consumable", "id": String, "price": int}
var _bought := {}  # index -> true
var _gold_label: Label
var _stock_box: VBoxContainer
var _services_box: HBoxContainer
var _stock_buttons := {}


func _ready() -> void:
	theme = UITheme.build()
	_debug_boot_if_needed()
	_roll_stock()
	_build_ui()


# --- Boot -------------------------------------------------------------------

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
	RunState.gold = 100


# --- Stock ------------------------------------------------------------------

func _roll_stock() -> void:
	_stock.clear()
	_bought.clear()
	var dice: Dice = RunState.dice if RunState.dice != null else Dice.new()

	# Sample without replacement so stock never contains duplicate ids; if the
	# pool is smaller than the requested count, just stock fewer entries.
	var weapon_ids: Array = _sample_without_replacement(dice, ContentDB.weapons.keys(), 2)
	for id in weapon_ids:
		_stock.append({"kind": "weapon", "id": id, "price": GEAR_PRICE})

	var armour_ids: Array = _sample_without_replacement(dice, ContentDB.armours.keys(), 1)
	for id in armour_ids:
		_stock.append({"kind": "armour", "id": id, "price": GEAR_PRICE})

	# "scroll_elements" is a no-op purchase until the spell-select flow exists
	# (see data/consumables/scroll_elements.tres TODO) — excluded until
	# spell-select flow exists.
	var consumable_pool: Array = ContentDB.consumables.keys()
	consumable_pool.erase("scroll_elements")
	var consumable_ids: Array = _sample_without_replacement(dice, consumable_pool, 3)
	for id in consumable_ids:
		var c: ConsumableData = ContentDB.get_consumable(id)
		_stock.append({"kind": "consumable", "id": id, "price": c.price if c != null else 0})


## Picks up to `count` distinct entries from `pool` (order not preserved).
## If pool.size() < count, returns fewer entries instead of duplicating any.
func _sample_without_replacement(dice: Dice, pool: Array, count: int) -> Array:
	var remaining := pool.duplicate()
	var picked: Array = []
	for i in min(count, remaining.size()):
		var idx := dice.range_int(0, remaining.size() - 1)
		picked.append(remaining[idx])
		remaining.remove_at(idx)
	return picked


# --- UI -----------------------------------------------------------------

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = UITheme.COLOR_BACKGROUND
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Centered paper sheet holding the whole shop (Task 27).
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var panel := PaperUI.sheet_panel()
	panel.custom_minimum_size = Vector2(640, 0)
	centre.add_child(panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	panel.add_child(root)

	# Header row: title banner beside the prominent gold banner (coin +
	# dice-bold amount) — side by side to keep the sheet inside 648px.
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(header)

	var title := PaperUI.banner_label("The Merchant's Wares", 22)
	var title_box := UITheme.banner_stylebox()
	title_box.content_margin_top = 24
	title_box.content_margin_bottom = 36
	title.add_theme_stylebox_override("normal", title_box)
	header.add_child(title)

	var gold_banner := PanelContainer.new()
	var gold_box := UITheme.banner_stylebox()
	gold_box.content_margin_top = 24
	gold_box.content_margin_bottom = 36
	gold_banner.add_theme_stylebox_override("panel", gold_box)
	gold_banner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	header.add_child(gold_banner)
	var gold_row := HBoxContainer.new()
	gold_row.add_theme_constant_override("separation", 8)
	gold_row.alignment = BoxContainer.ALIGNMENT_CENTER
	gold_banner.add_child(gold_row)
	var coin := PaperUI.make_icon("gold", 24)
	if coin != null:
		gold_row.add_child(coin)
	_gold_label = PaperUI.ink_bold_label("", 18)
	_gold_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gold_row.add_child(_gold_label)

	_stock_box = VBoxContainer.new()
	_stock_box.add_theme_constant_override("separation", 6)
	root.add_child(_stock_box)

	root.add_child(PaperUI.ink_label("Services", true))

	_services_box = HBoxContainer.new()
	_services_box.add_theme_constant_override("separation", 8)
	root.add_child(_services_box)

	var leave_btn := PaperUI.paper_button("Leave", _on_leave, Vector2(180, 40))
	leave_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	root.add_child(leave_btn)

	_refresh()


func _refresh() -> void:
	_gold_label.text = "%d gold" % RunState.gold

	for child in _stock_box.get_children():
		child.queue_free()
	_stock_buttons.clear()

	for i in _stock.size():
		var item: Dictionary = _stock[i]
		# Stock row as a holder cell: icon, name (bold ink), info (dim ink),
		# price with coin icon, Buy paper button.
		var cell := PaperUI.holder_panel()
		_stock_box.add_child(cell)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		cell.add_child(row)

		var icon := PaperUI.make_icon(item["id"], 32)
		if icon != null:
			row.add_child(icon)

		var name_l := PaperUI.ink_bold_label(_item_label(item))
		name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(name_l)

		var info_l := PaperUI.ink_label(_item_info(item), true)
		info_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		info_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(info_l)

		var price_row := PaperUI.icon_row("gold", "%d" % item["price"], 18, true)
		price_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(price_row)

		var bought: bool = _bought.get(i, false)
		var btn := PaperUI.paper_button("Bought" if bought else "Buy", _on_buy.bind(i), Vector2(90, 36))
		btn.disabled = bought or RunState.gold < item["price"]
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(btn)
		_stock_buttons[i] = btn

	for child in _services_box.get_children():
		child.queue_free()

	_add_service_button(_services_box, "Full HP restore (%dg)" % FULL_HEAL_PRICE, FULL_HEAL_PRICE, _on_buy_full_heal, "hp")
	_add_service_button(_services_box, "%d%% Resolve restore (%dg)" % [RESOLVE_RESTORE_PERCENT, RESOLVE_RESTORE_PRICE], RESOLVE_RESTORE_PRICE, _on_buy_resolve_restore, "resolve")


func _add_service_button(parent: Container, text: String, price: int, handler: Callable, icon_id: String = "") -> void:
	var btn := PaperUI.paper_button(text, handler, Vector2(0, 38))
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if icon_id != "":
		var tex: Texture2D = IconDB.get_icon(icon_id, 16)
		if tex != null:
			btn.icon = tex
			btn.expand_icon = false
	btn.disabled = RunState.gold < price
	parent.add_child(btn)


func _item_label(item: Dictionary) -> String:
	match item["kind"]:
		"weapon":
			var w: WeaponData = ContentDB.get_weapon(item["id"])
			return "Weapon: %s" % (w.display_name if w != null else item["id"])
		"armour":
			var a: ArmourData = ContentDB.get_armour(item["id"])
			return "Armour: %s" % (a.display_name if a != null else item["id"])
		"consumable":
			var c: ConsumableData = ContentDB.get_consumable(item["id"])
			return "Item: %s" % (c.display_name if c != null else item["id"])
	return item["id"]


## Dim-ink secondary line: dice info for gear, description for consumables.
func _item_info(item: Dictionary) -> String:
	match item["kind"]:
		"weapon":
			return PaperUI.weapon_info(ContentDB.get_weapon(item["id"]))
		"armour":
			return PaperUI.armour_info(ContentDB.get_armour(item["id"]))
		"consumable":
			var c: ConsumableData = ContentDB.get_consumable(item["id"])
			return c.description if c != null else ""
	return ""


# --- Buying ---------------------------------------------------------------

func _on_buy(index: int) -> void:
	if _bought.get(index, false):
		return
	var item: Dictionary = _stock[index]
	if RunState.gold < item["price"]:
		return
	RunState.gold -= item["price"]
	_bought[index] = true
	match item["kind"]:
		"weapon":
			RunState.weapon_id = item["id"]
		"armour":
			RunState.armour_id = item["id"]
		"consumable":
			RunState.consumables.append(item["id"])
	_refresh()


func _on_buy_full_heal() -> void:
	if RunState.gold < FULL_HEAL_PRICE:
		return
	RunState.gold -= FULL_HEAL_PRICE
	RunState.full_heal()
	_refresh()


func _on_buy_resolve_restore() -> void:
	if RunState.gold < RESOLVE_RESTORE_PRICE:
		return
	if RunState.resolve == null:
		return
	RunState.gold -= RESOLVE_RESTORE_PRICE
	var amount := int(RunState.resolve.max_value * RESOLVE_RESTORE_PERCENT / 100.0)
	RunState.resolve.restore(amount)
	_refresh()


# --- Leave ------------------------------------------------------------------

func _on_leave() -> void:
	RunState.gain_xp(NODE_CLEAR_XP)
	RunState.goto_scene(MAP_SCENE)
