extends TestBase

func test_modifiers():
	assert_eq(StatBlock.modifier(1), -4, "stat 1")
	assert_eq(StatBlock.modifier(5), 0, "stat 5")
	assert_eq(StatBlock.modifier(10), 5, "stat 10")

func test_half_mods():
	# From GDD halved defender table
	assert_eq(StatBlock.half_mod(1), -2, "1 -> -2")
	assert_eq(StatBlock.half_mod(2), -2, "2 -> -2")
	assert_eq(StatBlock.half_mod(3), -1, "3 -> -1")
	assert_eq(StatBlock.half_mod(6), 0, "6 -> 0")
	assert_eq(StatBlock.half_mod(9), 2, "9 -> 2")
	assert_eq(StatBlock.half_mod(10), 2, "10 -> 2")
