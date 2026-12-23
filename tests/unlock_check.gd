extends Node
## Walks through every unlock goal without touching the real save file.
##   godot --headless --path . res://tests/unlock_check.tscn

var failed := false


func _ready() -> void:
	Save.enabled = false
	_expect("fresh save", 5)
	var run := RunState.new("bomber", 7)
	_fly(run, 0, "warden")
	_expect("first boss: Recon Fighter", 6)
	_fly(run, 1, "scrapjaw")
	_expect("second boss changes nothing", 6)
	_fly(run, 4, "broodcarrier", false)
	_expect("sector 3: Vanguard Cruiser", 7)
	Save.beaten(run)
	_expect("Broodcarrier: Drone Assault Ship", 8)
	_fly(run, 5, "warden")
	_expect("four bosses", 8)
	_fly(run, 6, "warden")
	_expect("fifth boss: Crimson bomber", 9)
	_check("Crimson is per craft", Unlocks.paint_open("bomber", "crimson") and not Unlocks.paint_open("needle", "crimson"))
	run.enter(run.map.rows[-1][0])
	Save.reached(run)
	_expect("mega boss reached: Tri-Wing Striker and Toxic bomber", 11)
	Save.beaten(run)
	Save.record(run, true)
	_expect("mega boss destroyed: Prototype Flagship and Royal Gold bomber", 13)
	Save.write({"paint_bomber": "gold", "paint_needle": "gold"})
	_check("chosen paint is used", RunState.new("bomber", 1, Unlocks.chosen_paint("bomber")).ship.art == "ships/bomber_gold")
	_check("locked paint is ignored", Unlocks.chosen_paint("needle") == "")
	for ship in ShipData.ALL:
		for paint in ShipData.PAINTS:
			var look := ShipData.painted(ship.id, paint.id)
			_check("art for %s %s" % [ship.id, paint.id], Art.texture(look.art) != null and (paint.id == "" or look.art.ends_with(paint.id)))
			_check("stats of %s %s" % [ship.id, paint.id], ShipData.base_stats(look) == ShipData.base_stats(ship))
	print("RESULT unlocks ", "FAIL" if failed else "ok")
	get_tree().quit(1 if failed else 0)


func _fly(run: RunState, row: int, boss: String, win := true) -> void:
	run.enter(run.map.rows[row][0])
	for data in SectorData.BOSSES:
		if data.id == boss:
			run.node.boss = data
	Save.reached(run)
	if win:
		Save.beaten(run)


func _expect(what: String, count: int) -> void:
	var open := Unlocks.all_open().size()
	_check("%s (%d open, expected %d)" % [what, open, count], open == count)


func _check(what: String, good: bool) -> void:
	if not good:
		failed = true
		print("FAIL ", what)
