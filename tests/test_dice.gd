extends TestBase

func test_seeded_determinism():
	var a := Dice.new(42)
	var b := Dice.new(42)
	for i in 20:
		assert_eq(a.d20(), b.d20(), "same seed same sequence")

func test_bounds():
	var d := Dice.new(1)
	for i in 200:
		var v := d.d(6)
		assert_true(v >= 1 and v <= 6, "d6 in range")
	for i in 50:
		var r := d.range_int(3, 8)
		assert_true(r >= 3 and r <= 8, "range_int bounds")

func test_roll_sum():
	var d := Dice.new(7)
	for i in 50:
		var v := d.roll(2, 4)
		assert_true(v >= 2 and v <= 8, "2d4 bounds")
