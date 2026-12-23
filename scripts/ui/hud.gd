class_name Hud
extends Control
## Side panels around the playfield, the boss bar, warnings and stage banner.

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
	_draw_vitals(world.run)
	_draw_special(world.run)
	_draw_controls()
	_draw_sector(world.run)
	_draw_score(world.run)
	_draw_upgrades(world.run)
	if world.boss != null and not world.boss.dead:
		_draw_boss(world.boss)
	if world.banner_time > 0.0:
		_draw_banner()


func _draw_frame() -> void:
	for side: Rect2 in [Rect2(0, 0, 340, 720), Rect2(940, 0, 340, 720)]:
		draw_polygon(PackedVector2Array([side.position, Vector2(side.end.x, 0), side.end, Vector2(side.position.x, 720)]),
			PackedColorArray([Color("0d1626"), Color("0d1626"), Color("05080f"), Color("05080f")]))
		for i in 18:
			var y := i * 42.0
			draw_line(Vector2(side.position.x, y), Vector2(side.end.x, y), Color(0.4, 0.7, 1.0, 0.025), 1.0)
	for x: float in [FIELD.position.x, FIELD.end.x]:
		draw_line(Vector2(x, 0), Vector2(x, 720), Color(UiKit.ACCENT, 0.1), 9.0)
		draw_line(Vector2(x, 0), Vector2(x, 720), Color(UiKit.ACCENT, 0.55), 2.0)


func _draw_ship(run: RunState) -> void:
	var color: Color = run.ship.color
	UiKit.panel(self, Rect2(LEFT, 16, WIDE, 112), color)
	UiKit.soft_glow(self, Vector2(72, 72), 50, color)
	Art.unit(self, "ships/" + String(run.ship.id), run.ship.shape, color, 34.0, Vector2(72, 72))
	UiKit.text(self, run.ship.name, Vector2(126, 68), 20, Color.WHITE, 192)
	UiKit.text(self, String(run.ship.role).to_upper(), Vector2(126, 92), 12, color, 190, HORIZONTAL_ALIGNMENT_LEFT, true)


func _draw_vitals(run: RunState) -> void:
	UiKit.panel(self, Rect2(LEFT, 142, WIDE, 134), UiKit.LINE)
	var ratio: float = run.hull / float(run.stats.hull)
	var color := Color("6dffb0")
	if ratio < 0.3:
		color = UiKit.DANGER.lerp(Color.WHITE, 0.25 + 0.25 * sin(_time * 9.0))
	elif ratio < 0.6:
		color = Color("ffc45c")
	_meter("HULL", 168, run.hull, run.stats.hull, color, _hull_trail)
	_meter("SHIELD", 230, world.player.shield, run.stats.shield, Color("6fc8ff"), _shield_trail)


func _meter(title: String, y: float, value: float, maximum: float, color: Color, trail: float) -> void:
	UiKit.text(self, title, Vector2(LEFT + 16, y), 13, UiKit.DIM, -1, HORIZONTAL_ALIGNMENT_LEFT, true)
	UiKit.text(self, "%d / %d" % [ceili(value), roundi(maximum)], Vector2(LEFT + 16, y), 14, UiKit.TEXT, WIDE - 32,
		HORIZONTAL_ALIGNMENT_RIGHT)
	UiKit.bar(self, Rect2(LEFT + 16, y + 9, WIDE - 36, 18), value / maxf(1.0, maximum), color, 20, trail)


