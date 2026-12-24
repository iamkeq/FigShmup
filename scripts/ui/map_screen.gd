class_name MapScreen
extends Control
## The run's map. Climbs from the first row to the mega boss. Open nodes can be
## picked with the mouse, keyboard or gamepad, and every node shows its details
## when pointed at. The left side stays free so the HUD shows your ship.

signal picked(node: StarMap.MapNode)

const AREA := Rect2(340, 0, 940, 720)
const CHART := Rect2(348, 10, 584, 700)
const LEFT := 400.0
const COLUMN := 112.0
const BOTTOM := 648.0
const ROW := 54.0
const LOCK_TIME := 0.45
const PROMPT := Rect2(974, 419, 272, 30)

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
	var go := Spot.new()
	go.position = PROMPT.position
	go.size = PROMPT.size
	go.focus_mode = Control.FOCUS_NONE
	go.pressed.connect(_launch_shown)
	add_child(go)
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


## The launch button under the details flies to the node they describe.
func _launch_shown() -> void:
	for spot in _spots:
		if spot.node == _shown:
			_pick(spot)


func _at(node: StarMap.MapNode) -> Vector2:
	if node.type == "mega":
		return Vector2(LEFT + COLUMN * 2.0 + 16.0, 62.0)
	return Vector2(LEFT + 16.0 + node.column * COLUMN, BOTTOM - node.row * ROW) + node.offset


func _size(node: StarMap.MapNode) -> float:
	return 42.0 if node.type == "mega" else 21.0


func _draw() -> void:
	draw_rect(AREA, DeckKit.BACK)
	DeckKit.rail(self, 940.0)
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


## Chart with a picture of each sector, so you can see where the run is heading.
func _draw_sectors() -> void:
	DeckKit.well(self, CHART)
	for i in SectorData.ALL.size():
		var height := ROW * SectorData.ROWS_PER_SECTOR
		var y := BOTTOM - (i * SectorData.ROWS_PER_SECTOR + 1.5) * ROW
		var band := Rect2(CHART.position.x + 26, y + 1, CHART.size.x - 28, height - 2)
		DeckKit.scene(self, band, i, 0.3)
		draw_rect(band, Color(Color(SectorData.ALL[i].color), 0.14))
		var tab := Rect2(CHART.position.x + 2, y + 1, 22, height - 2)
		draw_rect(tab, Color("2d333a"))
		draw_rect(Rect2(tab.position, Vector2(tab.size.x, 1)), Color("59626d"))
		draw_set_transform(Vector2(tab.position.x + 15, y + height - 4.0), -PI / 2.0)
		DeckKit.text(self, SectorData.ALL[i].name, Vector2.ZERO, 12, DeckKit.LABEL, 600, height - 8.0,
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
		draw_line(from, to, Color(DeckKit.AMBER, 0.25), 5.0, true)
		var length := from.distance_to(to)
		var at := fmod(_time * 22.0, 11.0)
		while at < length:
			draw_line(from + way * at, from + way * minf(at + 6.0, length), Color.WHITE, 2.0, true)
			at += 11.0
	else:
		draw_dashed_line(from, to, Color(DeckKit.FAINT, 0.5), 2.0, 6.0, true, true)


func _draw_node(node: StarMap.MapNode) -> void:
	var at := _at(node)
	var half := _size(node)
	var info: Dictionary = SectorData.NODES[node.type]
	var tint: Color = info.color
	var open := node in _open
	var visited := node in run.path
	var behind := not visited and not open and run.node != null and node.row <= run.node.row
	if open:
		half += sin(_time * 4.5) * 1.5
		UiKit.soft_glow(self, at, half * 2.3, tint)
	elif node.type == "mega":
		UiKit.soft_glow(self, at, half * 1.9, tint)
	if node == _shown:
		half += 3.0
		draw_arc(at, half + 6.0, 0, TAU, 40, Color.WHITE, 2.0, true)
	# Lit ring for nodes you can pick, gold for visited ones, dull for the rest.
	var ring := UiKit.GOLD if visited else tint
	DeckKit.round_well(self, at, half + 1.0, ring if open or visited else ring.darkened(0.35), 3.0 if open or visited else 2.0)
	Art.unit(self, "map/" + node.type, Art.ngon(4), Color(tint, 0.45 if visited else 1.0), half * 0.64, at)
	if behind:
		draw_circle(at, half + 2.0, Color(DeckKit.WELL, 0.72), true, -1.0, true)
	if visited:
		draw_polyline(PackedVector2Array([at + Vector2(-8, 0), at + Vector2(-2, 7), at + Vector2(9, -7)]), UiKit.GOLD, 3.5, true)


func _draw_details() -> void:
	var node := _shown
	var info: Dictionary = SectorData.NODES[node.type]
	var tint: Color = info.color
	var boss := node.boss
	var x := 956.0
	DeckKit.plate(self, Rect2(x, 14, 308, 450))
	var sector: Dictionary = SectorData.ALL[mini(node.row / SectorData.ROWS_PER_SECTOR, 4)]
	DeckKit.text(self, sector.name, Vector2(x + 24, 44), 14, DeckKit.AMBER, 600, 260)
	DeckKit.text(self, info.name, Vector2(x + 24, 71), 24, Color.WHITE, 700, 260)
	UiKit.paragraph(self, info.desc, Vector2(x + 24, 94), 15, DeckKit.LABEL, 262, 3)
	var screen := Rect2(x + 18, 146, 272, 194)
	DeckKit.well(self, screen)
	DeckKit.text(self, "GUARDED BY", Vector2(x + 30, 168), 13, DeckKit.FAINT)
	DeckKit.crosshair(self, Vector2(x + 154, 242), 72.0)
	UiKit.soft_glow(self, Vector2(x + 154, 242), 88, boss.color)
	Art.unit(self, "bosses/" + String(boss.id), boss.shape, boss.color, 54.0, Vector2(x + 154, 242))
	DeckKit.text(self, boss.name, Vector2(x + 26, 329), 18, Color.WHITE, 700, 256, HORIZONTAL_ALIGNMENT_CENTER)
	DeckKit.text(self, "REWARD", Vector2(x + 24, 363), 14, DeckKit.GOLD)
	UiKit.paragraph(self, info.reward, Vector2(x + 24, 382), 15, Color("e8dfae"), 262, 2)
	if node in _open:
		DeckKit.button(self, PROMPT, 0.75 + 0.25 * sin(_time * 4.0))
		DeckKit.text(self, "Enter or click to launch", Vector2(x + 18, 438), 14, Color("2a1d00"), 700, 272,
			HORIZONTAL_ALIGNMENT_CENTER)


func _draw_legend() -> void:
	DeckKit.plate(self, Rect2(956, 476, 308, 230))
	DeckKit.text(self, "MAP", Vector2(980, 502), 14, DeckKit.LABEL)
	var y := 527.0
	for type: String in SectorData.NODES:
		var info: Dictionary = SectorData.NODES[type]
		DeckKit.round_well(self, Vector2(993, y), 15.0, info.color, 1.5)
		Art.unit(self, "map/" + type, Art.ngon(4), info.color, 9.5, Vector2(993, y))
		DeckKit.text(self, info.name, Vector2(1020, y + 5), 15, Color("eef2f6"))
		y += 32.0
	DeckKit.text(self, "Every node ends in a boss.", Vector2(980, 689), 13, DeckKit.FAINT, 500)
