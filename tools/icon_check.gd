extends SceneTree
## Headless check that IconDB.MAP resolves real textures for every icon id
## at both 32px and 64px, and that every index is within the pack's range
## (Task 23).
## Run: godot --headless -s res://tools/icon_check.gd

## Ids sourced from data/{weapons,armours,consumables,spells} plus HUD extras.
const IDS := [
	# Weapons
	"dagger", "shortsword", "rapier", "club", "mace", "hand_axe",
	"one_handed_sword", "longsword", "claymore", "battle_axe",
	"colossal_sword", "short_bow", "longbow", "crossbow", "wand", "staff",
	# Armours
	"clothing", "light_armour", "medium_armour", "heavy_armour",
	# Consumables
	"lesser_health_potion", "health_potion", "greater_health_potion",
	"antidote", "bomb", "bandage", "scroll_elements",
	# Spells
	"ember_bolt", "ignite", "fireball",
	"spark", "overcharge", "thunder_strike",
	"water_jet", "soak", "tidal_crush",
	"frost_shard", "deep_chill", "glacial_lance",
	# HUD / misc
	"gold", "xp", "hp", "resolve", "shield",
	# Map node types (Task 27)
	"node_combat", "node_elite", "node_rest", "node_event",
	"node_shop", "node_treasure", "node_boss", "map",
]

var _fails := 0


func _check(cond: bool, what: String) -> void:
	if cond:
		print("  ok: %s" % what)
	else:
		_fails += 1
		printerr("  FAIL: %s" % what)


func _initialize() -> void:
	print("Icon check: IconDB.MAP (%d ids)" % IDS.size())

	_check(IDS.size() == 52, "expected id count is 52 (got %d)" % IDS.size())
	_check(IconDB.MAP.size() == IDS.size(),
		"MAP has no extra/missing entries (MAP=%d, IDS=%d)" % [IconDB.MAP.size(), IDS.size()])

	for id in IDS:
		_check(IconDB.has_icon(id), "has_icon('%s')" % id)
		if not IconDB.MAP.has(id):
			continue
		var n: int = IconDB.MAP[id]
		_check(n >= 1 and n <= 2192, "'%s' index %d in [1, 2192]" % [id, n])
		for size in [32, 64]:
			var tex: Texture2D = IconDB.get_icon(id, size)
			_check(tex != null, "get_icon('%s', %d) returns non-null" % [id, size])
			if tex != null:
				_check(int(tex.get_size().x) == size,
					"'%s' %dpx texture is %dpx wide (got %d)" % [id, size, size, int(tex.get_size().x)])

	# Unknown ids and sizes fail soft (null), never error.
	_check(IconDB.get_icon("no_such_id") == null, "unknown id returns null")
	_check(IconDB.get_icon("dagger", 48) == null, "unsupported size returns null")
	_check(not IconDB.has_icon("no_such_id"), "has_icon is false for unknown id")

	if _fails == 0:
		print("ICON CHECK PASS")
	else:
		printerr("ICON CHECK FAIL (%d)" % _fails)
	quit(1 if _fails > 0 else 0)
