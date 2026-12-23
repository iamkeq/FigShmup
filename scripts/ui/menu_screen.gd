class_name MenuScreen
extends Control
## One reusable full-screen menu: a heading, then optional craft line-up, stat
## tiles, cards and buttons. Emits the id of whatever was picked.

signal picked(id: String)

const LOCK_TIME := 0.45  # Stops a held key from picking a card by accident.

var _buttons: Array[Button] = []
var _entrance: Array[Control] = []


## A metal button, or a card when `strip` is on. It grows a little and lights up
## when chosen.
class Plate:
	extends Button
	var tint := Color.WHITE
	var strip := false
	var caption := ""
	var _heat := 0.0

	func _ready() -> void:
		for state: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		resized.connect(_center)
		_center()

	func _center() -> void:
		pivot_offset = size / 2.0

	func _process(delta: float) -> void:
		var target := 1.0 if has_focus() else 0.0
		if is_equal_approx(_heat, target):
			return
		_heat = move_toward(_heat, target, delta * 7.0)
		scale = Vector2.ONE * (1.0 + 0.035 * _heat)
		z_index = 1 if target > 0.0 else 0
		queue_redraw()

	func _draw() -> void:
		var box := Rect2(Vector2.ZERO, size)
		if caption == "":
			DeckKit.plate(self, box, strip)
			_draw_lit(box, _heat)
			return
		DeckKit.button(self, box, _heat)
		var ink := (Color.WHITE if not disabled else DeckKit.FAINT).lerp(Color("2a1d00"), _heat)
		DeckKit.text(self, caption, Vector2(0, size.y / 2.0 + 5.0), 20, ink, 700, size.x, HORIZONTAL_ALIGNMENT_CENTER)

	## Coloured edge around a card that is being pointed at.
	func _draw_lit(box: Rect2, power: float) -> void:
		if power > 0.0:
			DeckKit.outline(self, box.grow(2), Color(tint, 0.25 * power), 7.0)
			DeckKit.outline(self, box, Color(tint, power), 2.5)


## Metal backing for menus without cards.
class Backing:
	extends MarginContainer

	func _draw() -> void:
		DeckKit.plate(self, Rect2(Vector2.ZERO, size))


## Picture at the top of a card: a craft, an upgrade badge or any art id.
class Picture:
	extends Control
	var data: Dictionary

	func _draw() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var at := size / 2.0
		if data.has("upgrade"):
			UiKit.badge(self, data.upgrade, at, 56.0)
			return
		Art.unit(self, data.art, data.get("shape", Art.ngon(4)), data.color, data.get("half", 44.0), at)


## The five starter craft in formation, for the title screen.
class LineUp:
	extends Control
	var _time := 0.0

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		for i: int in [3, 4, 1, 2, 0]:
			var ship := ShipData.painted(ShipData.ALL[i].id, Unlocks.chosen_paint(ShipData.ALL[i].id))
			var slot: Vector2 = [Vector2(0, -8), Vector2(-118, 26), Vector2(118, 26), Vector2(-228, 58), Vector2(228, 58)][i]
			var at := Vector2(size.x / 2.0, 74) + slot + Vector2(0, sin(_time * 1.7 + i) * 5.0)
			UiKit.soft_glow(self, at, 76, ship.color)
			Art.dot(self, at + Vector2(0, 52), randf_range(9, 14), Color(ship.color, 0.55))
			Art.unit(self, ship.art, ship.shape, ship.color, 50.0 if i == 0 else 40.0, at)


