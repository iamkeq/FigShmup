class_name StarMap
## The branching map of a run. Rows of nodes climb to the mega boss, and each
## node links to one or more nodes in the row above it.

const ROWS := 10
const COLUMNS := 5
const PATHS := 5


class MapNode:
	var row := 0
	var column := 0
	var type := "patrol"
	var boss := {}
	var next: Array[MapNode] = []
	var from: Array[MapNode] = []
	var offset := Vector2.ZERO  # Small nudge so the map looks hand-plotted.


## rows[0] is where a run starts. The last row holds only the mega boss.
var rows: Array = []


static func generate(rng: RandomNumberGenerator) -> StarMap:
	var map := StarMap.new()
	var grid: Array = []
	for row in ROWS:
		var line: Array = []
		line.resize(COLUMNS)
		grid.append(line)
	var starts: Array[int] = [0, 2, 4]
	for path in PATHS:
		var column: int = starts[path] if path < 3 else rng.randi_range(0, COLUMNS - 1)
		var here := _node_at(grid, 0, column)
		for row in range(1, ROWS):
			var target := clampi(column + rng.randi_range(-1, 1), 0, COLUMNS - 1)
			if target != column and _crosses(grid, row - 1, column, target):
				target = column
			var there := _node_at(grid, row, target)
			_link(here, there)
			here = there
			column = target
	var mega := MapNode.new()
	mega.row = ROWS
	mega.column = COLUMNS / 2
	mega.type = "mega"
	mega.boss = SectorData.MEGA_BOSS
	for line: Array in grid:
		var row_nodes: Array[MapNode] = []
		for node: MapNode in line:
			if node != null:
				node.offset = Vector2(rng.randf_range(-13, 13), rng.randf_range(-6, 6))
				row_nodes.append(node)
		map.rows.append(row_nodes)
	for node: MapNode in map.rows[ROWS - 1]:
		_link(node, mega)
	var top: Array[MapNode] = [mega]
	map.rows.append(top)
	map._assign(rng)
	return map


static func _node_at(grid: Array, row: int, column: int) -> MapNode:
	if grid[row][column] == null:
		var node := MapNode.new()
		node.row = row
		node.column = column
		grid[row][column] = node
	return grid[row][column]


static func _link(a: MapNode, b: MapNode) -> void:
	if not a.next.has(b):
		a.next.append(b)
		b.from.append(a)


## True when going from `column` to `target` would cross an existing link.
static func _crosses(grid: Array, row: int, column: int, target: int) -> bool:
	var other: MapNode = grid[row][target]
	if other == null:
		return false
	for node in other.next:
		if node.column == column:
			return true
	return false


## Picks what each node is and who guards it.
func _assign(rng: RandomNumberGenerator) -> void:
	for row in ROWS:
		for node: MapNode in rows[row]:
			node.type = _pick_type(rng, node)
			node.boss = _pick_boss(rng, node)


func _pick_type(rng: RandomNumberGenerator, node: MapNode) -> String:
	if node.row == 0:
		return "patrol"
	if node.row == ROWS - 1:
		return "supply"  # Always a chance to patch up before the mega boss.
	var weights := {"patrol": 42.0, "asteroids": 22.0, "elite": 20.0, "supply": 16.0}
	if node.row < 2:
		weights.elite = 0.0
		weights.supply = 0.0
	if node.row == ROWS - 2:
		weights.supply = 0.0
	for parent in node.from:
		if parent.type in ["elite", "supply"]:
			weights[parent.type] = 0.0
		# Forks should offer a real choice.
		for sibling in parent.next:
			if sibling != node and sibling.column < node.column:
				weights[sibling.type] *= 0.3
	return weights.keys()[rng.rand_weighted(PackedFloat32Array(weights.values()))]


## Avoids the bosses met on the two nodes before this one.
func _pick_boss(rng: RandomNumberGenerator, node: MapNode) -> Dictionary:
	var recent := {}
	for parent in node.from:
		recent[parent.boss.id] = true
		for before in parent.from:
			if not recent.has(before.boss.id):
				recent[before.boss.id] = false
	var fresh: Array[Dictionary] = []
	var older: Array[Dictionary] = []
	var pool: Array[Dictionary] = []
	for boss in SectorData.BOSSES:
		if int(boss.row) <= node.row:
			pool.append(boss)
			if not recent.has(boss.id):
				fresh.append(boss)
			elif not recent[boss.id]:
				older.append(boss)
	for list: Array[Dictionary] in [fresh, older, pool]:
		if not list.is_empty():
			# Lean toward the newest bosses, so early ones fade out.
			var from := maxi(0, list.size() - 4)
			return list[rng.randi_range(from, list.size() - 1)]
	return pool[0]
