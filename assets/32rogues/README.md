# 32rogues sprite drop-in

Temporary battlefield art for the combat scene uses the **32rogues** pack
(32x32 pixel art by Seth). Drop the pack's files into this folder
(`assets/32rogues/`) — no code changes are required for option A below.

Resolution order (see `scripts/ui/sprite_db.gd`):

1. **Individual PNG named after the id** — `assets/32rogues/<id>.png`
   (a single 32x32 sprite). If a file with the right name exists it wins.
2. **Spritesheet + ATLAS_MAP** — drop the sheets (`rogues.png`,
   `monsters.png`, `animals.png`, ...) into this folder, then open
   `scripts/ui/sprite_db.gd`, uncomment the row for each id in `ATLAS_MAP`
   and fill in its `x`/`y` **grid** coordinates (column/row of the 32x32
   cell, not pixels — the top-left sprite is x 0, y 0).
3. **Neither present** — the UI falls back to the tinted colour placeholder,
   so missing art never breaks anything.

Facing: the pack sprites are assumed to face **left** natively. The game
flips the player sprite so it faces right. If your sprites actually face
right, set `PACK_FACES_LEFT := false` in `scripts/ui/sprite_db.gd` (one line).

Sprites render at 3x with nearest-neighbour filtering, so raw 32x32 PNGs look
crisp — no pre-scaling needed.

## Ids the game looks up

Classes (player sprite, picked by `RunState.class_id`):

- `warrior`, `archer`, `mage`, `priest`, `paladin`

Enemies (picked by `EnemyData.id`; summoned adds reuse `goblin_warrior`):

- Goblins: `goblin_warrior`, `goblin_archer`, `goblin_shaman`,
  `goblin_brute`, `goblin_berserker`, `goblin_king`
- Beasts: `giant_rat`, `snake`, `wolf`, `giant_wolf`, `dire_wolf`,
  `giant_spider`, `giant_centipede`, `bear`
- Cultists: `cultist_initiate`, `cultist_acolyte`, `cultist_zealot`,
  `cultist_hexer`, `cult_ritualist`, `corrupted_knight`, `ogre`

Example (option A): rename a goblin sprite to `goblin_warrior.png` and drop
it here — it appears in the next combat, no other steps.
