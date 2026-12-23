class_name MapScreen
extends Control
## The run's map. Climbs from the first row to the mega boss. Open nodes can be
## picked with the mouse, keyboard or gamepad, and every node shows its details
## when pointed at. The left side stays free so the HUD shows your ship.

signal picked(node: StarMap.MapNode)

const AREA := Rect2(340, 0, 940, 720)
const LEFT := 400.0
const COLUMN := 112.0
const BOTTOM := 648.0
const ROW := 54.0
const LOCK_TIME := 0.45

var run: RunState

var _open: Array[StarMap.MapNode] = []
var _spots: Array[Spot] = []
var _shown: StarMap.MapNode
var _time := 0.0


class Spot:
	extends Button
	var node: StarMap.MapNode

	func _init() -> void:
		for state: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())


func _init(state: RunState) -> void:
	run = state
	_open = run.choices()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for row: Array in run.map.rows:
		for node: StarMap.MapNode in row:
			var spot := Spot.new()
			spot.node = node
			var half := _size(node) + 4.0
			spot.position = _at(node) - Vector2.ONE * half
			spot.size = Vector2.ONE * half * 2.0
			spot.focus_mode = Control.FOCUS_NONE
			spot.mouse_entered.connect(_point_at.bind(spot))
			spot.pressed.connect(_pick.bind(spot))
			add_child(spot)
			if node in _open:
				_spots.append(spot)
				spot.focus_entered.connect(func() -> void: _shown = node)
	_spots.sort_custom(func(a: Spot, b: Spot) -> bool: return a.position.x < b.position.x)
	_shown = _spots[0].node


func _ready() -> void:
	await get_tree().create_timer(LOCK_TIME, true).timeout
	for i in _spots.size():
		_spots[i].focus_mode = Control.FOCUS_ALL
	# Left and right step through the open nodes and wrap around.
	for i in _spots.size():
		var before := _spots[i].get_path_to(_spots[i - 1])
		var after := _spots[i].get_path_to(_spots[(i + 1) % _spots.size()])
		_spots[i].focus_neighbor_left = before
		_spots[i].focus_neighbor_top = before
		_spots[i].focus_neighbor_right = after
		_spots[i].focus_neighbor_bottom = after
	_spots[_spots.size() / 2].grab_focus()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _point_at(spot: Spot) -> void:
	_shown = spot.node
	if spot.focus_mode == Control.FOCUS_ALL:
		spot.grab_focus()


func _pick(spot: Spot) -> void:
	if spot.focus_mode != Control.FOCUS_ALL:
		return
	Sfx.play("select")
	picked.emit(spot.node)


func _at(node: StarMap.MapNode) -> Vector2:
	if node.type == "mega":
		return Vector2(LEFT + COLUMN * 2.0 + 16.0, 62.0)
	return Vector2(LEFT + 16.0 + node.column * COLUMN, BOTTOM - node.row * ROW) + node.offset


func _size(node: StarMap.MapNode) -> float:
	return 42.0 if node.type == "mega" else 21.0


func _draw() -> void:
	draw_polygon(PackedVector2Array([AREA.position, Vector2(AREA.end.x, 0), AREA.end, Vector2(AREA.position.x, AREA.end.y)]),
		PackedColorArray([Color("0b1420"), Color("0b1420"), Color("05080f"), Color("05080f")]))
	_draw_sectors()
	for row: Array in run.map.rows:
		for node: StarMap.MapNode in row:
			for target in node.next:
				_draw_link(node, target)
	for row: Array in run.map.rows:
		for node: StarMap.MapNode in row:
			_draw_node(node)
	_draw_details()
	_draw_legend()


## Tinted bands with the sector names, so you can see where the run is heading.
func _draw_sectors() -> void:
	for i in SectorData.ALL.size():
		var y := BOTTOM - (i * SectorData.ROWS_PER_SECTOR + 1.5) * ROW
		var height := ROW * SectorData.ROWS_PER_SECTOR
		var tint: Color = SectorData.ALL[i].color
		draw_rect(Rect2(342, y, 596, height), Color(tint, 0.3 if i % 2 == 0 else 0.2))
		draw_line(Vector2(342, y), Vector2(938, y), Color(tint.lightened(0.3), 0.35), 1.0)
		draw_set_transform(Vector2(362, y + height - 2.0), -PI / 2.0)
		UiKit.text(self, SectorData.ALL[i].name, Vector2.ZERO, 10, Color(tint.lightened(0.6), 0.8), height - 4.0,
			HORIZONTAL_ALIGNMENT_CENTER)
		draw_set_transform(Vector2.ZERO)


func _draw_link(a: StarMap.MapNode, b: StarMap.MapNode) -> void:
	var from := _at(a)
	var to := _at(b)
	var way := (to - from).normalized()
	from += way * (_size(a) + 3.0)
	to -= way * (_size(b) + 3.0)
	var step := run.path.find(a)
	if step >= 0 and step + 1 < run.path.size() and run.path[step + 1] == b:
		draw_line(from, to, UiKit.GOLD, 3.0, true)
	elif a == run.node:
		# Dashes that run toward the nodes you can pick.
		draw_line(from, to, Color(UiKit.ACCENT, 0.25), 5.0, true)
		var length := from.distance_to(to)
		var at := fmod(_time * 22.0, 11.0)
		while at < length:
			draw_line(from + way * at, from + way * minf(at + 6.0, length), Color.WHITE, 2.0, true)
			at += 11.0
	else:
		draw_dashed_line(from, to, Color(0.55, 0.72, 0.85, 0.32), 1.5, 6.0, true, true)


