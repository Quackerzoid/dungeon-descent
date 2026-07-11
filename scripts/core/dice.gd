extends RefCounted
class_name Dice

var _rng := RandomNumberGenerator.new()

func _init(seed_value: int = -1) -> void:
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()

func d(sides: int) -> int:
	return _rng.randi_range(1, sides)

func roll(count: int, sides: int) -> int:
	var total := 0
	for i in count:
		total += d(sides)
	return total

func d20() -> int:
	return d(20)

func range_int(lo: int, hi: int) -> int:
	return _rng.randi_range(lo, hi)

func pick(arr: Array):
	return arr[_rng.randi_range(0, arr.size() - 1)]
