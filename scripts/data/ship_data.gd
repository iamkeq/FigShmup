class_name ShipData
## The five starter craft, then the five that are unlocked (see unlocks.gd). Every number here is safe to tweak.
## shield_regen, speed and bullet_speed are per second, fire_rate is volleys
## per second, spread is the volley's total angle in degrees, and range is how
## many pixels a shot travels.

const DEFAULTS := {
	"hull": 100.0, "shield": 40.0, "shield_regen": 9.0, "speed": 330.0,
	"hitbox": 5.0, "size": 31.0,
	"damage": 10.0, "fire_rate": 6.0, "projectiles": 1, "spread": 0.0, "gap": 14.0,
	"bullet_speed": 900.0, "bullet_radius": 5.0, "range": 1000.0,
	"pierce": 0, "homing": 0.0, "crit": 0.05, "drones": 0,
	"special_cooldown": 14.0, "special_power": 1.0,
	# Only changed by upgrades:
	"volley": 0, "side_shots": 0, "blast": 0.0, "chain": 0, "repair_kills": 0,
	"magnet": 70.0, "graze_charge": 0.0, "revives": 0,
}

## Paint jobs, shared by every craft. "glow" replaces the craft's own colour in
## the outline and side panel; the art is assets/ships/<craft>_<paint>.
static var PAINTS: Array[Dictionary] = [
	{"id": "", "name": "Original"},
	{"id": "crimson", "name": "Crimson", "body": Color("d03a4c"), "glow": Color("ff8a3d")},
	{"id": "toxic", "name": "Toxic", "body": Color("5fc24e"), "glow": Color("a6f04a")},
	{"id": "gold", "name": "Royal Gold", "body": Color("d9ae4c"), "glow": Color("b565ff")},
]