func _draw_node(node: StarMap.MapNode) -> void:
	var at := _at(node)
	var half := _size(node)
	var info: Dictionary = SectorData.NODES[node.type]
	var tint: Color = info.color
	var open := node in _open
	var visited := node in run.path
	var behind := not visited and not open and run.node != null and node.row <= run.node.row
	var fade := 0.28 if behind else 1.0
	if open:
		half += sin(_time * 4.5) * 1.5
		UiKit.soft_glow(self, at, half * 2.3, tint)
	elif node.type == "mega":
		UiKit.soft_glow(self, at, half * 1.9, tint)
	if node == _shown:
		half += 3.0
		draw_arc(at, half + 6.0, 0, TAU, 40, Color.WHITE, 2.0, true)
	var points := PackedVector2Array()
	for p in Art.ngon(8 if node.type in ["elite", "mega"] else 6):
		points.append(at + p * half)
	draw_colored_polygon(points, Color(Color("0a1120").lerp(tint, 0.42 if open else 0.16), 1.0))
	points.append(points[0])
	draw_polyline(points, Color(UiKit.GOLD if visited else tint, fade), 3.0 if open or visited else 1.5, true)
	var art := "map/" + node.type
	Art.unit(self, art if Art.texture(art) != null else String(info.art), EnemyData.ALL.asteroid.shape if node.type == "asteroids" else Art.ngon(4),
		Color(tint, fade * (0.45 if visited else 1.0)), half * 0.6, at)
	if visited:
		draw_polyline(PackedVector2Array([at + Vector2(-8, 0), at + Vector2(-2, 7), at + Vector2(9, -7)]), UiKit.GOLD, 3.5, true)


func _draw_details() -> void:
	var node := _shown
	var info: Dictionary = SectorData.NODES[node.type]
	var tint: Color = info.color
	var boss := node.boss
	var x := 956.0
	UiKit.panel(self, Rect2(x, 16, 308, 446), tint, UiKit.PANEL, 0.35)
	var sector: Dictionary = SectorData.ALL[mini(node.row / SectorData.ROWS_PER_SECTOR, 4)]
	UiKit.text(self, String(sector.name).to_upper(), Vector2(x + 16, 44), 12, UiKit.DIM, 276, HORIZONTAL_ALIGNMENT_LEFT, true)
	UiKit.text(self, info.name, Vector2(x + 16, 74), 24, Color.WHITE)
	var font := ThemeDB.fallback_font
	draw_multiline_string(font, Vector2(x + 16, 100), info.desc, HORIZONTAL_ALIGNMENT_LEFT, 276, 15, 3, Color("bcd2e0"))
	UiKit.text(self, "GUARDED BY", Vector2(x + 16, 172), 12, UiKit.DANGER, -1, HORIZONTAL_ALIGNMENT_LEFT, true)
	UiKit.soft_glow(self, Vector2(x + 154, 248), 92, boss.color)
	var art := "bosses/" + String(boss.id)
	if Art.strip(art).texture == null:
		art = boss.get("art", art)
	Art.unit(self, art, boss.shape, boss.color, 56.0, Vector2(x + 154, 248))
	UiKit.text(self, boss.name, Vector2(x + 16, 338), 17, Color.WHITE, 276, HORIZONTAL_ALIGNMENT_CENTER, true)
	draw_line(Vector2(x + 16, 356), Vector2(x + 292, 356), Color(tint, 0.35), 1.0)
	UiKit.text(self, "REWARD", Vector2(x + 16, 380), 12, UiKit.GOLD, -1, HORIZONTAL_ALIGNMENT_LEFT, true)
	draw_multiline_string(font, Vector2(x + 16, 402), info.reward, HORIZONTAL_ALIGNMENT_LEFT, 276, 15, 2, Color("e8dfae"))
	if node in _open:
		UiKit.text(self, "Enter or click to launch", Vector2(x + 16, 449), 13, Color.WHITE.lerp(tint, 0.5 + 0.5 * sin(_time * 4.0)), 276,
			HORIZONTAL_ALIGNMENT_CENTER)


func _draw_legend() -> void:
	UiKit.panel(self, Rect2(956, 474, 308, 230), UiKit.LINE)
	UiKit.text(self, "MAP", Vector2(972, 496), 13, UiKit.DIM, -1, HORIZONTAL_ALIGNMENT_LEFT, true)
	var y := 522.0
	for type: String in SectorData.NODES:
		var info: Dictionary = SectorData.NODES[type]
		var art := "map/" + type
		Art.unit(self, art if Art.texture(art) != null else String(info.art),
			EnemyData.ALL.asteroid.shape if type == "asteroids" else Art.ngon(4), info.color, 11.0, Vector2(988, y))
		UiKit.text(self, info.name, Vector2(1012, y + 5), 14, info.color)
		y += 32.0
	UiKit.text(self, "Every node ends in a boss.", Vector2(972, 690), 13, UiKit.DIM)
