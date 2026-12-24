class_name Hud
extends Control
## Flight deck side panels around the playfield, the boss bar, warnings and
## stage banner. The panels' parts are drawn by DeckKit.

const FIELD := Rect2(340, 0, 600, 720)
const LEFT := 16.0
const RIGHT := 956.0
const WIDE := 308.0

var world: World
var best_score := 0

var _time := 0.0
var _hull_trail := 1.0
var _shield_trail := 1.0
var _boss_trail := 1.0
var _score := 0.0
var _hurt := 0.0
var _last_hull := 0.0
var _seen_run: RunState


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(delta: float) -> void:
	_time += delta
	_hurt = maxf(0.0, _hurt - delta * 2.0)
	if world.run != null:
		var run := world.run
		if run != _seen_run:
			_seen_run = run
			_last_hull = run.hull
			_hull_trail = 0.0
			_shield_trail = 0.0
		if run.hull < _last_hull - 0.5:
			_hurt = 1.0
		_last_hull = run.hull
		_hull_trail = _follow(_hull_trail, run.hull / float(run.stats.hull), delta)
		_shield_trail = _follow(_shield_trail, world.player.shield / maxf(1.0, float(run.stats.shield)), delta)
		_score = lerpf(_score, run.score, minf(1.0, delta * 10.0)) if run.score > _score else float(run.score)
	if world.boss != null:
		_boss_trail = _follow(_boss_trail, world.boss.hp / world.boss.max_hp, delta)
	else:
		_boss_trail = 1.0
	queue_redraw()


## Drops slowly behind a falling value, and jumps up with a rising one.
func _follow(shown: float, actual: float, delta: float) -> float:
	return maxf(actual, shown - delta * 0.45)


func _draw() -> void:
	_draw_frame()
	if world.run == null:
		return
	_draw_warning(world.run)
	_draw_ship(world.run)
	_draw_special(world.run)
	_draw_controls()
	_draw_sector(world.run)
	_draw_score(world.run)
	_draw_route(world.run)
	_draw_upgrades(world.run)
	if world.boss != null and not world.boss.dead:
		_draw_boss(world.boss)
	if world.banner_time > 0.0:
		_draw_banner()


func _draw_frame() -> void:
	for x: float in [0.0, 940.0]:
		draw_rect(Rect2(x, 0, 340, 720), DeckKit.BACK)
	# Metal rails on both sides of the playfield.
	DeckKit.rail(self, 333.0)
	DeckKit.rail(self, 940.0)


## Name plate and the round dial: hull outside, shield inside, craft in the middle.
func _draw_ship(run: RunState) -> void:
	DeckKit.plate(self, Rect2(LEFT, 14, WIDE, 392))
	var role_width := DeckKit.measure(run.ship.role, 14, 500)
	DeckKit.text(self, run.ship.name, Vector2(LEFT + 24, 44), 20, Color.WHITE, 700, WIDE - 58 - role_width)
	DeckKit.text(self, run.ship.role, Vector2(LEFT + WIDE - 24 - role_width, 44), 14, run.ship.color, 500)
	var at := Vector2(170, 197)
	for ring: Array in [[138.0, DeckKit.EDGE], [135.5, Color("1a1e23")], [129.0, DeckKit.WELL]]:
		draw_circle(at, ring[0], ring[1], true, -1.0, true)
	var ratio: float = run.hull / float(run.stats.hull)
	var hull_color := Color("7dffb4")
	if ratio < 0.3:
		hull_color = UiKit.DANGER.lerp(Color.WHITE, 0.25 + 0.25 * sin(_time * 9.0))
	elif ratio < 0.6:
		hull_color = DeckKit.AMBER
	var shield: float = world.player.shield
	var shield_color := Color("6fc8ff")
	DeckKit.dial(self, at, 114.5, 19.0, 135.0, 270.0, 36, ratio, _hull_trail, hull_color, Color("1b2a23"))
	DeckKit.dial(self, at, 91.0, 13.0, 135.0, 270.0, 27, shield / maxf(1.0, float(run.stats.shield)), _shield_trail,
		shield_color, Color("16212c"))
	draw_circle(at, 76.0, Color("3b444e"), true, -1.0, true)
	draw_circle(at, 74.5, Color("12171c"), true, -1.0, true)
	DeckKit.crosshair(self, at, 68.0)
	Art.unit(self, run.ship.art, run.ship.shape, run.ship.color, 52.0, at, _hurt * 0.6)
	_readout("HULL", Rect2(34, 345, 131, 45), run.hull, run.stats.hull, hull_color)
	_readout("SHIELD", Rect2(175, 345, 131, 45), shield, run.stats.shield, shield_color)


