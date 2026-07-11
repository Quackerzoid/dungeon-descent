extends RefCounted
class_name Trauma

const ALL: Array[Dictionary] = [
	{
		"id": "tunnel_vision",
		"name": "Tunnel Vision",
		"negative": "Can only target one enemy per combat until they die",
		"positive": "All attacks against your chosen target deal bonus damage",
	},
	{
		"id": "paranoia",
		"name": "Paranoia",
		"negative": "Ally support spells and heals have a 25% chance to be refused",
		"positive": "+2 to Resolve threshold rolls",
	},
	{
		"id": "void_touched",
		"name": "Void Touched",
		"negative": "Take 1 Corrupt damage at the start of every turn",
		"positive": "Corrupt damage dealt is increased significantly",
	},
	{
		"id": "battle_scarred",
		"name": "Battle Scarred",
		"negative": "Maximum HP reduced by 10%",
		"positive": "Gain 1 flat damage reduction permanently",
	},
	{
		"id": "tremors",
		"name": "Tremors",
		"negative": "Dexterity modifier halved for hit rolls",
		"positive": "Strength modifier doubled for damage rolls",
	},
	{
		"id": "iron_will",
		"name": "Iron Will",
		"negative": "Maximum HP reduced by 15%",
		"positive": "Resolve threshold rolls made with advantage (roll twice, take higher)",
	},
	{
		"id": "feral",
		"name": "Feral",
		"negative": "Cannot use spells or abilities — only basic weapon attacks",
		"positive": "Basic weapon attacks deal an additional 1d4 damage",
	},
	{
		"id": "phobia",
		"name": "Phobia",
		"negative": "Random enemy category causes -2 to all rolls when present",
		"positive": "Deal bonus damage against that same category",
	},
	{
		"id": "compulsion",
		"name": "Compulsion",
		"negative": "D20 + Resolve Modifier vs DC 7 at start of combat — fail consumes a random consumable",
		"positive": "Consumable effects are doubled",
	},
	{
		"id": "martyrdom",
		"name": "Martyrdom",
		"negative": "Take 1 damage whenever an ally takes damage",
		"positive": "Can absorb a killing blow on an ally, surviving on 1 HP",
	},
	{
		"id": "obsession",
		"name": "Obsession",
		"negative": "Cannot switch targets until first target is dead",
		"positive": "+2 to hit and damage against Obsession target",
	},
	{
		"id": "guilt",
		"name": "Guilt",
		"negative": "-1 to all rolls until end of next turn after a kill",
		"positive": "Stacking +1 to damage rolls after every kill for rest of combat",
	},
	{
		"id": "hyperfocus",
		"name": "Hyperfocus",
		"negative": "Can only use one ability per combat",
		"positive": "That ability costs no spell slots for the entire combat",
	},
]

static func pick_three(dice: Dice) -> Array:
	var pool := ALL.duplicate()
	var picks: Array = []
	for i in 3:
		var idx := dice.range_int(0, pool.size() - 1)
		picks.append(pool[idx])
		pool.remove_at(idx)
	return picks