func _draw_special(run: RunState) -> void:
	var ready := world.player.special_timer <= 0.0
	var pulse := 0.5 + 0.35 * sin(_time * 5.0) if ready else 0.0
	UiKit.panel(self, Rect2(LEFT, 290, WIDE, 86), UiKit.GOLD if ready else UiKit.LINE, UiKit.PANEL, pulse)
	UiKit.text(self, String(run.ship.special_name).to_upper(), Vector2(LEFT + 16, 319), 14,
		UiKit.GOLD if ready else UiKit.DIM, -1, HORIZONTAL_ALIGNMENT_LEFT, true)
	if ready:
		var left := UiKit.keycap(self, "E", LEFT + WIDE - 16, 314, true)
		UiKit.text(self, "READY", Vector2(left - 110, 319), 13, UiKit.GOLD, 100, HORIZONTAL_ALIGNMENT_RIGHT, true)
	else:
		UiKit.text(self, "%.1fs" % world.player.special_timer, Vector2(LEFT + 16, 319), 15, UiKit.TEXT, WIDE - 32,
			HORIZONTAL_ALIGNMENT_RIGHT)
	UiKit.bar(self, Rect2(LEFT + 16, 338, WIDE - 36, 14), world.player.special_ratio(),
		UiKit.GOLD if ready else Color("a08c3c"), 20)


func _draw_controls() -> void:
	UiKit.panel(self, Rect2(LEFT, 532, WIDE, 172), UiKit.LINE)
	var help := [["Move", ["W A S D"]], ["Fire", ["Z", "Space"]], ["Special", ["X", "E"]], ["Focus", ["Shift"]], ["Pause", ["Esc"]]]
	for i in help.size():
		var y := 560.0 + i * 29.0
		UiKit.text(self, help[i][0], Vector2(LEFT + 16, y + 5), 14, UiKit.DIM)
		var right := LEFT + WIDE - 16
		for key: String in help[i][1]:
			right = UiKit.keycap(self, key, right, y) - 6


func _draw_sector(run: RunState) -> void:
	var sector := mini(run.sector, SectorData.ALL.size() - 1)
	UiKit.panel(self, Rect2(RIGHT, 16, WIDE, 140), UiKit.LINE)
	UiKit.text(self, "SECTOR %d / %d" % [sector + 1, SectorData.ALL.size()], Vector2(RIGHT + 16, 43), 13, UiKit.ACCENT, -1,
		HORIZONTAL_ALIGNMENT_LEFT, true)
	UiKit.text(self, SectorData.ALL[sector].name, Vector2(RIGHT + 16, 72), 22, Color.WHITE)
	# One pip for each row of the map, ending in the mega boss.
	var from := Vector2(RIGHT + 24, 116)
	var step := (WIDE - 58) / StarMap.ROWS
	var here := run.node.row if run.node != null else -1
	draw_line(from, from + Vector2(step * StarMap.ROWS, 0), UiKit.LINE, 3.0)
	draw_line(from, from + Vector2(step * maxi(here, 0), 0), UiKit.ACCENT, 3.0)
	for i in StarMap.ROWS + 1:
		var last := i == StarMap.ROWS
		var at := from + Vector2(step * i, 0)
		var tint: Color = UiKit.DANGER if last else UiKit.ACCENT
		if i < run.path.size():
			tint = SectorData.NODES[run.path[i].type].color
		if i == here:
			draw_circle(at, 13.0 + sin(_time * 4.0) * 2.0, Color(tint, 0.25))
		var shape := PackedVector2Array()
		for p in Art.ngon(4 if last else 6):
			shape.append(at + p * (12.0 if last else 7.0))
		draw_colored_polygon(shape, tint if i <= here else Color("16233a"))
		shape.append(shape[0])
		draw_polyline(shape, tint if i <= here else Color(tint, 0.45), 1.5, true)
	UiKit.text(self, "MEGA BOSS", Vector2(RIGHT + 16, 146), 11, UiKit.DIM, WIDE - 32, HORIZONTAL_ALIGNMENT_RIGHT, true)


