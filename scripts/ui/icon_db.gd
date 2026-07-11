extends RefCounted
class_name IconDB
## Resolves item / spell / HUD icon textures from the "Fantasy Icons" pack
## (assets/Fantasy Icons, 2192 icons). Task 23.
##
## The pack ships each icon at three sizes under Separated Files/, with a
## size-specific filename prefix but a SHARED index N (verified by rendering
## fbN next to fcN for several ids):
##   16x16/faN.png    32x32/fbN.png    64x64/fcN.png
## MAP stores the index N per game id; get_icon() builds the path for the
## requested size. Every entry below was verified visually by rendering the
## individual 64x64 file (Task 23). Missing files never error — everything
## is gated on ResourceLoader.exists; callers get null and show a fallback.

const ASSET_DIR := "res://assets/Fantasy Icons/Separated Files"

## Icon size -> filename prefix used by the pack for that size.
const SIZE_PREFIX: Dictionary = {16: "fa", 32: "fb", 64: "fc"}

## Game id -> icon index N in the Fantasy Icons pack.
const MAP: Dictionary = {
	# --- Weapons (data/weapons) ------------------------------------------
	"dagger":            1441,  # short iron dagger, orange cross-guard
	"shortsword":        1445,  # iron sword with wide ornate guard
	"rapier":            1453,  # very thin straight iron blade
	"club":              1765,  # studded wooden club
	"mace":              1506,  # morning star (spiked ball head)
	"hand_axe":          1457,  # small one-handed iron axe
	"one_handed_sword":  1447,  # mid-length iron sword, plain crossguard
	"longsword":         1448,  # long straight iron sword
	"claymore":          1510,  # big two-handed sword, angled
	"battle_axe":        1466,  # double-headed iron axe
	"colossal_sword":    1736,  # massive broad silver blade (fills the cell)
	"short_bow":         1483,  # simple curved wooden bow
	"longbow":           1515,  # large strung recurve bow
	"crossbow":          1481,  # wooden crossbow, iron limbs
	"wand":              1489,  # stubby wand with red gem tip
	"staff":             1497,  # long staff topped with red gem
	# --- Armours (data/armours) ------------------------------------------
	"clothing":          1857,  # plain blue cloth shirt
	"light_armour":      2019,  # brown leather jerkin with shoulder straps
	"medium_armour":     1821,  # silver chainmail vest (diamond weave)
	"heavy_armour":      2049,  # grey steel plate cuirass with straps
	# --- Consumables (data/consumables) -----------------------------------
	"lesser_health_potion":  275,   # small red potion, round bottom
	"health_potion":         280,   # medium round red potion
	"greater_health_potion": 288,   # large corked red potion
	"antidote":              121,   # green bottle
	"bomb":                  764,   # black bomb with lit fuse
	"bandage":               305,   # plain rolled tan cloth (unmarked roll)
	"scroll_elements":       309,   # tan scroll with lattice rune
	# --- Spells (data/spells) ---------------------------------------------
	# Fire
	"ember_bolt":        994,   # small fire bolt / streaking ember
	"ignite":            993,   # single flame
	"fireball":          1008,  # blazing fire orb
	# Lightning
	"spark":             1025,  # yellow lightning bolt
	"overcharge":        1040,  # crackling charged orb
	"thunder_strike":    1031,  # storm cloud with lightning strike
	# Water
	"water_jet":         819,   # curling blue water jet
	"soak":              823,   # blue splash with bubbles
	"tidal_crush":       1738,  # big cresting wave
	# Ice
	"frost_shard":       1010,  # streaking ice shard bolt
	"deep_chill":        1024,  # crystal frozen in an ice cube
	"glacial_lance":     1023,  # erupting ice pillar
	# --- HUD / misc --------------------------------------------------------
	"gold":              131,   # gold coin
	"xp":                12,    # yellow star
	"hp":                659,   # red heart
	"resolve":           660,   # brain
	"shield":            2113,  # round wooden shield (warrior offhand)
	# --- Map node types (Task 27; verified visually from contact sheets) ----
	"node_combat":       729,   # crossed grey swords
	"node_elite":        673,   # skull and crossbones
	"node_rest":         911,   # campfire on stones
	"node_event":        13,    # orange question mark
	"node_shop":         158,   # brown coin pouch
	"node_treasure":     6,     # closed wooden chest
	"node_boss":         1292,  # large menacing skull face
	"map":               308,   # parchment map with diamond marker
}


## id+size -> loaded Texture2D, so repeat get_icon() calls for the same icon
## (common across popup rows / refreshes) reuse the texture instead of
## re-loading it from disk each time.
static var _tex_cache: Dictionary = {}


static func has_icon(id: String) -> bool:
	return MAP.has(id)


## Returns the icon texture for `id` at `size` px (16, 32 or 64),
## or null when the id is unmapped or the file is missing.
static func get_icon(id: String, size: int = 32) -> Texture2D:
	if not MAP.has(id) or not SIZE_PREFIX.has(size):
		return null
	var key := "%s@%d" % [id, size]
	if _tex_cache.has(key):
		return _tex_cache[key]
	var path := "%s/%dx%d/%s%d.png" % [ASSET_DIR, size, size, SIZE_PREFIX[size], MAP[id]]
	if not ResourceLoader.exists(path, "Texture2D"):
		return null
	var tex := load(path) as Texture2D
	_tex_cache[key] = tex
	return tex
