extends RefCounted
class_name StatusEngine

const STATIC_CHARGE_THRESHOLD := 5
const BURNING_DURATION := 3
const DRENCHED_DURATION := 3
const CHILLED_DURATION := 2
const FROZEN_DURATION := 1
const FROZEN_DISCHARGE_DURATION := 2
const BLEEDING_MAX_STACKS := 3

static func apply(statuses: Dictionary, status: String, dice: Dice, ctx := {}) -> Array[String]:
	var lines: Array[String] = []

	match status:
		"drenched":
			if statuses.has("burning"):
				statuses.erase("burning")
				lines.append("Drenched extinguishes Burning!")
			statuses["drenched"] = DRENCHED_DURATION
			lines.append("Drenched applied!")
		"chilled":
			if statuses.has("drenched"):
				statuses.erase("drenched")
				statuses["frozen"] = FROZEN_DURATION
				lines.append("Drenched target freezes solid!")
			else:
				statuses["chilled"] = CHILLED_DURATION
				lines.append("Chilled applied!")
		"burning":
			statuses["burning"] = BURNING_DURATION
			lines.append("Burning applied!")
		"static_charge":
			var add := 1
			if statuses.has("drenched"):
				add = 2
				lines.append("Drenched doubles the static charge!")
			var stacks: int = statuses.get("static_charge", 0) + add
			if stacks >= STATIC_CHARGE_THRESHOLD:
				ctx["discharge_damage"] = stacks * 2
				statuses["static_charge"] = 0
				lines.append("Static charge discharges!")
				if statuses.has("frozen"):
					statuses["frozen"] = FROZEN_DISCHARGE_DURATION
					lines.append("Discharge extends Frozen!")
			else:
				statuses["static_charge"] = stacks
		"bleeding":
			var stacks: int = min(statuses.get("bleeding", 0) + 1, BLEEDING_MAX_STACKS)
			statuses["bleeding"] = stacks
			lines.append("Bleeding applied!")
		"poison":
			var roll: int = ctx.get("applier_roll", 0)
			statuses["poison"] = {"applier_roll": roll}
			lines.append("Poison applied!")
		_:
			pass

	return lines

static func on_damaged(statuses: Dictionary, damage_type: String, dice: Dice) -> Dictionary:
	var result := {"shatter": 0, "add_bleeding": false}
	if statuses.has("frozen"):
		var is_physical := damage_type in ["blunt", "slash", "pierce"]
		var is_fire := damage_type == "fire"
		if is_physical or is_fire:
			result.shatter = dice.roll(2, 6)
			result.add_bleeding = is_physical
			statuses.erase("frozen")
	return result

static func tick_start_of_turn(statuses: Dictionary, dice: Dice) -> Dictionary:
	var result := {"damage": 0, "dr_ignoring_damage": 0, "lines": [] as Array[String], "skip_turn": false}

	if statuses.has("bleeding"):
		var stacks: int = statuses["bleeding"]
		var dmg := 0
		for i in stacks:
			dmg += dice.d(4)
		result.damage += dmg
		result.lines.append("Bleeding deals %d damage!" % dmg)

	if statuses.has("burning"):
		var dmg := dice.d(4)
		result.damage += dmg
		result.lines.append("Burning deals %d damage!" % dmg)
		statuses["burning"] -= 1
		if statuses["burning"] <= 0:
			statuses.erase("burning")
			result.lines.append("Burning fades away.")

	if statuses.has("poison"):
		var dmg: int = dice.d(4)
		result.dr_ignoring_damage += dmg
		result.lines.append("Poison deals %d damage!" % dmg)

	if statuses.has("drenched"):
		statuses["drenched"] -= 1
		if statuses["drenched"] <= 0:
			statuses.erase("drenched")
			result.lines.append("Drenched dries off.")

	if statuses.has("chilled"):
		statuses["chilled"] -= 1
		if statuses["chilled"] <= 0:
			statuses.erase("chilled")
			result.lines.append("Chilled wears off.")

	if statuses.has("frozen"):
		result.skip_turn = true
		statuses["frozen"] -= 1
		if statuses["frozen"] <= 0:
			statuses.erase("frozen")
			result.lines.append("Frozen thaws.")

	return result

static func stat_penalty(statuses: Dictionary, stat: String) -> int:
	if stat == "dex" and statuses.has("chilled"):
		return -2
	return 0