func _draw_score(run: RunState) -> void:
	UiKit.panel(self, Rect2(RIGHT, 170, WIDE, 92), UiKit.LINE)
	UiKit.text(self, "SCORE", Vector2(RIGHT + 16, 196), 13, UiKit.DIM, -1, HORIZONTAL_ALIGNMENT_LEFT, true)
	UiKit.text(self, "BEST %d" % maxi(best_score, run.score), Vector2(RIGHT + 16, 196), 13, UiKit.DIM, WIDE - 32,
		HORIZONTAL_ALIGNMENT_RIGHT)
	UiKit.text(self, "%07d" % roundi(_score), Vector2(RIGHT + 16, 242), 36,
		UiKit.GOLD if best_score > 0 and run.score > best_score else Color.WHITE, -1, HORIZONTAL_ALIGNMENT_LEFT, true)


func _draw_upgrades(run: RunState) -> void:
	UiKit.panel(self, Rect2(RIGHT, 276, WIDE, 428), UiKit.LINE)
	UiKit.text(self, "UPGRADES", Vector2(RIGHT + 16, 302), 13, UiKit.DIM, -1, HORIZONTAL_ALIGNMENT_LEFT, true)
	if run.upgrades.is_empty():
		UiKit.text(self, "Clear a stage to earn your first.", Vector2(RIGHT + 16, 332), 14, UiKit.DIM)
		return
	var row := minf(46.0, 382.0 / run.upgrades.size())
	var y := 314.0 + row * 0.5
	for id: String in run.upgrades:
		var upgrade := UpgradeData.find(id)
		var count: int = run.upgrades[id]
		UiKit.badge(self, upgrade, Vector2(RIGHT + 32, y), row * 0.45)
		UiKit.text(self, upgrade.name, Vector2(RIGHT + 62, y + 5), 14, UiKit.TEXT, 172)
		for i in int(upgrade.max):
			var pip := Rect2(RIGHT + WIDE - 18 - (int(upgrade.max) - i) * 10, y - 5, 7, 10)
			draw_rect(pip, UpgradeData.RARITY_COLORS[upgrade.rarity] if i < count else Color(1, 1, 1, 0.1))
		y += row


func _draw_boss(boss: Boss) -> void:
	var box := Rect2(362, 12, 556, 48)
	UiKit.panel(self, box, boss.color, Color(0.03, 0.05, 0.09, 0.82), 0.3, 10.0)
	UiKit.text(self, boss.title, Vector2(362, 31), 14, Color.WHITE, 556, HORIZONTAL_ALIGNMENT_CENTER, true)
	UiKit.bar(self, Rect2(378, 39, 520, 11), boss.hp / boss.max_hp, Color("6fc8ff") if boss.shielded() else boss.color, 40, _boss_trail)
	# Marks where its attacks change.
	for i in range(1, boss.phase_count()):
		var x := 378.0 + 520.0 * i / boss.phase_count()
		draw_line(Vector2(x, 35), Vector2(x, 54), Color.WHITE, 2.0)


func _draw_banner() -> void:
	var shown := World.BANNER_TIME - world.banner_time
	var alpha := minf(1.0, minf(shown * 5.0, world.banner_time * 2.0))
	var slide := pow(1.0 - minf(1.0, shown * 3.0), 3.0) * 160.0
	var lines := world.banner.split("\n")
	var tint := UiKit.DANGER if lines[0] == "WARNING" else UiKit.ACCENT
	var height := 62.0 + (lines.size() - 1) * 34.0
	draw_rect(Rect2(341, 258, 598, height), Color(0.02, 0.04, 0.08, 0.72 * alpha))
	for y: float in [258.0, 258.0 + height]:
		draw_line(Vector2(341, y), Vector2(939, y), Color(tint, 0.9 * alpha), 2.0)
	for i in lines.size():
		var offset := slide if i % 2 == 0 else -slide
		UiKit.text(self, lines[i], Vector2(340 + offset, 302 + i * 32), 34 if i == 0 else 20,
			Color(tint.lightened(0.5) if i == 0 else UiKit.TEXT, alpha), 600, HORIZONTAL_ALIGNMENT_CENTER, i == 0)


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
