extends SceneTree
## Content build tool (Task 11). Run headless:
##   godot --headless -s res://tools/build_content.gd
## Reads const tables below (transcribed from docs/game_design_document.md
## §15/§16/§19/§20/§22/§26/§28) and writes typed .tres resources under
## res://data/{weapons,armours,classes,abilities,spells,consumables}/<id>.tres.
## Idempotent: re-running overwrites existing files.

# --- Weapons (GDD §19 Floor 1 Weapon Dice, Common rarity) ------------------
const WEAPONS := [
	{"id": "dagger", "display_name": "Dagger", "dice_count": 1, "dice_sides": 4, "hit_stat": "dex", "damage_stat": "dex", "damage_type": "pierce", "two_handed": false, "ranged": false, "flat_bonus": 0},
	{"id": "shortsword", "display_name": "Shortsword", "dice_count": 1, "dice_sides": 6, "hit_stat": "str", "damage_stat": "str", "damage_type": "slash", "two_handed": false, "ranged": false, "flat_bonus": 0},
	{"id": "rapier", "display_name": "Rapier", "dice_count": 1, "dice_sides": 6, "hit_stat": "dex", "damage_stat": "dex", "damage_type": "pierce", "two_handed": false, "ranged": false, "flat_bonus": 0},
	{"id": "club", "display_name": "Club", "dice_count": 1, "dice_sides": 6, "hit_stat": "str", "damage_stat": "", "damage_type": "blunt", "two_handed": false, "ranged": false, "flat_bonus": 0},
	{"id": "mace", "display_name": "Mace", "dice_count": 1, "dice_sides": 6, "hit_stat": "str", "damage_stat": "str", "damage_type": "blunt", "two_handed": false, "ranged": false, "flat_bonus": 0},
	{"id": "hand_axe", "display_name": "Hand Axe", "dice_count": 1, "dice_sides": 6, "hit_stat": "str", "damage_stat": "str", "damage_type": "slash", "two_handed": false, "ranged": false, "flat_bonus": 0},
	{"id": "one_handed_sword", "display_name": "One-Handed Sword", "dice_count": 1, "dice_sides": 8, "hit_stat": "best_str_dex", "damage_stat": "", "damage_type": "slash", "two_handed": false, "ranged": false, "flat_bonus": 0},
	{"id": "longsword", "display_name": "Longsword", "dice_count": 1, "dice_sides": 10, "hit_stat": "str", "damage_stat": "str", "damage_type": "slash", "two_handed": true, "ranged": false, "flat_bonus": 0},
	{"id": "claymore", "display_name": "Claymore", "dice_count": 2, "dice_sides": 6, "hit_stat": "str", "damage_stat": "str", "damage_type": "slash", "two_handed": true, "ranged": false, "flat_bonus": 0},
	{"id": "battle_axe", "display_name": "Battle Axe", "dice_count": 1, "dice_sides": 12, "hit_stat": "str", "damage_stat": "str", "damage_type": "slash", "two_handed": true, "ranged": false, "flat_bonus": 0},
	{"id": "colossal_sword", "display_name": "Colossal Sword", "dice_count": 2, "dice_sides": 8, "hit_stat": "str", "damage_stat": "str", "damage_type": "slash", "two_handed": true, "ranged": false, "flat_bonus": 0},
	{"id": "short_bow", "display_name": "Short Bow", "dice_count": 1, "dice_sides": 6, "hit_stat": "dex", "damage_stat": "dex", "damage_type": "pierce", "two_handed": true, "ranged": true, "flat_bonus": 0},
	{"id": "longbow", "display_name": "Longbow", "dice_count": 1, "dice_sides": 8, "hit_stat": "dex", "damage_stat": "dex", "damage_type": "pierce", "two_handed": true, "ranged": true, "flat_bonus": 0},
	{"id": "crossbow", "display_name": "Crossbow", "dice_count": 1, "dice_sides": 10, "hit_stat": "dex", "damage_stat": "", "damage_type": "pierce", "two_handed": true, "ranged": true, "flat_bonus": 0},
	{"id": "wand", "display_name": "Wand", "dice_count": 1, "dice_sides": 4, "hit_stat": "arc", "damage_stat": "arc", "damage_type": "arcane", "two_handed": false, "ranged": false, "flat_bonus": 0},
	# Staff: GDD notes "+1 spell damage" — out of slice scope (spells use SpellData
	# dice, not weapon dice); encoded as an ordinary 1d6+ARC weapon per the brief.
	{"id": "staff", "display_name": "Staff", "dice_count": 1, "dice_sides": 6, "hit_stat": "arc", "damage_stat": "arc", "damage_type": "arcane", "two_handed": true, "ranged": false, "flat_bonus": 0},
]

# --- Armours (GDD §20 Armour DR by Tier, Common rarity) ---------------------
# A Shield is not a resource — its +2 defence lives in CombatEngine
# (SHIELD_DEFENCE_BONUS) and ClassData.starting_shield just flags equip.
const ARMOURS := [
	{"id": "clothing", "display_name": "Clothing", "dr": 0, "dex_penalty": 0},
	{"id": "light_armour", "display_name": "Light Armour", "dr": 1, "dex_penalty": 0},
	{"id": "medium_armour", "display_name": "Medium Armour", "dr": 2, "dex_penalty": 1},
	{"id": "heavy_armour", "display_name": "Heavy Armour", "dr": 3, "dex_penalty": 2},
]

