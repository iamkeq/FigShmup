class_name RunState
## Everything that belongs to one run: ship, upgrades, progress and score.

var ship: Dictionary
var stats: Dictionary
var upgrades := {}
var hull := 100.0
var sector := 0
var stage := 0
var route := "patrol"
var score := 0
var kills := 0
var time := 0.0
var revives_used := 0
var rng := RandomNumberGenerator.new()


func _init(ship_id: String, run_seed := -1) -> void:
	ship = ShipData.find(ship_id)
	if run_seed >= 0:
		rng.seed = run_seed
	else:
		rng.randomize()
	stats = ShipData.base_stats(ship)
	hull = stats.hull


func is_boss_stage() -> bool:
	return stage >= SectorData.STAGES_PER_SECTOR


func sector_info() -> Dictionary:
	return SectorData.ALL[sector]


func route_info() -> Dictionary:
	return SectorData.ROUTES[route]


## Moves to the next stage. Returns false when the run has been won.
func advance() -> bool:
	stage += 1
	if stage > SectorData.STAGES_PER_SECTOR:
		stage = 0
		sector += 1
	return sector < SectorData.ALL.size()


func heal(amount: float) -> void:
	hull = minf(float(stats.hull), hull + amount)


func add_upgrade(id: String) -> void:
	var old_max: float = stats.hull
	upgrades[id] = int(upgrades.get(id, 0)) + 1
	recompute()
	hull = clampf(hull + maxf(0.0, float(stats.hull) - old_max), 1.0, stats.hull)


func recompute() -> void:
	stats = ShipData.base_stats(ship)
	for id: String in upgrades:
		var adds: Dictionary = UpgradeData.find(id).get("add", {})
		for stat: String in adds:
			stats[stat] += adds[stat] * upgrades[id]
	for id: String in upgrades:
		var muls: Dictionary = UpgradeData.find(id).get("mul", {})
		for stat: String in muls:
			stats[stat] *= 1.0 + float(muls[stat]) * int(upgrades[id])


## How much stronger than stock the guns are. Specials and drones scale with it.
func damage_scale() -> float:
	return float(stats.damage) / float(ShipData.base_stats(ship).damage)
