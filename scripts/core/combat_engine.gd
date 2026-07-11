extends RefCounted
class_name CombatEngine
## Core turn-based combat logic. Pure logic (no scene nodes, no signals) —
## the UI reads `log_lines` after each action and drives the turn loop.

## Every ability effect_id this engine can dispatch (GDD §15/§16).
const KNOWN_EFFECTS: Array[String] = [
	"cleave", "shield_slam", "war_cry", "execute", "iron_stance", "second_wind",
	"aimed_shot", "pinning_shot", "poisoned_arrows", "double_shot",
	"evasive_fire", "called_shot",
	"elemental_surge", "mana_shield", "twin_cast", "arcane_torrent",
	"mend", "soothe_mind", "smite_wicked", "sanctuary", "purge",
	"divine_intervention",
	"divine_smite", "radiant_smite", "consecrate", "divine_shield",
	"lay_on_hands", "avatar_of_light",
]

## Every EnemyData.special_id this engine recognises (Task 12, GDD §27).
## "hexer_drain" is dispatched generically in _apply_on_hit_statuses (drains
## 1 Resolve on any successful hit by the owning enemy) so it is reused for
## Corrupted Knight's identical "drains 1 Resolve on hit" signature ability
## rather than adding a duplicate special_id.
const KNOWN_SPECIALS: Array[String] = [
	"goblin_king_summon", "ogre_telegraph", "hexer_drain", "ritualist_drain",
	"wolf_full_dex_defence",
]

const SHIELD_DEFENCE_BONUS := 2
const DIVINE_SHIELD_HP := 5
const MANA_SHIELD_HP := 6

var player: Combatant
var enemies: Array[Combatant] = []
var dice: Dice
var log_lines: Array[String] = []
var pending_trauma := false
var turn_effect := ""  # active threshold effect for the current turn

var _turn_index := 0   # 0 = player, 1.. = enemies[i - 1]
var _round := 1


func init(p: Combatant, foes: Array[Combatant], d: Dice) -> void:
	player = p
	enemies = foes
	dice = d


func start_combat() -> void:
	log_lines.clear()
	_turn_index = 0
	_round = 1
	log_lines.append("Combat begins!")


func current_actor() -> Combatant:
	if _turn_index == 0:
		return player
	return enemies[_turn_index - 1]


## Ticks statuses and (for the player) runs the resolve threshold check.
## Returns {skip: bool, effect: String}.
func begin_turn() -> Dictionary:
	log_lines.clear()
	turn_effect = ""
	var actor := current_actor()
	_tick_temp(actor)

	var tick := StatusEngine.tick_start_of_turn(actor.statuses, dice)
	for line in tick.lines:
		log_lines.append("%s: %s" % [actor.display_name, line])
	# Bleed/burn respect DR; poison (dr_ignoring_damage) bypasses it entirely.
	var dr_dmg := ContestResolver.apply_dr(tick.damage, actor.total_dr() + _buff(actor, "dr_bonus"))
	var status_dmg: int = dr_dmg + tick.dr_ignoring_damage
	if status_dmg > 0:
		actor.take_damage(status_dmg)
		if actor.is_player:
			_drain_resolve(1, "the pain")
		if not actor.is_alive():
			log_lines.append("%s succumbs to their wounds!" % actor.display_name)
	var skip: bool = tick.skip_turn
	if skip:
		log_lines.append("%s is frozen solid and cannot act!" % actor.display_name)

	if actor.is_player and actor.resolve != null and not skip:
		var check := actor.resolve.threshold_check(dice)
		if check.failed:
			turn_effect = check.effect
			log_lines.append("%s's nerve falters — %s!" % [actor.display_name, turn_effect.capitalize()])
			if turn_effect == "catatonic":
				skip = true
	return {"skip": skip, "effect": turn_effect}


func end_turn() -> void:
	var count := 1 + enemies.size()
	for i in count:
		_turn_index = (_turn_index + 1) % count
		if _turn_index == 0:
			_round += 1
		if current_actor().is_alive():
			return


func is_over() -> bool:
	return not player.is_alive() or enemies.all(func(e): return not e.is_alive())


