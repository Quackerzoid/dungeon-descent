extends RefCounted
class_name ResolveMeter

const SHAKEN_TABLE := ["rattled", "trembling", "paranoid", "reckless", "frenzied", "fixated"]
const BREAKING_TABLE := ["rattled", "unravelling", "catatonic", "trembling", "paranoid", "reckless", "frenzied", "fixated"]

var max_value: int
var value: int

func init(res_stat: int, bonus_percent := 0) -> void:
	var base := 10 + 2 * res_stat
	max_value = base + int(base * bonus_percent / 100.0)
	value = max_value

func drain(n: int) -> void:
	value = clampi(value - n, 0, max_value)

func restore(n: int) -> void:
	value = clampi(value + n, 0, max_value)

func _percent() -> int:
	if max_value <= 0:
		return 0
	return value * 100 / max_value

func state() -> String:
	var pct := _percent()
	if pct == 0:
		return "broken"
	elif pct <= 25:
		return "breaking"
	elif pct <= 50:
		return "shaken"
	elif pct <= 75:
		return "composed"
	else:
		return "resolute"

func roll_bonus() -> int:
	return 1 if state() == "resolute" else 0

func threshold_check(dice: Dice) -> Dictionary:
	var s := state()
	if s == "shaken":
		var d20 := dice.d(20)
		if d20 > 4:
			return {"failed": false, "effect": ""}
		var idx := dice.d(6) - 1
		return {"failed": true, "effect": SHAKEN_TABLE[idx]}
	elif s == "breaking":
		var d20 := dice.d(20)
		if d20 > 9:
			return {"failed": false, "effect": ""}
		var idx := dice.d(8) - 1
		return {"failed": true, "effect": BREAKING_TABLE[idx]}
	else:
		return {"failed": false, "effect": ""}
