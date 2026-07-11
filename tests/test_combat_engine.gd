extends TestBase

func _mk_player() -> Combatant:
	var c := Combatant.new()
	c.display_name = "Hero"
	c.is_player = true
	c.stats = StatBlock.new()
	c.stats.strength = 8
	c.max_hp = 20; c.hp = 20
	var w := WeaponData.new()
	w.dice_count = 1; w.dice_sides = 8; w.hit_stat = "str"; w.damage_stat = "str"
	c.weapon = w
	c.resolve = ResolveMeter.new(); c.resolve.init(5)
	return c

func _mk_goblin() -> Combatant:
	var c := Combatant.new()
	c.display_name = "Goblin"
	c.stats = StatBlock.new()
	c.stats.dexterity = 6
	c.max_hp = 8; c.hp = 8
	var w := WeaponData.new()
	c.weapon = w
	return c

func test_player_attack_hits_and_damages():
	var p := _mk_player(); var g := _mk_goblin()
	# atk d20=15 +3 = 18 vs def d20=5 +0 = 5 -> hit; dmg d8=4 +3 = 7
	var e := CombatEngine.new()
	e.init(p, [g], FixedDice.new([15, 5, 4]))
	e.player_attack(g)
	assert_eq(g.hp, 1, "8 - 7")

func test_kill_restores_resolve_and_ends():
	var p := _mk_player(); var g := _mk_goblin()
	g.hp = 3
	var e := CombatEngine.new()
	e.init(p, [g], FixedDice.new([15, 5, 4]))
	p.resolve.drain(5)
	var before: int = p.resolve.value
	e.player_attack(g)
	assert_true(not g.is_alive(), "dead")
	assert_true(e.is_over() and e.player_won(), "combat won")
	assert_eq(p.resolve.value, before + 2, "kill +2 resolve")

func test_taking_damage_drains_resolve():
	var p := _mk_player(); var g := _mk_goblin()
	g.stats.strength = 7
	var e := CombatEngine.new()
	e.init(p, [g], FixedDice.new([15, 3, 4]))
	var before: int = p.resolve.value
	e.enemy_take_turn()
	assert_true(p.hp < 20, "took damage")
	assert_eq(p.resolve.value, before - 1, "-1 resolve on damage")

func test_spell_slot_consumed_and_refund_flagged_ability():
	var p := _mk_player(); var g := _mk_goblin()
	p.spell_slots = 2; p.max_slots = 2
	var s := SpellData.new()
	s.dice_count = 1; s.dice_sides = 6; s.slot_cost = 1; s.roll_type = "spell"
	var e := CombatEngine.new()
	e.init(p, [g], FixedDice.new([15, 5, 4]))
	e.player_cast(s, g)
	assert_eq(p.spell_slots, 1, "slot spent")

# --- Extra coverage beyond the brief ---

func _mk_ability(effect: String, cost := 0, refund := false, once := false) -> AbilityData:
	var a := AbilityData.new()
	a.id = effect; a.display_name = effect.capitalize(); a.effect_id = effect
	a.slot_cost = cost; a.refund_on_miss = refund; a.once_per_combat = once
	return a

func test_aimed_shot_refunds_slot_on_miss():
	var p := _mk_player(); var g := _mk_goblin()
	p.spell_slots = 1; p.max_slots = 1
	var a := _mk_ability("aimed_shot", 1, true)
	var e := CombatEngine.new()
	# atk d20=2 +3 +3 = 8 vs def d20=19 +0 = 19 -> miss
	e.init(p, [g], FixedDice.new([2, 19]))
	e.player_ability(a, g)
	assert_eq(g.hp, 8, "no damage on miss")
	assert_eq(p.spell_slots, 1, "slot refunded on miss")

func test_war_cry_buffs_rolls_and_restores_resolve():
	var p := _mk_player(); var g := _mk_goblin()
	p.resolve.drain(5)
	var before: int = p.resolve.value
	var e := CombatEngine.new()
	# after war cry: atk 10 +3 +2 = 15 vs 10 +0 = 10 -> hit; dmg d8=1 +3 = 4
	e.init(p, [g], FixedDice.new([10, 10, 1]))
	e.player_ability(_mk_ability("war_cry"), p)
	assert_eq(p.resolve.value, before + 2, "war cry +2 resolve")
	e.player_attack(g)
	assert_eq(g.hp, 4, "war cry hit bonus applied")

