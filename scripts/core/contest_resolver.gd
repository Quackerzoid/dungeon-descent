extends RefCounted
class_name ContestResolver

static func attack(dice: Dice, atk_mod: int, def_mod: int, defence_bonus: int = 0) -> Dictionary:
	var atk_roll := dice.d(20)
	var def_roll := dice.d(20)
	var atk_total := atk_roll + atk_mod
	var def_total := def_roll + def_mod + defence_bonus
	var crit := atk_roll == 20
	var fumble := atk_roll == 1
	var hit := crit or (not fumble and atk_total > def_total)
	return {"hit": hit, "crit": crit, "fumble": fumble,
		"atk_roll": atk_roll, "atk_total": atk_total,
		"def_roll": def_roll, "def_total": def_total}

static func damage(dice: Dice, count: int, sides: int, flat: int, crit: bool) -> int:
	if crit:
		return count * sides * 2 + flat
	return maxi(0, dice.roll(count, sides) + flat)

static func apply_dr(dmg: int, dr: int) -> int:
	if dmg <= 0:
		return 0
	return maxi(1, dmg - dr)
