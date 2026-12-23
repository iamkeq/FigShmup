class_name MenuScreen
extends Control
## One reusable full-screen menu: a heading, an optional row of cards and an
## optional column of buttons. Emits the id of whatever was picked.

signal picked(id: String)

const LOCK_TIME := 0.45  # Stops a held key from picking a card by accident.

var _buttons: Array[Button] = []


class Icon:
	extends Control
	var art_id := ""
	var shape: PackedVector2Array
	var color := Color.WHITE
	var half := 36.0
	var letters := ""

	func _draw() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		Art.unit(self, art_id, shape, color, half, size / 2.0, 0.0, letters == "")
		if letters != "" and Art.texture(art_id) == null:
			draw_string(ThemeDB.fallback_font, Vector2(0, size.y / 2.0 + 7), letters,
				HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color.WHITE)


func _init(title: String, subtitle: String, cards: Array[Dictionary], buttons: Array[Array], dim := 0.82) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.025, 0.05, dim)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(column)
	column.add_child(_text(title, 46, Color("e8f6ff")))
	if subtitle != "":
		column.add_child(_text(subtitle, 18, Color("8fb0c6")))
	if not cards.is_empty():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		column.add_child(row)
		for card in cards:
			row.add_child(_card(card))
	for entry in buttons:
		var button := Button.new()
		button.text = entry[1]
		button.custom_minimum_size = Vector2(280, 46)
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.add_theme_font_size_override("font_size", 20)
		_style(button, Color("4fd8ff"))
		_register(button, entry[0])
		column.add_child(button)


func _ready() -> void:
	for button in _buttons:
		button.disabled = true
	await get_tree().create_timer(LOCK_TIME, true).timeout
	for button in _buttons:
		button.disabled = false
	if not _buttons.is_empty():
		_buttons[0].grab_focus()


func _register(button: Button, id: String) -> void:
	_buttons.append(button)
	button.mouse_entered.connect(button.grab_focus)
	button.pressed.connect(func() -> void:
		Sfx.play("select")
		picked.emit(id))


func _card(data: Dictionary) -> Button:
	var color: Color = data.color
	var button := Button.new()
	button.custom_minimum_size = data.get("size", Vector2(250, 330))
	_style(button, color)
	_register(button, data.id)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	button.add_child(margin)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 7)
	margin.add_child(box)
	if data.has("shape"):
		var icon := Icon.new()
		icon.art_id = data.art
		icon.shape = data.shape
		icon.color = color
		icon.letters = data.get("letters", "")
		icon.custom_minimum_size = Vector2(0, 88)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(icon)
	box.add_child(_text(data.name, 21, Color.WHITE))
	box.add_child(_text(data.tag, 14, color))
	box.add_child(_text(data.body, 15, Color("bcd2e0")))
	for bar: Array in data.get("bars", []):
		box.add_child(_stat_bar(bar[0], bar[1], color))
	if data.has("footer"):
		box.add_child(_text(data.footer, 14, Color("ffe45c")))
	return button


func _stat_bar(title: String, ratio: float, color: Color) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := _text(title, 13, Color("8fb0c6"))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.custom_minimum_size.x = 62
	row.add_child(label)
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.01
	bar.value = ratio
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 7)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", _box(Color(1, 1, 1, 0.1), Color.TRANSPARENT, 0))
	bar.add_theme_stylebox_override("fill", _box(color, Color.TRANSPARENT, 0))
	row.add_child(bar)
	return row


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


func _style(button: Button, color: Color) -> void:
	button.add_theme_stylebox_override("normal", _box(Color("0e1726"), Color(color, 0.35), 1))
	button.add_theme_stylebox_override("disabled", _box(Color("0e1726"), Color(color, 0.35), 1))
	button.add_theme_stylebox_override("hover", _box(Color("16243a"), color, 2))
	button.add_theme_stylebox_override("pressed", _box(Color("1f3350"), color, 2))
	button.add_theme_stylebox_override("focus", _box(Color(color, 0.1), color, 3))
	button.add_theme_color_override("font_disabled_color", Color("8fb0c6"))


func _box(fill: Color, border: Color, width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(6 if width > 0 else 2)
	return box
