extends RefCounted
class_name SpriteDB
## Resolves battlefield sprite textures for combatants (Task 21).
##
## Drop-in convention for the "32rogues" pack (32x32 pixel art by Seth) —
## see assets/32rogues/README.md. Resolution order for a combatant id:
##   1. res://assets/32rogues/<id>.png            (individual sprite file)
##   2. ATLAS_MAP[id] -> AtlasTexture              (32x32 cell of a spritesheet)
##   3. null                                       (caller shows tinted placeholder)
## Missing files never error — everything is gated on ResourceLoader.exists.

## The 32rogues pack sprites face LEFT natively. If your sprites face right,
## flip this to false — it is the only line that controls sprite mirroring.
const PACK_FACES_LEFT := true

const ASSET_DIR := "res://assets/32rogues"
const TILE := 32

## id -> {sheet: String, x: int, y: int}  (x/y are 32x32 GRID coordinates,
## i.e. column/row in the sheet, not pixels). Uncomment a row and fill in the
## real x/y once you know where the sprite sits in the sheet.
const ATLAS_MAP: Dictionary = {
	# --- Classes (rogues.png) -------------------------------------------
	# "warrior":          {"sheet": "res://assets/32rogues/rogues.png", "x": 0, "y": 0},
	# "archer":           {"sheet": "res://assets/32rogues/rogues.png", "x": 0, "y": 0},
	# "mage":             {"sheet": "res://assets/32rogues/rogues.png", "x": 0, "y": 0},
	# "priest":           {"sheet": "res://assets/32rogues/rogues.png", "x": 0, "y": 0},
	# "paladin":          {"sheet": "res://assets/32rogues/rogues.png", "x": 0, "y": 0},
	# --- Goblins (monsters.png) -----------------------------------------
	# "goblin_warrior":   {"sheet": "res://assets/32rogues/monsters.png", "x": 0, "y": 0},
	# "goblin_archer":    {"sheet": "res://assets/32rogues/monsters.png", "x": 0, "y": 0},
	# "goblin_shaman":    {"sheet": "res://assets/32rogues/monsters.png", "x": 0, "y": 0},
	# "goblin_brute":     {"sheet": "res://assets/32rogues/monsters.png", "x": 0, "y": 0},
	# "goblin_berserker": {"sheet": "res://assets/32rogues/monsters.png", "x": 0, "y": 0},
	# "goblin_king":      {"sheet": "res://assets/32rogues/monsters.png", "x": 0, "y": 0},
	# --- Beasts (animals.png) -------------------------------------------
	# "giant_rat":        {"sheet": "res://assets/32rogues/animals.png", "x": 0, "y": 0},
	# "snake":            {"sheet": "res://assets/32rogues/animals.png", "x": 0, "y": 0},
	# "wolf":             {"sheet": "res://assets/32rogues/animals.png", "x": 0, "y": 0},
	# "giant_wolf":       {"sheet": "res://assets/32rogues/animals.png", "x": 0, "y": 0},
	# "dire_wolf":        {"sheet": "res://assets/32rogues/animals.png", "x": 0, "y": 0},
	# "giant_spider":     {"sheet": "res://assets/32rogues/animals.png", "x": 0, "y": 0},
	# "giant_centipede":  {"sheet": "res://assets/32rogues/animals.png", "x": 0, "y": 0},
	# "bear":             {"sheet": "res://assets/32rogues/animals.png", "x": 0, "y": 0},
	# --- Cultists (monsters.png) ----------------------------------------
	# "cultist_initiate": {"sheet": "res://assets/32rogues/monsters.png", "x": 0, "y": 0},
	# "cultist_acolyte":  {"sheet": "res://assets/32rogues/monsters.png", "x": 0, "y": 0},
	# "cultist_zealot":   {"sheet": "res://assets/32rogues/monsters.png", "x": 0, "y": 0},
	# "cultist_hexer":    {"sheet": "res://assets/32rogues/monsters.png", "x": 0, "y": 0},
	# "cult_ritualist":   {"sheet": "res://assets/32rogues/monsters.png", "x": 0, "y": 0},
	# "corrupted_knight": {"sheet": "res://assets/32rogues/monsters.png", "x": 0, "y": 0},
	# "ogre":             {"sheet": "res://assets/32rogues/monsters.png", "x": 0, "y": 0},
}


## Returns a Texture2D for the combatant id, or null when no art is available
## (caller falls back to the tinted ColorRect placeholder).
static func get_texture(id: String) -> Texture2D:
	if id == "":
		return null
	var individual := "%s/%s.png" % [ASSET_DIR, id]
	if ResourceLoader.exists(individual, "Texture2D"):
		return load(individual)
	if ATLAS_MAP.has(id):
		var entry: Dictionary = ATLAS_MAP[id]
		var sheet_path: String = entry.get("sheet", "")
		if sheet_path != "" and ResourceLoader.exists(sheet_path, "Texture2D"):
			var atlas := AtlasTexture.new()
			atlas.atlas = load(sheet_path)
			atlas.region = Rect2(
				int(entry.get("x", 0)) * TILE, int(entry.get("y", 0)) * TILE,
				TILE, TILE)
			return atlas
	return null