# --- Spells (GDD §26 Spell Lists) -------------------------------------------
const SPELLS := [
	{"id": "ember_bolt", "display_name": "Ember Bolt", "element": "fire", "slot_cost": 1, "dice_count": 1, "dice_sides": 6, "applies_status": "", "roll_type": "spell"},
	{"id": "ignite", "display_name": "Ignite", "element": "fire", "slot_cost": 1, "dice_count": 0, "dice_sides": 6, "applies_status": "burning", "roll_type": "status"},
	{"id": "fireball", "display_name": "Fireball", "element": "fire", "slot_cost": 2, "dice_count": 2, "dice_sides": 6, "applies_status": "burning", "roll_type": "spell"},
	{"id": "spark", "display_name": "Spark", "element": "lightning", "slot_cost": 1, "dice_count": 1, "dice_sides": 6, "applies_status": "static_charge", "roll_type": "spell"},
	{"id": "overcharge", "display_name": "Overcharge", "element": "lightning", "slot_cost": 1, "dice_count": 3, "dice_sides": 0, "applies_status": "static_charge", "roll_type": "status"},
	{"id": "thunder_strike", "display_name": "Thunder Strike", "element": "lightning", "slot_cost": 2, "dice_count": 2, "dice_sides": 6, "applies_status": "static_charge", "roll_type": "spell"},
	{"id": "water_jet", "display_name": "Water Jet", "element": "water", "slot_cost": 1, "dice_count": 1, "dice_sides": 6, "applies_status": "", "roll_type": "spell"},
	{"id": "soak", "display_name": "Soak", "element": "water", "slot_cost": 1, "dice_count": 0, "dice_sides": 6, "applies_status": "drenched", "roll_type": "status"},
	{"id": "tidal_crush", "display_name": "Tidal Crush", "element": "water", "slot_cost": 2, "dice_count": 2, "dice_sides": 6, "applies_status": "drenched", "roll_type": "spell"},
	{"id": "frost_shard", "display_name": "Frost Shard", "element": "ice", "slot_cost": 1, "dice_count": 1, "dice_sides": 6, "applies_status": "", "roll_type": "spell"},
	{"id": "deep_chill", "display_name": "Deep Chill", "element": "ice", "slot_cost": 1, "dice_count": 0, "dice_sides": 6, "applies_status": "chilled", "roll_type": "status"},
	{"id": "glacial_lance", "display_name": "Glacial Lance", "element": "ice", "slot_cost": 2, "dice_count": 2, "dice_sides": 6, "applies_status": "chilled", "roll_type": "spell"},
]
# Note (dice_count semantics for status spells): Overcharge/Spark/Thunder
# Strike encode their Static Charge stack counts in dice_count per the task
# brief (overcharge=3, spark=1 via its base spell dice, thunder_strike=2).
# For the pure-status spells (ignite/soak/deep_chill) dice_count is unused
# for damage (roll_type="status" -> CombatEngine treats count<=0 as no damage
# roll) except overcharge, which stores its stack count of 3 in dice_count
# with dice_sides=0 as a marker that it is not a damage roll.

const ALL_SPELL_IDS := [
	"ember_bolt", "ignite", "fireball", "spark", "overcharge", "thunder_strike",
	"water_jet", "soak", "tidal_crush", "frost_shard", "deep_chill", "glacial_lance",
]

