extends TestBase

func test_nat20_always_hits_and_crits():
	var d := FixedDice.new([20, 15])
	var r := ContestResolver.attack(d, -4, 5)
	assert_true(r.hit and r.crit, "nat 20 auto crit")

func test_nat1_always_misses():
	var d := FixedDice.new([1, 2])
	var r := ContestResolver.attack(d, 10, -2)
	assert_true(not r.hit and r.fumble, "nat 1 fumble")

func test_tie_goes_to_defender():
	var d := FixedDice.new([10, 10])
	var r := ContestResolver.attack(d, 0, 0)
	assert_true(not r.hit, "tie = miss (must exceed)")

func test_defence_bonus_applies():
	var d := FixedDice.new([12, 10])
	var r := ContestResolver.attack(d, 0, 0, 3)
	assert_true(not r.hit, "shield bonus turns hit into miss")

func test_crit_damage_is_doubled_max():
	var d := FixedDice.new([])
	assert_eq(ContestResolver.damage(d, 1, 8, 0, true), 16, "d8 crit = 16")
	assert_eq(ContestResolver.damage(d, 2, 4, 2, true), 18, "2d4+2 crit = 16+2")

func test_dr_floor():
	assert_eq(ContestResolver.apply_dr(5, 3), 2, "5-3")
	assert_eq(ContestResolver.apply_dr(2, 10), 1, "min 1")
	assert_eq(ContestResolver.apply_dr(0, 10), 0, "no hit no chip")
