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

func _get_stat_block_class():
	return load("res://scripts/core/stat_block.gd")

func test_modifiers():
	var StatBlockClass = _get_stat_block_class()
	assert_eq(StatBlockClass.modifier(1), -4, "stat 1")
	assert_eq(StatBlockClass.modifier(5), 0, "stat 5")
	assert_eq(StatBlockClass.modifier(10), 5, "stat 10")

func test_half_mods():
	# From GDD halved defender table
	var StatBlockClass = _get_stat_block_class()
	assert_eq(StatBlockClass.half_mod(1), -2, "1 -> -2")
	assert_eq(StatBlockClass.half_mod(2), -2, "2 -> -2")
	assert_eq(StatBlockClass.half_mod(3), -1, "3 -> -1")
	assert_eq(StatBlockClass.half_mod(6), 0, "6 -> 0")
	assert_eq(StatBlockClass.half_mod(9), 2, "9 -> 2")
	assert_eq(StatBlockClass.half_mod(10), 2, "10 -> 2")
