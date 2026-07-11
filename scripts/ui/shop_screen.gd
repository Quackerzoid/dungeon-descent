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
var _services_box: VBoxContainer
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

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 24
	root.offset_top = 24
	root.offset_right = -24
	root.offset_bottom = -24
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	var title := Label.new()
	title.text = "The Merchant's Wares"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", UITheme.COLOR_ACCENT_BRIGHT)
	root.add_child(title)

	_gold_label = Label.new()
	_gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_gold_label)

	_stock_box = VBoxContainer.new()
	_stock_box.add_theme_constant_override("separation", 4)
	root.add_child(_stock_box)

	root.add_child(HSeparator.new())

	_services_box = VBoxContainer.new()
	_services_box.add_theme_constant_override("separation", 4)
	root.add_child(_services_box)

	var leave_btn := Button.new()
	leave_btn.text = "Leave"
	leave_btn.pressed.connect(_on_leave)
	root.add_child(leave_btn)

	_refresh()


func _refresh() -> void:
	_gold_label.text = "Gold: %d" % RunState.gold

	for child in _stock_box.get_children():
		child.queue_free()
	_stock_buttons.clear()

	for i in _stock.size():
		var item: Dictionary = _stock[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_stock_box.add_child(row)

		var label := Label.new()
		label.text = _item_label(item)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)

		var btn := Button.new()
		var bought: bool = _bought.get(i, false)
		btn.text = "Bought" if bought else "Buy (%dg)" % item["price"]
		btn.disabled = bought or RunState.gold < item["price"]
		btn.pressed.connect(_on_buy.bind(i))
		row.add_child(btn)
		_stock_buttons[i] = btn

	for child in _services_box.get_children():
		child.queue_free()

	_add_service_button(_services_box, "Full HP restore (%dg)" % FULL_HEAL_PRICE, FULL_HEAL_PRICE, _on_buy_full_heal)
	_add_service_button(_services_box, "%d%% Resolve restore (%dg)" % [RESOLVE_RESTORE_PERCENT, RESOLVE_RESTORE_PRICE], RESOLVE_RESTORE_PRICE, _on_buy_resolve_restore)


func _add_service_button(parent: Container, text: String, price: int, handler: Callable) -> void:
	var btn := Button.new()
	btn.text = text
	btn.disabled = RunState.gold < price
	btn.pressed.connect(handler)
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
