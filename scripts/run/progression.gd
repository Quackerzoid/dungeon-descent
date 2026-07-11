extends RefCounted
class_name Progression
## Pure XP/level-up math (GDD §14), kept separate from RunState so it can be
## unit-tested without autoloads being available (`-s` headless test mode).

const MAX_LEVEL := 10

## XP required to advance FROM (level-1) TO `level`. Per GDD §14: L2 costs 100,
## then +50 per subsequent level (L3=150 ... L10=500).
static func xp_needed(level: int) -> int:
	return 100 + 50 * (level - 2)

## Total cumulative XP needed to go from level 1 to `level`.
static func cumulative_xp(level: int) -> int:
	var total := 0
	for l in range(2, level + 1):
		total += xp_needed(l)
	return total

## Applies `xp_gained` on top of the current level/xp, walking through as many
## level-ups as the XP total supports (capped at MAX_LEVEL). Returns a
## Dictionary describing the result:
##   level, xp (remainder), levelled (bool), hp_gain (int), slot_gain (int),
##   pending_choices (Array[int] of levels crossed that are choice levels)
static func apply_xp(level: int, xp: int, xp_gained: int, end_stat: int,
		slot_levels: Array, choice_levels: Array) -> Dictionary:
	var new_level := level
	var new_xp := xp + xp_gained
	var hp_gain := 0
	var slot_gain := 0
	var pending_choices: Array[int] = []
	var levelled := false

	while new_level < MAX_LEVEL and new_xp >= xp_needed(new_level + 1):
		new_xp -= xp_needed(new_level + 1)
		new_level += 1
		levelled = true
		hp_gain += end_stat
		if slot_levels.has(new_level):
			slot_gain += 1
		if choice_levels.has(new_level):
			pending_choices.append(new_level)

	return {
		"level": new_level,
		"xp": new_xp,
		"levelled": levelled,
		"hp_gain": hp_gain,
		"slot_gain": slot_gain,
		"pending_choices": pending_choices,
	}
