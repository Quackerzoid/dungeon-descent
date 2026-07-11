# GAME DESIGN DOCUMENT
## Untitled Dungeon Crawler
### Co-operative Online Dungeon Crawler

**Genre:** Dungeon Crawler (Co-op, 1-4 Players)
**Combat System:** Turn-Based, D20 Contest Rolls
**Map System:** Slay the Spire-style Descending Node Map
**Magic System:** Elemental with Status Effect Interactions

*Version 0.5 — Early Design*

---

## Table of Contents

1. [Game Overview](#1-game-overview)
2. [Character Stats](#2-character-stats)
3. [Combat System](#3-combat-system)
4. [Action Economy](#4-action-economy)
5. [Elemental Magic System](#5-elemental-magic-system)
6. [Elemental Interaction Web](#6-elemental-interaction-web)
7. [Spell Slots](#7-spell-slots)
8. [Resolve Meter](#8-resolve-meter)
9. [Dungeon Structure](#9-dungeon-structure)
10. [Map Generation Rules](#10-map-generation-rules)
11. [Node Types](#11-node-types)
12. [Boss Encounters](#12-boss-encounters)
13. [The Abyss — Final Floor](#13-the-abyss--final-floor)
14. [Progression System](#14-progression-system)
15. [Class System](#15-class-system)
16. [Paladin Class Design](#16-paladin-class-design)
17. [Damage Types](#17-damage-types)
18. [Gear System](#18-gear-system)
19. [Weapon Types](#19-weapon-types)
20. [Armour System](#20-armour-system)
21. [Item Rarity System](#21-item-rarity-system)
22. [Consumables](#22-consumables)
23. [Floor 1 Enemy Design](#23-floor-1-enemy-design)
24. [Floor 2 Enemy Design](#24-floor-2-enemy-design)
25. [Status Effects](#25-status-effects)
26. [Spell Lists](#26-spell-lists)
27. [Floor 1 Stat Blocks](#27-floor-1-stat-blocks)
28. [Economy](#28-economy)

---

## 1. Game Overview

This is a co-operative online dungeon crawler for 1-4 players. Players descend through a branching node map across 4 dungeon floors, fighting enemies, managing resources, and ultimately confronting the Ancient Dragon in The Abyss.

The game features turn-based combat using D20 contest rolls, an elemental magic system with deep status effect interactions, and a dual progression system combining gear accumulation with class levelling.

Characters have static positions in combat — there is no movement system. The focus is on tactical decision making through ability usage, elemental combos, and resource management across spell slots, HP, and a Resolve Meter inspired by Darkest Dungeon.

### Art Style

**Pixel-art Dark Souls.** The game should feel like a FromSoftware title rendered in pixel art — dark, oppressive, and atmospheric. Think dense environmental detail, moody lighting, heavy shadow, and a sense of constant dread. Character and enemy designs should feel weighty and grounded rather than cartoonish. The pixel art style should not soften the tone — every floor should feel distinctly more oppressive than the last, with The Abyss feeling genuinely terrifying.

### Solo Mode (v1)

*The Floor 1 slice targets a single player.* v1 ships as a solo experience — one character, one save, one run at a time. Co-op is the long-term vision but is not part of this build.

— Encounter sizes across nodes, elites, and bosses are tuned for a lone character rather than a full party of four
— Abilities and spells written with a party-wide target (buffs, heals, auras) instead affect the caster only in solo play
— Co-op, when it arrives, scales enemy count and/or HP upward to keep encounters challenging against multiple characters — exact scaling factors are TBD

---

## 2. Character Stats

The game uses five core stats that govern all character capabilities across physical, magical and mental domains.

| Stat | Role |
|---|---|
| **Strength** | Melee damage, physical power |
| **Dexterity** | Accuracy, speed, finesse, defensive evasion |
| **Endurance** | Hit Points, stamina, physical resistance |
| **Arcana** | Spell power, elemental attunement |
| **Resolve** | Mental defence, willpower, morale, Resolve Meter |

### Stat Point Allocation

| Parameter | Value |
|---|---|
| Total Starting Points | 25 |
| Minimum per Stat | 1 |
| Maximum per Stat | 10 |
| Minimum Floor Cost | 5 points (1 per stat) |
| Freely Assignable | 20 points |

### Modifier Formula

**Modifier = Stat Value — 5**

| Stat Value | Modifier |
|---|---|
| 1 | -4 |
| 2 | -3 |
| 3 | -2 |
| 4 | -1 |
| 5 | +0 |
| 6 | +1 |
| 7 | +2 |
| 8 | +3 |
| 9 | +4 |
| 10 | +5 |

### Hit Points

**Starting HP = 10 + (2 × Endurance)**

**Per Level Up = + Endurance stat added to Max HP**

HP scales with class level — each time a player levels up, their Endurance stat is added to their maximum HP. This rewards Endurance investment and ensures players can survive tougher enemies on later floors.

| Endurance | Starting HP | HP per Level | Max HP at Level 10 |
|---|---|---|---|
| 1 | 12 | +1 | 21 |
| 3 | 16 | +3 | 43 |
| 5 | 20 | +5 | 65 |
| 7 | 24 | +7 | 87 |
| 10 | 30 | +10 | 130 |

### Example Builds

| Build | STR | DEX | END | ARC | RES | Total |
|---|---|---|---|---|---|---|
| Warrior | 10 | 6 | 5 | 1 | 3 | 25 |
| Mage | 1 | 3 | 4 | 10 | 7 | 25 |
| Rogue | 2 | 10 | 4 | 2 | 7 | 25 |
| Paladin | 6 | 2 | 6 | 4 | 7 | 25 |
| Balanced | 5 | 5 | 5 | 5 | 5 | 25 |

---

## 3. Combat System

Combat uses a D20 contest roll system. Rather than rolling against a flat threshold, attackers roll against the defender's own roll, creating dynamic and unpredictable encounters.

### Roll Resolution Table

| Roll Type | Attacker Roll | Defender Roll |
|---|---|---|
| Physical Hit | D20 + Stat Modifier | D20 + floor(Dex Modifier / 2) |
| Spell Hit | D20 + Arcana Modifier | D20 + floor(Dex Modifier / 2) |
| Utility Spell | D20 + Arcana Modifier | D20 + floor(Resolve Modifier / 2) |
| Status Effect | D20 + Arcana Modifier | D20 + floor(Resolve Modifier / 2) |

The attacker's total must exceed the defender's total for the attack to land.

### Halved Defender Modifier Table

| Stat Value | Full Modifier | Halved (floor) |
|---|---|---|
| 1 | -4 | -2 |
| 2 | -3 | -2 |
| 3 | -2 | -1 |
| 4 | -1 | -1 |
| 5 | +0 | +0 |
| 6 | +1 | +0 |
| 7 | +2 | +1 |
| 8 | +3 | +1 |
| 9 | +4 | +2 |
| 10 | +5 | +2 |

### Critical Hits and Misses

**Critical Hit (Natural 20)**
— Automatic hit regardless of modifiers or defender roll
— Damage is set to the maximum possible roll for the weapon/spell
— That maximum is then doubled
— Example: D8 weapon = 8 × 2 = 16 damage

**Critical Miss (Natural 1)**
— Automatic miss regardless of modifiers or defender roll
— Potential for fumble effects (dropped weapon, self-damage, etc.)

### Damage Rolls

**Damage = Weapon/Spell Dice + Stat Modifier (if specified) + Other Effects**

Whether a stat modifier applies to damage is determined on a per-weapon/spell basis. Some weapons deal flat dice damage only, whilst others scale with the relevant stat.

### Damage Reduction

**Final Damage = Incoming Damage - Armour DR (minimum 1 damage)**

— Flat damage reduction from armour is applied to incoming damage
— A minimum of 1 damage always gets through — DR can never fully negate a hit
— DR is applied before resistances and vulnerabilities

---

## 4. Action Economy

Each turn a character (player or NPC) receives a fixed set of actions. This system applies equally to all characters in the game.

| Action Type | Description |
|---|---|
| **Action** | Main activity — attack, cast a spell, use a consumable, use an ability |
| **Bonus Action** | Smaller supplementary activity — certain abilities tagged as bonus actions, use a consumable |

There are no reactions in this system. Turn flow is clean and straightforward — each character takes their Action and Bonus Action on their turn, then play passes to the next character.

---

## 5. Elemental Magic System

The magic system is built around four elements, each with unique status effects. Elements interact with each other to create powerful combos, rewarding players who set up their attacks strategically.

### Fire
— **Status Effect:** Burning
— **Effect:** Damage over time each turn
— **Extra:** Burning could reduce Endurance checks (heat exhaustion)

### Lightning
— **Status Effect:** Static Charge
— **Effect:** Stacks build up on the enemy; once threshold is reached, charge discharges automatically dealing a burst of damage proportional to stacks built
— **Extra:** Enemies nearing discharge threshold visibly arc with electricity

### Water
— **Status Effect:** Drenched
— **Effect:** Setup status — enables powerful combos with other elements
— **Role:** Support and combo enabler

### Ice
— **Status Effect:** Chilled / Frozen
— **Chilled:** Slows the enemy, reducing their Dexterity
— **Frozen:** Triggered when a Drenched enemy is hit with Ice; full action stop for 1-2 turns
— **Extra:** Chilled enemies could also have reduced Resolve

---

## 6. Elemental Interaction Web

Elements interact with each other and with physical attacks to create a deep web of tactical options.

| Setup | Follow-Up | Result |
|---|---|---|
| Water spell | — | Applies Drenched |
| Drenched | Ice spell | Frozen (can't act 1-2 turns) |
| Drenched | Lightning spell | Double Static Charge stacks |
| Frozen | Lightning discharge | Burst damage + extended Frozen duration |
| Frozen | Fire spell | Shatter (burst damage) |
| Frozen | Physical attack | Shatter + Bleeding |
| Burning | Water spell | Extinguished + Drenched |

### Key Combo Chains

— Water > Ice > Fire — Drench, Freeze, then Shatter for burst damage
— Water > Lightning — Drench for double Static Charge stacking, faster discharge
— Water > Ice > Lightning — Drench, Freeze, then discharge for burst + extended Freeze
— Water > Ice > Physical — Drench, Freeze, then Shatter + Bleeding
— Fire > Water — Clear Burning but apply Drenched, setting up combos

---

## 7. Spell Slots

Spell-based abilities consume spell slots when cast. Spell slots are a limited resource that is restored at rest sites and when starting a new floor.

### Spell Slot Rules

— Spell slot counts vary per class
— Slots are consumed when an ability is cast
— Some abilities refund the slot on miss (specified per ability)
— Slots are restored at Rest nodes
— Starting a new floor automatically refills all spell slots
— Starting a new floor also restores HP to full
— Starting a new floor does **NOT** restore the Resolve Meter

---

## 8. Resolve Meter

The Resolve Meter represents a character's mental fortitude. Inspired by Darkest Dungeon's stress system, the meter starts full at the beginning of a dungeon run and depletes over time.

**Max Resolve Meter = 10 + (2 × Resolve Stat)**

### Depletion Sources

— Taking damage
— Witnessing allies fall
— Certain enemy abilities (fear, curses, taunts)
— Critical misses
— Dark or oppressive environments
— Failing a utility spell contest

### Restoration Sources

— Landing a Critical Hit
— Killing an enemy
— Ally support spells
— Resting between encounters
— Certain items

*Critically, the Resolve Meter does NOT reset between floors. It is a long-term resource that persists across the entire dungeon run.*

### Threshold Effects

| Meter % | State | Effect |
|---|---|---|
| 100-76% | **Resolute** | +1 to all rolls |
| 75-51% | **Composed** | No effect — neutral baseline |
| 50-26% | **Shaken** | D20 must beat 4 at start of turn or roll 1d6 on Shaken Effect Table |
| 25-1% | **Breaking** | D20 must beat 9 at start of turn or roll 1d8 on Breaking Effect Table |
| 0% | **Broken** | Player must choose a Trauma Modifier. Resolve resets to 50%. |

### Shaken Effect Table (1d6)

On a failed threshold roll during the Shaken state, roll 1d6. The effect applies for the rest of the current turn only.

| Roll | Effect | Name |
|---|---|---|
| 1 | -1 to all rolls | **Rattled** |
| 2 | Lose Bonus Action | **Trembling** |
| 3 | Target Random Character | **Paranoid** |
| 4 | Bonus damage but defence roll halved | **Reckless** |
| 5 | Attack rolls made twice, higher or lower randomly | **Frenzied** |
| 6 | Can only target last enemy that hit you | **Fixated** |

### Breaking Effect Table (1d8)

On a failed threshold roll during the Breaking state, roll 1d8. The effect applies for the rest of the current turn only.

| Roll | Effect | Name |
|---|---|---|
| 1 | -1 to all rolls | **Rattled** |
| 2 | -2 to all rolls | **Unravelling** |
| 3 | Skip turn entirely | **Catatonic** |
| 4 | Lose Bonus Action | **Trembling** |
| 5 | Target Random Character | **Paranoid** |
| 6 | Bonus damage but defence roll halved | **Reckless** |
| 7 | Attack rolls made twice, higher or lower randomly | **Frenzied** |
| 8 | Can only target last enemy that hit you | **Fixated** |

### Broken State — Trauma Modifiers

When the Resolve Meter reaches 0%, the player is presented with 3 randomly selected Trauma Modifiers and must choose one. After selecting, the Resolve Meter resets to 50%.

Trauma Modifiers are semi-permanent character passives — each provides both a negative effect and a positive effect. They act as psychological scars from the mental collapse. Trauma Modifiers can only be removed through certain high-level spells or special encounters. There is no limit to the number of Trauma Modifiers a character can accumulate.

| Modifier | Negative | Positive |
|---|---|---|
| **Tunnel Vision** | Can only target one enemy per combat until they die | All attacks against your chosen target deal bonus damage |
| **Paranoia** | Ally support spells and heals have a 25% chance to be refused | +2 to Resolve threshold rolls |
| **Void Touched** | Take 1 Corrupt damage at the start of every turn | Corrupt damage dealt is increased significantly |
| **Battle Scarred** | Maximum HP reduced by 10% | Gain 1 flat damage reduction permanently |
| **Tremors** | Dexterity modifier halved for hit rolls | Strength modifier doubled for damage rolls |
| **Iron Will** | Maximum HP reduced by 15% | Resolve threshold rolls made with advantage (roll twice, take higher) |
| **Feral** | Cannot use spells or abilities — only basic weapon attacks | Basic weapon attacks deal an additional 1d4 damage |
| **Phobia** | Random enemy category causes -2 to all rolls when present | Deal bonus damage against that same category |
| **Compulsion** | D20 + Resolve Modifier vs DC 7 at start of combat — fail consumes a random consumable | Consumable effects are doubled |
| **Martyrdom** | Take 1 damage whenever an ally takes damage | Can absorb a killing blow on an ally, surviving on 1 HP |
| **Obsession** | Cannot switch targets until first target is dead | +2 to hit and damage against Obsession target |
| **Guilt** | -1 to all rolls until end of next turn after a kill | Stacking +1 to damage rolls after every kill for rest of combat |
| **Hyperfocus** | Can only use one ability per combat | That ability costs no spell slots for the entire combat |

---

## 9. Dungeon Structure

The dungeon uses a Slay the Spire-style descending node map. Players begin at the top and choose their path downward through branching nodes, each layer pulling them deeper into the dungeon.

| Floor | Theme | Layers | Boss Layer | Flavour |
|---|---|---|---|---|
| 1 | Upper Dungeon | 15 | Layer 16 | Dimly lit corridors, weak enemies, introductory |
| 2 | Caverns | 15 | Layer 16 | Natural cave systems, tougher enemies, darker |
| 3 | Catacombs | 15 | Layer 16 | Vast burial halls, undead enemies, claustrophobic |
| 4 | The Abyss | 5 | Layer 6 | Final floor, brutal difficulty, culminates in Final Boss |

### Difficulty Ramp

| Floor | Enemy Strength | Resolve Drain | Notes |
|---|---|---|---|
| 1 | Low | Normal | Eases player in |
| 2 | Medium | Normal | Difficulty spike begins |
| 3 | High | Increased | Undead atmosphere weighs on the mind |
| 4 | Very High | Severe | Brutal, punishing, climactic |

---

## 10. Map Generation Rules

### Structure

— Each layer has between 2 and 4 nodes
— Each node connects to 1-3 nodes in the layer below
— Paths cannot cross — keeps the map readable
— Every node must be reachable from the start
— Every node must have a path to the boss
— No dead ends — every node connects downward
— At least 2 distinct paths must exist from start to boss
— Players can see the entire map from the start (except The Abyss)
— Once a path is chosen, other connections are locked — no backtracking

### Node Placement Rules

— Layer 1 — Combat or Event only
— Final Layer — Always Boss (sole node)
— Rest sites cannot appear in layers 1-3
— Shop cannot appear in layers 1-3
— Elite cannot appear in layers 1-2
— No two Rest nodes can appear in the same layer
— No two Shop nodes can appear in the same layer

### Guaranteed Minimums per Floor

| Node Type | Minimum per Floor |
|---|---|
| Combat | 8 |
| Elite | 2 |
| Rest | 3 |
| Event | 4 |
| Treasure | 2 |
| Shop | 2 |

### Scaling per Floor

| Floor | Layers | Nodes per Layer | Notes |
|---|---|---|---|
| 1 | 15 | 2-3 | Introductory, lighter |
| 2 | 15 | 2-4 | Standard |
| 3 | 15 | 3-4 | Denser, more choices |
| 4 | 5 | 2-4 | The Abyss — special rules apply |

---

## 11. Node Types

### Combat
— Standard enemy encounter
— Rewards: Gold and chance of item/weapon/spell drop
— Most common node type on the map (~40%)

### Elite
— Tougher single enemy or small group
— Guaranteed better loot than standard combat
— Rewards: Gold, guaranteed item drop, chance of rare drop (~15%)

### Boss
— End of floor encounter, unique named enemy
— Guaranteed significant rewards — new weapon, spell, or powerful item
— Unlocks the next floor

### Rest
— Player chooses one of: restore a portion of HP, or restore a portion of Resolve Meter
— Also restores all spell slots
— Forced choice between HP and Resolve adds tension (~15%)

### Event
— Narrative encounter, text based
— Could be good, bad, or mixed
— Examples: Ancient altar, wounded traveller, strange inscription (~20%)

### Shop
— Spend gold on weapons, spells, items/consumables, HP/Resolve restoration (~3%)

### Treasure
— Free loot, no combat
— Lower rarity than Elite rewards
— Could occasionally be trapped (~7%)

---

## 12. Boss Encounters

Each floor (1-3) has a pool of bosses, randomly selected each run to keep runs fresh and replayable. The Final Boss on Floor 4 is always the same encounter.

### Floor 1 — Upper Dungeon

| Boss | Flavour | Signature Ability |
|---|---|---|
| **Goblin King** | Cunning, scrappy, commands his rabble | Summons weak Goblin minions each turn |
| **Ogre** | Massive, slow, hits like a cart | Telegraphed massive strike — skips a turn then deals huge damage |
| **Giant Wolf** | Apex predator of the upper dungeon | High Dexterity, hard to hit, applies Bleeding |
| **Corrupted Knight** | Former hero, twisted by darkness | Applies Resolve drain on hit, high Endurance |

### Floor 2 — Caverns

| Boss | Flavour | Signature Ability |
|---|---|---|
| **Cave Troll** | Massive, regenerating, relentless | Regenerates a small amount of HP each turn |
| **Giant Spider Queen** | Fast, venomous, summons spiderlings | Summons spiderling minions, applies Poison |
| **Stone Golem** | Ancient construct, near impervious | High physical damage reduction, hits devastatingly hard |

### Floor 3 — Catacombs

| Boss | Flavour | Signature Ability |
|---|---|---|
| **Lich** | Ancient undead sorcerer, vast magical power | Casts powerful elemental spells, resurrects itself once |
| **Banshee** | Tortured spirit, piercing wail | Wail ability hits all players and drains Resolve significantly |
| **Elder Vampire** | Ancient aristocratic predator, cunning and terrifying | Heals HP on every hit, applies Resolve drain, becomes more powerful at low HP |
| **Bone Colossus** | Constructed from hundreds of skeletons, ever changing | Sheds bones as minions when damaged, gets faster as HP drops |

---

## 13. The Abyss — Final Floor

The Abyss is designed to be fundamentally different from the other three floors — shorter, more intense, and unrelenting.

### Structural Differences

— Only 5 layers of nodes before the Final Boss
— No Shop nodes
— No Treasure nodes
— Only 1 Rest node guaranteed
— Elites are more frequent
— Passive Resolve drain every layer

### Final Boss — Ancient Dragon

The Ancient Dragon is a fixed, multi-stage encounter that serves as the climactic finale of the entire run.

#### Stage 1 — The Dragon Awakens

— Uses Fire and Lightning — aggressive, offensive elements
— High damage output, forces players to manage Burning and Static Charge
— Signature Ability: Dragon's Roar — hits all players and drains Resolve significantly
— Transitions to Stage 2 at 50% HP

#### Stage Transition

— At 50% HP the Dragon rears back — skips a turn but becomes immune to all damage
— Then unleashes a full party attack before Stage 2 begins

#### Stage 2 — Ancient Fury

— Shifts to Ice and Water — more controlling, oppressive
— Applies Drenched then follows up with Frozen — locking players down
— Faster and more aggressive than Stage 1
— Signature Ability: Blizzard Breath — hits all players with Ice, high chance to apply Chilled
— Passive Resolve drain every turn

---

## 14. Progression System

The game features a dual progression system. Gear provides raw power increases throughout a run, whilst class levelling unlocks new abilities and defines a character's role in the party.

### Gear Progression

Players accumulate equipment as they descend through combat drops, treasure nodes, shops, and elite rewards.

| Slot | Description |
|---|---|
| Weapon | Determines attack dice, hit stat, and damage modifiers |
| Armour (Body) | Damage reduction, resistances, possible Dexterity penalties |
| Armour (Head) | Unique modifiers and effects — stat bonuses, special properties |
| Right Hand | Primary weapon slot |
| Left Hand | Offhand — shield, secondary weapon, tome, orb, etc. |
| Consumables | Potions, scrolls, bombs — single use items |

### Class Level Progression

— 10 class levels total
— New active abilities are unlocked at levels 2, 4, 6, and 8
— Additional spell slots are gained at levels 3, 5, 7, and 9
— HP increases by Endurance stat each level up
— Level 10 provides a capstone reward (TBD)

### XP System

XP is earned into a shared Party XP Pool. When the threshold is hit, all players level up simultaneously. This ensures no player falls behind and encourages teamwork.

| XP Source | XP Earned |
|---|---|
| Regular Enemy Kill | 10 XP |
| Elite Enemy Kill | 25 XP |
| Boss Kill | 100 XP |
| Node Clear | 15 XP |
| Event Node | 10 XP |

*Node Clear applies to all non-event nodes; Event nodes award their own 10 XP instead.*

### XP Thresholds (Scaling)

| Level | XP Required | Cumulative XP |
|---|---|---|
| 2 | 100 | 100 |
| 3 | 150 | 250 |
| 4 | 200 | 450 |
| 5 | 250 | 700 |
| 6 | 300 | 1000 |
| 7 | 350 | 1350 |
| 8 | 400 | 1750 |
| 9 | 450 | 2200 |
| 10 | 500 | 2700 |

*XP thresholds are subject to balancing once enemy counts, encounter frequency, and class abilities are finalised.*

### Floor Transition

— Starting a new floor restores all HP to full
— Starting a new floor restores all spell slots
— Starting a new floor does **NOT** restore the Resolve Meter

---

## 15. Class System

There are five playable classes, each with a distinct identity, stat distribution, and role within the party.

Stat allocation at character creation is fully free — every class starts all five primary stats at the floor and the player distributes the entire points budget however they like, with no stat locked to any class. The table below lists suggested stats per class purely as guidance: a starting point that expresses the class's identity, which the player is free to follow, ignore, or partially adopt.

| Class | Identity | Suggested Stats |
|---|---|---|
| **Warrior** | Pure physical powerhouse, tanky damage dealer | Strength, Endurance |
| **Archer** | Dexterity-based ranged fighter, precise and evasive | Dexterity |
| **Mage** | Pure Arcana caster, master of elemental combos | Arcana |
| **Priest** | Support and Resolve specialist, healer and buffer | Resolve, Arcana |
| **Paladin** | Holy hybrid — flexible physical build with magical foundation | Arcana, Resolve |

### Warrior
Pure physical powerhouse. High Strength and Endurance, low Arcana. Gets in close and hits hard, soaks up damage for the party.

### Archer
Dexterity-based ranged fighter. High Dexterity, moderate Strength. Stays at the back, precise and evasive. Consistent damage output with utility through trick shots and status-applying arrows.

### Mage
Pure Arcana caster. High Arcana, low physical stats. Master of the elemental system — the class that gets the most out of elemental interactions and combo chains. Fragile but devastating.

### Priest
Support and Resolve specialist. High Resolve and Arcana. Keeps the party mentally and physically healthy. Heals HP, restores Resolve, buffs allies, and can debuff enemies.

### Paladin
Hybrid fighter and holy magic user. Arcana and Resolve are their magical foundation. How they fight physically is entirely up to the player — heavy Strength builds favour powerful melee weapons whilst Dexterity builds lean into faster, more precise blessed strikes.

All classes start a run with their class-specific starting gear and 1 Health Potion.

### Class Ability Trees

Each class has a linear ability tree — abilities unlock at levels 1, 2, 4, 6, 8, and 10, mirroring the level slots defined in §14. Abilities marked as choices are mutually exclusive — the player picks one branch at that level and cannot switch later. Ability slot totals below govern how many slotted abilities a character can have equipped at once; passives do not consume slots.

*Solo Mode note: any ability written to target "the party" instead affects the caster only, per §1.*

#### Warrior Ability Tree
*Ability slots: 1 at Level 1, +1 at Level 5, +1 at Level 9 — 3 max*

| Level | Ability | Type | Slots | Effect |
|---|---|---|---|---|
| 1 | **Battle Hardened** | Passive | — | +2 flat Max HP at character creation, and +1 extra Max HP per level (on top of the standard Endurance-per-level gain) |
| 2 | **Cleave** | Action | 1 | Weapon attack against up to 2 enemies — each target takes a separate standard hit roll and, on a hit, standard weapon damage |
| 4 | Choice: **Shield Slam** | Action | 1 | Weapon damage; target loses their Bonus Action next turn |
| 4 | Choice: **War Cry** | Bonus Action | 1 | +2 to own rolls for 2 turns; restore 2 Resolve |
| 6 | Choice: **Execute** | Action | 1 | Weapon attack; deals an additional +2d6 damage if the target is below 50% HP |
| 6 | Choice: **Iron Stance** | Bonus Action | 1 | +3 Damage Reduction until the start of the Warrior's next turn |
| 8 | **Second Wind** | Bonus Action | 1 | Heal 2d6 + Endurance modifier HP; once per combat |
| 10 | **Unbreakable** | Passive (capstone) | — | The first time the Warrior would be reduced to 0 HP each combat, they instead survive on 1 HP |

#### Archer Ability Tree
*Ability slots: 2 at Level 1, +1 at Level 5, +1 at Level 9 — 4 max*

| Level | Ability | Type | Slots | Effect |
|---|---|---|---|---|
| 1 | **Deadeye** | Passive | — | +1 to hit rolls made with ranged weapons |
| 2 | **Aimed Shot** | Action | 1 | Ranged attack with +3 to the hit roll and +1d4 damage; the spell slot is refunded on a miss |
| 4 | Choice: **Pinning Shot** | Action | 1 | Weapon damage; target takes −2 to defence rolls for 2 turns |
| 4 | Choice: **Poisoned Arrows** | Bonus Action | 1 | The Archer's next 2 attacks apply Poison on hit |
| 6 | Choice: **Double Shot** | Action | 1 | Two separate attack rolls, each at −1 to hit |
| 6 | Choice: **Evasive Fire** | Action | 1 | Weapon attack, and the Archer's own defence rolls gain +3 until their next turn |
| 8 | **Called Shot** | Action | 1 | Weapon attack; on a hit, the target's next attack automatically misses |
| 10 | **Perfect Draw** | Passive (capstone) | — | A natural 19 on an attack roll also counts as a critical hit |

#### Mage Ability Tree
*Spell slots: 4 at Level 1, +1 at Levels 3, 5, 7, 9 — 8 max*

| Level | Ability | Type | Slots | Effect |
|---|---|---|---|---|
| 1 | **Attunement** | Passive | — | Elemental status effects applied by the Mage last 1 extra turn |
| 2 | **Elemental Access** | Passive | — | The Mage learns all four elemental jab spells (see §26); other classes learn spells per their own spell list |
| 4 | Choice: **Elemental Surge** | Bonus Action | 1 | The Mage's next spell this turn gains +2 to hit and +1 extra damage die |
| 4 | Choice: **Mana Shield** | Bonus Action | 1 | Absorb the next 6 damage the Mage would take |
| 6 | Choice: **Twin Cast** | Action | 2 | Cast one known jab spell twice |
| 6 | Choice: **Elemental Mastery** | Passive | — | Pick one element; spells of that element have their cost refunded on a miss |
| 8 | **Arcane Torrent** | Action | 2 | 3d6 Arcane damage; cannot be resisted by any element |
| 10 | **Archmage** | Passive (capstone) | — | All spell damage dice increase by one die size |

#### Priest Ability Tree
*Spell slots: 3 at Level 1, +1 at Levels 3, 5, 7, 9 — 7 max*

| Level | Ability | Type | Slots | Effect |
|---|---|---|---|---|
| 1 | **Shepherd** | Passive | — | Healing the Priest casts on themselves restores +2 extra HP; Rest nodes restore +10% more to the Priest |
| 2 | **Mend** | Action | 1 | Heal 2d4+2 HP to self |
| 4 | Choice: **Soothe Mind** | Action | 1 | Restore 1d6+2 Resolve |
| 4 | Choice: **Smite the Wicked** | Action | 1 | 2d6 Holy spell attack |
| 6 | Choice: **Sanctuary** | Bonus Action | 1 | +2 Damage Reduction and +2 to defence rolls for 2 turns |
| 6 | Choice: **Purge** | Action | 1 | Remove all negative statuses from self; heal 1d6 |
| 8 | **Divine Intervention** | Action | 2 | Heal 3d6 + Arcana modifier HP and restore 1d6 Resolve; once per combat |
| 10 | **Beacon of Hope** | Passive (capstone) | — | While above 50% Resolve, +1 to all rolls — this stacks with the Resolute threshold bonus (§8) |

---

## 16. Paladin Class Design

The Paladin is a holy warrior with a flexible physical build. Their Arcana and Resolve stats form the foundation of their divine abilities, whilst the player has full control over whether they invest in Strength or Dexterity for their physical combat style.

### Starting Package

— One-handed Sword
— Medium Armour
— 1 Health Potion
— 2 Spell Slots
— Unwavering Faith (Passive Ability)

### Paladin Level Progression

| Level | Unlock | Spell Slots |
|---|---|---|
| 1 | Unwavering Faith (Passive) | 2 |
| 2 | Divine Smite (Active) | 2 |
| 3 | +1 Spell Slot | 3 |
| 4 | Choice: Consecrate OR Divine Shield | 3 |
| 5 | +1 Spell Slot | 4 |
| 6 | Choice: Radiant Smite OR Lay on Hands | 4 |
| 7 | +1 Spell Slot | 5 |
| 8 | Aura of Conviction (Passive) | 5 |
| 9 | +1 Spell Slot | 6 |
| 10 | Avatar of Light (capstone, Active — 2 Slots) | 6 |

### Paladin Abilities

#### Unwavering Faith
*Level 1 — Passive*

| | |
|---|---|
| **Type** | Passive |
| **Cost** | None |
| **Effect** | Maximum Resolve Meter is increased by 10% (rounded down) |

The Paladin's unwavering faith grants them a stronger mental foundation than most. Their maximum Resolve Meter is permanently increased by 10%, and they begin each run with this bonus already applied.

#### Divine Smite
*Level 2 — Active Ability*

| | |
|---|---|
| **Type** | Active — Action |
| **Cost** | 1 Spell Slot |
| **Hit Roll** | Standard weapon hit roll |
| **Damage** | Standard weapon damage roll + 2d4 Holy Damage |
| **On Miss** | Spell slot is refunded |

Channel holy energy into your weapon and strike your target. On a successful hit, divine power surges through the blow dealing additional holy damage on top of your standard weapon damage. If the strike misses the holy energy dissipates harmlessly and the spell slot is returned.

### Level 4 — Choice

#### Option A: Consecrate

| | |
|---|---|
| **Type** | Active — Action |
| **Cost** | 1 Spell Slot |
| **Target** | All party members |
| **Effect** | All party members gain +2 to all rolls on their next turn |
| **Duration** | 1 turn |

The Paladin calls upon divine power to bless the battlefield, filling their allies with holy vigour. The effect is brief but potent — timing it well before a big offensive turn can be devastating.

#### Option B: Divine Shield

| | |
|---|---|
| **Type** | Active — Bonus Action |
| **Cost** | 1 Spell Slot |
| **Target** | All party members |
| **Effect** | Grants the entire party a temporary shield absorbing a flat amount of damage |
| **Duration** | Until broken or start of Paladin's next turn |

The Paladin raises their hand and surrounds their allies in a barrier of holy light, absorbing incoming damage before it can reach them.

### Level 6 — Choice

#### Option A: Radiant Smite
*Upgrade to Divine Smite*

| | |
|---|---|
| **Type** | Active — Action |
| **Cost** | 1 Spell Slot |
| **Hit Roll** | Standard weapon hit roll |
| **Damage** | Standard weapon damage roll + 2d6 Holy Damage (upgraded from 2d4) |
| **On Miss** | Spell slot is refunded |
| **New Effect** | On hit, target has their Resolve drained by a small amount |

Divine Smite evolves into something more powerful — the holy energy now burns with radiant light, dealing greater damage and shaking the target's mental fortitude.

#### Option B: Lay on Hands

| | |
|---|---|
| **Type** | Active — Action |
| **Cost** | 1 Spell Slot |
| **Target** | Self or selected party member |
| **Effect** | Restore 2d6 HP to the target |

The Paladin channels divine healing energy through their hands, mending wounds with holy power. A vital lifeline in the heat of battle — flexible enough to save yourself or keep an ally fighting.

### Level 8 — Aura of Conviction

| | |
|---|---|
| **Type** | Passive |
| **Cost** | None |
| **Effect** | +1 Damage Reduction, and immune to Resolve drain from enemy abilities, while above 50% Resolve |

The Paladin's faith hardens into a protective aura. So long as their conviction holds strong, they shrug off blows more easily and stand immune to the mental assaults of the enemy — but the aura fades the moment their Resolve dips below the halfway mark.

### Level 10 — Capstone: Avatar of Light

| | |
|---|---|
| **Type** | Active — Action |
| **Cost** | 2 Spell Slots |
| **Effect** | For the next 2 turns, all of the Paladin's attacks deal an additional 2d6 Holy damage and heal the Paladin 1d4 per hit |
| **Limit** | Once per combat |

The Paladin becomes a vessel of pure holy light. For a short, devastating window every strike burns with radiant power — punishing their enemies while the divine energy mends their wounds in return.

---

## 17. Damage Types

Damage is categorised into three main groups: Physical, Elemental, and Magical.

### Physical

| Damage Type | Description |
|---|---|
| **Blunt** | Crushing, bludgeoning — clubs, maces, hammers |
| **Slash** | Cutting, slicing — swords, axes, scythes |
| **Pierce** | Thrusting, puncturing — daggers, spears, bows, firearms |

### Elemental

| Damage Type | Description |
|---|---|
| **Fire** | Burning, heat damage — applies Burning status |
| **Ice** | Freezing, cold damage — applies Chilled/Frozen |
| **Lightning** | Electrical damage — applies Static Charge |
| **Water** | Torrential, force of water — applies Drenched |
| **Poison** | Toxic damage — applied via status effects, not directly by weapons |

### Magical

| Damage Type | Description |
|---|---|
| **Holy** | Divine power — particularly effective against undead and corrupted enemies |
| **Corrupt** | Dark, corrupted magic — the antithesis of Holy |
| **Arcane** | Raw magical energy — pure magical force with no element |

---

## 18. Gear System

Players have four equipment slots plus consumable inventory.

### Equipment Slots

| Slot | Description |
|---|---|
| **Head** | Unique modifiers and effects — no base damage reduction |
| **Body** | Primary protection — damage reduction, resistances |
| **Right Hand** | Primary weapon |
| **Left Hand** | Offhand — shield, secondary weapon, tome, orb, torch, or empty |

### Left Hand Options

— **Shield** — defensive bonuses, damage blocking
— **Secondary Weapon** — dual wielding, bonus attack options
— **Tome/Grimoire** — Arcana bonuses, spell enhancements
— **Orb/Focus** — boosts spell damage or reduces spell slot costs
— **Torch** — utility item, dungeon mechanics
— **Nothing** — some abilities may benefit from an empty offhand

### Two-Handed and Colossal Weapons

— Occupy both Right and Left Hand slots
— Left Hand slot is greyed out and inaccessible whilst equipped
— Generally more powerful to compensate for losing the offhand

---

## 19. Weapon Types

### Magic

| Weapon | Hands | Damage Type |
|---|---|---|
| **Wand** | One-Handed | Spell Damage Type |
| **Staff** | Two-Handed | Spell Damage Type |
| **Talisman** | One-Handed | Spell Damage Type |
| **Runic Blade** | One-Handed | Slash / Arcane |

### Melee — One-Handed

| Weapon | Damage Type |
|---|---|
| **Dagger** | Pierce |
| **Shortsword** | Slash |
| **Rapier** | Pierce |
| **Club** | Blunt |
| **Mace** | Blunt |
| **Brass Knuckles** | Blunt |
| **Short Spear** | Pierce |
| **Hand Axe** | Slash |

### Melee — Two-Handed

| Weapon | Damage Type |
|---|---|
| **Claymore** | Slash |
| **Eveningstar** | Blunt |
| **Uchigatana** | Slash |
| **Longsword** | Slash |
| **Scythe** | Slash |
| **Spear** | Pierce |
| **Battle Axe** | Slash |
| **Quarterstaff** | Blunt |

### Melee — Colossal

| Weapon | Damage Type |
|---|---|
| **Colossal Sword** | Slash |
| **Giant Club** | Blunt |
| **Colossal Hammer** | Blunt |
| **Great Spear** | Pierce |

### Ranged — One-Handed

| Weapon | Damage Type |
|---|---|
| **Flintlock Pistol** | Pierce |
| **Throwing Knives** | Pierce |
| **Wrist Crossbow** | Pierce |

### Ranged — Two-Handed

| Weapon | Damage Type |
|---|---|
| **Short Bow** | Pierce |
| **Longbow** | Pierce |
| **Crossbow** | Pierce |
| **Arbalest** | Pierce |
| **Matchlock Rifle** | Pierce |
| **Blunderbuss** | Blunt / Pierce |

### Floor 1 Weapon Dice (Common Rarity)

The following are the exact baseline dice, hit stat, and notes for the weapons available on Floor 1, at Common rarity.

| Weapon | Dice | Hit Stat | Notes |
|---|---|---|---|
| Dagger | 1d4+DEX | DEX | |
| Shortsword | 1d6+STR | STR | |
| Rapier | 1d6+DEX | DEX | |
| Club | 1d6 | STR | |
| Mace | 1d6+STR | STR | |
| Hand Axe | 1d6+STR | STR | |
| One-handed Sword (Paladin start) | 1d8 | STR or DEX (higher) | |
| Longsword | 1d10+STR | STR | Two-handed |
| Claymore | 2d6+STR | STR | Two-handed |
| Battle Axe | 1d12+STR | STR | Two-handed |
| Colossal Sword | 2d8+STR | STR | Colossal |
| Short Bow | 1d6+DEX | DEX | Two-handed, ranged |
| Longbow | 1d8+DEX | DEX | Two-handed, ranged |
| Crossbow | 1d10 | DEX | Two-handed, ranged |
| Wand | 1d4+ARC | ARC | Spell focus |
| Staff | 1d6+ARC | ARC | Two-handed, +1 spell damage |

---

## 20. Armour System

Armour provides flat damage reduction. Higher tier armour provides more protection but may impose Dexterity penalties. A minimum of 1 damage always gets through regardless of DR.

### Armour Types

| Type | Examples | DR | Dexterity Penalty |
|---|---|---|---|
| **Clothing** | Robes, tunics | None | None |
| **Light Armour** | Padded, leather | Small | None |
| **Medium Armour** | Chainmail, scale | Moderate | Small |
| **Heavy Armour** | Full plate | High | Significant |

### Armour Resistances and Vulnerabilities

Armour interacts logically with physical damage types based on real-world physics.

| Armour Type | Strong Against | Weak Against | Reasoning |
|---|---|---|---|
| **Clothing** | Nothing physical | Blunt, Slash, Pierce | No physical protection |
| **Light Armour** | Slash (slightly) | Blunt, Pierce | Padding absorbs glancing slashes |
| **Medium Armour** | Slash | Blunt, Pierce | Chainmail stops blades but thrusts find gaps, blunt transmits through |
| **Heavy Armour** | Slash, Pierce | Blunt | Plate deflects blades and arrows, concentrated blunt bypasses it |

### Head Armour

Head slots do not provide base damage reduction. Instead they provide unique modifiers, stat bonuses, elemental resistances, and class-specific effects.

### Armour DR Scaling

DR scales through loot rarity — better armour found on deeper floors has higher DR values. Base DR by armour type represents Common rarity starting gear; better rarities push these numbers higher.

### Armour DR by Tier (Common Rarity)

| Armour Type | DR | Dexterity Penalty |
|---|---|---|
| Clothing | 0 | None |
| Light | 1 | None |
| Medium | 2 | −1 DEX |
| Heavy | 3 | −2 DEX |

Each rarity step above Common adds +1 DR to the base value above (e.g. Uncommon Medium Armour = 3 DR). A Shield in the Left Hand slot additionally grants +2 to defence rolls.

### Starting Gear by Class

| Class | Weapon | Offhand/Armour | Consumables |
|---|---|---|---|
| Warrior | Shortsword | Shield + Medium Armour | 1 Health Potion |
| Archer | Short Bow | Light Armour | 1 Health Potion |
| Mage | Wand | Clothing | 1 Health Potion |
| Priest | Mace | Clothing | 1 Health Potion |
| Paladin | One-handed Sword | Medium Armour | 1 Health Potion |

---

## 21. Item Rarity System

All gear in the game follows a rarity system that determines power level, number of effects, and drop frequency.

### Rarity Tiers

| Rarity | Description | Typical Effects |
|---|---|---|
| **Common** (Grey) | Basic gear, no special effects. All starting equipment. | Low flat stats only. No unique effects. |
| **Uncommon** (Green) | Slightly better stats, one minor effect. | Marginally better stats. One minor passive. |
| **Rare** (Blue) | Good stats, one or two notable effects. | Solid stats. Notable on-hit or passive effects. |
| **Epic** (Purple) | Strong, build-defining gear. | Strong stats. Unique build-shaping effects. |
| **Legendary** (Gold) | Exceptional, game-changing gear. | Exceptional stats. Powerful unique effects. |
| **Legendary Corrupted** (Red) | Most powerful gear — always has a significant downside. | Exceeds standard Legendary. Powerful effects paired with a meaningful downside. |

### Drop Rates by Floor

| Rarity | Floor 1 | Floor 2 | Floor 3 | Floor 4 |
|---|---|---|---|---|
| Common | 55% | 20% | 5% | 0% |
| Uncommon | 35% | 45% | 25% | 10% |
| Rare | 8% | 25% | 40% | 30% |
| Epic | 2% | 9% | 25% | 40% |
| Legendary | 0% | 1% | 4% | 15% |
| Legendary Corrupted | 0% | 0% | 1% | 5% |

### Guaranteed Minimum Drops

| Source | Minimum Rarity |
|---|---|
| Floor 1 Boss | Rare |
| Floor 2 Boss | Epic |
| Floor 3 Boss | Epic (chance of Legendary) |
| Final Boss | Legendary |
| Floor 1 Elite | Uncommon |
| Floor 2 Elite | Rare |
| Floor 3 Elite | Epic |
| Floor 4 Elite | Epic (chance of Legendary) |
| Treasure Node | Uncommon (floor appropriate) |
| Starting Gear | Common |

### Legendary Corrupted Items

Legendary Corrupted items are the most powerful gear in the game but every piece carries a significant downside that cannot be removed. Examples of downsides include passive Resolve drain whilst equipped, reduced maximum HP, stat penalties, or HP cost per use. These items create meaningful risk/reward decisions for players.

---

## 22. Consumables

Consumables are single-use items found through combat drops, treasure nodes, shops, and events.

### Health Potions

| Item | Action Cost | Effect | Rarity |
|---|---|---|---|
| **Lesser Health Potion** | Bonus Action | Restore 1d6 HP | Common |
| **Health Potion** | Bonus Action | Restore 2d6 HP | Uncommon |
| **Greater Health Potion** | Bonus Action | Restore 3d6 HP | Rare |

All players begin each run with 1 Health Potion.

*Note: Resolve cannot be restored through potions. This is an intentional design decision to keep Resolve feeling weighty and scarce.*

### Other Consumables (Floor 1 Shop Stock)

| Item | Action Cost | Effect |
|---|---|---|
| Antidote | Bonus Action | Clears Poison |
| Bomb | Bonus Action (thrown) | 2d6 Fire damage |
| Bandage | Bonus Action | Clears Bleeding |
| Scroll of the Elements | Action | Cast any known jab spell without consuming a spell slot |

---

## 23. Floor 1 Enemy Design

Floor 1 enemies are organised into categories. A combat encounter can only feature enemies from a single category, giving each encounter a distinct flavour and tactical identity.

### Enemy Categories

| Category | Theme | Boss |
|---|---|---|
| **Goblins** | Swarm and Overwhelm — individually weak, dangerous in numbers, fast and scrappy | Goblin King |
| **Beasts** | Raw Nature — primal, instinct-driven, no tricks, just teeth and claws | Ogre or Giant Wolf |
| **Cultists** | Dark Knowledge — organised, fanatical, mix of melee and Arcana, Resolve draining | Corrupted Knight |

### Goblins

Individually weak and cowardly but dangerous in numbers. Fast, scrappy, and unpredictable. They rely on sheer volume of attacks and dirty tricks rather than raw power. Stats lean towards high Dexterity across the board.

| Enemy | Role |
|---|---|
| **Goblin Warrior** | Basic melee fighter, straightforward |
| **Goblin Berserker** | High Strength, reckless attacker |
| **Goblin Archer** | Ranged, high Dexterity |
| **Goblin Bombardier** | Area attacks, explosive throws |
| **Goblin Shaman** | Status effects, ally buffs |
| **Goblin Hex Caster** | Arcana attacks, debuffs |
| **Goblin Scout** | High Dexterity, hard to hit |
| **Goblin Thief** | Can steal items from players |
| **Goblin Brute** | Large, slow, high Strength and HP |

### Beasts

Primal, instinct-driven creatures. No tricks, no magic — just teeth, claws, and brute force. Stats lean heavily into Strength and Endurance. Predictable but hit hard and soak up damage.

| Enemy | Role |
|---|---|
| **Giant Rat** | Weak, fast, applies Bleeding |
| **Cave Bat** | Very high Dexterity, hard to hit, low damage |
| **Wolf** | Aggressive, pack hunter |
| **Dire Wolf** | Larger, stronger Wolf variant, more threatening |
| **Bear** | High Strength and Endurance, hits very hard |
| **Boar** | Charges, high Strength, low Dexterity |
| **Snake** | Applies Poison, high Dexterity |
| **Eagle** | Aerial, high Dexterity, swooping attacks |

*Saved as Elite enemy ideas: Giant Spider, Giant Centipede.*

### Cultists

Organised, intelligent, and fanatical. They fight with purpose rather than instinct. Mix of melee and Arcana-based threats. Particularly dangerous to Resolve — their rituals and chanting wear players down mentally as much as physically.

| Enemy | Role |
|---|---|
| **Initiate** | Basic melee fighter, lightly armed, low stats |
| **Zealot** | Fanatical, high Strength, fights recklessly |
| **Acolyte** | Basic Arcana attacks, minor debuffs |
| **Hexer** | Applies status effects, drains Resolve |
| **Priest** | Heals and buffs other Cultists |
| **Prophet** | Buffs allies, drains player Resolve with dark chanting |
| **Ritualist** | Summons up to two Corrupted Warriors per battle |
| **Possessed Warrior** | Fighter taken over by dark magic, erratic and dangerous |

---

## 24. Floor 2 Enemy Design

Floor 2 enemies are organised into categories, following the same rules as Floor 1 — a combat encounter can only feature enemies from a single category.

### Enemy Categories

| Category | Theme | Boss |
|---|---|---|
| **Cave Creatures** | Bizarre cave organisms — giant insects, slimes, cave trolls, and other grotesque life | Cave Troll, Giant Spider Queen |
| **Constructs** | Ancient stone guardians and animated cave formations | Stone Golem |
| **Myconids** | Sentient fungal entities, spore-based attacks, deeply alien | None (TBD future update) |

### Cave Creatures

Bizarre organisms adapted to deep cave life. A mix of giant insects, amorphous slimes, and cave predators. No magic or intelligence — just survival instinct and dangerous biology.

| Enemy | Role |
|---|---|
| **Giant Spider** | Applies Poison, moderate stats |
| **Giant Centipede** | Fast, aggressive, applies Bleeding |
| **Cave Beetle** | Heavily armoured, high Endurance, slow |
| **Webspinner** | Applies web effect, support role |
| **Cave Slime** | Splits into smaller slimes when killed |
| **Acid Slime** | Damage over time, temporarily reduces enemy DR |
| **Frost Slime** | Applies Chilled, resists Ice damage |
| **Blind Stalker** | Hunts by sound, high Dexterity |
| **Giant Bat** | Fast, swooping attacks, hard to hit |

### Constructs

Ancient stone guardians and magical constructs left behind to protect the deep caves. Naturally resistant to Pierce and Slash but vulnerable to Blunt. Some incorporate magical runes giving them Arcana-based abilities.

| Enemy | Role |
|---|---|
| **Stone Sentinel** | Basic construct guardian, balanced, slow but hits hard |
| **Rock Golem** | Smaller Stone Golem, high Endurance |
| **Boulder Roller** | Charges into enemies, high Strength, low Dexterity |
| **Rubble Crawler** | Fast, low to ground, collapses into rubble on death |
| **Animated Armour** | Empty suit of armour, balanced fighter |
| **Iron Maiden** | Brutal trap-like construct, high damage, low mobility |
| **Carved Sentinel** | Ancient statue that awakens when players approach |
| **Runic Guardian** | Ancient runes, mixes spells with physical attacks |
| **Crystal Golem** | Reflects a portion of magical damage back at attackers |
| **Arcane Turret** | Stationary, high Arcana, ranged magical attacks |

### Myconids

Sentient fungal entities — deeply alien and unsettling. Unlike other enemy categories these do not feel like normal creatures at all. Spore-based, hive-minded, and strange. This category currently has no boss — reserved for a future update.

| Enemy | Role |
|---|---|
| **Myconid Sprout** | Small, weak, releases spores on death that damage nearby players |
| **Myconid Soldier** | Basic melee fighter, tougher than the Sprout |
| **Myconid Elder** | Larger, more intelligent, buffs nearby Myconids |
| **Spore Belcher** | Ranged, fires clouds of poisonous spores |
| **Toxic Bloom** | Stationary, periodically releases poison AOE spore clouds |
| **Hallucinogenic Shrieker** | Releases spores causing confusion, similar to Paranoid or Frenzied effects |
| **Fungal Puppet** | Humanoid consumed by fungal growth, erratic and dangerous |
| **Spore Zombie** | Reanimated corpse controlled by spores, bridge to Catacombs undead |
| **Mycelium Crawler** | Low to the ground, spreads damaging fungal growth |
| **Hive Caller** | Summons additional Myconids, support role |
| **Spore Cluster** | Mass of interconnected fungal growths acting as one entity |

---

## 25. Status Effects

Exact numbers for every status effect referenced throughout this document. Unless stated otherwise, damage-over-time statuses trigger at the start of the affected character's turn, before they act.

| Status | Effect | Duration / Removal |
|---|---|---|
| **Bleeding** | 1d4 physical damage at start of turn; stacks up to 3 (each stack rolls separately) | Cleared by any heal or by Resting |
| **Poison** | 1d4 damage at start of turn, ignores DR | Endurance contest vs. the applier's original roll at the end of each turn to shake off |
| **Burning** | 1d4 fire damage at start of turn; −1 to Endurance checks | 3 turns; cleared early by Water (applies Drenched instead) |
| **Static Charge** | Stacks silently; at 5 stacks, auto-discharges for stacks × 2 lightning damage | Stacks persist until discharge; applying Static Charge while Drenched doubles the stacks applied |
| **Drenched** | Setup status — no damage on its own | 3 turns |
| **Chilled** | −2 Dexterity | 2 turns |
| **Frozen** | Character skips their turn(s) entirely. A Fire hit removes it via Shatter (2d6 damage); a Physical hit removes it via Shatter (2d6 damage) + applies Bleeding | 1 turn (2 turns if triggered via a lightning discharge while Frozen) |

---

## 26. Spell Lists

The Mage learns every spell below by default (per Attunement/Elemental Access, §15). The Paladin's Holy spells come from their own ability tree (§16) rather than this list. The Priest's spells come from their own tree (§15). No other class has spell list access in the Floor 1 slice.

| Spell | Element | Cost | Hit Type | Damage / Effect |
|---|---|---|---|---|
| Ember Bolt | Fire | 1 | Spell | 1d6 Fire |
| Ignite | Fire | 1 | Status | Applies Burning |
| Fireball | Fire | 2 | Spell | 2d6 Fire; applies Burning on critical hit |
| Spark | Lightning | 1 | Spell | 1d6 Lightning + 1 Static Charge stack |
| Overcharge | Lightning | 1 | Status | Applies 3 Static Charge stacks |
| Thunder Strike | Lightning | 2 | Spell | 2d6 Lightning + 2 Static Charge stacks |
| Water Jet | Water | 1 | Spell | 1d6 Water |
| Soak | Water | 1 | Status | Applies Drenched (auto-hits targets already Burning) |
| Tidal Crush | Water | 2 | Spell | 2d6 Water; applies Drenched on hit |
| Frost Shard | Ice | 1 | Spell | 1d6 Ice |
| Deep Chill | Ice | 1 | Status | Applies Chilled (Frozen instead if target is Drenched) |
| Glacial Lance | Ice | 2 | Spell | 2d6 Ice; applies Chilled on hit (Frozen instead if target is Drenched) |

---

## 27. Floor 1 Stat Blocks

Solo-balanced stat blocks for every Floor 1 enemy from §23. Format: HP / Strength / Dexterity / Endurance / Arcana / Resolve / Attack (weapon dice and damage type, plus any on-hit effect) / DR / XP / Gold.

### Regular Enemies

| Enemy | HP | STR | DEX | END | ARC | RES | Attack | DR | XP | Gold |
|---|---|---|---|---|---|---|---|---|---|---|
| Goblin Warrior | 8 | 5 | 6 | 4 | 1 | 3 | 1d6 slash | 0 | 10 | 3-6 |
| Goblin Berserker | 10 | 7 | 5 | 4 | 1 | 2 | 1d6 slash | 0 | 10 | 4-7 |
| Goblin Archer | 6 | 3 | 7 | 3 | 1 | 3 | 1d6 pierce | 0 | 10 | 3-6 |
| Goblin Shaman | 7 | 2 | 5 | 3 | 7 | 5 | 1d4 blunt; Ignite | 0 | 10 | 5-8 |
| Goblin Brute | 16 | 8 | 3 | 7 | 1 | 3 | 1d8 blunt | 1 | 10 | 5-9 |
| Giant Rat | 5 | 3 | 7 | 3 | 1 | 2 | 1d4 pierce + Bleeding on crit | 0 | 10 | 1-3 |
| Wolf | 9 | 6 | 7 | 5 | 1 | 4 | 1d6 slash | 0 | 10 | 2-4 |
| Dire Wolf | 12 | 7 | 7 | 6 | 1 | 5 | 1d6 slash + Bleeding on hit roll ≥ defender+5 | 0 | 10 | 4-7 |
| Bear | 16 | 8 | 4 | 8 | 1 | 5 | 1d10 slash | 1 | 10 | 5-8 |
| Snake | 6 | 3 | 8 | 3 | 1 | 2 | 1d4 pierce + Poison on hit | 0 | 10 | 2-4 |
| Cultist Initiate | 8 | 5 | 5 | 4 | 3 | 5 | 1d6 slash | 0 | 10 | 3-6 |
| Cultist Zealot | 10 | 7 | 4 | 5 | 2 | 6 | 1d6 slash | 0 | 10 | 4-7 |
| Cultist Acolyte | 7 | 2 | 4 | 3 | 6 | 6 | Ember Bolt (1d6 fire) | 0 | 10 | 4-7 |
| Cultist Hexer | 8 | 2 | 5 | 3 | 7 | 7 | 1d4 arcane + drains 1 Resolve on hit | 0 | 10 | 5-8 |

### Elites
*XP 25 each.*

| Enemy | HP | STR | DEX | END | ARC | RES | Attack | DR | Gold |
|---|---|---|---|---|---|---|---|---|---|
| Giant Spider | 14 | 6 | 6 | 6 | 1 | 4 | 1d6 pierce + Poison on hit | 1 | 10-15 |
| Giant Centipede | 12 | 7 | 7 | 5 | 1 | 3 | 1d4 × 2 attacks + Bleeding | 1 | 10-15 |
| Cult Ritualist | 16 | 3 | 4 | 4 | 8 | 8 | 1d6 corrupt + drains 1d4 Resolve every 3rd turn | 0 | 12-18 |

### Bosses
*XP 100 each, gold 30-50.*

| Boss | HP | STR | DEX | END | ARC | RES | Attack | DR | Signature Ability |
|---|---|---|---|---|---|---|---|---|---|
| Goblin King | 36 | 7 | 6 | 6 | 3 | 6 | 1d8+1 slash | 1 | Summons 1 Goblin Warrior (max 2 alive) each turn as a Bonus Action |
| Ogre | 40 | 9 | 3 | 9 | 1 | 4 | 2d6+2 blunt | 1 | Every 3rd turn telegraphs, then next turn deals 3d8 (defenders get +3 to their evade roll for half damage) |
| Giant Wolf | 30 | 8 | 7 | 6 | 1 | 5 | 1d10+1 slash + Bleeding on hit | 0 | Defence rolls use the full Dexterity modifier (not halved per §3) |
| Corrupted Knight | 36 | 8 | 4 | 8 | 5 | 8 | 1d10+1 slash + 1 Resolve drain on hit | 2 | High Endurance, applies Resolve drain on every successful hit |

---

## 28. Economy

### Gold Sources

| Source | Gold |
|---|---|
| Combat node | 3-8 |
| Elite node | 10-18 |
| Boss node | 30-50 |
| Treasure node | 5-12 |
| Event node | −10 to +15 |

### Shop Prices

| Item | Price |
|---|---|
| Lesser Health Potion | 15 |
| Health Potion | 30 |
| Greater Health Potion | 60 |
| Weapon (Common) | 25 |
| Weapon (Uncommon) | 60 |
| Weapon (Rare) | 140 |
| Armour (Common) | 25 |
| Armour (Uncommon) | 60 |
| Armour (Rare) | 140 |
| HP Restore (full) | 40 |
| Resolve Restore (25%) | 50 |
| Antidote (clears Poison) | 10 |
| Bomb (2d6 fire, Bonus Action throw) | 20 |
| Bandage (clears Bleeding, Bonus Action) | 8 |
| Scroll of the Elements (cast any jab spell without a slot) | 45 |

### Shop Stock

Each Shop node stocks: 2 weapons, 1 armour piece, 3 consumables, and both the HP and Resolve restore options. The rarity of stocked weapons and armour follows the same drop table as combat rewards for that floor (§21).

---

## Design Notes

### Legendary Weapon Ideas
— **Colossal Trident** — noted for future Legendary weapon design

### Still To Be Designed
— Resistances and vulnerabilities finalised with specific values
— Offhand items (tomes, orbs; shield defence bonus is defined)
— Event encounters (mechanics defined in v1 build; doc section pending)
— Inventory system
— Resolve depletion and restoration exact amounts (combat values defined in v1 build; doc section pending)
— Floor 2 enemy stat blocks and abilities
— Floor 3, 4 enemy categories and rosters
— Elite and boss rosters beyond Floor 1
— Myconids boss (future update)
— Trauma-removal spells and special encounters