# --- Abilities (GDD §15 class trees, §16 Paladin) ---------------------------
# Fields: id, display_name, description, level_req, is_passive, is_bonus_action,
# slot_cost, refund_on_miss, effect_id, once_per_combat.
const ABILITIES := [
	# Warrior
	{"id": "battle_hardened", "display_name": "Battle Hardened", "description": "+2 flat Max HP at creation, +1 extra Max HP per level.", "level_req": 1, "is_passive": true, "is_bonus_action": false, "slot_cost": 0, "refund_on_miss": false, "effect_id": "battle_hardened", "once_per_combat": false},
	{"id": "cleave", "display_name": "Cleave", "description": "Weapon attack against up to 2 enemies.", "level_req": 2, "is_passive": false, "is_bonus_action": false, "slot_cost": 1, "refund_on_miss": false, "effect_id": "cleave", "once_per_combat": false},
	{"id": "shield_slam", "display_name": "Shield Slam", "description": "Weapon damage; target loses their Bonus Action next turn.", "level_req": 4, "is_passive": false, "is_bonus_action": false, "slot_cost": 1, "refund_on_miss": false, "effect_id": "shield_slam", "once_per_combat": false},
	{"id": "war_cry", "display_name": "War Cry", "description": "+2 to own rolls for 2 turns; restore 2 Resolve.", "level_req": 4, "is_passive": false, "is_bonus_action": true, "slot_cost": 1, "refund_on_miss": false, "effect_id": "war_cry", "once_per_combat": false},
	{"id": "execute", "display_name": "Execute", "description": "Weapon attack; +2d6 damage if target below 50% HP.", "level_req": 6, "is_passive": false, "is_bonus_action": false, "slot_cost": 1, "refund_on_miss": false, "effect_id": "execute", "once_per_combat": false},
	{"id": "iron_stance", "display_name": "Iron Stance", "description": "+3 Damage Reduction until the start of your next turn.", "level_req": 6, "is_passive": false, "is_bonus_action": true, "slot_cost": 1, "refund_on_miss": false, "effect_id": "iron_stance", "once_per_combat": false},
	{"id": "second_wind", "display_name": "Second Wind", "description": "Heal 2d6 + Endurance modifier HP; once per combat.", "level_req": 8, "is_passive": false, "is_bonus_action": true, "slot_cost": 1, "refund_on_miss": false, "effect_id": "second_wind", "once_per_combat": true},
	{"id": "unbreakable", "display_name": "Unbreakable", "description": "The first time you would be reduced to 0 HP each combat, survive on 1 HP instead.", "level_req": 10, "is_passive": true, "is_bonus_action": false, "slot_cost": 0, "refund_on_miss": false, "effect_id": "unbreakable", "once_per_combat": false},

	# Archer
	{"id": "deadeye", "display_name": "Deadeye", "description": "+1 to hit rolls made with ranged weapons.", "level_req": 1, "is_passive": true, "is_bonus_action": false, "slot_cost": 0, "refund_on_miss": false, "effect_id": "deadeye", "once_per_combat": false},
	{"id": "aimed_shot", "display_name": "Aimed Shot", "description": "Ranged attack with +3 to hit and +1d4 damage; slot refunded on miss.", "level_req": 2, "is_passive": false, "is_bonus_action": false, "slot_cost": 1, "refund_on_miss": true, "effect_id": "aimed_shot", "once_per_combat": false},
	{"id": "pinning_shot", "display_name": "Pinning Shot", "description": "Weapon damage; target takes -2 to defence rolls for 2 turns.", "level_req": 4, "is_passive": false, "is_bonus_action": false, "slot_cost": 1, "refund_on_miss": false, "effect_id": "pinning_shot", "once_per_combat": false},
	{"id": "poisoned_arrows", "display_name": "Poisoned Arrows", "description": "Your next 2 attacks apply Poison on hit.", "level_req": 4, "is_passive": false, "is_bonus_action": true, "slot_cost": 1, "refund_on_miss": false, "effect_id": "poisoned_arrows", "once_per_combat": false},
	{"id": "double_shot", "display_name": "Double Shot", "description": "Two separate attack rolls, each at -1 to hit.", "level_req": 6, "is_passive": false, "is_bonus_action": false, "slot_cost": 1, "refund_on_miss": false, "effect_id": "double_shot", "once_per_combat": false},
	{"id": "evasive_fire", "display_name": "Evasive Fire", "description": "Weapon attack; your defence rolls gain +3 until your next turn.", "level_req": 6, "is_passive": false, "is_bonus_action": false, "slot_cost": 1, "refund_on_miss": false, "effect_id": "evasive_fire", "once_per_combat": false},
	{"id": "called_shot", "display_name": "Called Shot", "description": "Weapon attack; on hit, target's next attack automatically misses.", "level_req": 8, "is_passive": false, "is_bonus_action": false, "slot_cost": 1, "refund_on_miss": false, "effect_id": "called_shot", "once_per_combat": false},
	{"id": "perfect_draw", "display_name": "Perfect Draw", "description": "A natural 19 on an attack roll also counts as a critical hit.", "level_req": 10, "is_passive": true, "is_bonus_action": false, "slot_cost": 0, "refund_on_miss": false, "effect_id": "perfect_draw", "once_per_combat": false},

	# Mage
	{"id": "attunement", "display_name": "Attunement", "description": "Elemental status effects you apply last 1 extra turn.", "level_req": 1, "is_passive": true, "is_bonus_action": false, "slot_cost": 0, "refund_on_miss": false, "effect_id": "attunement", "once_per_combat": false},
	{"id": "elemental_access", "display_name": "Elemental Access", "description": "Learn all four elemental jab spells.", "level_req": 2, "is_passive": true, "is_bonus_action": false, "slot_cost": 0, "refund_on_miss": false, "effect_id": "elemental_access", "once_per_combat": false},
	{"id": "elemental_surge", "display_name": "Elemental Surge", "description": "Your next spell this turn gains +2 to hit and +1 extra damage die.", "level_req": 4, "is_passive": false, "is_bonus_action": true, "slot_cost": 1, "refund_on_miss": false, "effect_id": "elemental_surge", "once_per_combat": false},
	{"id": "mana_shield", "display_name": "Mana Shield", "description": "Absorb the next 6 damage you would take.", "level_req": 4, "is_passive": false, "is_bonus_action": true, "slot_cost": 1, "refund_on_miss": false, "effect_id": "mana_shield", "once_per_combat": false},
	{"id": "twin_cast", "display_name": "Twin Cast", "description": "Cast one known jab spell twice.", "level_req": 6, "is_passive": false, "is_bonus_action": false, "slot_cost": 2, "refund_on_miss": false, "effect_id": "twin_cast", "once_per_combat": false},
	{"id": "elemental_mastery", "display_name": "Elemental Mastery", "description": "Pick one element; spells of that element have their cost refunded on a miss.", "level_req": 6, "is_passive": true, "is_bonus_action": false, "slot_cost": 0, "refund_on_miss": false, "effect_id": "elemental_mastery", "once_per_combat": false},
	{"id": "arcane_torrent", "display_name": "Arcane Torrent", "description": "3d6 Arcane damage; cannot be resisted by any element.", "level_req": 8, "is_passive": false, "is_bonus_action": false, "slot_cost": 2, "refund_on_miss": false, "effect_id": "arcane_torrent", "once_per_combat": false},
	{"id": "archmage", "display_name": "Archmage", "description": "All spell damage dice increase by one die size.", "level_req": 10, "is_passive": true, "is_bonus_action": false, "slot_cost": 0, "refund_on_miss": false, "effect_id": "archmage", "once_per_combat": false},

	# Priest
	{"id": "shepherd", "display_name": "Shepherd", "description": "Self-healing restores +2 extra HP; Rest nodes restore +10% more.", "level_req": 1, "is_passive": true, "is_bonus_action": false, "slot_cost": 0, "refund_on_miss": false, "effect_id": "shepherd", "once_per_combat": false},
	{"id": "mend", "display_name": "Mend", "description": "Heal 2d4+2 HP to self.", "level_req": 2, "is_passive": false, "is_bonus_action": false, "slot_cost": 1, "refund_on_miss": false, "effect_id": "mend", "once_per_combat": false},
	{"id": "soothe_mind", "display_name": "Soothe Mind", "description": "Restore 1d6+2 Resolve.", "level_req": 4, "is_passive": false, "is_bonus_action": false, "slot_cost": 1, "refund_on_miss": false, "effect_id": "soothe_mind", "once_per_combat": false},
	{"id": "smite_wicked", "display_name": "Smite the Wicked", "description": "2d6 Holy spell attack.", "level_req": 4, "is_passive": false, "is_bonus_action": false, "slot_cost": 1, "refund_on_miss": false, "effect_id": "smite_wicked", "once_per_combat": false},
	{"id": "sanctuary", "display_name": "Sanctuary", "description": "+2 Damage Reduction and +2 to defence rolls for 2 turns.", "level_req": 6, "is_passive": false, "is_bonus_action": true, "slot_cost": 1, "refund_on_miss": false, "effect_id": "sanctuary", "once_per_combat": false},
	{"id": "purge", "display_name": "Purge", "description": "Remove all negative statuses from self; heal 1d6.", "level_req": 6, "is_passive": false, "is_bonus_action": false, "slot_cost": 1, "refund_on_miss": false, "effect_id": "purge", "once_per_combat": false},
	{"id": "divine_intervention", "display_name": "Divine Intervention", "description": "Heal 3d6 + Arcana modifier HP and restore 1d6 Resolve; once per combat.", "level_req": 8, "is_passive": false, "is_bonus_action": false, "slot_cost": 2, "refund_on_miss": false, "effect_id": "divine_intervention", "once_per_combat": true},
	{"id": "beacon_of_hope", "display_name": "Beacon of Hope", "description": "While above 50% Resolve, +1 to all rolls.", "level_req": 10, "is_passive": true, "is_bonus_action": false, "slot_cost": 0, "refund_on_miss": false, "effect_id": "beacon_of_hope", "once_per_combat": false},

	# Paladin
	{"id": "unwavering_faith", "display_name": "Unwavering Faith", "description": "Maximum Resolve Meter is increased by 10% (rounded down).", "level_req": 1, "is_passive": true, "is_bonus_action": false, "slot_cost": 0, "refund_on_miss": false, "effect_id": "unwavering_faith", "once_per_combat": false},
	{"id": "divine_smite", "display_name": "Divine Smite", "description": "Standard weapon hit roll; standard weapon damage + 2d4 Holy. Slot refunded on miss.", "level_req": 2, "is_passive": false, "is_bonus_action": false, "slot_cost": 1, "refund_on_miss": true, "effect_id": "divine_smite", "once_per_combat": false},
	{"id": "consecrate", "display_name": "Consecrate", "description": "+2 to all rolls on the next turn.", "level_req": 4, "is_passive": false, "is_bonus_action": false, "slot_cost": 1, "refund_on_miss": false, "effect_id": "consecrate", "once_per_combat": false},
	{"id": "divine_shield", "display_name": "Divine Shield", "description": "Grants a temporary shield absorbing a flat amount of damage.", "level_req": 4, "is_passive": false, "is_bonus_action": true, "slot_cost": 1, "refund_on_miss": false, "effect_id": "divine_shield", "once_per_combat": false},
	{"id": "radiant_smite", "display_name": "Radiant Smite", "description": "Standard weapon hit roll; standard weapon damage + 2d6 Holy; drains target Resolve on hit. Slot refunded on miss.", "level_req": 6, "is_passive": false, "is_bonus_action": false, "slot_cost": 1, "refund_on_miss": true, "effect_id": "radiant_smite", "once_per_combat": false},
	{"id": "lay_on_hands", "display_name": "Lay on Hands", "description": "Restore 2d6 HP to self or target.", "level_req": 6, "is_passive": false, "is_bonus_action": false, "slot_cost": 1, "refund_on_miss": false, "effect_id": "lay_on_hands", "once_per_combat": false},
	{"id": "aura_of_conviction", "display_name": "Aura of Conviction", "description": "+1 DR and immune to Resolve drain from enemy abilities, while above 50% Resolve.", "level_req": 8, "is_passive": true, "is_bonus_action": false, "slot_cost": 0, "refund_on_miss": false, "effect_id": "aura_of_conviction", "once_per_combat": false},
	{"id": "avatar_of_light", "display_name": "Avatar of Light", "description": "For 2 turns, attacks deal +2d6 Holy and heal 1d4 per hit. Once per combat.", "level_req": 10, "is_passive": false, "is_bonus_action": false, "slot_cost": 2, "refund_on_miss": false, "effect_id": "avatar_of_light", "once_per_combat": true},
]

