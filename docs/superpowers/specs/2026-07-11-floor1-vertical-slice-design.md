# Dungeon Descent — Floor 1 Vertical Slice Design

**Date:** 2026-07-11
**Status:** Approved by Kian (chat), pending spec review
**Source:** `game_design_document.md` v0.4 (to be extended to v0.5 in-repo)

## Goal

Two deliverables, in order:

1. **Design doc v0.5** — extend the existing GDD with everything a playable Floor 1 needs; copy the doc into the repo as `docs/game_design_document.md` and keep it the single source of truth.
2. **Godot 4.4.1 vertical slice** — a complete solo Floor 1 run: main menu → class + stat selection → node map → combats/events/shops/rests → boss → win/lose screen.

## Decisions (locked)

| Decision | Choice |
|---|---|
| Multiplayer | Single-player first; architecture multiplayer-friendly (deterministic combat = f(state, action, seed); serializable actions). No netcode in slice. |
| Party model | **Solo character only.** Encounters balanced for one character. Party-target abilities (Consecrate, Divine Shield, Priest heals) affect self. Co-op later scales enemy counts/HP. |
| Doc scope | Design fully what Floor 1 needs; Floor 2 stat blocks and Floors 3–4 rosters remain listed as future work. |
| Classes | All 5 (Warrior, Archer, Mage, Priest, Paladin) designed to Paladin's level of detail and implemented. |
| Art | Placeholder sprites (tinted rects/simple icons), real dark-themed UI. Pixel-art Dark Souls style deferred. |
| Data authoring | Godot custom Resources (`.tres`) with typed scripts. |

## Part A — Design doc v0.5 additions

Keep the existing document's voice, British spelling, and table formats.

1. **Status effects, exact numbers:**
   - Bleeding: 1d4 physical/turn, stacks to 3, cleared by any heal or rest.
   - Poison: 1d4/turn ignoring DR, END contest vs applier's roll at turn end to shake off.
   - Burning: 1d4 fire/turn for 3 turns; -1 to Endurance-based checks while burning.
   - Static Charge: stacks; at 5 stacks auto-discharge for stacks × 2 lightning damage; Drenched doubles stacks applied.
   - Drenched: 3-turn setup status; enables combos per interaction web; clears Burning on apply.
   - Chilled: -2 Dexterity, 2 turns. Frozen: skip 1 turn (2 if extended by lightning discharge); Fire = Shatter 2d6; physical = Shatter 2d6 + Bleeding.
2. **Class ability trees** for Warrior, Archer, Mage, Priest: level 1 passive, active at 2, choice at 4, choice at 6, ability at 8, capstone at 10, spell slots per class. Paladin levels 8 and 10 filled in.
3. **Spell lists:** 3 spells per element (cheap jab / status applier / heavy hit) with dice, slot cost, learnable classes.
4. **Gear numbers:** starting gear per class; weapon dice baseline table (e.g. dagger 1d4 … colossal 2d8); armour DR per tier and rarity.
5. **Floor 1 stat blocks:** every Goblin/Beast/Cultist enemy (HP, five stats, abilities, XP, gold), solo-balanced; elites (Giant Spider, Giant Centipede, one Cultist elite); the four Floor 1 bosses in detail.
6. **Economy:** gold per node type, shop stock + prices, remaining consumables (bombs, antidote, scrolls; no resolve potions per existing design).
7. **Solo mode sidebar** documenting the party-model decision above.

## Part B — Godot architecture

Project root: `dungeon-descent/` (existing Godot 4.4 project).

### Layers

- **Data (`data/` + `scripts/data/`):** typed Resource scripts — `ClassData`, `AbilityData`, `SpellData`, `WeaponData`, `ArmourData`, `EnemyData`, `ConsumableData`, `StatusEffectData` — with content as `.tres` files.
- **Core rules (`scripts/core/`, pure logic, no scene nodes):**
  - `Dice` — seeded RNG wrapper; all rolls flow through it.
  - `ContestResolver` — D20 contest tables (physical/spell/utility/status), crits (nat 20 = max×2), fumbles, damage + DR (min 1).
  - `StatBlock` — five stats, modifier = value − 5, halved-floor defender modifiers.
  - `StatusEngine` — status application/tick plus the elemental interaction web as data-driven rules.
  - `ResolveMeter` — max = 10 + 2×RES, thresholds, Shaken (1d6) / Breaking (1d8) tables, Broken → trauma pick, persists across floors.
  - Unit-tested with GUT.
- **Run layer (`scripts/run/`):** `RunState` autoload (character, gear, gold, XP, resolve, map, RNG seed); `MapGenerator` implementing section-10 rules with validation (2–4 nodes/layer, no crossings, reachability, ≥2 paths, node-type minimums and placement bans).
- **Scenes (`scenes/`):** `MainMenu` → `CharacterCreation` (class pick + 20-point allocator) → `MapView` (clickable node graph, chosen-path locking) → `Combat` (initiative, Action + Bonus Action UI, target selection, combat log printing every roll) → `Event`, `Shop`, `Rest`, `Treasure` → `RunEnd` (victory/death summary).

### Error handling & testing

- Map generator retries on constraint failure (bounded attempts, then relax + log).
- All combat maths in core layer covered by GUT unit tests (contest edge cases, crit rules, DR floor, status interactions, resolve thresholds).
- Content sanity check script: every class loads, every enemy has valid stats.

### Build order

1. Data schemas (Resource scripts)
2. Dice + ContestResolver + StatBlock with tests
3. Minimal Combat scene: chosen class vs one Goblin Warrior
4. StatusEngine + elemental web (tests) wired into combat
5. ResolveMeter (tests) wired into combat
6. MapGenerator + MapView
7. CharacterCreation + MainMenu + RunState glue
8. Rest / Shop / Treasure / Event scenes
9. Floor 1 content fill (all enemies, gear, spells as .tres)
10. Elites, bosses, XP/levelling, RunEnd

## Out of scope for the slice

Netcode, Floors 2–4 content, pixel art, trauma removal encounters, Myconid boss, inventory UI polish beyond functional.