func _readout(title: String, box: Rect2, value: float, maximum: float, color: Color) -> void:
	DeckKit.well(self, box)
	var y := box.position.y + 30
	DeckKit.text(self, title, Vector2(box.position.x + 10, y), 13, DeckKit.FAINT)
	var rest := " / %d" % roundi(maximum)
	var left := box.end.x - 10 - DeckKit.measure(rest, 14)
	DeckKit.text(self, rest, Vector2(left, y), 14, DeckKit.FAINT)
	var amount := str(ceili(value))
	var room := left - box.position.x - 14 - DeckKit.measure(title, 13)
	var size := 26
	while size > 14 and DeckKit.measure(str(roundi(maximum)), size, 700) > room:  # One size all run.
		size -= 1
	DeckKit.text(self, amount, Vector2(left - DeckKit.measure(amount, size, 700), y), size, color, 700)


func _draw_special(run: RunState) -> void:
	DeckKit.plate(self, Rect2(LEFT, 418, WIDE, 124))
	var ready := world.player.special_timer <= 0.0
	var at := Vector2(88, 480)
	draw_circle(at, 51.0, DeckKit.WELL, true, -1.0, true)
	DeckKit.dial(self, at, 45.0, 6.0, -90.0, 360.0, 20, world.player.special_ratio(), 0.0,
		DeckKit.GOLD if ready else Color("b8923a"), Color("2a2618"))
	if ready:
		draw_circle(at, 39.0, Color(DeckKit.GOLD, 0.2 + 0.2 * sin(_time * 5.0)), true, -1.0, true)
	draw_circle(at, 36.0, Color("a87400") if ready else Color("22262b"), true, -1.0, true)
	draw_circle(at - Vector2(0, 3), 36.0, DeckKit.GOLD if ready else Color("4a4f55"), true, -1.0, true)
	draw_arc(at - Vector2(0, 3), 29.0, 0, TAU, 48, Color("fff1b0") if ready else Color("646b73"), 2.0, true)
	DeckKit.text(self, "E", Vector2(at.x - 36, at.y + 9.5), 36, Color("2a1d00") if ready else Color("1b1e22"), 700, 72,
		HORIZONTAL_ALIGNMENT_CENTER)
	DeckKit.text(self, run.ship.special_name, Vector2(158, 465), 20, Color.WHITE, 700, 150)
	DeckKit.well(self, Rect2(158, 479, 88, 33))
	DeckKit.text(self, "READY" if ready else "%.1fs" % world.player.special_timer, Vector2(158, 502.5), 20,
		DeckKit.GOLD if ready else DeckKit.FAINT, 700, 88, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_controls() -> void:
	DeckKit.plate(self, Rect2(LEFT, 554, WIDE, 152))
	var help := [["Move", ["W A S D"]], ["Fire", ["Left click", "Z", "Space"]], ["Special", ["X", "E"]], ["Focus", ["Shift"]], ["Pause", ["Esc"]]]
	for i in help.size():
		var y := 576.5 + i * 26.5
		DeckKit.text(self, help[i][0], Vector2(LEFT + 24, y + 5), 14, DeckKit.LABEL, 500)
		var right := LEFT + WIDE - 24
		for key: String in help[i][1]:
			right = DeckKit.key(self, key, right, y) - 5


## Name of the sector over a slice of its background.
func _draw_sector(run: RunState) -> void:
	var sector := mini(run.sector, SectorData.ALL.size() - 1)
	DeckKit.plate(self, Rect2(RIGHT, 14, WIDE, 138))
	var box := Rect2(RIGHT + 18, 30, 272, 106)
	DeckKit.well(self, box)
	var view := box.grow(-1)
	DeckKit.scene(self, view, sector, 0.6)
	draw_rect(Rect2(view.position.x, 77, view.size.x, view.end.y - 77), Color(0.024, 0.035, 0.047, 0.86))
	DeckKit.text(self, "Sector %d / %d" % [sector + 1, SectorData.ALL.size()], Vector2(RIGHT + 30, 98), 14, DeckKit.AMBER)
	DeckKit.text(self, SectorData.ALL[sector].name, Vector2(RIGHT + 30, 122), 21, Color.WHITE, 700, 250)


func _draw_score(run: RunState) -> void:
	DeckKit.plate(self, Rect2(RIGHT, 164, WIDE, 96))
	DeckKit.text(self, "SCORE", Vector2(RIGHT + 20, 187), 14, DeckKit.LABEL)
	DeckKit.text(self, "BEST %d" % maxi(best_score, run.score), Vector2(RIGHT + 128, 187), 14, DeckKit.LABEL, 600, 160,
		HORIZONTAL_ALIGNMENT_RIGHT)
	DeckKit.well(self, Rect2(RIGHT + 20, 196, 268, 52))
	var digits := "%07d" % mini(roundi(_score), 9999999)
	var lit := UiKit.GOLD if best_score > 0 and run.score > best_score else Color.WHITE
	var leading := true
	for i in 7:
		leading = leading and digits[i] == "0" and i < 6
		DeckKit.wheel(self, Rect2(RIGHT + 25 + i * 37.33, 199, 34, 46), digits[i], Color("8d97a2") if leading else lit)


## One light for each row of the map, ending in the mega boss.
func _draw_route(run: RunState) -> void:
	DeckKit.plate(self, Rect2(RIGHT, 272, WIDE, 62))
	var here := run.node.row if run.node != null else -1
	for i in StarMap.ROWS:
		var at := Vector2(RIGHT + 30 + i * 23.3, 303)
		if i < run.path.size():
			var tint: Color = SectorData.NODES[run.path[i].type].color
			draw_circle(at, 12.0 if i == here else 8.0, Color.WHITE if i == here else DeckKit.WELL, true, -1.0, true)
			draw_circle(at, 8.0 if i == here else 6.0, tint, true, -1.0, true)
		else:
			draw_circle(at, 8.0, Color("59626d"), true, -1.0, true)
			draw_circle(at, 6.0, Color("14181c"), true, -1.0, true)
	var end := Vector2(RIGHT + 270, 303)
	if run.is_mega():
		UiKit.soft_glow(self, end, 30.0 + 3.0 * sin(_time * 5.0), UiKit.DANGER)
	Art.unit(self, "map/mega", Art.ngon(4), Color(UiKit.DANGER, 1.0 if run.is_mega() else 0.85), 15.5, end)


## Rack of ten slots, as many upgrades as a run can earn.
func _draw_upgrades(run: RunState) -> void:
	DeckKit.plate(self, Rect2(RIGHT, 346, WIDE, 360))
	DeckKit.text(self, "UPGRADES", Vector2(RIGHT + 22, 371), 14, DeckKit.LABEL)
	if run.upgrades.is_empty():
		DeckKit.text(self, "Beat a boss to earn one", Vector2(RIGHT + 110, 371), 13, DeckKit.FAINT, 500, 178, HORIZONTAL_ALIGNMENT_RIGHT)
	var owned: Array = run.upgrades.keys()
	for i in 10:
		var box := Rect2(RIGHT + 16 + (i % 2) * 142, 383 + (i / 2) * 62, 134, 54)
		if i >= owned.size():
			DeckKit.well(self, box, Color("14181c"))
			continue
		DeckKit.well(self, box)
		_draw_upgrade(UpgradeData.find(owned[i]), run.upgrades[owned[i]], box)


func _draw_upgrade(upgrade: Dictionary, count: int, box: Rect2) -> void:
	var icon := box.position + Vector2(25, 27)
	var tex := Art.texture("upgrades/" + String(upgrade.id))
	if tex != null:
		var size := Vector2(tex.get_size()) * (42.0 / maxf(tex.get_width(), tex.get_height()))
		draw_texture_rect(tex, Rect2(icon - size * 0.5, size), false)
	else:
		UiKit.badge(self, upgrade, icon, 21.0)
	# Names go on two lines when they do not fit on one.
	var lines: PackedStringArray = [upgrade.name]
	if DeckKit.measure(upgrade.name, 13) > 80.0:
		lines = String(upgrade.name).split(" ", true, 1)
	var x := box.position.x + 52
	var y := box.position.y + 27 - (lines.size() * 14 + 10) / 2.0
	for line in lines:
		DeckKit.text(self, line, Vector2(x, y + 11), 13, Color("eef2f6"), 600, 80)
		y += 14
	for i in int(upgrade.max):
		draw_rect(Rect2(x + i * 14, y + 5, 11, 5), UpgradeData.RARITY_COLORS[upgrade.rarity] if i < count else Color("2b333b"))


func _draw_boss(boss: Boss) -> void:
	DeckKit.plate(self, Rect2(356, 8, 568, 56))
	DeckKit.text(self, boss.title, Vector2(380, 28), 16, Color.WHITE, 700, 520, HORIZONTAL_ALIGNMENT_CENTER)
	var slot := Rect2(380, 37, 520, 17)
	DeckKit.gauge(self, slot, boss.hp / boss.max_hp, Color("6fc8ff") if boss.shielded() else boss.color, 40, _boss_trail)
	# Marks where its attacks change.
	for i in range(1, boss.phase_count()):
		var x := slot.position.x + slot.size.x * i / boss.phase_count()
		draw_rect(Rect2(x - 2.5, 34, 5, 23), Color("14171a"))
		draw_rect(Rect2(x - 1.5, 35, 3, 21), Color("d5dae0"))


## See-through strip between two steel rails that opens like a shutter. Boss
## warnings get hazard stripes.
func _draw_banner() -> void:
	var shown := World.BANNER_TIME - world.banner_time
	var alpha := minf(1.0, minf(shown * 5.0, world.banner_time * 2.0))
	var slide := pow(1.0 - minf(1.0, shown * 3.0), 3.0) * 160.0
	var lines := world.banner.split("\n")
	var alarm := lines[0] == "WARNING"
	var height := 66.0 + (lines.size() - 1) * 34.0
	var middle := 258.0 + height * 0.5
	var open := height * 0.5 * alpha
	draw_rect(Rect2(340, middle - open, 600, open * 2.0), Color(0.03, 0.04, 0.05, 0.74 * alpha))
	for y: float in [middle - open - 12.0, middle + open]:
		draw_rect(Rect2(340, y, 600, 12), Color(Color("14171a"), alpha))
		draw_rect(Rect2(340, y + 1, 600, 10), Color(DeckKit.GOLD if alarm else Color("4a525c"), alpha))
		if alarm:
			for i in 26:
				var x := 340.0 + i * 24.0 - 6.0
				var stripe := PackedVector2Array([Vector2(x + 6, y + 1), Vector2(x + 18, y + 1), Vector2(x + 12, y + 11), Vector2(x, y + 11)])
				for j in 4:
					stripe[j].x = clampf(stripe[j].x, 340.0, 940.0)
				if stripe[1].x - stripe[0].x > 1.0 and stripe[2].x - stripe[3].x > 1.0:
					draw_colored_polygon(stripe, Color(Color("14171a"), alpha))
		else:
			draw_rect(Rect2(340, y + 1, 600, 1), Color(Color("8b95a0"), alpha))
	for i in lines.size():
		var offset := slide if i % 2 == 0 else -slide
		var tint := (UiKit.DANGER.lightened(0.15) if alarm else Color.WHITE) if i == 0 else DeckKit.AMBER
		DeckKit.text(self, lines[i], Vector2(340 + offset, 303 + i * 33), 38 if i == 0 else 21, Color(tint, alpha),
			700 if i == 0 else 600, 600, HORIZONTAL_ALIGNMENT_CENTER)


## Red edges when you lose hull, and a slow pulse while it is low.
func _draw_warning(run: RunState) -> void:
	var power := _hurt * 0.38
	if world.running and run.hull < float(run.stats.hull) * 0.3:
		power = maxf(power, 0.22 + 0.14 * sin(_time * 5.0))
	if power <= 0.01:
		return
	var red := Color(1.0, 0.15, 0.15, power)
	var none := Color(1.0, 0.15, 0.15, 0.0)
	var a := FIELD.position
	var b := FIELD.end
	var d := 90.0
	draw_polygon(PackedVector2Array([a, Vector2(b.x, a.y), Vector2(b.x, a.y + d), Vector2(a.x, a.y + d)]), PackedColorArray([red, red, none, none]))
	draw_polygon(PackedVector2Array([Vector2(a.x, b.y), b, Vector2(b.x, b.y - d), Vector2(a.x, b.y - d)]), PackedColorArray([red, red, none, none]))
	draw_polygon(PackedVector2Array([a, Vector2(a.x, b.y), Vector2(a.x + d, b.y), Vector2(a.x + d, a.y)]), PackedColorArray([red, red, none, none]))
	draw_polygon(PackedVector2Array([Vector2(b.x, a.y), b, Vector2(b.x - d, b.y), Vector2(b.x - d, a.y)]), PackedColorArray([red, red, none, none]))
