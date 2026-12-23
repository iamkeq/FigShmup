class_name EnemyData
## Enemy types. "ai" picks a behaviour in enemy.gd, "cost" is how much of a
## stage's budget one uses, and "sector" is the first sector it appears in.

static var ALL := {
	"drone": {"name": "Drone", "ai": "dive", "hp": 22.0, "radius": 15.0, "speed": 150.0, "score": 50,
		"cost": 1, "sector": 0, "fire": 2.6, "color": Color("ff5d73"),
		"shape": PackedVector2Array([Vector2(0, 1), Vector2(0.8, -0.6), Vector2(0, -0.25), Vector2(-0.8, -0.6)])},
	"weaver": {"name": "Weaver", "ai": "weave", "hp": 30.0, "radius": 16.0, "speed": 120.0, "score": 80,
		"cost": 2, "sector": 0, "fire": 1.9, "color": Color("ff8f5d"),
		"shape": PackedVector2Array([Vector2(0, 0.9), Vector2(1, 0), Vector2(0.4, -0.7), Vector2(-0.4, -0.7), Vector2(-1, 0)])},
	"gunner": {"name": "Gunner", "ai": "hover", "hp": 75.0, "radius": 21.0, "speed": 130.0, "score": 150,
		"cost": 4, "sector": 0, "fire": 1.8, "attack": "fan", "color": Color("ff4fa3"),
		"shape": PackedVector2Array([Vector2(-0.35, 1), Vector2(0.35, 1), Vector2(0.95, 0.1), Vector2(0.7, -0.8), Vector2(-0.7, -0.8), Vector2(-0.95, 0.1)])},
	"rammer": {"name": "Rammer", "ai": "charge", "hp": 42.0, "radius": 17.0, "speed": 520.0, "score": 120,
		"cost": 3, "sector": 1, "fire": 0.0, "color": Color("ff3b3b"),
		"shape": PackedVector2Array([Vector2(0, 1.2), Vector2(0.55, -0.2), Vector2(0.9, -0.9), Vector2(0, -0.55), Vector2(-0.9, -0.9), Vector2(-0.55, -0.2)])},
	"spinner": {"name": "Spinner", "ai": "hover", "hp": 130.0, "radius": 24.0, "speed": 100.0, "score": 260,
		"cost": 6, "sector": 2, "fire": 0.16, "attack": "spin", "color": Color("d86bff"),
		"shape": Art.ngon(8, 0.6)},
	"sniper": {"name": "Sniper", "ai": "hover", "hp": 85.0, "radius": 19.0, "speed": 150.0, "score": 240,
		"cost": 5, "sector": 3, "fire": 2.6, "attack": "snipe", "color": Color("ff7be5"),
		"shape": PackedVector2Array([Vector2(0, 1.3), Vector2(0.3, 0.1), Vector2(0.85, -0.4), Vector2(0.3, -0.8), Vector2(-0.3, -0.8), Vector2(-0.85, -0.4), Vector2(-0.3, 0.1)])},
	"carrier": {"name": "Carrier", "ai": "hover", "hp": 320.0, "radius": 34.0, "speed": 70.0, "score": 600,
		"cost": 11, "sector": 4, "fire": 3.2, "attack": "launch", "color": Color("ff9d9d"),
		"shape": PackedVector2Array([Vector2(-0.3, 0.9), Vector2(0.3, 0.9), Vector2(0.6, 0.4), Vector2(1.2, 0.3), Vector2(1.2, -0.4), Vector2(0.5, -0.8), Vector2(-0.5, -0.8), Vector2(-1.2, -0.4), Vector2(-1.2, 0.3), Vector2(-0.6, 0.4)])},
	"asteroid": {"name": "Asteroid", "ai": "drift", "hp": 60.0, "radius": 26.0, "speed": 95.0, "score": 30,
		"cost": 2, "sector": 99, "fire": 0.0, "color": Color("a89a8c"),
		"shape": PackedVector2Array([Vector2(0.1, -1), Vector2(0.8, -0.6), Vector2(1, 0.15), Vector2(0.5, 0.9), Vector2(-0.3, 0.85), Vector2(-0.95, 0.4), Vector2(-0.8, -0.5)])},
}
