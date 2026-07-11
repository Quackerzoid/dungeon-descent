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
## Verified for Task 22 by zooming into archer sprites (rogues.png "ranger",
## monsters.png "goblin archer" and "skeleton archer"): each bow's draw hand
## is on the right with the bow/arrowhead to the left, i.e. the character is
## shooting (and therefore facing) left — confirming true is correct here.
const PACK_FACES_LEFT := true

const ASSET_DIR := "res://assets/32rogues"
const TILE := 32

## id -> {sheet: String, x: int, y: int}  (x/y are 32x32 GRID coordinates,
## i.e. column/row in the sheet, not pixels).
##
## Coordinates were derived from the sheets' .txt descriptors ("ROW.LETTER.
## name", 1-based row, a=leftmost column) and cross-checked by rendering an
## annotated, upscaled copy of each sheet and visually matching cells (Task
## 22). IMPORTANT: monsters.png matches its .txt row numbers exactly with no
## gaps, but rogues.txt and animals.txt both contain off-by-one row-number
## typos partway through (a row-continuation entry is mislabeled with the
## next row number, e.g. rogues.txt's "6.f. warlock" actually sits in row 5,
## and animals.txt's "3.c. orangutan" actually sits in row 2 — every row
## after that point in animals.txt is printed one higher than its real
## pixel row). The x/y below are the verified real grid positions, not a
## blind transcription of the .txt row numbers; see the trailing comment on
## each entry for the .txt label it was matched against.
const ATLAS_MAP: Dictionary = {
	# --- Classes (rogues.png) -------------------------------------------
	"warrior":          {"sheet": "res://assets/32rogues/rogues.png", "x": 0, "y": 1},  # rogues.txt 2.a "knight"
	"archer":           {"sheet": "res://assets/32rogues/rogues.png", "x": 2, "y": 0},  # rogues.txt 1.c "ranger"
	"mage":             {"sheet": "res://assets/32rogues/rogues.png", "x": 1, "y": 4},  # rogues.txt 5.b "male wizard"
	"priest":           {"sheet": "res://assets/32rogues/rogues.png", "x": 1, "y": 2},  # rogues.txt 3.b "priest"
	"paladin":          {"sheet": "res://assets/32rogues/rogues.png", "x": 4, "y": 2},  # rogues.txt 3.e "templar"
	# --- Goblins (monsters.png) -----------------------------------------
	"goblin_warrior":   {"sheet": "res://assets/32rogues/monsters.png", "x": 2, "y": 0},  # monsters.txt 1.c "goblin"
	"goblin_archer":    {"sheet": "res://assets/32rogues/monsters.png", "x": 5, "y": 0},  # monsters.txt 1.f "goblin archer"
	"goblin_shaman":    {"sheet": "res://assets/32rogues/monsters.png", "x": 6, "y": 0},  # monsters.txt 1.g "goblin mage"
	"goblin_brute":     {"sheet": "res://assets/32rogues/monsters.png", "x": 7, "y": 0},  # monsters.txt 1.h "goblin brute"
	"goblin_berserker": {"sheet": "res://assets/32rogues/monsters.png", "x": 3, "y": 0},  # monsters.txt 1.d "orc blademaster" (no dedicated berserker sprite; closest aggressive melee goblinoid)
	"goblin_king":      {"sheet": "res://assets/32rogues/monsters.png", "x": 4, "y": 0},  # monsters.txt 1.e "orc warchief"
	# --- Beasts (animals.png / monsters.png) -----------------------------
	"giant_rat":        {"sheet": "res://assets/32rogues/monsters.png", "x": 11, "y": 6}, # monsters.txt 7.l "giant rat"
	"snake":            {"sheet": "res://assets/32rogues/animals.png", "x": 0, "y": 7},   # animals.txt printed "9.a. snake" but real pixel row is 8 (1-based) -- verified visually
	"wolf":             {"sheet": "res://assets/32rogues/animals.png", "x": 6, "y": 4},   # animals.txt printed "6.g. wolf" but real pixel row is 5 (1-based) -- verified visually
	"giant_wolf":       {"sheet": "res://assets/32rogues/monsters.png", "x": 5, "y": 6},  # monsters.txt 7.f "lycanthrope" (larger wolf-monster, distinct from wolf/dire_wolf)
	"dire_wolf":        {"sheet": "res://assets/32rogues/monsters.png", "x": 10, "y": 6}, # monsters.txt 7.k "warg/dire wolf"
	"giant_spider":     {"sheet": "res://assets/32rogues/monsters.png", "x": 8, "y": 6},  # monsters.txt 7.i "giant spider"
	"giant_centipede":  {"sheet": "res://assets/32rogues/monsters.png", "x": 0, "y": 6},  # monsters.txt 7.a "giant centipede"
	"bear":             {"sheet": "res://assets/32rogues/animals.png", "x": 0, "y": 0},   # animals.txt 1.a "grizzly bear"
	# --- Cultists (rogues.png / monsters.png) ----------------------------
	"cultist_initiate": {"sheet": "res://assets/32rogues/rogues.png", "x": 0, "y": 2},    # rogues.txt 3.a "monk"
	"cultist_acolyte":  {"sheet": "res://assets/32rogues/rogues.png", "x": 5, "y": 2},    # rogues.txt 3.f "schema monk"
	"cultist_zealot":   {"sheet": "res://assets/32rogues/monsters.png", "x": 3, "y": 5},  # monsters.txt 6.d "cultist"
	"cultist_hexer":    {"sheet": "res://assets/32rogues/monsters.png", "x": 4, "y": 5},  # monsters.txt 6.e "hag/witch"
	"cult_ritualist":   {"sheet": "res://assets/32rogues/rogues.png", "x": 6, "y": 2},    # rogues.txt 3.g "elder schema monk"
	"corrupted_knight": {"sheet": "res://assets/32rogues/monsters.png", "x": 3, "y": 4},  # monsters.txt 5.d "death knight"
	"ogre":             {"sheet": "res://assets/32rogues/monsters.png", "x": 0, "y": 1},  # monsters.txt 2.a "ettin"
}


## id -> resolved Texture2D, so repeat get_texture() calls for the same
## combatant (rebuilt enemy rows, refreshes) reuse the texture instead of
## re-loading files / re-allocating AtlasTextures each time.
static var _tex_cache: Dictionary = {}


## Returns a Texture2D for the combatant id, or null when no art is available
## (caller falls back to the tinted ColorRect placeholder).
static func get_texture(id: String) -> Texture2D:
	if id == "":
		return null
	if _tex_cache.has(id):
		return _tex_cache[id]
	var individual := "%s/%s.png" % [ASSET_DIR, id]
	if ResourceLoader.exists(individual, "Texture2D"):
		var tex := load(individual) as Texture2D
		_tex_cache[id] = tex
		return tex
	if ATLAS_MAP.has(id):
		var entry: Dictionary = ATLAS_MAP[id]
		var sheet_path: String = entry.get("sheet", "")
		if sheet_path != "" and ResourceLoader.exists(sheet_path, "Texture2D"):
			var atlas := AtlasTexture.new()
			atlas.atlas = load(sheet_path)
			atlas.region = Rect2(
				int(entry.get("x", 0)) * TILE, int(entry.get("y", 0)) * TILE,
				TILE, TILE)
			_tex_cache[id] = atlas
			return atlas
	return null