func player_won() -> bool:
	return player.is_alive() and enemies.all(func(e): return not e.is_alive())


## After a Broken meter, the UI picks a trauma card and calls this.
func resolve_trauma(id: String) -> void:
	player.traumas.append(id)
	player.resolve.value = player.resolve.max_value / 2
	pending_trauma = false
	log_lines.append("%s carries a new scar: %s. Resolve steadies at half." % [player.display_name, id.capitalize()])


# --- Player actions -------------------------------------------------------

func player_attack(target: Combatant) -> void:
	log_lines.clear()
	_weapon_attack(player, target)


func player_cast(spell: SpellData, target: Combatant) -> void:
	log_lines.clear()
	if player.spell_slots < spell.slot_cost:
		log_lines.append("Not enough spell slots for %s." % spell.display_name)
		return
	player.spell_slots -= spell.slot_cost
	var hit_bonus := 0
	var extra_dice := 0
	if player.temp.has("surge"):
		hit_bonus = 2
		extra_dice = 1
		player.temp.erase("surge")
		log_lines.append("Elemental surge empowers the spell!")
	_cast_spell(player, spell, target, hit_bonus, extra_dice)


func player_ability(ability: AbilityData, target: Combatant) -> void:
	log_lines.clear()
	if not (ability.effect_id in KNOWN_EFFECTS):
		push_warning("Unknown ability effect_id: %s" % ability.effect_id)
		log_lines.append("Nothing happens.")
		return
	if ability.once_per_combat and ability.id in player.used_once_abilities:
		log_lines.append("%s has already been used this combat." % ability.display_name)
		return
	if player.spell_slots < ability.slot_cost:
		log_lines.append("Not enough spell slots for %s." % ability.display_name)
		return
	player.spell_slots -= ability.slot_cost
	if ability.once_per_combat:
		player.used_once_abilities.append(ability.id)

	var refund := false
	match ability.effect_id:
		"cleave":
			var second := _next_living_enemy(target)
			_weapon_attack(player, target)
			if second != null and second.is_alive():
				_weapon_attack(player, second)
		"shield_slam":
			var r := _weapon_attack(player, target)
			if r.hit:
				target.temp["skip_bonus_action"] = true
				log_lines.append("%s is staggered and loses their bonus action!" % target.display_name)
		"war_cry":
			_add_buff(player, "roll_bonus", 2, 2)
			player.resolve.restore(2)
			log_lines.append("%s bellows a war cry! +2 to rolls, resolve steadied." % player.display_name)
		"execute":
			var extra := [] as Array
			if target.hp * 2 < target.max_hp:
				extra = [[2, 6]]
			_weapon_attack(player, target, 0, 0, extra)
		"iron_stance":
			_add_buff(player, "dr_bonus", 3, 1)
			log_lines.append("%s braces — +3 damage reduction." % player.display_name)
		"second_wind":
			var healed := player.heal(dice.roll(2, 6) + player.stats.mod("end"))
			log_lines.append("%s catches a second wind, recovering %d HP." % [player.display_name, healed])
		"aimed_shot":
			var r := _weapon_attack(player, target, 3, 0, [[1, 4]])
			refund = not r.hit
		"pinning_shot":
			var r := _weapon_attack(player, target)
			if r.hit:
				_add_buff(target, "def_bonus", -2, 2)
				log_lines.append("%s is pinned — -2 to defence for 2 turns." % target.display_name)
		"poisoned_arrows":
			player.temp["poison_arrows"] = 2
			log_lines.append("%s coats their arrows in poison." % player.display_name)
		"double_shot":
			_weapon_attack(player, target, -1)
			if target.is_alive():
				_weapon_attack(player, target, -1)
		"evasive_fire":
			_add_buff(player, "def_bonus", 3, 1)
			_weapon_attack(player, target)
		"called_shot":
			var r := _weapon_attack(player, target)
			if r.hit:
				target.temp["auto_miss"] = true
				log_lines.append("%s's next attack will surely miss!" % target.display_name)
		"elemental_surge":
			player.temp["surge"] = true
			log_lines.append("Elemental power surges — the next spell is empowered.")
		"mana_shield":
			player.temp["shield_hp"] = int(player.temp.get("shield_hp", 0)) + MANA_SHIELD_HP
			log_lines.append("A mana shield shimmers into being (%d absorption)." % MANA_SHIELD_HP)
		"twin_cast":
			if player.known_spells.is_empty():
				log_lines.append("No spell known to twin cast.")
			else:
				var s := player.known_spells[0]
				_cast_spell(player, s, target)
				if target.is_alive():
					_cast_spell(player, s, target)
		"arcane_torrent":
			_spell_attack(player, target, 3, 6, "arcane", "")
		"mend":
			var healed := player.heal(dice.roll(2, 4) + 2)
			log_lines.append("%s mends their wounds for %d HP." % [player.display_name, healed])
		"soothe_mind":
			var amount := dice.d(6) + 2
			player.resolve.restore(amount)
			log_lines.append("%s soothes their mind, restoring %d resolve." % [player.display_name, amount])
		"smite_wicked":
			_spell_attack(player, target, 2, 6, "holy", "")
		"sanctuary":
			_add_buff(player, "def_bonus", 2, 2)
			_add_buff(player, "dr_bonus", 2, 2)
			log_lines.append("A sanctuary of light guards %s." % player.display_name)
		"purge":
			player.statuses.clear()
			var healed := player.heal(dice.d(6))
			log_lines.append("%s purges all afflictions and heals %d HP." % [player.display_name, healed])
		"divine_intervention":
			var healed := player.heal(dice.roll(3, 6) + player.stats.mod("arc"))
			var res := dice.d(6)
			player.resolve.restore(res)
			log_lines.append("Divine intervention! %d HP and %d resolve restored." % [healed, res])
		"divine_smite":
			var r := _weapon_attack(player, target, 0, 0, [[2, 4]])
			refund = not r.hit
		"radiant_smite":
			var r := _weapon_attack(player, target, 0, 0, [[2, 6]])
			refund = not r.hit
			if r.hit:
				log_lines.append("Radiant light shakes %s's will!" % target.display_name)
		"consecrate":
			# GDD §16: +2 to all rolls on the recipient's *next* turn. Buffs are
			# decremented in _tick_temp at the start of the recipient's turn,
			# before that turn's actions run — so a 1-turn buff added now would
			# already be expired by the time "next turn" arrives. 2 turns lets
			# it survive that first tick and stay active for the full next turn.
			_add_buff(player, "roll_bonus", 2, 2)
			log_lines.append("The ground is consecrated — +2 to all rolls on the next turn.")
		"divine_shield":
			player.temp["shield_hp"] = int(player.temp.get("shield_hp", 0)) + DIVINE_SHIELD_HP
			log_lines.append("A divine shield surrounds %s (%d absorption)." % [player.display_name, DIVINE_SHIELD_HP])
		"lay_on_hands":
			var healed := target.heal(dice.roll(2, 6))
			log_lines.append("%s lays on hands, healing %s for %d HP." % [player.display_name, target.display_name, healed])
		"avatar_of_light":
			player.temp["avatar"] = {"amount": 1, "turns": 2}
			log_lines.append("%s becomes an avatar of light!" % player.display_name)
		_:
			log_lines.append("Nothing happens.")

	if refund and ability.refund_on_miss and ability.slot_cost > 0:
		player.spell_slots += ability.slot_cost
		log_lines.append("The energy dissipates — spell slot refunded.")