# --- Consumables (GDD §22 Consumables, §28 Shop Prices) ---------------------
# No resolve potion per GDD §22 note (Resolve cannot be restored by potions).
const CONSUMABLES := [
	{"id": "lesser_health_potion", "display_name": "Lesser Health Potion", "description": "Restore 1d6 HP.", "effect_id": "heal", "dice_count": 1, "dice_sides": 6, "flat": 0, "price": 15, "is_bonus_action": true},
	{"id": "health_potion", "display_name": "Health Potion", "description": "Restore 2d6 HP.", "effect_id": "heal", "dice_count": 2, "dice_sides": 6, "flat": 0, "price": 30, "is_bonus_action": true},
	{"id": "greater_health_potion", "display_name": "Greater Health Potion", "description": "Restore 3d6 HP.", "effect_id": "heal", "dice_count": 3, "dice_sides": 6, "flat": 0, "price": 60, "is_bonus_action": true},
	{"id": "antidote", "display_name": "Antidote", "description": "Clears Poison.", "effect_id": "antidote", "dice_count": 0, "dice_sides": 0, "flat": 0, "price": 10, "is_bonus_action": true},
	{"id": "bomb", "display_name": "Bomb", "description": "Thrown; deals 2d6 Fire damage.", "effect_id": "bomb", "dice_count": 2, "dice_sides": 6, "flat": 0, "price": 20, "is_bonus_action": true},
	{"id": "bandage", "display_name": "Bandage", "description": "Clears Bleeding.", "effect_id": "bandage", "dice_count": 0, "dice_sides": 0, "flat": 0, "price": 8, "is_bonus_action": true},
	# Scroll of the Elements: cast any known jab spell without consuming a spell
	# slot. This is an Action (not Bonus Action) per GDD §22, and its resolution
	# is spell-cast logic rather than the flat-dice ConsumableData shape — the
	# combat engine's consumable dispatch does not yet special-case it (out of
	# scope for this content task), so effect_id is recorded for future wiring.
	{"id": "scroll_elements", "display_name": "Scroll of the Elements", "description": "Cast any known jab spell without consuming a spell slot.", "effect_id": "scroll_elements", "dice_count": 0, "dice_sides": 0, "flat": 0, "price": 45, "is_bonus_action": false},
]

