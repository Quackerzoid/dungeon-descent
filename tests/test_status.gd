extends TestBase

func test_drenched_plus_ice_freezes():
	var s := {}
	var d := FixedDice.new([])
	StatusEngine.apply(s, "drenched", d)
	StatusEngine.apply(s, "chilled", d)
	assert_true(s.has("frozen"), "frozen applied")
	assert_true(not s.has("drenched"), "drenched consumed")

func test_water_extinguishes_burning():
	var s := {"burning": 3}
	StatusEngine.apply(s, "drenched", FixedDice.new([]))
	assert_true(not s.has("burning"), "extinguished")
	assert_true(s.has("drenched"), "drenched applied")

func test_drenched_doubles_charge():
	var s := {"drenched": 3}
	var ctx := {}
	StatusEngine.apply(s, "static_charge", FixedDice.new([]), ctx)
	assert_eq(s.static_charge, 2, "1 stack doubled")

func test_discharge_at_threshold():
	var s := {"static_charge": 4}
	var ctx := {}
	StatusEngine.apply(s, "static_charge", FixedDice.new([]), ctx)
	assert_eq(ctx.get("discharge_damage", 0), 10, "5 stacks x2")
	assert_eq(s.get("static_charge", 0), 0, "stacks reset")

func test_frozen_shatter_physical():
	var s := {"frozen": 1}
	var r := StatusEngine.on_damaged(s, "slash", FixedDice.new([3, 4]))
	assert_eq(r.shatter, 7, "2d6 shatter")
	assert_true(r.add_bleeding, "physical shatter bleeds")
	assert_true(not s.has("frozen"), "frozen removed")

func test_tick_damage_and_skip():
	var s := {"bleeding": 2, "poison": {"applier_roll": 12}, "frozen": 1}
	var r := StatusEngine.tick_start_of_turn(s, FixedDice.new([2, 3, 4]))
	assert_eq(r.damage, 5, "bleed 2+3")
	assert_eq(r.dr_ignoring_damage, 4, "poison 4")
	assert_true(r.skip_turn, "frozen skips")