func player_use_consumable(c: ConsumableData) -> void:
	log_lines.clear()
	match c.effect_id:
		"heal":
			var healed := player.heal(dice.roll(c.dice_count, c.dice_sides) + c.flat)
			log_lines.append("%s drinks a %s, recovering %d HP." % [player.display_name, c.display_name, healed])
		"restore_resolve":
			var amount := dice.roll(c.dice_count, c.dice_sides) + c.flat
			player.resolve.restore(amount)
			log_lines.append("%s steadies themselves, restoring %d resolve." % [player.display_name, amount])
		"antidote":
			player.statuses.erase("poison")
			log_lines.append("The antidote purges the poison.")
		"bandage":
			player.statuses.erase("bleeding")
			log_lines.append("The bandage staunches the bleeding.")
		"bomb":
			var target := _first_living_enemy()
			if target != null:
				var dmg := dice.roll(c.dice_count, c.dice_sides) + c.flat
				log_lines.append("%s hurls a bomb at %s!" % [player.display_name, target.display_name])
				_deal_damage(player, target, dmg, "fire")
		# TODO(scroll_elements): "Cast any known jab spell without consuming a
		# spell slot." Wiring this properly needs the UI to open a spell-select
		# popup restricted to slot_cost==1 spells and call player_cast() with
		# the slot cost waived — player_use_consumable() here has no spell
		# argument and no targeting context to do that itself. Left as an
		# unimplemented effect_id (falls through to the default case below)
		# until that popup flow exists; not wired to avoid a half-working
		# consumable that silently no-ops on "cast".
		_:
			log_lines.append("Nothing happens.")


