extends RefCounted
class_name StatBlock

var strength := 5
var dexterity := 5
var endurance := 5
var arcana := 5
var resolve := 5

static func modifier(v: int) -> int:
	return v - 5

static func half_mod(v: int) -> int:
	return floori(modifier(v) / 2.0)

func mod(stat: String) -> int:
	return modifier(get(_field(stat)))

func half(stat: String) -> int:
	return half_mod(get(_field(stat)))

static func _field(stat: String) -> String:
	match stat:
		"str": return "strength"
		"dex": return "dexterity"
		"end": return "endurance"
		"arc": return "arcana"
		"res": return "resolve"
	return stat
