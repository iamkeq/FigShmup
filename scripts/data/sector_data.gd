class_name SectorData
## The five sectors (levels) of a run. Each one has STAGES_PER_SECTOR normal
## stages and then its boss. Boss "phases" list the attack patterns from
## boss.gd that it cycles through as its health drops.

const STAGES_PER_SECTOR := 2

static var ALL: Array[Dictionary] = [
	{"name": "Outer Relay", "color": Color("1c3f66"), "hp": 1.0, "shot_damage": 14.0,
		"boss": {"id": "warden", "name": "RELAY WARDEN", "hp": 3600.0, "radius": 52.0, "color": Color("ff5d73"),
			"phases": [["fan", "ring"], ["fan", "wall", "ring"]],
			"shape": PackedVector2Array([Vector2(-0.3, 1), Vector2(0.3, 1), Vector2(0.5, 0.4), Vector2(1.3, 0.5), Vector2(1.4, -0.3), Vector2(0.6, -0.8), Vector2(-0.6, -0.8), Vector2(-1.4, -0.3), Vector2(-1.3, 0.5), Vector2(-0.5, 0.4)])}},
	{"name": "Rust Belt", "color": Color("5a3420"), "hp": 1.45, "shot_damage": 18.0,
		"boss": {"id": "scrapjaw", "name": "SCRAPJAW", "hp": 6200.0, "radius": 56.0, "color": Color("ff8f3d"),
			"phases": [["rain", "fan"], ["summon", "wall", "rain"]],
			"shape": PackedVector2Array([Vector2(-0.9, 1), Vector2(-0.35, 0.3), Vector2(0.35, 0.3), Vector2(0.9, 1), Vector2(1.3, 0.1), Vector2(0.9, -0.8), Vector2(-0.9, -0.8), Vector2(-1.3, 0.1)])}},
	{"name": "Ion Nebula", "color": Color("4a2070"), "hp": 2.0, "shot_damage": 23.0,
		"boss": {"id": "tempest", "name": "TEMPEST EYE", "hp": 10000.0, "radius": 56.0, "color": Color("d86bff"),
			"phases": [["spiral", "ring"], ["cross", "lance"], ["spiral", "wall", "cross"]],
			"shape": Art.ngon(12, 0.72)}},
	{"name": "Dreadnought Yards", "color": Color("5c1f33"), "hp": 2.8, "shot_damage": 28.0,
		"boss": {"id": "dreadnought", "name": "DREADNOUGHT IX", "hp": 15500.0, "radius": 66.0, "color": Color("ff4f6e"),
			"phases": [["fan", "wall"], ["lance", "summon", "ring"], ["rain", "lance", "cross"]],
			"shape": PackedVector2Array([Vector2(0, 1.3), Vector2(0.35, 0.6), Vector2(0.9, 0.7), Vector2(1.2, 0), Vector2(0.8, -0.9), Vector2(-0.8, -0.9), Vector2(-1.2, 0), Vector2(-0.9, 0.7), Vector2(-0.35, 0.6)])}},
	{"name": "The Singularity", "color": Color("0d5a55"), "hp": 3.8, "shot_damage": 34.0,
		"boss": {"id": "singularity", "name": "THE SINGULARITY", "hp": 23000.0, "radius": 68.0, "color": Color("5dfff0"),
			"phases": [["spiral", "lance"], ["cross", "ring", "summon"], ["wall", "spiral", "rain"], ["cross", "lance", "ring"]],
			"shape": Art.ngon(16, 0.82)}},
]

## Routes offered before each normal stage.
const ROUTES := {
	"patrol": {"art": "enemies/drone", "name": "Patrol Route", "desc": "A standard fight.\n\nReward: choose 1 of 3 upgrades.",
		"color": Color("4fd8ff"), "budget": 1.0, "elite": 0.0, "drops": 1.0},
	"asteroids": {"art": "enemies/asteroid", "name": "Asteroid Field", "desc": "Drifting rocks between the enemies, and twice the pickups.\n\nReward: choose 1 of 3 upgrades.",
		"color": Color("d0b48c"), "budget": 0.85, "elite": 0.0, "drops": 2.0},
	"elite": {"art": "enemies/kamikaze", "name": "Elite Hunt", "desc": "Tougher elite enemies join in.\n\nReward: upgrades are Rare or better.",
		"color": Color("ff7ad9"), "budget": 1.1, "elite": 0.3, "drops": 1.0},
	"supply": {"art": "pickups/repair", "name": "Supply Run", "desc": "A short, light fight.\n\nReward: repairs 40 hull, but no upgrade.",
		"color": Color("6dffb0"), "budget": 0.5, "elite": 0.0, "drops": 1.5},
}