# --- Enemy AI --------------------------------------------------------------

func enemy_take_turn() -> void:
	log_lines.clear()
	var actor := current_actor()
	if actor == player or not actor.is_alive():
		actor = _first_living_enemy()
	if actor == null or not player.is_alive():
		return
	actor.temp["turn_count"] = int(actor.temp.get("turn_count", 0)) + 1
	var turn_count: int = actor.temp["turn_count"]
	var special := "" if actor.enemy_data == null else actor.enemy_data.special_id

	match special:
		"goblin_king_summon":
			if actor.temp.get("skip_bonus_action", false):
				actor.temp.erase("skip_bonus_action")
				log_lines.append("%s is too staggered to summon reinforcements!" % actor.display_name)
			else:
				_summon_goblin(actor)
			_weapon_attack(actor, player)
		"ogre_telegraph":
			if actor.temp.has("telegraphed"):
				actor.temp.erase("telegraphed")
				_ogre_slam(actor)
			elif turn_count % 3 == 0:
				actor.temp["telegraphed"] = true
				log_lines.append("%s rears back, telegraphing a massive blow!" % actor.display_name)
			else:
				_weapon_attack(actor, player)
		"ritualist_drain":
			if turn_count % 3 == 0:
				var drain := dice.d(4)
				log_lines.append("%s chants a dreadful rite!" % actor.display_name)
				_drain_resolve(drain, "the ritual")
			_weapon_attack(actor, player)
		_:
			# hexer_drain and wolf_full_dex_defence are handled inside the
			# attack/defence maths; everything else is a basic attack.
			_weapon_attack(actor, player)


func _summon_goblin(king: Combatant) -> void:
	var alive_summons := 0
	for e in enemies:
		if e.is_alive() and e.temp.get("summoned", false):
			alive_summons += 1
	if alive_summons >= 2:
		return
	var g := Combatant.new()
	g.display_name = "Goblin Warrior"
	g.stats = StatBlock.new()
	g.stats.strength = 5; g.stats.dexterity = 6; g.stats.endurance = 4
	g.stats.arcana = 1; g.stats.resolve = 3
	g.max_hp = 8; g.hp = 8
	g.weapon = WeaponData.new()
	g.temp["summoned"] = true
	# TODO: summoned Goblin Warriors have enemy_data=null, so they currently
	# grant no XP/gold on death. Wire up reward handling for summons as part
	# of the reward task.
	enemies.append(g)
	log_lines.append("%s summons a Goblin Warrior to the fray!" % king.display_name)


func _ogre_slam(ogre: Combatant) -> void:
	if ogre.temp.get("auto_miss", false):
		ogre.temp.erase("auto_miss")
		log_lines.append("%s's slam goes wide — the called shot did its work!" % ogre.display_name)
		return
	var atk_mod := _attack_mod_total(ogre)
	var def_mod := _defence_mod_total(player)
	var res := ContestResolver.attack(dice, atk_mod, def_mod, _defence_bonus(player) + 3)
	var dmg := dice.roll(3, 8)
	if res.hit:
		log_lines.append("%s's slam crashes home (%d vs %d)!" % [ogre.display_name, res.atk_total, res.def_total])
	else:
		dmg = dmg / 2
		log_lines.append("%s dives aside (%d vs %d), taking half the blow!" % [player.display_name, res.def_total, res.atk_total])
	_deal_damage(ogre, player, dmg, "blunt")


