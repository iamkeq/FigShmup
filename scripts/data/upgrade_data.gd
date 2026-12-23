class_name UpgradeData
## Upgrades offered between stages. "add" adds to a ship stat per copy and "mul"
## scales it (0.15 means +15% of base per copy). "max" is how many copies fit.

enum Rarity { COMMON, RARE, EPIC }

const RARITY_NAMES := ["Common", "Rare", "Epic"]
const RARITY_COLORS := [Color("8fb7d6"), Color("6f9bff"), Color("ff7ad9")]
const WEIGHTS := [60.0, 30.0, 10.0]
const LUCKY_WEIGHTS := [0.0, 70.0, 30.0]

const ALL: Array[Dictionary] = [
	{"id": "capacitors", "name": "Overclocked Capacitors", "rarity": 0, "max": 5, "desc": "+15% fire rate.", "mul": {"fire_rate": 0.15}},
	{"id": "dense_rounds", "name": "Dense Rounds", "rarity": 0, "max": 5, "desc": "+20% damage.", "mul": {"damage": 0.2}},
	{"id": "thrusters", "name": "Vector Thrusters", "rarity": 0, "max": 3, "desc": "+10% move speed.", "mul": {"speed": 0.1}},
	{"id": "plating", "name": "Hull Plating", "rarity": 0, "max": 5, "desc": "+25 max hull, and repairs 25.", "add": {"hull": 25.0}},
	{"id": "shield_cell", "name": "Shield Cell", "rarity": 0, "max": 5, "desc": "+15 max shield.", "add": {"shield": 15.0}},
	{"id": "recharger", "name": "Rapid Recharger", "rarity": 0, "max": 3, "desc": "+40% shield recharge speed.", "mul": {"shield_regen": 0.4}},
	{"id": "magnet", "name": "Tractor Field", "rarity": 0, "max": 2, "desc": "Pulls in pickups from much further away.", "add": {"magnet": 110.0}},
	{"id": "coolant", "name": "Cryo Coolant", "rarity": 0, "max": 3, "desc": "Special recharges 14% faster.", "mul": {"special_cooldown": -0.14}},
	{"id": "splitter", "name": "Split Muzzle", "rarity": 1, "max": 3, "desc": "+1 shot per volley, for +35% total damage.", "add": {"volley": 1}},
	{"id": "piercing", "name": "Piercing Tips", "rarity": 1, "max": 3, "desc": "Shots pass through 1 more enemy.", "add": {"pierce": 1}},
	{"id": "guidance", "name": "Guidance Chip", "rarity": 1, "max": 2, "desc": "Shots curve toward enemies.", "add": {"homing": 2.2}},
	{"id": "crit_lens", "name": "Targeting Lens", "rarity": 1, "max": 4, "desc": "+10% chance to deal 2.5x damage.", "add": {"crit": 0.1}},
	{"id": "wingman", "name": "Wingman Drone", "rarity": 1, "max": 3, "desc": "+1 drone that fires homing shots.", "add": {"drones": 1}},
	{"id": "nanites", "name": "Nanite Repair", "rarity": 1, "max": 2, "desc": "Every 10 kills repairs 4 hull.", "add": {"repair_kills": 1}},
	{"id": "shrapnel", "name": "Shrapnel Shells", "rarity": 1, "max": 3, "desc": "Hits splash 25% damage to enemies close by.", "add": {"blast": 0.25}},
	{"id": "side_guns", "name": "Broadside Guns", "rarity": 1, "max": 2, "desc": "Adds a pair of angled shots at 50% damage.", "add": {"side_shots": 1}},
	{"id": "arc", "name": "Chain Arc", "rarity": 2, "max": 2, "desc": "Hits arc to 1 more enemy for 40% damage.", "add": {"chain": 1}},
	{"id": "phoenix", "name": "Phoenix Core", "rarity": 2, "max": 1, "desc": "Once per run, survive death with half your hull.", "add": {"revives": 1}},
	{"id": "glass_reactor", "name": "Glass Reactor", "rarity": 2, "max": 1, "desc": "+60% damage, but -30% max hull.", "mul": {"damage": 0.6, "hull": -0.3}},
	{"id": "grazer", "name": "Grazer Coil", "rarity": 2, "max": 1, "desc": "Near misses recharge your special.", "add": {"graze_charge": 0.35}},
	{"id": "overcharge", "name": "Overcharge", "rarity": 2, "max": 2, "desc": "Special is 50% stronger.", "add": {"special_power": 0.5}},
]


static func find(id: String) -> Dictionary:
	for upgrade in ALL:
		if upgrade.id == id:
			return upgrade
	return {}


static func roll(rng: RandomNumberGenerator, owned: Dictionary, count: int, lucky: bool) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for upgrade in ALL:
		if int(owned.get(upgrade.id, 0)) < int(upgrade.max):
			pool.append(upgrade)
	var picks: Array[Dictionary] = []
	while picks.size() < count and not pool.is_empty():
		var weights := PackedFloat32Array()
		var total := 0.0
		for upgrade in pool:
			var weight := float((LUCKY_WEIGHTS if lucky else WEIGHTS)[upgrade.rarity])
			weights.append(weight)
			total += weight
		if total <= 0.0:
			lucky = false
			continue
		var index := rng.rand_weighted(weights)
		picks.append(pool[index])
		pool.remove_at(index)
	return picks
