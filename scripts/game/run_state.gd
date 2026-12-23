class_name RunState
## Everything that belongs to one run: ship, upgrades, progress and score.

## Share of the hull repaired after every boss, and extra on a supply run.
const HEAL_PER_NODE := 0.2
const HEAL_SUPPLY := 0.45

var ship: Dictionary
var stats: Dictionary
var upgrades := {}
var hull := 100.0
var sector := 0
var map: StarMap
var node: StarMap.MapNode
var path: Array[StarMap.MapNode] = []
var score := 0
var kills := 0
var time := 0.0
var revives_used := 0
var rng := RandomNumberGenerator.new()

var _level: Dictionary = SectorData.ALL[0]


func _init(ship_id: String, run_seed := -1, paint := "") -> void:
	ship = ShipData.painted(ship_id, paint)
	if run_seed >= 0:
		rng.seed = run_seed
	else:
		rng.randomize()
	stats = ShipData.base_stats(ship)
	hull = stats.hull
	map = StarMap.generate(rng)


## Nodes that can be flown to next.
func choices() -> Array[StarMap.MapNode]:
	return map.rows[0] if node == null else node.next


func enter(target: StarMap.MapNode) -> void:
	node = target
	path.append(target)
	sector = mini(target.row / SectorData.ROWS_PER_SECTOR, SectorData.ALL.size() - 1)
	var here := SectorData.ALL[sector]
	var above := SectorData.ALL[mini(sector + 1, SectorData.ALL.size() - 1)]
	var part := float(target.row % SectorData.ROWS_PER_SECTOR) / SectorData.ROWS_PER_SECTOR
	_level = here.duplicate()
	_level.hp = lerpf(here.hp, above.hp, part)
	_level.shot_damage = lerpf(here.shot_damage, above.shot_damage, part)


func is_mega() -> bool:
	return node != null and node.type == "mega"


## The current sector, with its strength adjusted for how far into it you are.
func sector_info() -> Dictionary:
	return _level


func node_info() -> Dictionary:
	return SectorData.NODES[node.type]


func boss_health() -> float:
	if is_mega():
		return node.boss.health
	return SectorData.BOSS_HP[node.row] * float(node.boss.hp) * float(node_info().boss_hp)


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