func test_second_wind_heals_once_per_combat():
	var p := _mk_player(); var g := _mk_goblin()
	p.hp = 5
	var a := _mk_ability("second_wind", 0, false, true)
	var e := CombatEngine.new()
	e.init(p, [g], FixedDice.new([3, 4, 6, 6]))
	e.player_ability(a, p)
	assert_eq(p.hp, 12, "heal 3+4 + end mod 0")
	e.player_ability(a, p)
	assert_eq(p.hp, 12, "second use refused")

func test_mana_shield_absorbs_damage():
	var p := _mk_player(); var g := _mk_goblin()
	g.stats.strength = 7
	var e := CombatEngine.new()
	e.init(p, [g], FixedDice.new([15, 3, 4]))
	e.player_ability(_mk_ability("mana_shield"), p)
	var before: int = p.resolve.value
	e.enemy_take_turn()
	assert_eq(p.hp, 20, "shield absorbed all 4 damage")
	assert_eq(p.resolve.value, before, "no resolve drain when fully absorbed")

func test_broken_resolve_sets_pending_trauma_and_reset():
	var p := _mk_player(); var g := _mk_goblin()
	g.stats.strength = 7
	p.resolve.drain(p.resolve.max_value - 1)
	var e := CombatEngine.new()
	e.init(p, [g], FixedDice.new([15, 3, 4]))
	e.enemy_take_turn()
	assert_true(e.pending_trauma, "trauma pending at 0 resolve")
	e.resolve_trauma("iron_will")
	assert_true(not e.pending_trauma, "trauma resolved")
	assert_true(p.traumas.has("iron_will"), "trauma recorded")
	assert_eq(p.resolve.value, p.resolve.max_value / 2, "resolve reset to 50%")

func test_wolf_defends_with_full_dex():
	var p := _mk_player(); var g := _mk_goblin()
	g.stats.dexterity = 9
	var ed := EnemyData.new()
	ed.special_id = "wolf_full_dex_defence"
	g.enemy_data = ed
	var e := CombatEngine.new()
	# atk 10 +3 = 13 vs def 10 + full dex mod 4 = 14 -> miss (half dex 2 would have hit)
	e.init(p, [g], FixedDice.new([10, 10]))
	e.player_attack(g)
	assert_eq(g.hp, 8, "full dex defence turned the hit into a miss")

func test_status_spell_applies_status():
	var p := _mk_player(); var g := _mk_goblin()
	p.spell_slots = 1; p.max_slots = 1
	var s := SpellData.new()
	s.slot_cost = 1; s.roll_type = "status"; s.applies_status = "burning"
	s.dice_count = 0
	var e := CombatEngine.new()
	e.init(p, [g], FixedDice.new([15, 5]))
	e.player_cast(s, g)
	assert_true(g.statuses.has("burning"), "burning applied")

func test_hexer_drains_extra_resolve():
	var p := _mk_player(); var g := _mk_goblin()
	g.stats.strength = 7
	var ed := EnemyData.new()
	ed.special_id = "hexer_drain"
	ed.attack_dice_count = 1; ed.attack_dice_sides = 4
	g.enemy_data = ed
	var e := CombatEngine.new()
	var before: int = p.resolve.value
	e.init(p, [g], FixedDice.new([15, 3, 4]))
	e.enemy_take_turn()
	assert_eq(p.resolve.value, before - 2, "-1 damage drain, -1 hexer drain")

func test_shield_grants_defence_bonus():
	var p := _mk_player(); var g := _mk_goblin()
	g.has_shield = true
	var e := CombatEngine.new()
	# atk 10 +3 +1 resolute = 14 vs def 13 +0 +2 shield = 15 -> miss
	e.init(p, [g], FixedDice.new([10, 13]))
	e.player_attack(g)
	assert_eq(g.hp, 8, "shield bonus caused miss")

func test_crit_restores_resolve_and_fumble_drains():
	var p := _mk_player(); var g := _mk_goblin()
	g.max_hp = 30; g.hp = 30
	var e := CombatEngine.new()
	p.resolve.drain(5)
	var before: int = p.resolve.value
	# crit: nat 20, no damage roll consumed (max doubled). Then fumble: nat 1.
	e.init(p, [g], FixedDice.new([20, 5, 1, 5]))
	e.player_attack(g)
	assert_eq(g.hp, 30 - (8 * 2 + 3), "crit damage max doubled + str")
	assert_eq(p.resolve.value, before + 1, "crit +1 resolve")
	var before2: int = p.resolve.value
	e.player_attack(g)
	assert_eq(p.resolve.value, before2 - 1, "fumble -1 resolve")
