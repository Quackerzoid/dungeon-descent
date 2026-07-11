extends RefCounted
class_name EventsDB
## Static table of the 6 Floor-1 hardcoded events (Task 17).
##
## Each event: {id, title, body, choices: [{label, outcomes: [Dictionary, ...]}]}
## Outcome dicts are applied in order by event_screen.gd's `_apply_outcome`.
## Supported keys: gold (±int), hp (±int), resolve (±int),
## consumable ("<id>" to grant, or "REMOVE_RANDOM" to consume one owned
## consumable if any are carried), xp (int), slots ("refill"),
## contest ({stat, dc, success: outcome_dict, failure: outcome_dict}) —
## resolved as d20 + RunState.stats.mod(stat) vs dc.
##
## "abandoned_cache"'s 20% trap chance can't be expressed as a fixed outcome
## dict (no probability primitive in the schema above), so it's special-cased
## by id in event_screen.gd rather than forcing a fake contest DC for it.

const EVENTS: Array[Dictionary] = [
	{
		"id": "ancient_altar",
		"title": "The Ancient Altar",
		"body": "A weathered altar squats in the gloom, its basin stained dark. Something in the air asks for blood, and promises clarity in return.",
		"choices": [
			{
				"label": "Open a vein upon the stone (-5 HP, +8 Resolve)",
				"outcomes": [{"hp": -5, "resolve": 8}],
			},
			{
				"label": "Leave it be",
				"outcomes": [],
			},
		],
	},
	{
		"id": "wounded_traveller",
		"title": "The Wounded Traveller",
		"body": "A traveller lies slumped against the tunnel wall, bleeding through a makeshift bandage. They eye your pack with quiet hope.",
		"choices": [
			{
				"label": "Give them a potion",
				"requires_consumable": true,
				"outcomes": [{"consumable": "REMOVE_RANDOM"}, {"gold": 15}, {"xp": 10}],
			},
			{
				"label": "Leave them to their fate",
				"outcomes": [],
			},
		],
	},
	{
		"id": "strange_inscription",
		"title": "The Strange Inscription",
		"body": "Runes crawl across the wall in a script that hurts to look at directly. Understanding it feels close, and costly.",
		"choices": [
			{
				"label": "Study the inscription (ARC contest)",
				"outcomes": [{"contest": {"stat": "arc", "dc": 12, "success": {"xp": 20}, "failure": {"resolve": -5}}}],
			},
			{
				"label": "Avert your eyes and move on",
				"outcomes": [],
			},
		],
	},
	{
		"id": "gambling_ghost",
		"title": "The Gambling Ghost",
		"body": "A translucent figure crouches over a set of bone dice, grinning without a mouth. \"Wager with me,\" it rasps, \"double or nothing.\"",
		"choices": [
			{
				"label": "Bet 10 gold (d20 vs 10)",
				"requires_gold": 10,
				"outcomes": [{"gold": -10}, {"contest": {"stat": "res", "dc": 10, "success": {"gold": 20}, "failure": {}}}],
			},
			{
				"label": "Refuse the wager",
				"outcomes": [],
			},
		],
	},
	{
		"id": "abandoned_cache",
		"title": "The Abandoned Cache",
		"body": "A supply cache, forgotten by whoever stashed it here. It looks untouched — perhaps too untouched.",
		"choices": [
			{
				"label": "Search the cache",
				"outcomes": [{"consumable": "RANDOM"}],
			},
			{
				"label": "Leave it undisturbed",
				"outcomes": [],
			},
		],
	},
	{
		"id": "cold_shrine",
		"title": "The Cold Shrine",
		"body": "A shrine of pale stone radiates a faint chill. Praying here steadies the hand and clears the mind, at some cost of will.",
		"choices": [
			{
				"label": "Pray at the shrine (refill spell slots, -4 Resolve)",
				"outcomes": [{"slots": "refill"}, {"resolve": -4}],
			},
			{
				"label": "Walk past",
				"outcomes": [],
			},
		],
	},
]