# --- Attack resolution -----------------------------------------------------

func _weapon_attack(attacker: Combatant, defender: Combatant, hit_bonus := 0, dmg_bonus := 0, extra_dice: Array = []) -> Dictionary:
	if not defender.is_alive():
		log_lines.append("%s is already defeated." % defender.display_name)
		return {"hit": false, "crit": false, "fumble": false}
	if attacker.temp.get("auto_miss", false):
		attacker.temp.erase("auto_miss")
		log_lines.append("%s's attack goes wide — the called shot did its work!" % attacker.display_name)
		return {"hit": false, "crit": false, "fumble": false}

	var atk_mod := _attack_mod_total(attacker) + hit_bonus
	var def_mod := _defence_mod_total(defender)
	var res := ContestResolver.attack(dice, atk_mod, def_mod, _defence_bonus(defender))

	if res.fumble:
		log_lines.append("%s fumbles badly (natural 1)!" % attacker.display_name)
		if attacker.is_player:
			_drain_resolve(1, "the blunder")
		return res
	if not res.hit:
		log_lines.append("%s misses %s (%d vs %d)." % [attacker.display_name, defender.display_name, res.atk_total, res.def_total])
		return res

	# Damage dice: enemy data if present, else weapon.
	var count := 1; var sides := 6; var flat := 0; var dmg_type := "slash"
	if attacker.enemy_data != null:
		count = attacker.enemy_data.attack_dice_count
		sides = attacker.enemy_data.attack_dice_sides
		flat = attacker.enemy_data.attack_flat
		dmg_type = attacker.enemy_data.damage_type
	elif attacker.weapon != null:
		count = attacker.weapon.dice_count
		sides = attacker.weapon.dice_sides
		flat = attacker.weapon.flat_bonus
		dmg_type = attacker.weapon.damage_type
		if attacker.weapon.damage_stat != "":
			flat += attacker.stats.mod(attacker.weapon.damage_stat)
	flat += dmg_bonus

	var dmg := ContestResolver.damage(dice, count, sides, flat, res.crit)
	for pair in extra_dice:
		dmg += dice.roll(pair[0], pair[1])
	if attacker.temp.has("avatar"):
		dmg += dice.roll(2, 6)
		var healed := attacker.heal(dice.d(4))
		log_lines.append("Holy light burns through the strike, mending %d HP." % healed)

	if res.crit:
		log_lines.append("%s lands a critical hit on %s (natural 20)!" % [attacker.display_name, defender.display_name])
		if attacker.is_player and attacker.resolve != null:
			attacker.resolve.restore(1)
			log_lines.append("%s's resolve surges (+1)." % attacker.display_name)
	else:
		log_lines.append("%s hits %s (%d vs %d)." % [attacker.display_name, defender.display_name, res.atk_total, res.def_total])

	_deal_damage(attacker, defender, dmg, dmg_type)

	if defender.is_alive():
		_apply_on_hit_statuses(attacker, defender)
	return res


