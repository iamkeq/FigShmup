class_name DeckKit
## Drawn parts of the "flight deck" look used on every screen: metal plates with
## screws, sunken wells, segmented dials and gauges, and key caps, lettered in
## Chakra Petch.

const BACK := Color("15181c")
const WELL := Color("0a0d10")
const EDGE := Color("4a525c")
const LABEL := Color("c3ccd5")
const FAINT := Color("a9b4bf")
const AMBER := Color("ffbe63")
const GOLD := Color("ffd84a")

static var _boxes := {}
static var _fonts := {}


static func font(weight := 600) -> Font:
	# Kept here on purpose: a font that nothing holds on to is freed right after
	# the draw call, and its letters then show up as solid blocks.
	if not _fonts.has(weight):
		_fonts[weight] = load("res://assets/fonts/chakra_petch_%d.woff2" % weight)
	return _fonts[weight]


## Draws one line, `at` being the left end of its baseline. With a width, text
## that is too long is made smaller until it fits.
static func text(ci: CanvasItem, content: String, at: Vector2, size: int, color: Color, weight := 600,
		width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var face := font(weight)
	while width > 0.0 and size > 9 and measure(content, size, weight) > width:
		size -= 1
	ci.draw_string(face, at, content, align, width, size, color)


static func measure(content: String, size: int, weight := 600) -> float:
	return font(weight).get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


static func plate(ci: CanvasItem, rect: Rect2, screws := true) -> void:
	ci.draw_style_box(_box("plate", Color("24292f"), 6, 6), rect)
	_shade(ci, rect, 6.0, Color("343a42"), Color("24292f"))
	ci.draw_line(rect.position + Vector2(5, 0.5), Vector2(rect.end.x - 5, rect.position.y + 0.5), Color("59626d"), 1.0)
	ci.draw_line(Vector2(rect.position.x + 5, rect.end.y - 1), rect.end - Vector2(5, 1), Color("121518"), 2.0)
	if not screws:
		return
	for x: float in [rect.position.x + 9, rect.end.x - 9]:
		for y: float in [rect.position.y + 9, rect.end.y - 9]:
			var at := Vector2(x, y)
			ci.draw_circle(at, 5.0, Color("14171a"), true, -1.0, true)
			ci.draw_circle(at, 4.0, Color("6b747f"), true, -1.0, true)
			ci.draw_line(at - Vector2(2.6, 1.4), at + Vector2(2.6, 1.4), Color("1b1f23"), 1.6, true)


static func well(ci: CanvasItem, rect: Rect2, fill := WELL) -> void:
	ci.draw_style_box(_box("lip", EDGE, 5, 0), Rect2(rect.position + Vector2(0, 1), rect.size))
	ci.draw_style_box(_box("well" + fill.to_html(), fill, 5, 0), rect)
	var a := rect.position + Vector2(2, 0)
	var b := Vector2(rect.end.x - 2, a.y)
	ci.draw_polygon(PackedVector2Array([a, b, b + Vector2(0, 6), a + Vector2(0, 6)]),
		PackedColorArray([Color(0, 0, 0, 0.8), Color(0, 0, 0, 0.8), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))


## Ring of segments filled clockwise. `trail` is the pale part that shows recent
## damage. Angles are in degrees, 0 pointing right.
static func dial(ci: CanvasItem, center: Vector2, radius: float, width: float, start: float, sweep: float,
		segments: int, ratio: float, trail: float, color: Color, off: Color) -> void:
	var pitch := sweep / segments
	var gap := rad_to_deg(3.0 / radius)
	for i in segments:
		var from := deg_to_rad(start + pitch * i + gap * 0.5)
		var full := deg_to_rad(pitch - gap)
		ci.draw_arc(center, radius, from, from + full, 5, off, width, true)
		var lost := clampf(trail * segments - i, 0.0, 1.0)
		if lost > 0.05:
			ci.draw_arc(center, radius, from, from + full * lost, 5, Color(1, 1, 1, 0.55), width, true)
		var lit := clampf(ratio * segments - i, 0.0, 1.0)
		if lit > 0.05:
			ci.draw_arc(center, radius, from, from + full * lit, 5, color, width, true)


## Draws a key ending at `right` and returns where it starts.
static func key(ci: CanvasItem, label: String, right: float, middle: float) -> float:
	var width := measure(label, 13, 700) + 14.0
	var rect := Rect2(right - width, middle - 10, width, 20)
	ci.draw_style_box(_box("key_side", Color("7e8893"), 4, 0), Rect2(rect.position + Vector2(0, 2), rect.size))
	ci.draw_style_box(_box("key", Color("d5dae0"), 4, 0), rect)
	text(ci, label, Vector2(rect.position.x + 7, middle + 4.5), 13, Color("14171a"), 700)
	return rect.position.x


## One wheel of the score counter.
static func wheel(ci: CanvasItem, rect: Rect2, digit: String, color: Color) -> void:
	var stops := [0.0, 0.32, 0.68, 1.0]
	var tones := [Color("0c0f12"), Color("30363d"), Color("30363d"), Color("0c0f12")]
	for i in 3:
		var top: float = rect.position.y + rect.size.y * stops[i]
		var low: float = rect.position.y + rect.size.y * stops[i + 1]
		ci.draw_polygon(PackedVector2Array([Vector2(rect.position.x, top), Vector2(rect.end.x, top),
			Vector2(rect.end.x, low), Vector2(rect.position.x, low)]),
			PackedColorArray([tones[i], tones[i], tones[i + 1], tones[i + 1]]))
	text(ci, digit, Vector2(rect.position.x, rect.position.y + 34.5), 34, color, 700, rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)


## Row of segments in a sunken slot. `trail` works as it does for the dial.
static func gauge(ci: CanvasItem, rect: Rect2, ratio: float, color: Color, segments := 20, trail := 0.0) -> void:
	well(ci, rect)
	var inner := rect.grow(-2)
	var pitch := inner.size.x / segments
	for i in segments:
		var slot := Rect2(inner.position.x + i * pitch + 1, inner.position.y, pitch - 2, inner.size.y)
		ci.draw_rect(slot, Color(color.darkened(0.8), 0.7))
		var lost := clampf(trail * segments - i, 0.0, 1.0)
		if lost > 0.02:
			ci.draw_rect(Rect2(slot.position, Vector2(slot.size.x * lost, slot.size.y)), Color(1, 1, 1, 0.55))
		var lit := clampf(ratio * segments - i, 0.0, 1.0)
		if lit > 0.02:
			ci.draw_rect(Rect2(slot.position, Vector2(slot.size.x * lit, slot.size.y)), color)


## Push button. `heat` goes from 0, plain steel, to 1, lit up gold.
static func button(ci: CanvasItem, rect: Rect2, heat: float) -> void:
	ci.draw_style_box(_box("plate", Color("24292f"), 6, 6), rect)
	ci.draw_colored_polygon(rounded(rect, 6.0), Color("121518").lerp(Color("a87400"), heat))
	_shade(ci, Rect2(rect.position, rect.size - Vector2(0, 4)), 6.0, Color("4a525c").lerp(Color("ffe58a"), heat),
		Color("2d333a").lerp(Color("f2bf35"), heat))
	ci.draw_line(rect.position + Vector2(5, 0.5), Vector2(rect.end.x - 5, rect.position.y + 0.5),
		Color("6b747f").lerp(Color("fff1b0"), heat), 1.0)


static func outline(ci: CanvasItem, rect: Rect2, color: Color, width := 2.0) -> void:
	var points := rounded(rect, 6.0)
	points.append(points[0])
	ci.draw_polyline(points, color, width, true)


## Round instrument with a steel rim. A colour adds a lit ring inside the rim.
static func round_well(ci: CanvasItem, at: Vector2, radius: float, ring := Color.TRANSPARENT, width := 3.0) -> void:
	ci.draw_circle(at + Vector2(0, 2), radius + 1.0, Color(0, 0, 0, 0.5), true, -1.0, true)
	ci.draw_circle(at, radius, Color("6b747f"), true, -1.0, true)
	ci.draw_circle(at, radius - 1.5, Color("1a1e23"), true, -1.0, true)
	ci.draw_circle(at, radius - 3.0, WELL, true, -1.0, true)
	if ring.a > 0.0:
		ci.draw_arc(at, radius - 3.0 - width * 0.5, 0, TAU, 64, ring, width, true)


static func crosshair(ci: CanvasItem, at: Vector2, radius: float) -> void:
	for arm: Vector2 in [Vector2(radius, 0), Vector2(0, radius)]:
		ci.draw_line(at - arm, at + arm, Color("25303a"), 1.0)
	ci.draw_arc(at, radius * 0.65, 0, TAU, 48, Color("25303a"), 1.0, true)


static func rail(ci: CanvasItem, x: float) -> void:
	ci.draw_rect(Rect2(x, 0, 7, 720), Color("0c0e11"))
	ci.draw_rect(Rect2(x + 1, 0, 5, 720), Color("3d454e"))
	ci.draw_rect(Rect2(x + 2, 0, 2, 720), Color("6b747f"))


## Slice of a sector's background, filling `rect`.
static func scene(ci: CanvasItem, rect: Rect2, sector: int, light: float) -> void:
	var tex := Art.texture("backgrounds/sector_%d" % (sector + 1))
	if tex == null:
		ci.draw_rect(rect, Color(SectorData.ALL[sector].color, light))
		return
	var zoom := tex.get_width() / maxf(380.0, rect.size.x + 40.0)
	ci.draw_texture_rect_region(tex, rect, Rect2(Vector2(20, 60) * zoom, rect.size * zoom), Color(1, 1, 1, light))


static func _box(id: String, fill: Color, corner: int, shadow: int) -> StyleBoxFlat:
	if not _boxes.has(id):
		var box := StyleBoxFlat.new()
		box.bg_color = fill
		box.set_corner_radius_all(corner)
		box.shadow_size = shadow
		box.shadow_offset = Vector2(0, 3)
		box.shadow_color = Color(0, 0, 0, 0.4)
		_boxes[id] = box
	return _boxes[id]


static func rounded(rect: Rect2, corner: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 4:
		var x := rect.end.x - corner if i == 0 or i == 3 else rect.position.x + corner
		var y := rect.end.y - corner if i < 2 else rect.position.y + corner
		for j in 5:
			points.append(Vector2(x, y) + Vector2.from_angle((i + j / 4.0) * PI / 2.0) * corner)
	return points


## Rounded rectangle shaded from top to bottom.
static func _shade(ci: CanvasItem, rect: Rect2, corner: float, top: Color, low: Color) -> void:
	var points := rounded(rect, corner)
	var colors := PackedColorArray()
	for p in points:
		colors.append(top.lerp(low, (p.y - rect.position.y) / rect.size.y))
	ci.draw_polygon(points, colors)
