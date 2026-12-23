class_name Unlocks
## Which craft and paint jobs are open. Nothing is stored here: it is all worked
## out from what Save has recorded, so goals can be changed at any time.

const PAINT_BOSSES := 5


static func ship_open(id: String) -> bool:
	match id:
		"recon":
			return Save.total("bosses_") > 0
		"vanguard":
			return int(Save.read("best_sector", 0)) >= 3
		"dronelord":
			return Save.read("beat_broodcarrier", false)
		"triwing":
			return Save.total("mega_") > 0 or ship_open("flagship")
		"flagship":
			return Save.total("won_") > 0
	return true


static func paint_open(ship: String, paint: String) -> bool:
	match paint:
		"crimson":
			return int(Save.read("bosses_" + ship, 0)) >= PAINT_BOSSES
		"toxic":
			return Save.read("mega_" + ship, false) or paint_open(ship, "gold")
		"gold":
			return Save.read("won_" + ship, false)
	return true


static func paint_goal(ship: String, paint: String) -> String:
	match paint:
		"crimson":
			return "Beat %d bosses with this craft (%d / %d)" % [PAINT_BOSSES, mini(PAINT_BOSSES, Save.read("bosses_" + ship, 0)), PAINT_BOSSES]
		"toxic":
			return "Reach the mega boss with this craft"
		"gold":
			return "Destroy the mega boss with this craft"
	return ""


## The paint last chosen for a craft.
static func chosen_paint(ship: String) -> String:
	var paint: String = Save.read("paint_" + ship, "")
	return paint if paint_open(ship, paint) else ""


## Everything open right now, as [ship id, paint id] pairs.
static func all_open() -> Array[Array]:
	var open: Array[Array] = []
	for ship in ShipData.ALL:
		if ship_open(ship.id):
			open.append([ship.id, ""])
		for paint in ShipData.PAINTS:
			if paint.id != "" and paint_open(ship.id, paint.id):
				open.append([ship.id, paint.id])
	return open