func _spell_attack(caster: Combatant, target: Combatant, count: int, sides: int, element: String, applies_status: String, hit_bonus := 0, defend_stat := "dex") -> Dictionary:
	if not target.is_alive():
		log_lines.append("%s is already defeated." % target.display_name)
		return {"hit": false, "crit": false, "fumble": false}
	var atk_mod := caster.stats.mod("arc") + _roll_bonus(caster) + hit_bonus
	var def_mod := _defence_mod_total(target, defend_stat)
	var res := ContestResolver.attack(dice, atk_mod, def_mod, _defence_bonus(target))

	if res.fumble:
		log_lines.append("%s's spell fizzles (natural 1)!" % caster.display_name)
		if caster.is_player:
			_drain_resolve(1, "the misfire")
		return res
	if not res.hit:
		log_lines.append("%s's spell misses %s (%d vs %d)." % [caster.display_name, target.display_name, res.atk_total, res.def_total])
		return res

	if res.crit:
		log_lines.append("%s's spell strikes true — a critical (natural 20)!" % caster.display_name)
		if caster.is_player and caster.resolve != null:
			caster.resolve.restore(1)
	else:
		log_lines.append("%s's spell hits %s (%d vs %d)." % [caster.display_name, target.display_name, res.atk_total, res.def_total])

	if count > 0:
		var dmg := ContestResolver.damage(dice, count, sides, 0, res.crit)
		_deal_damage(caster, target, dmg, element)
	if applies_status != "" and target.is_alive():
		_apply_status(target, applies_status, caster)
	return res


func _cast_spell(caster: Combatant, spell: SpellData, target: Combatant, hit_bonus := 0, extra_dice := 0) -> void:
	var defend_stat := "dex" if spell.roll_type == "spell" else "res"
	var count := 0
	if spell.dice_count > 0:
		count = spell.dice_count + extra_dice
	_spell_attack(caster, target, count, spell.dice_sides, spell.element, spell.applies_status, hit_bonus, defend_stat)


## Damage pipeline: DR -> shield absorption -> shatter -> HP -> resolve economy.
func _deal_damage(source: Combatant, target: Combatant, dmg: int, damage_type: String) -> int:
	if dmg <= 0:
		return 0
	dmg = ContestResolver.apply_dr(dmg, target.total_dr() + _buff(target, "dr_bonus"))

	var shield := int(target.temp.get("shield_hp", 0))
	if shield > 0:
		var absorbed := mini(shield, dmg)
		target.temp["shield_hp"] = shield - absorbed
		dmg -= absorbed
		log_lines.append("%s's shield absorbs %d damage." % [target.display_name, absorbed])
		if dmg <= 0:
			return 0

	var shatter := StatusEngine.on_damaged(target.statuses, damage_type, dice)
	if shatter.shatter > 0:
		dmg += shatter.shatter
		log_lines.append("The ice shatters for %d bonus damage!" % shatter.shatter)
		if shatter.add_bleeding:
			_apply_status(target, "bleeding")

	var dealt := target.take_damage(dmg)
	log_lines.append("%s takes %d damage (%d HP remaining)." % [target.display_name, dealt, target.hp])

	if dealt > 0 and target.is_player:
		_drain_resolve(1, "the wound")
	if dealt > 0 and not target.is_alive():
		log_lines.append("%s is slain!" % target.display_name)
		if source.is_player and source.resolve != null:
			source.resolve.restore(2)
			log_lines.append("%s's resolve hardens with the kill (+2)." % source.display_name)
	return dealt


func _apply_on_hit_statuses(attacker: Combatant, defender: Combatant) -> void:
	if attacker.enemy_data != null:
		if attacker.enemy_data.on_hit_status != "":
			_apply_status(defender, attacker.enemy_data.on_hit_status, attacker)
		match attacker.enemy_data.special_id:
			"hexer_drain":
				log_lines.append("%s's hex gnaws at %s's mind!" % [attacker.display_name, defender.display_name])
				if defender.is_player:
					_drain_resolve(1, "the hex")
	if int(attacker.temp.get("poison_arrows", 0)) > 0:
		attacker.temp["poison_arrows"] = int(attacker.temp["poison_arrows"]) - 1
		if attacker.temp["poison_arrows"] <= 0:
			attacker.temp.erase("poison_arrows")
		_apply_status(defender, "poison", attacker)


