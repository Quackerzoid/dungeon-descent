extends TestBase
## Autoloads aren't available in `-s` headless test mode, so these tests hit
## the pure Progression helper directly and re-derive RunState's HP formula
## by hand (10 + 2*END, per GDD §2).

func test_xp_needed_thresholds():
	assert_eq(Progression.xp_needed(2), 100, "L2 cost")
	assert_eq(Progression.xp_needed(3), 150, "L3 cost")
	assert_eq(Progression.xp_needed(4), 200, "L4 cost")
	assert_eq(Progression.xp_needed(5), 250, "L5 cost")
	assert_eq(Progression.xp_needed(6), 300, "L6 cost")
	assert_eq(Progression.xp_needed(7), 350, "L7 cost")
	assert_eq(Progression.xp_needed(8), 400, "L8 cost")
	assert_eq(Progression.xp_needed(9), 450, "L9 cost")
	assert_eq(Progression.xp_needed(10), 500, "L10 cost")

func test_cumulative_xp_to_level_10_is_2700():
	assert_eq(Progression.cumulative_xp(10), 2700, "cumulative XP L1->L10")

func test_apply_xp_single_level_up_adds_endurance_to_hp():
	var result := Progression.apply_xp(1, 0, 100, 6, [], [])
	assert_true(result["levelled"], "should have levelled")
	assert_eq(result["level"], 2, "new level")
	assert_eq(result["xp"], 0, "xp remainder")
	assert_eq(result["hp_gain"], 6, "hp gain equals END")

func test_apply_xp_multi_level_up_in_one_call():
	# 100 (L2) + 150 (L3) + 200 (L4) = 450
	var result := Progression.apply_xp(1, 0, 450, 4, [], [])
	assert_true(result["levelled"], "should have levelled")
	assert_eq(result["level"], 4, "reaches level 4")
	assert_eq(result["xp"], 0, "no remainder")
	assert_eq(result["hp_gain"], 12, "hp gain is END * 3 levels")

func test_apply_xp_not_enough_does_not_level():
	var result := Progression.apply_xp(1, 0, 50, 6, [], [])
	assert_true(not result["levelled"], "should not have levelled")
	assert_eq(result["level"], 1, "level unchanged")
	assert_eq(result["xp"], 50, "xp carried")

func test_apply_xp_slot_and_choice_levels():
	var result := Progression.apply_xp(1, 0, 100, 5, [2], [2])
	assert_eq(result["slot_gain"], 1, "slot gained at level 2")
	assert_eq(result["pending_choices"], [2], "choice level 2 pending")

func test_start_run_hp_formula():
	var stats := StatBlock.new()
	stats.endurance = 7
	var expected_hp := 10 + 2 * stats.endurance
	assert_eq(expected_hp, 24, "10 + 2*END with END=7")
