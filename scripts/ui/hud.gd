class_name Hud
extends Control
## Side panels around the playfield, the boss bar and the stage banner.

const LEFT := Rect2(0, 0, 340, 720)
const RIGHT := Rect2(940, 0, 340, 720)
const TEXT := Color("cfe6f5")
const DIM := Color("7891a3")

var world: World
var best_score := 0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	for panel: Rect2 in [LEFT, RIGHT]:
		draw_rect(panel, Color("0a0f1a"))
	draw_line(Vector2(340, 0), Vector2(340, 720), Color("26415a"), 2.0)
	draw_line(Vector2(940, 0), Vector2(940, 720), Color("26415a"), 2.0)
	if world.run == null:
		return
	_draw_ship_panel(world.run)
	_draw_run_panel(world.run)
	if world.boss != null and not world.boss.dead:
		_label(world.boss.title, Vector2(360, 26), 14, world.boss.color, 560, HORIZONTAL_ALIGNMENT_CENTER)
		_bar(Rect2(370, 34, 540, 8), world.boss.hp / world.boss.max_hp, world.boss.color)
	if world.banner_time > 0.0:
		var alpha := minf(1.0, world.banner_time)
		var lines := world.banner.split("\n")
		for i in lines.size():
			_label(lines[i], Vector2(340, 300 + i * 40), 34 if i == 0 else 22,
				Color(1, 1, 1, alpha), 600, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_ship_panel(run: RunState) -> void:
	var color: Color = run.ship.color
	_label(run.ship.name, Vector2(28, 52), 28, color)
	_label(run.ship.role, Vector2(28, 76), 15, DIM)
	_meter("HULL", 122, run.hull, run.stats.hull, Color("6dffb0") if run.hull > run.stats.hull * 0.3 else Color("ff5d5d"))
	_meter("SHIELD", 178, world.player.shield, run.stats.shield, Color("6fc8ff"))
	var ready := world.player.special_timer <= 0.0
	_label(String(run.ship.special_name).to_upper(), Vector2(28, 234), 14, DIM)
	_label("READY" if ready else "%.1fs" % world.player.special_timer, Vector2(28, 234), 14,
		Color("ffe45c") if ready else TEXT, 284, HORIZONTAL_ALIGNMENT_RIGHT)
	_bar(Rect2(28, 242, 284, 12), world.player.special_ratio(), Color("ffe45c") if ready else Color("8a7a3a"))
	var help := [["Move", "WASD / arrows"], ["Fire", "Space / Z"], ["Special", "E / X"],
		["Focus (slow)", "Shift"], ["Pause", "Esc / P"]]
	for i in help.size():
		_label(help[i][0], Vector2(28, 580 + i * 24), 14, DIM)
		_label(help[i][1], Vector2(28, 580 + i * 24), 14, TEXT, 284, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_run_panel(run: RunState) -> void:
	var x := 968.0
	var sector := mini(run.sector, SectorData.ALL.size() - 1)
	_label("SECTOR %d OF %d" % [sector + 1, SectorData.ALL.size()], Vector2(x, 44), 14, DIM)
	_label(SectorData.ALL[sector].name, Vector2(x, 72), 24, TEXT)
	for i in SectorData.STAGES_PER_SECTOR + 1:
		var is_boss := i == SectorData.STAGES_PER_SECTOR
		var box := Rect2(x + i * 58, 88, 50, 8)
		var tint := Color("ff5d73") if is_boss else Color("4fd8ff")
		draw_rect(box, tint if i <= run.stage else Color(tint, 0.2))
	_label("SCORE", Vector2(x, 134), 14, DIM)
	_label(str(run.score), Vector2(x, 164), 28, TEXT)
	_label("Best %d" % maxi(best_score, run.score), Vector2(x, 186), 14, DIM)
	_label("UPGRADES", Vector2(x, 232), 14, DIM)
	var y := 258.0
	for id: String in run.upgrades:
		var upgrade := UpgradeData.find(id)
		_label(upgrade.name, Vector2(x, y), 15, UpgradeData.RARITY_COLORS[upgrade.rarity])
		if run.upgrades[id] > 1:
			_label("x%d" % run.upgrades[id], Vector2(x, y), 15, TEXT, 284, HORIZONTAL_ALIGNMENT_RIGHT)
		y += 23.0
	if run.upgrades.is_empty():
		_label("None yet", Vector2(x, y), 15, DIM)


func _meter(title: String, y: float, value: float, maximum: float, color: Color) -> void:
	_label(title, Vector2(28, y), 14, DIM)
	_label("%d / %d" % [ceili(value), roundi(maximum)], Vector2(28, y), 14, TEXT, 284, HORIZONTAL_ALIGNMENT_RIGHT)
	_bar(Rect2(28, y + 8, 284, 14), value / maxf(1.0, maximum), color)


func _bar(rect: Rect2, ratio: float, color: Color) -> void:
	draw_rect(rect, Color(1, 1, 1, 0.1))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(ratio, 0, 1), rect.size.y)), color)


func _label(text: String, at: Vector2, size_px: int, color: Color, width := -1.0,
		align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(ThemeDB.fallback_font, at, text, align, width, size_px, color)