## options: dim (0..1), lineup (bool), stats ([[label, value], ...]), color, big (bool)
func _init(title: String, subtitle: String, cards: Array[Dictionary], buttons: Array[Array], options := {}) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var color: Color = options.get("color", UiKit.ACCENT)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.035, 0.04, options.get("dim", 0.86))
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	if cards.is_empty() and not options.get("big", false):
		var backing := Backing.new()
		for side: String in ["left", "right"]:
			backing.add_theme_constant_override("margin_" + side, 44)
		for side: String in ["top", "bottom"]:
			backing.add_theme_constant_override("margin_" + side, 30)
		center.add_child(backing)
		backing.add_child(column)
	else:
		center.add_child(column)
	if options.get("lineup", false):
		var lineup := LineUp.new()
		lineup.custom_minimum_size = Vector2(640, 200)
		_add(column, lineup)
	_add(column, _sign(title) if options.get("big", false) else _text(title, 42, color, 700))
	if subtitle != "":
		_add(column, _text(subtitle, 18, DeckKit.LABEL))
	if options.has("stats"):
		_add(column, _stat_tiles(options.stats))
	if not cards.is_empty():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		column.add_child(row)
		for card in cards:
			_add(row, _card(card))
	for entry in buttons:
		var button := Plate.new()
		button.caption = entry[1]
		button.tint = color
		button.custom_minimum_size = Vector2(300, 48)
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_register(button, entry[0])
		_add(column, button)


func _ready() -> void:
	for i in _entrance.size():
		var item := _entrance[i]
		item.modulate.a = 0.0
		create_tween().tween_property(item, "modulate:a", 1.0, 0.22).set_delay(i * 0.045)
	for button in _buttons:
		button.disabled = true
	await get_tree().create_timer(LOCK_TIME, true).timeout
	for button in _buttons:
		button.disabled = false
		button.queue_redraw()
	if not _buttons.is_empty() and get_viewport().gui_get_focus_owner() == null:
		_buttons[0].grab_focus()


func _add(parent: Control, child: Control) -> void:
	parent.add_child(child)
	_entrance.append(child)


func _register(button: Button, id: String) -> void:
	_buttons.append(button)
	button.mouse_entered.connect(button.grab_focus)
	button.pressed.connect(func() -> void:
		Sfx.play("select")
		picked.emit(id))


func _card(data: Dictionary) -> Button:
	var color: Color = data.color
	var button := Plate.new()
	button.tint = color
	button.strip = true
	button.custom_minimum_size = data.get("size", Vector2(250, 330))
	_register(button, data.id)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	button.add_child(margin)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 7)
	margin.add_child(box)
	if data.has("art") or data.has("upgrade"):
		var picture := Picture.new()
		picture.data = data
		picture.custom_minimum_size = Vector2(0, data.get("picture", 112))
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(picture)
	box.add_child(_text(data.name, 21, Color.WHITE, 700))
	box.add_child(_text(data.tag, 14, color, 600))
	box.add_child(_text(data.body, 16, DeckKit.LABEL))
	return button


## Sunken read-outs, like the hull and shield ones beside the playfield.
func _stat_tiles(stats: Array) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	for stat: Array in stats:
		var tile := Readout.new()
		tile.stat = stat
		tile.custom_minimum_size = Vector2(150, 72)
		row.add_child(tile)
	return row


class Readout:
	extends Control
	var stat: Array

	func _draw() -> void:
		DeckKit.well(self, Rect2(Vector2.ZERO, size))
		DeckKit.text(self, stat[0], Vector2(0, 24), 14, DeckKit.FAINT, 600, size.x, HORIZONTAL_ALIGNMENT_CENTER)
		DeckKit.text(self, stat[1], Vector2(6, 56), 28, Color.WHITE, 700, size.x - 12, HORIZONTAL_ALIGNMENT_CENTER)


## The game's name on a metal sign.
func _sign(content: String) -> Control:
	var board := Signboard.new()
	board.content = content
	board.custom_minimum_size = Vector2(560, 132)
	board.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return board


class Signboard:
	extends Control
	var content := ""

	func _draw() -> void:
		DeckKit.plate(self, Rect2(Vector2.ZERO, size))
		DeckKit.well(self, Rect2(22, 20, size.x - 44, size.y - 40))
		DeckKit.text(self, content, Vector2(0, 95), 82, Color("a87400"), 700, size.x, HORIZONTAL_ALIGNMENT_CENTER)
		DeckKit.text(self, content, Vector2(0, 91), 82, DeckKit.GOLD, 700, size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _text(content: String, font_size: int, color: Color, weight := 500) -> Label:
	var label := Label.new()
	label.text = content
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", DeckKit.font(weight))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if font_size < 18:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
