extends TestBase

func test_max_and_states():
	var m := ResolveMeter.new()
	m.init(7)   # max 24
	assert_eq(m.max_value, 24, "10+14")
	assert_eq(m.state(), "resolute", "full")
	m.drain(6)  # 18/24 = 75%
	assert_eq(m.state(), "composed", "75%")
	m.drain(6)  # 12/24 = 50%
	assert_eq(m.state(), "shaken", "50%")
	m.drain(6)  # 6/24 = 25%
	assert_eq(m.state(), "breaking", "25%")
	m.drain(6)
	assert_eq(m.state(), "broken", "0")

func test_paladin_bonus():
	var m := ResolveMeter.new()
	m.init(7, 10)  # 24 +10% = 26
	assert_eq(m.max_value, 26, "unwavering faith")

func test_resolute_bonus():
	var m := ResolveMeter.new()
	m.init(5)
	assert_eq(m.roll_bonus(), 1, "+1 resolute")
	m.drain(5)
	assert_eq(m.roll_bonus(), 0, "composed no bonus")

func test_shaken_check():
	var m := ResolveMeter.new()
	m.init(5)          # max 20
	m.drain(11)        # 9/20 = 45% shaken
	var r := m.threshold_check(FixedDice.new([4, 3]))  # d20=4 not >4 -> fail, d6=3 -> paranoid
	assert_true(r.failed, "4 does not beat 4")
	assert_eq(r.effect, "paranoid", "d6=3")

func test_trauma_pick():
	var picks := Trauma.pick_three(Dice.new(9))
	assert_eq(picks.size(), 3, "three options")
	assert_true(picks[0].id != picks[1].id and picks[1].id != picks[2].id and picks[0].id != picks[2].id, "distinct")