static var ALL: Array[Dictionary] = [
	{
		"id": "interceptor", "name": "Light Interceptor", "role": "All-rounder",
		"desc": "Twin pulse cannons. Forgiving, with no weak spot.",
		"color": Color("4fd8ff"),
		"special": "overdrive", "special_name": "Overdrive",
		"special_desc": "Doubles fire rate for 4 seconds.",
		"stats": {"damage": 10.0, "fire_rate": 7.0, "projectiles": 2},
		"shape": PackedVector2Array([Vector2(0, -1), Vector2(0.28, -0.2), Vector2(0.85, 0.45),
			Vector2(0.8, 0.75), Vector2(0.25, 0.6), Vector2(0, 0.85), Vector2(-0.25, 0.6),
			Vector2(-0.8, 0.75), Vector2(-0.85, 0.45), Vector2(-0.28, -0.2)]),
	},
	{
		"id": "stealth", "name": "Stealth Striker", "role": "Hit and run",
		"desc": "Very fast needle gun with frequent criticals. Thin hull.",
		"color": Color("b98cff"),
		"special": "dash", "special_name": "Phase Dash",
		"special_desc": "Dash through anything, erasing shots and cutting enemies.",
		"stats": {"hull": 65.0, "shield": 30.0, "speed": 430.0, "hitbox": 4.0, "size": 29.0,
			"damage": 11.0, "fire_rate": 12.0, "crit": 0.18, "bullet_speed": 1150.0,
			"bullet_radius": 4.0, "special_cooldown": 5.0},
		"shape": PackedVector2Array([Vector2(0, -1.1), Vector2(0.2, 0), Vector2(0.75, 0.9),
			Vector2(0.2, 0.5), Vector2(0, 0.7), Vector2(-0.2, 0.5), Vector2(-0.75, 0.9),
			Vector2(-0.2, 0)]),
	},
	{
		"id": "assault", "name": "Heavy Assault", "role": "Heavy gunship",
		"desc": "Short-range flak spread and thick armour. Slow, so get close.",
		"color": Color("ffb347"),
		"special": "aegis", "special_name": "Aegis Pulse",
		"special_desc": "Shockwave that wipes nearby shots and hits enemies hard.",
		"stats": {"hull": 150.0, "shield": 60.0, "shield_regen": 11.0, "speed": 255.0,
			"hitbox": 7.0, "size": 35.0, "damage": 11.0, "fire_rate": 3.6, "projectiles": 5,
			"spread": 26.0, "gap": 5.0, "range": 520.0, "bullet_radius": 6.0},
		"shape": PackedVector2Array([Vector2(-0.3, -0.85), Vector2(0.3, -0.85), Vector2(0.55, -0.3),
			Vector2(0.95, -0.1), Vector2(0.95, 0.6), Vector2(0.4, 0.85), Vector2(-0.4, 0.85),
			Vector2(-0.95, 0.6), Vector2(-0.95, -0.1), Vector2(-0.55, -0.3)]),
	},
	{
		"id": "needle", "name": "Plasma Needle", "role": "Sniper",
		"desc": "Slow rail shots that punch through whole columns of enemies.",
		"color": Color("5ff0e0"),
		"special": "beam", "special_name": "Solar Lance",
		"special_desc": "Fires a full-height beam for 1.6 seconds.",
		"stats": {"hull": 80.0, "shield": 40.0, "speed": 310.0, "damage": 60.0, "fire_rate": 2.1,
			"pierce": 4, "bullet_speed": 1500.0, "bullet_radius": 7.0, "special_cooldown": 15.0},
		"shape": PackedVector2Array([Vector2(0, -1.25), Vector2(0.14, -0.3), Vector2(0.6, 0.2),
			Vector2(0.45, 0.8), Vector2(0.12, 0.55), Vector2(-0.12, 0.55), Vector2(-0.45, 0.8),
			Vector2(-0.6, 0.2), Vector2(-0.14, -0.3)]),
	},
	{
		"id": "bomber", "name": "Tactical Bomber", "role": "Drone carrier",
		"desc": "Two escort drones hunt targets for you while you focus on dodging.",
		"color": Color("ffe45c"),
		"special": "swarm", "special_name": "Swarm",
		"special_desc": "Launches 14 homing missiles.",
		"stats": {"hull": 90.0, "shield": 35.0, "speed": 300.0, "damage": 11.0, "fire_rate": 5.0,
			"drones": 2},
		"shape": PackedVector2Array([Vector2(0, -0.9), Vector2(0.55, -0.45), Vector2(0.75, 0.2),
			Vector2(0.5, 0.75), Vector2(0, 0.95), Vector2(-0.5, 0.75), Vector2(-0.75, 0.2),
			Vector2(-0.55, -0.45)]),
	},
	{
		"id": "recon", "name": "Recon Fighter", "role": "Seeker",
		"desc": "Quick scout whose shots curve toward enemies. Light on damage.",
		"color": Color("6dffb0"), "goal": "Beat your first boss",
		"special": "jam", "special_name": "Signal Jammer",
		"special_desc": "Wipes every shot on screen and jams enemy guns for 3 seconds.",
		"stats": {"hull": 80.0, "shield": 45.0, "speed": 375.0, "size": 32.0, "damage": 8.0,
			"fire_rate": 7.0, "projectiles": 2, "homing": 3.0, "bullet_radius": 4.0, "special_cooldown": 16.0},
		"shape": PackedVector2Array([Vector2(0, -1), Vector2(0.4, -0.3), Vector2(1, 0.4), Vector2(0.5, 0.85), Vector2(0, 0.6), Vector2(-0.5, 0.85), Vector2(-1, 0.4), Vector2(-0.4, -0.3)]),
	},
	{
		"id": "vanguard", "name": "Vanguard Cruiser", "role": "Front line",
		"desc": "Four wing guns fire a wide wall of shots. Tough, with a big shield.",
		"color": Color("5c8dff"), "goal": "Reach sector 3",
		"special": "bulwark", "special_name": "Bulwark",
		"special_desc": "Refills the shield and throws enemy shots back for 3 seconds.",
		"stats": {"hull": 130.0, "shield": 60.0, "shield_regen": 10.0, "speed": 275.0, "hitbox": 6.5,
			"size": 36.0, "damage": 8.5, "fire_rate": 4.2, "projectiles": 4, "gap": 21.0, "special_cooldown": 18.0},
		"shape": PackedVector2Array([Vector2(0, -1), Vector2(0.4, -0.3), Vector2(1, 0.4), Vector2(0.5, 0.85), Vector2(0, 0.6), Vector2(-0.5, 0.85), Vector2(-1, 0.4), Vector2(-0.4, -0.3)]),
	},
	{
		"id": "dronelord", "name": "Drone Assault Ship", "role": "Swarm leader",
		"desc": "Three attack drones do most of the fighting. Its own gun is weak.",
		"color": Color("ff9ad5"), "goal": "Beat the Broodcarrier",
		"special": "hive", "special_name": "Hive Protocol",
		"special_desc": "Four extra drones join the swarm for 7 seconds.",
		"stats": {"hull": 95.0, "shield": 40.0, "speed": 290.0, "size": 33.0, "damage": 10.0,
			"fire_rate": 4.0, "drones": 3, "special_cooldown": 17.0},
		"shape": PackedVector2Array([Vector2(0, -1), Vector2(0.4, -0.3), Vector2(1, 0.4), Vector2(0.5, 0.85), Vector2(0, 0.6), Vector2(-0.5, 0.85), Vector2(-1, 0.4), Vector2(-0.4, -0.3)]),
	},
	{
		"id": "triwing", "name": "Tri-Wing Striker", "role": "Crowd control",
		"desc": "Three-way cannons cover a wide arc. Get close to land all three.",
		"color": Color("ff8a3d"), "goal": "Reach the mega boss",
		"special": "starburst", "special_name": "Starburst",
		"special_desc": "Spins out a storm of piercing bolts in every direction.",
		"stats": {"hull": 85.0, "shield": 40.0, "speed": 365.0, "damage": 13.0, "fire_rate": 5.0,
			"projectiles": 3, "spread": 20.0, "gap": 12.0, "crit": 0.1, "bullet_radius": 5.0, "special_cooldown": 13.0},
		"shape": PackedVector2Array([Vector2(0, -1), Vector2(0.4, -0.3), Vector2(1, 0.4), Vector2(0.5, 0.85), Vector2(0, 0.6), Vector2(-0.5, 0.85), Vector2(-1, 0.4), Vector2(-0.4, -0.3)]),
	},
	{
		"id": "flagship", "name": "Prototype Flagship", "role": "Experimental",
		"desc": "Twin plasma shells that burst on impact and hit everything nearby.",
		"color": Color("eef4ff"), "goal": "Destroy the mega boss",
		"special": "well", "special_name": "Event Horizon",
		"special_desc": "Opens a black hole that swallows shots, drags enemies in, then blows.",
		"stats": {"hull": 120.0, "shield": 60.0, "speed": 300.0, "hitbox": 6.0, "size": 36.0,
			"damage": 20.0, "fire_rate": 3.6, "projectiles": 2, "gap": 26.0, "blast": 0.35, "bullet_radius": 6.0,
			"special_cooldown": 18.0},
		"shape": PackedVector2Array([Vector2(0, -1), Vector2(0.4, -0.3), Vector2(1, 0.4), Vector2(0.5, 0.85), Vector2(0, 0.6), Vector2(-0.5, 0.85), Vector2(-1, 0.4), Vector2(-0.4, -0.3)]),
	},
]


static func find(id: String) -> Dictionary:
	for ship in ALL:
		if ship.id == id:
			return ship
	return ALL[0]


static func base_stats(ship: Dictionary) -> Dictionary:
	var stats := DEFAULTS.duplicate()
	stats.merge(ship.stats, true)
	return stats


static func find_paint(id: String) -> Dictionary:
	for paint in PAINTS:
		if paint.id == id:
			return paint
	return PAINTS[0]


## A craft with its art and colour set for one of the PAINTS.
static func painted(ship_id: String, paint_id: String) -> Dictionary:
	var ship := find(ship_id).duplicate()
	ship.art = "ships/" + String(ship.id)
	var paint := find_paint(paint_id)
	if paint.id != "":
		ship.color = paint.glow
		if Art.texture(ship.art + "_" + paint.id) != null:
			ship.art += "_" + String(paint.id)
	return ship


## Rough damage per second, for the bar on the craft screen.
static func power(stats: Dictionary) -> float:
	return float(stats.damage) * float(stats.fire_rate) * int(stats.projectiles) + int(stats.drones) * 30.0
