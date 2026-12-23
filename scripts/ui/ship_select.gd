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
		tint = ship.color if open else Color("5b7288")
		custom_minimum_size = Vector2(132, 240)
		size = custom_minimum_size
		portrait.position = Vector2(0, 14)
		portrait.size = Vector2(132, 106)
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait.modulate = Color.WHITE if open else Color(0.02, 0.035, 0.06)
		refresh()
		add_child(portrait)

	func refresh() -> void:
		portrait.ship = ShipData.painted(ship.id, Unlocks.chosen_paint(ship.id))
		portrait.queue_redraw()

	func _draw() -> void:
		super()
		if selected:
			UiKit.panel(self, Rect2(Vector2.ZERO, size), tint, UiKit.PANEL.lerp(tint, 0.14), 1.0)
		UiKit.soft_glow(self, Vector2(66, 67), 56, tint)
		var font := ThemeDB.fallback_font
		draw_multiline_string(font, Vector2(8, 142), ship.name, HORIZONTAL_ALIGNMENT_CENTER, 116, 16, 2,
			Color.WHITE if open else Color("9fb4c6"))
		if open:
			draw_multiline_string(font, Vector2(8, 194), ship.role, HORIZONTAL_ALIGNMENT_CENTER, 116, 13, 2, tint)
		else:
			UiKit.text(self, "LOCKED", Vector2(8, 186), 11, UiKit.GOLD, 116, HORIZONTAL_ALIGNMENT_CENTER, true)
			draw_multiline_string(font, Vector2(8, 205), ship.goal, HORIZONTAL_ALIGNMENT_CENTER, 116, 13, 2, Color("d8ecf8"))


class Swatch:
	extends MenuScreen.Plate
	var paint: Dictionary
	var colors: Array = []
	var open := true
	var selected := false

	func _draw() -> void:
		super()
		var box := Rect2(10, 10, size.x - 20, 26)
		draw_rect(box, colors[1])
		draw_rect(box.grow(-4), colors[0])
		if not open:
			draw_rect(box, Color(0.02, 0.035, 0.06, 0.72))
		if selected:
			draw_rect(box.grow(2), Color.WHITE, false, 2.0)
		UiKit.text(self, paint.name if open else "Locked", Vector2(0, 56), 13,
			Color.WHITE if open else UiKit.DIM, size.x, HORIZONTAL_ALIGNMENT_CENTER)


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
		swatch.position = Vector2(PANEL.position.x + 20 + i * 108, 500)
		swatch.size = Vector2(102, 66)
		swatch.focus_entered.connect(_show_paint.bind(swatch))
		swatch.mouse_entered.connect(_show_paint.bind(swatch))
		swatch.mouse_exited.connect(_show_paint.bind(null))
		swatch.focus_exited.connect(_show_paint.bind(null))
		swatch.pressed.connect(_press_paint.bind(swatch))
		add_child(swatch)
		_swatches.append(swatch)
	_launch = _button("LAUNCH", Rect2(PANEL.position.x, 624, PANEL.size.x, 56), func() -> void: _start())
	_button("BACK", Rect2(40, 632, 200, 48), func() -> void:
		Sfx.play("select")
		back.emit())


func _button(caption: String, rect: Rect2, action: Callable) -> MenuScreen.Plate:
	var button := MenuScreen.Plate.new()
	button.caption = caption
	button.tint = UiKit.ACCENT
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
	_launch.caption = "LAUNCH" if tile.open else "LOCKED"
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
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.015, 0.025, 0.05, 0.88))
	UiKit.text(self, "CHOOSE YOUR CRAFT", Vector2(40, 72), 38, Color("f2fbff"), -1, HORIZONTAL_ALIGNMENT_LEFT, true)
	if ship.is_empty():
		return
	var open := Unlocks.ship_open(ship.id)
	var look := ShipData.painted(ship.id, _shown)
	var color: Color = look.color if open else Color("5b7288")
	var x := PANEL.position.x + 20
	UiKit.panel(self, PANEL, color)
	var at := PANEL.position + Vector2(108, 104 + sin(_time * 1.8) * 4.0)
	UiKit.soft_glow(self, at, 116, color)
	if open:
		Art.unit(self, look.art, look.shape, color, 74.0, at)
	else:
		UiKit.text(self, "?", at + Vector2(-60, 34), 96, Color(color, 0.8), 120, HORIZONTAL_ALIGNMENT_CENTER, true)
	var font := ThemeDB.fallback_font
	var right := PANEL.position.x + 212
	draw_string(font, Vector2(right, 146), ship.name, HORIZONTAL_ALIGNMENT_LEFT, 240, 24, Color.WHITE)
	UiKit.text(self, String(ship.role).to_upper(), Vector2(right, 169), 12, color, 240, HORIZONTAL_ALIGNMENT_LEFT, true)
	draw_multiline_string(font, Vector2(right, 196), ship.desc, HORIZONTAL_ALIGNMENT_LEFT, 238, 15, 5, Color("bcd2e0"))
	var stats := ShipData.base_stats(ship)
	var bars := [["Hull", (stats.hull + stats.shield) / 210.0], ["Speed", stats.speed / 430.0], ["Power", ShipData.power(stats) / 180.0]]
	for i in bars.size():
		UiKit.text(self, bars[i][0], Vector2(x, 327 + i * 22), 14, UiKit.DIM)
		UiKit.bar(self, Rect2(x + 62, 317 + i * 22, 362, 11), minf(1.0, bars[i][1]), color, 24)
	UiKit.text(self, "SPECIAL: " + String(ship.special_name).to_upper(), Vector2(x, 404), 13, UiKit.GOLD, 428, HORIZONTAL_ALIGNMENT_LEFT, true)
	draw_multiline_string(font, Vector2(x, 426), ship.special_desc, HORIZONTAL_ALIGNMENT_LEFT, 428, 15, 2, Color("e8dfae"))
	if open:
		UiKit.text(self, "COLOR", Vector2(x, 488), 12, UiKit.DIM, -1, HORIZONTAL_ALIGNMENT_LEFT, true)
		UiKit.text(self, _note if _note != "" else "Looks only, no change to stats", Vector2(x, 590), 14,
			UiKit.GOLD if _note != "" else UiKit.DIM, 428)
	else:
		UiKit.text(self, "TO UNLOCK", Vector2(x, 510), 13, UiKit.DIM, -1, HORIZONTAL_ALIGNMENT_LEFT, true)
		UiKit.text(self, ship.goal, Vector2(x, 542), 22, UiKit.GOLD, 428)
