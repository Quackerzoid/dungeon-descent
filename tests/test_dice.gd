extends RefCounted

var failures: Array[String] = []
var checks := 0

func assert_eq(a, b, msg := "") -> void:
	checks += 1
	if a != b:
		failures.append("%s: expected %s, got %s" % [msg, str(b), str(a)])

func assert_true(c: bool, msg := "") -> void:
	checks += 1
	if not c:
		failures.append("assert_true failed: " + msg)

func _get_dice_class():
	return load("res://scripts/core/dice.gd")

func test_seeded_determinism():
	var DiceClass = _get_dice_class()
	var a = DiceClass.new(42)
	var b = DiceClass.new(42)
	for i in 20:
		assert_eq(a.d20(), b.d20(), "same seed same sequence")

func test_bounds():
	var DiceClass = _get_dice_class()
	var d = DiceClass.new(1)
	for i in 200:
		var v: int = d.d(6)
		assert_true(v >= 1 and v <= 6, "d6 in range")
	for i in 50:
		var r: int = d.range_int(3, 8)
		assert_true(r >= 3 and r <= 8, "range_int bounds")

func test_roll_sum():
	var DiceClass = _get_dice_class()
	var d = DiceClass.new(7)
	for i in 50:
		var v: int = d.roll(2, 4)
		assert_true(v >= 2 and v <= 8, "2d4 bounds")
