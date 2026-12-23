class_name WaveBuilder
## Turns a sector, stage and route into a timed list of enemy spawns.

const SLOTS := [90.0, 150.0, 210.0]


static func build(run: RunState) -> Array[Dictionary]:
	var rng := run.rng
	var route := run.route_info()
	var budget := (46.0 + run.sector * 20.0 + run.stage * 10.0) * float(route.budget)
	var wave_budget := 6.0 + run.sector * 2.4 + run.stage
	var spawns: Array[Dictionary] = []
	var time := 1.8
	while budget > 0.0:
		var spend := minf(budget, wave_budget * rng.randf_range(0.8, 1.25))
		budget -= spend
		_wave(rng, run.sector, spend, time, float(route.elite), spawns)
		if run.route == "asteroids":
			for i in 3 + run.sector:
				spawns.append(_entry("asteroid", rng.randf_range(40, 560), -40.0, time + rng.randf_range(0, 4)))
		time += rng.randf_range(3.6, 4.8)
	spawns.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.time < b.time)
	return spawns


static func _wave(rng: RandomNumberGenerator, sector: int, budget: float, time: float,
		elite_chance: float, out: Array[Dictionary]) -> void:
	# One or two hovering threats if affordable, then small ships with the rest.
	var heavies: Array[String] = []
	for type: String in EnemyData.ALL:
		var data: Dictionary = EnemyData.ALL[type]
		if data.ai == "hover" and int(data.sector) <= sector and float(data.cost) <= budget:
			heavies.append(type)
	if not heavies.is_empty() and rng.randf() < 0.65:
		var type := heavies[rng.randi_range(0, heavies.size() - 1)]
		var cost := float(EnemyData.ALL[type].cost)
		var count := clampi(int(budget / cost), 1, rng.randi_range(1, 3))
		budget -= cost * count
		for i in count:
			var x := World.SIZE.x * (i + 1.0) / (count + 1.0) + rng.randf_range(-40, 40)
			var entry := _entry(type, x, -40.0, time, rng.randf() < elite_chance)
			entry.slot_y = SLOTS[rng.randi_range(0, 2)]
			out.append(entry)
	var small: Array[String] = []
	for type: String in EnemyData.ALL:
		if EnemyData.ALL[type].ai != "hover" and int(EnemyData.ALL[type].sector) <= sector:
			small.append(type)
	var pick := small[rng.randi_range(0, small.size() - 1)]
	var amount := int(ceilf(budget / float(EnemyData.ALL[pick].cost))) * int(EnemyData.ALL[pick].get("pack", 1))
	if amount <= 0:
		return
	var center := rng.randf_range(170, 430)
	match rng.randi_range(0, 3):
		0:  # Line across the top
			for i in amount:
				var x := lerpf(70, 530, (i + 0.5) / amount)
				out.append(_entry(pick, x, -30.0, time + (i % 2) * 0.25, rng.randf() < elite_chance))
		1:  # V shape
			for i in amount:
				var offset := ceilf(i / 2.0) * (1 if i % 2 == 0 else -1)
				var x := clampf(center + offset * 46.0, 30, 570)
				out.append(_entry(pick, x, -30.0, time + absf(offset) * 0.22, rng.randf() < elite_chance))
		2:  # Single file
			for i in amount:
				out.append(_entry(pick, center, -30.0, time + i * 0.38, rng.randf() < elite_chance))
		3:  # Two columns
			for i in amount:
				var x := 110.0 if i % 2 == 0 else 490.0
				out.append(_entry(pick, x, -30.0, time + floorf(i / 2.0) * 0.45, rng.randf() < elite_chance))


static func _entry(type: String, x: float, y: float, time: float, elite := false) -> Dictionary:
	return {"type": type, "pos": Vector2(x, y), "time": time, "elite": elite, "slot_y": 150.0}
