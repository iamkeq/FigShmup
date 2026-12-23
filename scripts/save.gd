class_name Save
## Small persistent record, stored in user://save.cfg.

const PATH := "user://save.cfg"
static var enabled := true


static func read(key: String, fallback: Variant) -> Variant:
	var file := ConfigFile.new()
	file.load(PATH)
	return file.get_value("records", key, fallback)


static func record(run: RunState, won: bool) -> void:
	if not enabled:
		return
	var file := ConfigFile.new()
	file.load(PATH)
	file.set_value("records", "best_score", maxi(run.score, file.get_value("records", "best_score", 0)))
	file.set_value("records", "best_sector",
		maxi(mini(run.sector + 1, SectorData.ALL.size()), file.get_value("records", "best_sector", 0)))
	file.set_value("records", "runs", int(file.get_value("records", "runs", 0)) + 1)
	if won:
		file.set_value("records", "won_" + run.ship.id, true)
	file.save(PATH)