# --- Classes (GDD §15 Class System, §16 Paladin, §19 starting gear) --------
const CLASSES := [
	{
		"id": "warrior", "display_name": "Warrior",
		"description": "Pure physical powerhouse, tanky damage dealer.",
		"fixed_stats": {"str": 8, "end": 7},
		"base_slots": 1, "slot_levels": [5, 9],
		"ability_ids": ["battle_hardened", "cleave", "shield_slam", "war_cry", "execute", "iron_stance", "second_wind", "unbreakable"],
		"choice_levels": {"4": ["shield_slam", "war_cry"], "6": ["execute", "iron_stance"]},
		"starting_weapon": "shortsword", "starting_armour": "medium_armour", "starting_shield": true,
		"known_spells": [],
	},
	{
		"id": "archer", "display_name": "Archer",
		"description": "Dexterity-based ranged fighter, precise and evasive.",
		"fixed_stats": {"dex": 9},
		"base_slots": 2, "slot_levels": [5, 9],
		"ability_ids": ["deadeye", "aimed_shot", "pinning_shot", "poisoned_arrows", "double_shot", "evasive_fire", "called_shot", "perfect_draw"],
		"choice_levels": {"4": ["pinning_shot", "poisoned_arrows"], "6": ["double_shot", "evasive_fire"]},
		"starting_weapon": "short_bow", "starting_armour": "light_armour", "starting_shield": false,
		"known_spells": [],
	},
	{
		"id": "mage", "display_name": "Mage",
		"description": "Pure Arcana caster, master of elemental combos.",
		"fixed_stats": {"arc": 9},
		"base_slots": 4, "slot_levels": [3, 5, 7, 9],
		"ability_ids": ["attunement", "elemental_access", "elemental_surge", "mana_shield", "twin_cast", "elemental_mastery", "arcane_torrent", "archmage"],
		"choice_levels": {"4": ["elemental_surge", "mana_shield"], "6": ["twin_cast", "elemental_mastery"]},
		"starting_weapon": "wand", "starting_armour": "clothing", "starting_shield": false,
		# Elemental Access (L2) grants the full jab-spell/element list for the slice.
		"known_spells": ALL_SPELL_IDS,
	},
	{
		"id": "priest", "display_name": "Priest",
		"description": "Support and Resolve specialist, healer and buffer.",
		"fixed_stats": {"res": 8, "arc": 7},
		"base_slots": 3, "slot_levels": [3, 5, 7, 9],
		"ability_ids": ["shepherd", "mend", "soothe_mind", "smite_wicked", "sanctuary", "purge", "divine_intervention", "beacon_of_hope"],
		"choice_levels": {"4": ["soothe_mind", "smite_wicked"], "6": ["sanctuary", "purge"]},
		"starting_weapon": "mace", "starting_armour": "clothing", "starting_shield": false,
		"known_spells": [],
	},
	{
		"id": "paladin", "display_name": "Paladin",
		"description": "Holy hybrid — flexible physical build with magical foundation.",
		"fixed_stats": {"arc": 6, "res": 7},
		"base_slots": 2, "slot_levels": [3, 5, 7, 9],
		"ability_ids": ["unwavering_faith", "divine_smite", "consecrate", "divine_shield", "radiant_smite", "lay_on_hands", "aura_of_conviction", "avatar_of_light"],
		"choice_levels": {"4": ["consecrate", "divine_shield"], "6": ["radiant_smite", "lay_on_hands"]},
		"starting_weapon": "one_handed_sword", "starting_armour": "medium_armour", "starting_shield": false,
		"known_spells": [],
	},
]

