class_name ShipData
## The five starter craft. Every number here is safe to tweak.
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
