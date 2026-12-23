class_name SectorData
## The five sectors, the bosses, and the kinds of node on the map. The map has
## two rows of nodes for each sector. Every node is a few waves and then a boss.

const ROWS_PER_SECTOR := 2

## "hp" multiplies enemy health and "shot_damage" is what one hit costs. Both
## slide smoothly from one sector to the next as you climb.
const ALL: Array[Dictionary] = [
	{"name": "Outer Relay", "color": Color("1c3f66"), "hp": 1.0, "shot_damage": 14.0},
	{"name": "Rust Belt", "color": Color("5a3420"), "hp": 1.35, "shot_damage": 17.0},
	{"name": "Ion Nebula", "color": Color("4a2070"), "hp": 1.75, "shot_damage": 20.0},
	{"name": "Dreadnought Yards", "color": Color("5c1f33"), "hp": 2.25, "shot_damage": 23.0},
	{"name": "The Singularity", "color": Color("0d5a55"), "hp": 2.8, "shot_damage": 26.0},
]

## Health of a boss with "hp" 1.0 on each row of the map.
const BOSS_HP := [1900.0, 2200.0, 2500.0, 2900.0, 3300.0, 3800.0, 4300.0, 4800.0, 5400.0, 6000.0]

## "row" is the first map row a boss can guard. "phases" list the attack
## patterns from boss.gd it cycles through as its health drops. Bosses use
## assets/bosses/<id>, or the "art" id as a stand-in until that exists.
static var BOSSES: Array[Dictionary] = [
	{"id": "warden", "name": "RELAY WARDEN", "row": 0, "hp": 1.0, "radius": 52.0, "color": Color("ff5d73"),
		"phases": [["fan", "ring"], ["fan", "wall", "ring"]],
		"shape": PackedVector2Array([Vector2(-0.3, 1), Vector2(0.3, 1), Vector2(0.5, 0.4), Vector2(1.3, 0.5), Vector2(1.4, -0.3), Vector2(0.6, -0.8), Vector2(-0.6, -0.8), Vector2(-1.4, -0.3), Vector2(-1.3, 0.5), Vector2(-0.5, 0.4)])},
	{"id": "gunner_prime", "name": "GUNNER PRIME", "row": 0, "hp": 0.9, "radius": 46.0, "color": Color("ff6a4d"), "art": "enemies/gunner",
		"phases": [["lance", "fan"], ["rain", "lance"]],
		"shape": EnemyData.ARROW},
	{"id": "scrapjaw", "name": "SCRAPJAW", "row": 1, "hp": 1.0, "radius": 56.0, "color": Color("ff8f3d"),
		"phases": [["rain", "fan"], ["summon", "wall", "rain"]],
		"shape": PackedVector2Array([Vector2(-0.9, 1), Vector2(-0.35, 0.3), Vector2(0.35, 0.3), Vector2(0.9, 1), Vector2(1.3, 0.1), Vector2(0.9, -0.8), Vector2(-0.9, -0.8), Vector2(-1.3, 0.1)])},
	{"id": "broodcarrier", "name": "BROODCARRIER", "row": 2, "hp": 1.0, "radius": 56.0, "color": Color("ff9d5c"), "art": "enemies/bomber",
		"phases": [["summon", "ring"], ["swarm", "fan"], ["swarm", "summon", "ring"]],
		"shape": EnemyData.ARROW},
	{"id": "tempest", "name": "TEMPEST EYE", "row": 3, "hp": 1.0, "radius": 56.0, "color": Color("d86bff"),
		"phases": [["spiral", "ring"], ["cross", "lance"], ["spiral", "wall", "cross"]],
		"shape": Art.ngon(12, 0.72)},
	{"id": "bastion", "name": "BASTION", "row": 4, "hp": 1.1, "radius": 56.0, "color": Color("6fc8ff"), "art": "enemies/shield",
		"guarded": [1], "phases": [["ring", "wall"], ["spiral", "fan"], ["cross", "ring"]],
		"shape": Art.ngon(6)},
	{"id": "longshot", "name": "LONGSHOT", "row": 5, "hp": 0.8, "radius": 50.0, "color": Color("ff7be5"), "art": "enemies/turret",
		"phases": [["lance", "beams"], ["fan", "beams"], ["wall", "beams", "lance"]],
		"shape": Art.ngon(8)},
	{"id": "dreadnought", "name": "DREADNOUGHT IX", "row": 6, "hp": 1.15, "radius": 66.0, "color": Color("ff4f6e"),
		"phases": [["fan", "wall"], ["lance", "summon", "ring"], ["rain", "lance", "cross"]],
		"shape": PackedVector2Array([Vector2(0, 1.3), Vector2(0.35, 0.6), Vector2(0.9, 0.7), Vector2(1.2, 0), Vector2(0.8, -0.9), Vector2(-0.8, -0.9), Vector2(-1.2, 0), Vector2(-0.9, 0.7), Vector2(-0.35, 0.6)])},
]

## Waits at the top of every map. "guarded" phases start with its shield up,
## until you destroy the pylons that power it.
static var MEGA_BOSS := {"id": "singularity", "name": "THE SINGULARITY", "mega": true, "radius": 112.0, "color": Color("5dfff0"),
	"health": 13000.0, "guarded": [1, 3],
	"phases": [["spiral", "lance", "wall"], ["ring", "summon", "beams"], ["vortex", "beams", "rain"], ["cross", "swarm", "wall"], ["vortex", "beams", "lance", "cross"]],
	"shape": Art.ngon(16, 0.82)}

## What a map node can be. "boss_hp" scales the boss at the end of it.
const NODES := {
	"patrol": {"art": "enemies/drone", "name": "Patrol", "desc": "A standard fight.",
		"reward": "Choose 1 of 3 upgrades.",
		"color": Color("4fd8ff"), "budget": 1.0, "elite": 0.0, "drops": 1.0, "boss_hp": 1.0},
	"asteroids": {"art": "enemies/asteroid", "name": "Asteroid Field", "desc": "Drifting rocks between the enemies, and twice the pickups.",
		"reward": "Choose 1 of 3 upgrades.",
		"color": Color("d0b48c"), "budget": 0.85, "elite": 0.0, "drops": 2.0, "boss_hp": 1.0},
	"elite": {"art": "enemies/kamikaze", "name": "Elite Hunt", "desc": "Elite enemies join in, and the boss is tougher.",
		"reward": "Choose 1 of 3 upgrades, all Rare or better.",
		"color": Color("ff7ad9"), "budget": 1.1, "elite": 0.3, "drops": 1.0, "boss_hp": 1.2},
	"supply": {"art": "pickups/repair", "name": "Supply Run", "desc": "A light fight and a weaker boss.",
		"reward": "Repairs 45% of your hull, but no upgrade.",
		"color": Color("6dffb0"), "budget": 0.5, "elite": 0.0, "drops": 1.5, "boss_hp": 0.65},
	"mega": {"art": "bosses/singularity", "name": "Mega Boss", "desc": "The end of the line. No waves, just the biggest thing out here.",
		"reward": "Win the run.",
		"color": Color("ff5d5d"), "budget": 0.0, "elite": 0.0, "drops": 1.0, "boss_hp": 1.0},
}
