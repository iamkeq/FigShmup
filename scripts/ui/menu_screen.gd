class_name MenuScreen
extends Control
## One reusable full-screen menu: a heading, then optional craft line-up, stat
## tiles, cards and buttons. Emits the id of whatever was picked.

signal picked(id: String)

const LOCK_TIME := 0.45  # Stops a held key from picking a card by accident.

var _buttons: Array[Button] = []
var _entrance: Array[Control] = []


## A button that draws its own cut-corner panel and grows a little when chosen.
class Plate:
	extends Button
	var tint := Color.WHITE
	var strip := false
	var caption := ""
	var _heat := 0.0

	func _ready() -> void:
		for state: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		resized.connect(func() -> void: pivot_offset = size / 2.0)

	func _process(delta: float) -> void:
		var target := 1.0 if has_focus() else 0.0
		if is_equal_approx(_heat, target):
			return
		_heat = move_toward(_heat, target, delta * 7.0)
		scale = Vector2.ONE * (1.0 + 0.035 * _heat)
		z_index = 1 if target > 0.0 else 0
		queue_redraw()

	func _draw() -> void:
		var fill := UiKit.PANEL.lerp(tint, 0.05 + 0.07 * _heat)
		UiKit.panel(self, Rect2(Vector2.ZERO, size), tint, fill, _heat, 16.0 if strip else 10.0)
		if strip:
			draw_rect(Rect2(20, size.y - 4, size.x - 40, 2), Color(tint, 0.35 + 0.65 * _heat))
		if caption != "":
			UiKit.text(self, caption, Vector2(0, size.y / 2.0 + 6.0), 17, Color.WHITE if not disabled else Color("8fb0c6"),
				size.x, HORIZONTAL_ALIGNMENT_CENTER, true)


## Picture at the top of a card: a craft, an upgrade badge or any art id.
class Picture:
	extends Control
	var data: Dictionary

	func _draw() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var at := size / 2.0
		if data.has("upgrade"):
			UiKit.soft_glow(self, at, 72, data.color)
			UiKit.badge(self, data.upgrade, at, 54.0)
			return
		UiKit.soft_glow(self, at, 70, data.color)
		Art.unit(self, data.art, data.get("shape", Art.ngon(4)), data.color, data.get("half", 44.0), at)


class Bar:
	extends Control
	var ratio := 0.0
	var tint := Color.WHITE

	func _draw() -> void:
		UiKit.bar(self, Rect2(Vector2.ZERO, size - Vector2(4, 0)), ratio, tint, 10)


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
	shade.color = Color(0.015, 0.025, 0.05, options.get("dim", 0.86))
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(column)
	if options.get("lineup", false):
		var lineup := LineUp.new()
		lineup.custom_minimum_size = Vector2(640, 200)
		_add(column, lineup)
	_add(column, _title(title, color, 82 if options.get("big", false) else 44))
	if subtitle != "":
		_add(column, _text(subtitle, 18, Color("9fbdd1")))
	if options.has("stats"):
		_add(column, _stat_tiles(options.stats, color))
	if not cards.is_empty():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		column.add_child(row)
		for card in cards:
			_add(row, _card(card))
	for entry in buttons:
		var button := Plate.new()
		button.caption = String(entry[1]).to_upper()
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
	box.add_child(_text(data.name, 20, Color.WHITE))
	var tag := _text(String(data.tag).to_upper(), 12, color)
	tag.add_theme_font_override("font", UiKit.heading())
	box.add_child(tag)
	var body := _text(data.body, 15, Color("bcd2e0"))
	body.custom_minimum_size.y = data.get("body_height", 0)
	box.add_child(body)
	for bar: Array in data.get("bars", []):
		box.add_child(_stat_bar(bar[0], bar[1], color))
	if data.has("footer"):
		var gap := Control.new()
		gap.custom_minimum_size.y = 2
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(gap)
		var heading := _text(String(data.footer[0]).to_upper(), 12, UiKit.GOLD)
		heading.add_theme_font_override("font", UiKit.heading())
		box.add_child(heading)
		box.add_child(_text(data.footer[1], 14, Color("e8dfae")))
	return button


func _stat_bar(title: String, ratio: float, color: Color) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := _text(title, 13, UiKit.DIM)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.custom_minimum_size.x = 56
	row.add_child(label)
	var bar := Bar.new()
	bar.ratio = ratio
	bar.tint = color
	bar.custom_minimum_size = Vector2(0, 9)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar)
	return row


func _stat_tiles(stats: Array, color: Color) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	for stat: Array in stats:
		var tile := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = UiKit.PANEL
		style.border_color = Color(color, 0.5)
		style.border_width_top = 2
		style.set_content_margin_all(12)
		tile.add_theme_stylebox_override("panel", style)
		tile.custom_minimum_size = Vector2(156, 0)
		var box := VBoxContainer.new()
		tile.add_child(box)
		var label := _text(String(stat[0]).to_upper(), 12, UiKit.DIM)
		label.add_theme_font_override("font", UiKit.heading())
		box.add_child(label)
		box.add_child(_text(stat[1], 26, Color.WHITE))
		row.add_child(tile)
	return row


func _title(content: String, color: Color, font_size: int) -> Label:
	var label := _text(content, font_size, Color("f2fbff"))
	label.add_theme_font_override("font", UiKit.heading())
	label.add_theme_color_override("font_outline_color", Color(color, 0.28))
	label.add_theme_constant_override("outline_size", int(font_size * 0.32))
	return label


func _text(content: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = content
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if font_size < 18:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
