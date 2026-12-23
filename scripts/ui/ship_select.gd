class_name ShipSelect
extends Control
## Craft grid on the left, details, paint and launch on the right. Moving to a
## craft shows it; a second press or the Launch button starts the run.

signal launched(ship_id: String)
signal back

const LOCK_TIME := 0.45
const PANEL := Rect2(772, 104, 468, 500)

var ship: Dictionary
var paint := ""

var _shown := ""  # Paint being looked at, which may still be locked.
var _by_mouse := false
var _tiles: Array[Tile] = []
var _swatches: Array[Swatch] = []
var _launch: MenuScreen.Plate
var _note := ""
var _time := 0.0


## The craft itself, on its own so a locked one can be blacked out.
class Portrait:
	extends Control
	var ship: Dictionary
	var half := 34.0

	func _draw() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		Art.unit(self, ship.art, ship.shape, ship.color, half, size / 2.0)


class Tile:
	extends MenuScreen.Plate
	var ship: Dictionary
	var open := true
	var selected := false
	var portrait := Portrait.new()

	func _init(data: Dictionary) -> void:
		ship = data
		open = Unlocks.ship_open(ship.id)
		tint = ship.color if open else Color("8b95a0")
		custom_minimum_size = Vector2(132, 240)
		size = custom_minimum_size
		portrait.position = Vector2(0, 14)
		portrait.size = Vector2(132, 106)
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait.modulate = Color.WHITE if open else Color(0.16, 0.19, 0.22)
		refresh()
		add_child(portrait)

	func refresh() -> void:
		portrait.ship = ShipData.painted(ship.id, Unlocks.chosen_paint(ship.id))
		portrait.queue_redraw()

	func _draw() -> void:
		var box := Rect2(Vector2.ZERO, size)
		DeckKit.plate(self, box, false)
		DeckKit.well(self, Rect2(10, 12, 112, 106))
		DeckKit.crosshair(self, Vector2(66, 67), 44.0)
		if open:
			UiKit.soft_glow(self, Vector2(66, 67), 50, tint)
		_draw_lit(box, 1.0 if selected else _heat)
		UiKit.paragraph(self, ship.name, Vector2(8, 142), 17, Color.WHITE if open else DeckKit.FAINT, 116, 2,
			HORIZONTAL_ALIGNMENT_CENTER, 700)
		if open:
			UiKit.paragraph(self, ship.role, Vector2(8, 194), 14, tint, 116, 2, HORIZONTAL_ALIGNMENT_CENTER)
		else:
			DeckKit.text(self, "LOCKED", Vector2(8, 187), 13, DeckKit.GOLD, 700, 116, HORIZONTAL_ALIGNMENT_CENTER)
			UiKit.paragraph(self, ship.goal, Vector2(8, 206), 14, DeckKit.LABEL, 116, 2, HORIZONTAL_ALIGNMENT_CENTER)


