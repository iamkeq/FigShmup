class_name Save
## Small persistent record, stored in user://save.cfg.

const PATH := "user://save.cfg"
static var enabled := true  # Tests turn this off to stay away from the real file.
static var _file: ConfigFile


static func read(key: String, fallback: Variant) -> Variant:
	return _records().get_value("records", key, fallback)


## Adds up every record whose name starts with `prefix`; a "true" counts as one.
static func total(prefix: String) -> int:
	var sum := 0
	if _records().has_section("records"):
		for key in _records().get_section_keys("records"):
			if key.begins_with(prefix):
				sum += int(_records().get_value("records", key))
	return sum


static func write(values: Dictionary) -> void:
	for key: String in values:
		_records().set_value("records", key, values[key])
	if enabled:
		_records().save(PATH)


## Called on arriving at a map node.
static func reached(run: RunState) -> void:
	var facts := {"best_sector": maxi(run.sector + 1, read("best_sector", 0))}
	if run.is_mega():
		facts["mega_" + String(run.ship.id)] = true
	write(facts)


## Called when a node's boss is destroyed.
static func beaten(run: RunState) -> void:
	var count := "bosses_" + String(run.ship.id)
	write({count: int(read(count, 0)) + 1, "beat_" + String(run.node.boss.id): true})


static func record(run: RunState, won: bool) -> void:
	var facts := {"best_score": maxi(run.score, read("best_score", 0)), "runs": int(read("runs", 0)) + 1}
	if won:
		facts["won_" + String(run.ship.id)] = true
	write(facts)


static func _records() -> ConfigFile:
	if _file == null:
		_file = ConfigFile.new()
		if enabled:
			_file.load(PATH)
	return _file