# --- Enemies (GDD §27 Floor 1 Stat Blocks) ----------------------------------
# Fields map 1:1 onto EnemyData. Attack column -> attack_dice_count/sides/flat
# + damage_type. Simplifications versus the GDD prose (engine limitations,
# noted inline on the affected rows):
#   - Giant Rat's "Bleeding on crit" and Dire Wolf's "Bleeding on hit roll >=
#     defender+5" are both encoded as a flat on_hit_status "bleeding" (applies
#     on every successful hit) because CombatEngine._apply_on_hit_statuses
#     only supports an unconditional per-hit status, not crit-only or
#     margin-conditional triggers. No "dire_wolf_rider" special exists.
#   - Goblin Shaman's "Ignite" on-hit effect is encoded as on_hit_status
#     "burning" (the same status the Ignite spell applies) rather than a
#     separate spell-cast, since enemies only have a single flat attack.
#   - Cultist Acolyte's Ember Bolt is encoded as a plain 1d6 fire attack;
#     there is no distinct "arcana attacker" special in CombatEngine, and
#     enemy attack rolls always use the Strength modifier (Combatant.
#     attack_mod defaults to "str" when there is no weapon) regardless of
#     the attacker's Arcana score — out of scope for this content task.
#   - Giant Centipede's "1d6 x2 attacks" is encoded as a single 2d6 roll
#     because CombatEngine._weapon_attack resolves one attack per turn with
#     no multi-attack support.
#   - Corrupted Knight's "1 Resolve drain on hit" reuses special_id
#     "hexer_drain", which CombatEngine already dispatches generically in
#     _apply_on_hit_statuses (drain 1 Resolve on any successful hit by the
#     owning enemy) — identical semantics, so no new special was added.
const ENEMIES := [
	# --- Goblins (regulars) ---
	{"id": "goblin_warrior", "display_name": "Goblin Warrior", "max_hp": 8, "strength": 5, "dexterity": 6, "endurance": 4, "arcana": 1, "resolve": 3, "attack_dice_count": 1, "attack_dice_sides": 6, "attack_flat": 0, "damage_type": "slash", "dr": 0, "xp": 10, "gold_min": 3, "gold_max": 6, "on_hit_status": "", "special_id": "", "is_elite": false, "is_boss": false, "category": "goblins"},
	{"id": "goblin_berserker", "display_name": "Goblin Berserker", "max_hp": 10, "strength": 7, "dexterity": 5, "endurance": 4, "arcana": 1, "resolve": 2, "attack_dice_count": 1, "attack_dice_sides": 8, "attack_flat": 0, "damage_type": "slash", "dr": 0, "xp": 10, "gold_min": 4, "gold_max": 7, "on_hit_status": "", "special_id": "", "is_elite": false, "is_boss": false, "category": "goblins"},
	{"id": "goblin_archer", "display_name": "Goblin Archer", "max_hp": 6, "strength": 3, "dexterity": 8, "endurance": 3, "arcana": 1, "resolve": 3, "attack_dice_count": 1, "attack_dice_sides": 6, "attack_flat": 0, "damage_type": "pierce", "dr": 0, "xp": 10, "gold_min": 3, "gold_max": 6, "on_hit_status": "", "special_id": "", "is_elite": false, "is_boss": false, "category": "goblins"},
	{"id": "goblin_shaman", "display_name": "Goblin Shaman", "max_hp": 7, "strength": 2, "dexterity": 5, "endurance": 3, "arcana": 7, "resolve": 5, "attack_dice_count": 1, "attack_dice_sides": 4, "attack_flat": 0, "damage_type": "blunt", "dr": 0, "xp": 10, "gold_min": 5, "gold_max": 8, "on_hit_status": "burning", "special_id": "", "is_elite": false, "is_boss": false, "category": "goblins"},
	{"id": "goblin_brute", "display_name": "Goblin Brute", "max_hp": 16, "strength": 8, "dexterity": 3, "endurance": 7, "arcana": 1, "resolve": 3, "attack_dice_count": 1, "attack_dice_sides": 10, "attack_flat": 0, "damage_type": "blunt", "dr": 1, "xp": 10, "gold_min": 5, "gold_max": 9, "on_hit_status": "", "special_id": "", "is_elite": false, "is_boss": false, "category": "goblins"},
	# --- Beasts (regulars) ---
	{"id": "giant_rat", "display_name": "Giant Rat", "max_hp": 5, "strength": 3, "dexterity": 7, "endurance": 3, "arcana": 1, "resolve": 2, "attack_dice_count": 1, "attack_dice_sides": 4, "attack_flat": 0, "damage_type": "pierce", "dr": 0, "xp": 10, "gold_min": 1, "gold_max": 3, "on_hit_status": "bleeding", "special_id": "", "is_elite": false, "is_boss": false, "category": "beasts"},
	{"id": "wolf", "display_name": "Wolf", "max_hp": 9, "strength": 6, "dexterity": 7, "endurance": 5, "arcana": 1, "resolve": 4, "attack_dice_count": 1, "attack_dice_sides": 6, "attack_flat": 0, "damage_type": "slash", "dr": 0, "xp": 10, "gold_min": 2, "gold_max": 4, "on_hit_status": "", "special_id": "", "is_elite": false, "is_boss": false, "category": "beasts"},
	{"id": "dire_wolf", "display_name": "Dire Wolf", "max_hp": 14, "strength": 7, "dexterity": 7, "endurance": 6, "arcana": 1, "resolve": 5, "attack_dice_count": 1, "attack_dice_sides": 8, "attack_flat": 0, "damage_type": "slash", "dr": 0, "xp": 10, "gold_min": 4, "gold_max": 7, "on_hit_status": "bleeding", "special_id": "", "is_elite": false, "is_boss": false, "category": "beasts"},
	{"id": "bear", "display_name": "Bear", "max_hp": 20, "strength": 9, "dexterity": 4, "endurance": 8, "arcana": 1, "resolve": 5, "attack_dice_count": 1, "attack_dice_sides": 10, "attack_flat": 2, "damage_type": "slash", "dr": 1, "xp": 10, "gold_min": 5, "gold_max": 8, "on_hit_status": "", "special_id": "", "is_elite": false, "is_boss": false, "category": "beasts"},
	{"id": "snake", "display_name": "Snake", "max_hp": 6, "strength": 3, "dexterity": 8, "endurance": 3, "arcana": 1, "resolve": 2, "attack_dice_count": 1, "attack_dice_sides": 4, "attack_flat": 0, "damage_type": "pierce", "dr": 0, "xp": 10, "gold_min": 2, "gold_max": 4, "on_hit_status": "poison", "special_id": "", "is_elite": false, "is_boss": false, "category": "beasts"},
	# --- Cultists (regulars) ---
	{"id": "cultist_initiate", "display_name": "Cultist Initiate", "max_hp": 8, "strength": 5, "dexterity": 5, "endurance": 4, "arcana": 3, "resolve": 5, "attack_dice_count": 1, "attack_dice_sides": 6, "attack_flat": 0, "damage_type": "slash", "dr": 0, "xp": 10, "gold_min": 3, "gold_max": 6, "on_hit_status": "", "special_id": "", "is_elite": false, "is_boss": false, "category": "cultists"},
	{"id": "cultist_zealot", "display_name": "Cultist Zealot", "max_hp": 11, "strength": 7, "dexterity": 4, "endurance": 5, "arcana": 2, "resolve": 6, "attack_dice_count": 1, "attack_dice_sides": 8, "attack_flat": 0, "damage_type": "slash", "dr": 0, "xp": 10, "gold_min": 4, "gold_max": 7, "on_hit_status": "", "special_id": "", "is_elite": false, "is_boss": false, "category": "cultists"},
	{"id": "cultist_acolyte", "display_name": "Cultist Acolyte", "max_hp": 7, "strength": 2, "dexterity": 4, "endurance": 3, "arcana": 6, "resolve": 6, "attack_dice_count": 1, "attack_dice_sides": 6, "attack_flat": 0, "damage_type": "fire", "dr": 0, "xp": 10, "gold_min": 4, "gold_max": 7, "on_hit_status": "", "special_id": "", "is_elite": false, "is_boss": false, "category": "cultists"},
	{"id": "cultist_hexer", "display_name": "Cultist Hexer", "max_hp": 8, "strength": 2, "dexterity": 5, "endurance": 3, "arcana": 7, "resolve": 7, "attack_dice_count": 1, "attack_dice_sides": 4, "attack_flat": 0, "damage_type": "arcane", "dr": 0, "xp": 10, "gold_min": 5, "gold_max": 8, "on_hit_status": "", "special_id": "hexer_drain", "is_elite": false, "is_boss": false, "category": "cultists"},
	# --- Elites (XP 25 each) ---
	{"id": "giant_spider", "display_name": "Giant Spider", "max_hp": 24, "strength": 6, "dexterity": 8, "endurance": 6, "arcana": 1, "resolve": 4, "attack_dice_count": 1, "attack_dice_sides": 8, "attack_flat": 0, "damage_type": "pierce", "dr": 1, "xp": 25, "gold_min": 10, "gold_max": 15, "on_hit_status": "poison", "special_id": "", "is_elite": true, "is_boss": false, "category": "beasts"},
	{"id": "giant_centipede", "display_name": "Giant Centipede", "max_hp": 20, "strength": 7, "dexterity": 9, "endurance": 5, "arcana": 1, "resolve": 3, "attack_dice_count": 2, "attack_dice_sides": 6, "attack_flat": 0, "damage_type": "slash", "dr": 1, "xp": 25, "gold_min": 10, "gold_max": 15, "on_hit_status": "bleeding", "special_id": "", "is_elite": true, "is_boss": false, "category": "beasts"},
	{"id": "cult_ritualist", "display_name": "Cult Ritualist", "max_hp": 18, "strength": 3, "dexterity": 4, "endurance": 4, "arcana": 8, "resolve": 8, "attack_dice_count": 2, "attack_dice_sides": 4, "attack_flat": 0, "damage_type": "corrupt", "dr": 0, "xp": 25, "gold_min": 12, "gold_max": 18, "on_hit_status": "", "special_id": "ritualist_drain", "is_elite": true, "is_boss": false, "category": "cultists"},
	# --- Bosses (XP 100 each, gold 30-50) ---
	{"id": "goblin_king", "display_name": "Goblin King", "max_hp": 40, "strength": 7, "dexterity": 6, "endurance": 6, "arcana": 3, "resolve": 6, "attack_dice_count": 1, "attack_dice_sides": 8, "attack_flat": 2, "damage_type": "slash", "dr": 1, "xp": 100, "gold_min": 30, "gold_max": 50, "on_hit_status": "", "special_id": "goblin_king_summon", "is_elite": false, "is_boss": true, "category": "goblins"},
	{"id": "ogre", "display_name": "Ogre", "max_hp": 55, "strength": 10, "dexterity": 3, "endurance": 9, "arcana": 1, "resolve": 4, "attack_dice_count": 2, "attack_dice_sides": 8, "attack_flat": 3, "damage_type": "blunt", "dr": 1, "xp": 100, "gold_min": 30, "gold_max": 50, "on_hit_status": "", "special_id": "ogre_telegraph", "is_elite": false, "is_boss": true, "category": "beasts"},
	{"id": "giant_wolf", "display_name": "Giant Wolf", "max_hp": 38, "strength": 8, "dexterity": 9, "endurance": 6, "arcana": 1, "resolve": 5, "attack_dice_count": 1, "attack_dice_sides": 10, "attack_flat": 2, "damage_type": "slash", "dr": 0, "xp": 100, "gold_min": 30, "gold_max": 50, "on_hit_status": "bleeding", "special_id": "wolf_full_dex_defence", "is_elite": false, "is_boss": true, "category": "beasts"},
	{"id": "corrupted_knight", "display_name": "Corrupted Knight", "max_hp": 45, "strength": 8, "dexterity": 4, "endurance": 8, "arcana": 5, "resolve": 8, "attack_dice_count": 1, "attack_dice_sides": 10, "attack_flat": 2, "damage_type": "slash", "dr": 3, "xp": 100, "gold_min": 30, "gold_max": 50, "on_hit_status": "", "special_id": "hexer_drain", "is_elite": false, "is_boss": true, "category": "cultists"},
]