class Swatch:
	extends MenuScreen.Plate
	var paint: Dictionary
	var colors: Array = []
	var open := true
	var selected := false

	func _draw() -> void:
		super()
		var box := Rect2(9, 9, size.x - 18, 28)
		DeckKit.well(self, box)
		draw_rect(box.grow(-3), colors[1])
		draw_rect(box.grow(-7), colors[0])
		if not open:
			draw_rect(box.grow(-2), Color(0.04, 0.05, 0.06, 0.72))
		if selected:
			DeckKit.outline(self, box.grow(1), Color.WHITE, 2.0)
		DeckKit.text(self, paint.name if open else "Locked", Vector2(0, 56), 14,
			Color.WHITE if open else DeckKit.FAINT, 600, size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for i in ShipData.ALL.size():
		var tile := Tile.new(ShipData.ALL[i])
		tile.position = Vector2(40 + (i % 5) * 144, 104 + (i / 5) * 260)
		tile.focus_entered.connect(_show_ship.bind(tile))
		tile.pressed.connect(_press_ship.bind(tile))
		add_child(tile)
		_tiles.append(tile)
	for i in ShipData.PAINTS.size():
		var swatch := Swatch.new()
		swatch.paint = ShipData.PAINTS[i]
		swatch.position = Vector2(PANEL.position.x + 22 + i * 108, 500)
		swatch.size = Vector2(102, 66)
		swatch.focus_entered.connect(_show_paint.bind(swatch))
		swatch.mouse_entered.connect(_show_paint.bind(swatch))
		swatch.mouse_exited.connect(_show_paint.bind(null))
		swatch.focus_exited.connect(_show_paint.bind(null))
		swatch.pressed.connect(_press_paint.bind(swatch))
		add_child(swatch)
		_swatches.append(swatch)
	_launch = _button("Launch", Rect2(PANEL.position.x, 624, PANEL.size.x, 56), func() -> void: _start())
	_button("Back", Rect2(40, 632, 200, 48), func() -> void:
		Sfx.play("select")
		back.emit())


func _button(caption: String, rect: Rect2, action: Callable) -> MenuScreen.Plate:
	var button := MenuScreen.Plate.new()
	button.caption = caption
	button.position = rect.position
	button.size = rect.size
	button.pressed.connect(action)
	add_child(button)
	return button


func _ready() -> void:
	var last: String = Save.read("last_ship", "interceptor")
	var first := _tiles[0]
	for tile in _tiles:
		if tile.ship.id == last and tile.open:
			first = tile
	_show_ship(first)
	# A key still held from the last screen must not pick anything.
	var buttons := find_children("*", "Button", true, false)
	for button: Button in buttons:
		button.disabled = true
	await get_tree().create_timer(LOCK_TIME, true).timeout
	for button: Button in buttons:
		button.disabled = false
		button.queue_redraw()
	_show_ship(first)
	first.grab_focus()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_by_mouse = true
	elif event is InputEventKey or event is InputEventJoypadButton:
		_by_mouse = false


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _show_ship(tile: Tile) -> void:
	ship = tile.ship
	paint = Unlocks.chosen_paint(ship.id)
	_shown = paint
	_note = ""
	for other in _tiles:
		other.selected = other == tile
		other.queue_redraw()
	for swatch in _swatches:
		var painted := ShipData.painted(ship.id, swatch.paint.id)
		swatch.open = tile.open and Unlocks.paint_open(ship.id, swatch.paint.id)
		swatch.colors = [swatch.paint.get("body", Color("8a97a3")), painted.color]
		swatch.tint = painted.color
		swatch.visible = tile.open
		swatch.selected = swatch.paint.id == paint
		swatch.queue_redraw()
	_launch.disabled = not tile.open
	_launch.caption = "Launch" if tile.open else "Locked"
	_launch.queue_redraw()


func _press_ship(tile: Tile) -> void:
	if _by_mouse:
		Sfx.play("select")
		_show_ship(tile)
	else:
		_start()


func _show_paint(swatch: Swatch) -> void:
	_shown = paint if swatch == null else String(swatch.paint.id)
	_note = "" if swatch == null or swatch.open else Unlocks.paint_goal(ship.id, swatch.paint.id)


func _press_paint(swatch: Swatch) -> void:
	if not swatch.open:
		return
	Sfx.play("select")
	paint = swatch.paint.id
	_shown = paint
	Save.write({"paint_" + String(ship.id): paint})
	for other in _swatches:
		other.selected = other == swatch
		other.queue_redraw()
	for tile in _tiles:
		if tile.ship.id == ship.id:
			tile.refresh()


func _start() -> void:
	if not Unlocks.ship_open(ship.id):
		return
	Sfx.play("select")
	Save.write({"last_ship": ship.id})
	launched.emit(ship.id)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(DeckKit.BACK, 0.96))
	DeckKit.text(self, "Choose your craft", Vector2(40, 72), 40, Color.WHITE, 700)
	if ship.is_empty():
		return
	var open := Unlocks.ship_open(ship.id)
	var look := ShipData.painted(ship.id, _shown)
	var color: Color = look.color if open else Color("8b95a0")
	var x := PANEL.position.x + 24
	DeckKit.plate(self, PANEL)
	var at := PANEL.position + Vector2(112, 110)
	DeckKit.round_well(self, at, 92.0, color, 5.0)
	DeckKit.crosshair(self, at, 78.0)
	if open:
		Art.unit(self, look.art, look.shape, color, 62.0, at + Vector2(0, sin(_time * 1.8) * 3.0))
	else:
		DeckKit.text(self, "?", at + Vector2(-60, 32), 92, color, 700, 120, HORIZONTAL_ALIGNMENT_CENTER)
	var right := PANEL.position.x + 222
	DeckKit.text(self, ship.name, Vector2(right, 146), 25, Color.WHITE, 700, 224)
	DeckKit.text(self, ship.role, Vector2(right, 168), 15, color, 600, 224)
	UiKit.paragraph(self, ship.desc, Vector2(right, 195), 16, DeckKit.LABEL, 226, 5)
	var stats := ShipData.base_stats(ship)
	var bars := [["Hull", (stats.hull + stats.shield) / 210.0], ["Speed", stats.speed / 430.0], ["Power", ShipData.power(stats) / 180.0]]
	for i in bars.size():
		DeckKit.text(self, bars[i][0], Vector2(x, 334 + i * 23), 15, DeckKit.LABEL, 500)
		DeckKit.gauge(self, Rect2(x + 60, 322 + i * 23, 360, 15), minf(1.0, bars[i][1]), color, 24)
	DeckKit.text(self, "Special: " + String(ship.special_name), Vector2(x, 415), 16, DeckKit.GOLD, 700, 420)
	UiKit.paragraph(self, ship.special_desc, Vector2(x, 437), 15, Color("e8dfae"), 420, 2)
	if open:
		DeckKit.text(self, "COLOR", Vector2(x, 490), 14, DeckKit.LABEL)
		DeckKit.text(self, _note if _note != "" else "Looks only, no change to stats", Vector2(x, 588), 14,
			DeckKit.GOLD if _note != "" else DeckKit.FAINT, 500, 420)
	else:
		DeckKit.text(self, "TO UNLOCK", Vector2(x, 510), 14, DeckKit.LABEL)
		DeckKit.text(self, ship.goal, Vector2(x, 540), 22, DeckKit.GOLD, 700, 420)
