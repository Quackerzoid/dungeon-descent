extends SceneTree
## Headless check that SpriteDB.ATLAS_MAP resolves real textures for every
## battle sprite id, and that each AtlasTexture region stays inside its
## sheet's pixel bounds (Task 22).
## Run: godot --headless -s res://tools/sprite_check.gd

const IDS := [
	# Classes
	"warrior", "archer", "mage", "priest", "paladin",
	# Goblins
	"goblin_warrior", "goblin_archer", "goblin_shaman", "goblin_brute",
	"goblin_berserker", "goblin_king",
	# Beasts
	"giant_rat", "snake", "wolf", "giant_wolf", "dire_wolf",
	"giant_spider", "giant_centipede", "bear",
	# Cultists
	"cultist_initiate", "cultist_acolyte", "cultist_zealot", "cultist_hexer",
	"cult_ritualist", "corrupted_knight", "ogre",
]

var _fails := 0


func _check(cond: bool, what: String) -> void:
	if cond:
		print("  ok: %s" % what)
	else:
		_fails += 1
		printerr("  FAIL: %s" % what)


func _initialize() -> void:
	print("Sprite check: SpriteDB.ATLAS_MAP (%d ids)" % IDS.size())

	_check(IDS.size() == 26, "expected id count is 26 (got %d)" % IDS.size())

	for id in IDS:
		_check(SpriteDB.ATLAS_MAP.has(id), "ATLAS_MAP has entry for '%s'" % id)

		var tex: Texture2D = SpriteDB.get_texture(id)
		_check(tex != null, "get_texture('%s') returns non-null" % id)

		if SpriteDB.ATLAS_MAP.has(id):
			var entry: Dictionary = SpriteDB.ATLAS_MAP[id]
			var sheet_path: String = entry.get("sheet", "")
			var sheet_tex: Texture2D = load(sheet_path) if sheet_path != "" else null
			_check(sheet_tex != null, "'%s' sheet loads (%s)" % [id, sheet_path])
			if sheet_tex != null and tex is AtlasTexture:
				var atlas := tex as AtlasTexture
				var region: Rect2 = atlas.region
				var sheet_size: Vector2 = sheet_tex.get_size()
				var in_bounds: bool = (
					region.position.x >= 0 and region.position.y >= 0
					and region.position.x + region.size.x <= sheet_size.x
					and region.position.y + region.size.y <= sheet_size.y
				)
				_check(in_bounds,
					"'%s' region %s within sheet bounds %s" % [id, region, sheet_size])
				_check(region.size == Vector2(SpriteDB.TILE, SpriteDB.TILE),
					"'%s' region is a single %dx%d cell" % [id, SpriteDB.TILE, SpriteDB.TILE])

	if _fails == 0:
		print("SPRITE CHECK PASS")
	else:
		printerr("SPRITE CHECK FAIL (%d)" % _fails)
	quit(1 if _fails > 0 else 0)