func _init() -> void:
	print("=== Dungeon Descent content build ===")
	var counts := {}
	counts["weapons"] = _build(WEAPONS, "res://data/weapons", "res://scripts/data/weapon_data.gd")
	counts["armours"] = _build(ARMOURS, "res://data/armours", "res://scripts/data/armour_data.gd")
	counts["spells"] = _build(SPELLS, "res://data/spells", "res://scripts/data/spell_data.gd")
	counts["abilities"] = _build(ABILITIES, "res://data/abilities", "res://scripts/data/ability_data.gd")
	counts["consumables"] = _build(CONSUMABLES, "res://data/consumables", "res://scripts/data/consumable_data.gd")
	counts["classes"] = _build(CLASSES, "res://data/classes", "res://scripts/data/class_data.gd")
	counts["enemies"] = _build(ENEMIES, "res://data/enemies", "res://scripts/data/enemy_data.gd")

	print("Weapons: %d, Armours: %d, Spells: %d, Abilities: %d, Consumables: %d, Classes: %d, Enemies: %d" % [
		counts["weapons"], counts["armours"], counts["spells"], counts["abilities"],
		counts["consumables"], counts["classes"], counts["enemies"],
	])
	print("=== Content build complete ===")
	quit()


func _build(rows: Array, dir: String, script_path: String) -> int:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var script: GDScript = load(script_path)
	var n := 0
	for row in rows:
		var res: Resource = script.new()
		for key in row.keys():
			var value = row[key]
			var current = res.get(key)
			if current is Array and value is Array:
				# Typed Array properties (Array[int]/Array[String]) silently
				# reject plain-Array assignment via set(); assign() coerces
				# element-wise into the existing typed array instead.
				current.assign(value)
				res.set(key, current)
			else:
				res.set(key, value)
		var out_path := "%s/%s.tres" % [dir, row["id"]]
		var err := ResourceSaver.save(res, out_path)
		if err != OK:
			push_error("Failed to save %s: %d" % [out_path, err])
		else:
			n += 1
	return n