func _apply_status(target: Combatant, status: String, source: Combatant = null) -> void:
	var ctx := {}
	for line in StatusEngine.apply(target.statuses, status, dice, ctx):
		log_lines.append("%s: %s" % [target.display_name, line])
	if ctx.has("discharge_damage"):
		# Static discharge bypasses DR/defence by design, but still respects
		# shield absorption and feeds the same resolve economy as normal damage.
		var discharge: int = ctx["discharge_damage"]
		var shield := int(target.temp.get("shield_hp", 0))
		if shield > 0:
			var absorbed := mini(shield, discharge)
			target.temp["shield_hp"] = shield - absorbed
			discharge -= absorbed
			log_lines.append("%s's shield absorbs %d discharge damage." % [target.display_name, absorbed])
		if discharge > 0:
			var dealt := target.take_damage(discharge)
			log_lines.append("%s takes %d discharge damage (%d HP remaining)." % [target.display_name, dealt, target.hp])
			if dealt > 0 and target.is_player:
				_drain_resolve(1, "the discharge")
			if dealt > 0 and not target.is_alive():
				log_lines.append("%s is slain!" % target.display_name)
				if source != null and source.is_player and source.resolve != null:
					source.resolve.restore(2)
					log_lines.append("%s's resolve hardens with the kill (+2)." % source.display_name)


# --- Modifier maths --------------------------------------------------------

func _attack_mod_total(c: Combatant) -> int:
	return c.attack_mod() + _roll_bonus(c) + _turn_effect_penalty(c)


func _defence_mod_total(c: Combatant, defend_stat := "dex") -> int:
	var base: int
	if defend_stat == "dex":
		base = c.defence_mod()
		if c.enemy_data != null and c.enemy_data.special_id == "wolf_full_dex_defence":
			base = c.stats.mod("dex") + StatusEngine.stat_penalty(c.statuses, "dex")
	else:
		base = c.stats.half(defend_stat) + StatusEngine.stat_penalty(c.statuses, defend_stat)
	return base + _roll_bonus(c) + _buff(c, "def_bonus") + _turn_effect_penalty(c)


func _defence_bonus(c: Combatant) -> int:
	return SHIELD_DEFENCE_BONUS if c.has_shield else 0


func _roll_bonus(c: Combatant) -> int:
	var bonus := _buff(c, "roll_bonus")
	if c.is_player and c.resolve != null:
		bonus += c.resolve.roll_bonus()
	return bonus


func _turn_effect_penalty(c: Combatant) -> int:
	if not c.is_player:
		return 0
	match turn_effect:
		"rattled": return -1
		"unravelling": return -2
	return 0


# --- Resolve economy -------------------------------------------------------

func _drain_resolve(n: int, cause: String) -> void:
	if player.resolve == null:
		return
	player.resolve.drain(n)
	log_lines.append("%s's resolve slips by %d from %s (%d/%d)." % [player.display_name, n, cause, player.resolve.value, player.resolve.max_value])
	if player.resolve.state() == "broken" and not pending_trauma:
		pending_trauma = true
		log_lines.append("%s's resolve shatters — a trauma takes hold!" % player.display_name)


# --- Buff helpers ----------------------------------------------------------

func _buff(c: Combatant, key: String) -> int:
	var b = c.temp.get(key)
	if b is Dictionary:
		return int(b.get("amount", 0))
	return 0


func _add_buff(c: Combatant, key: String, amount: int, turns: int) -> void:
	# Stacking rule (deliberately simple, not a full stacking-rules system):
	# a second application of the same buff id sums the amounts and keeps the
	# longer of the two remaining durations, rather than overwriting.
	var existing = c.temp.get(key)
	if existing is Dictionary:
		var new_amount: int = int(existing.get("amount", 0)) + amount
		var new_turns: int = maxi(int(existing.get("turns", 0)), turns)
		c.temp[key] = {"amount": new_amount, "turns": new_turns}
	else:
		c.temp[key] = {"amount": amount, "turns": turns}


func _tick_temp(c: Combatant) -> void:
	for key in c.temp.keys():
		var b = c.temp[key]
		if b is Dictionary and b.has("turns"):
			b["turns"] = int(b["turns"]) - 1
			if b["turns"] <= 0:
				c.temp.erase(key)


func _first_living_enemy() -> Combatant:
	for e in enemies:
		if e.is_alive():
			return e
	return null


func _next_living_enemy(exclude: Combatant) -> Combatant:
	for e in enemies:
		if e != exclude and e.is_alive():
			return e
	return null
