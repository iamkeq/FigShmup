class_name EnemyData
## Enemy types. "ai" picks a behaviour in enemy.gd, "cost" is how much of a
## stage's budget one uses, and "sector" is the first sector it appears in.
## "pack" spawns several for the price of one, and "burst" is how many shots it
## throws out when destroyed. "art" lists looks to pick from. "shape" is only
## drawn when there is no art.

static var ARROW := PackedVector2Array([Vector2(0, 1), Vector2(0.8, -0.6), Vector2(0, -0.25), Vector2(-0.8, -0.6)])

static var ALL := {
	"drone": {"name": "Drone", "ai": "dive", "hp": 22.0, "radius": 17.0, "speed": 150.0, "score": 50,
		"cost": 1, "sector": 0, "fire": 2.6, "color": Color("ff6a4d"),
		"shape": ARROW},
	"dart": {"name": "Dart", "ai": "dive", "hp": 16.0, "radius": 17.0, "speed": 300.0, "score": 70,
		"cost": 1, "sector": 0, "fire": 0.0, "color": Color("ff6a4d"),
		"shape": ARROW},
	"swarmer": {"name": "Swarmer", "ai": "swarm", "hp": 9.0, "radius": 12.0, "speed": 175.0, "score": 30,
		"cost": 1, "sector": 0, "fire": 0.0, "pack": 2, "color": Color("ff6a4d"),
		"shape": Art.ngon(3)},
	"weaver": {"name": "Weaver", "ai": "weave", "hp": 30.0, "radius": 19.0, "speed": 120.0, "score": 80,
		"cost": 2, "sector": 0, "fire": 1.9, "color": Color("ff6a4d"),
		"shape": ARROW},
	"gunner": {"name": "Gunner", "ai": "hover", "hp": 75.0, "radius": 23.0, "speed": 130.0, "score": 150,
		"cost": 4, "sector": 0, "fire": 1.8, "attack": "fan", "color": Color("ff6a4d"),
		"shape": ARROW},
	"kamikaze": {"name": "Kamikaze", "ai": "charge", "hp": 42.0, "radius": 19.0, "speed": 520.0, "score": 120,
		"cost": 3, "sector": 1, "fire": 0.0, "color": Color("ff6a4d"),
		"shape": ARROW},
	"mine": {"name": "Mine", "ai": "drift", "hp": 34.0, "radius": 17.0, "speed": 70.0, "score": 90,
		"cost": 2, "sector": 2, "fire": 0.0, "burst": 8, "color": Color("ff6a4d"),
		"shape": Art.ngon(16, 0.65)},
	"shield": {"name": "Shield Drone", "ai": "hover", "hp": 130.0, "radius": 26.0, "speed": 100.0, "score": 260,
		"cost": 6, "sector": 2, "fire": 0.16, "attack": "spin", "color": Color("ff6a4d"),
		"shape": Art.ngon(6)},
	"turret": {"name": "Turret Pod", "ai": "hover", "hp": 85.0, "radius": 23.0, "speed": 150.0, "score": 240,
		"cost": 5, "sector": 3, "fire": 2.6, "attack": "snipe", "color": Color("ff6a4d"),
		"shape": Art.ngon(8)},
	"bomber": {"name": "Bomber", "ai": "hover", "hp": 320.0, "radius": 37.0, "speed": 70.0, "score": 600,
		"cost": 11, "sector": 4, "fire": 3.0, "attack": "bombs", "color": Color("ff6a4d"),
		"shape": ARROW},
	"pylon": {"name": "Shield Pylon", "ai": "orbit", "hp": 170.0, "radius": 24.0, "speed": 0.0, "score": 200,
		"cost": 99, "sector": 99, "fire": 1.7, "color": Color("ffb04d"),
		"shape": Art.ngon(6)},
	"asteroid": {"name": "Asteroid", "ai": "drift", "hp": 60.0, "radius": 26.0, "speed": 95.0, "score": 30,
		"cost": 2, "sector": 99, "fire": 0.0, "art": ["asteroid", "asteroid_2", "asteroid_3"], "color": Color("a89a8c"),
		"shape": PackedVector2Array([Vector2(0.1, -1), Vector2(0.8, -0.6), Vector2(1, 0.15), Vector2(0.5, 0.9), Vector2(-0.3, 0.85), Vector2(-0.95, 0.4), Vector2(-0.8, -0.5)])},
}
