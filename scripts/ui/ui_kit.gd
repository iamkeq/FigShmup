class_name UiKit
## Shared look for the HUD and menus: colours, lettering and drawn shapes.

const TEXT := Color("d8ecf8")
const DIM := Color("7d9ab0")
const PANEL := Color("0c1422")
const LINE := Color("2b4a66")
const ACCENT := Color("4fd8ff")
const GOLD := Color("ffe45c")
const DANGER := Color("ff5d5d")

static var _heading: FontVariation
static var _glow: GradientTexture2D


## Wide, heavy lettering for titles and labels. To use your own font, load it
## here as the base_font.
static func heading() -> Font:
	if _heading == null:
		_heading = FontVariation.new()
		_heading.base_font = ThemeDB.fallback_font
		_heading.variation_embolden = 0.7
		_heading.spacing_glyph = 2
	return _heading


static func text(ci: CanvasItem, content: String, at: Vector2, size: int, color: Color,
		width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT, bold := false) -> void:
	ci.draw_string(heading() if bold else ThemeDB.fallback_font, at, content, align, width, size, color)


## Rectangle with its top-left and bottom-right corners cut off.
static func cut_rect(rect: Rect2, cut: float) -> PackedVector2Array:
	var a := rect.position
	var b := rect.end
	return PackedVector2Array([Vector2(a.x + cut, a.y), Vector2(b.x, a.y), Vector2(b.x, b.y - cut),
		Vector2(b.x - cut, b.y), Vector2(a.x, b.y), Vector2(a.x, a.y + cut)])


static func panel(ci: CanvasItem, rect: Rect2, color: Color, fill := PANEL, glow := 0.0, cut := 14.0) -> void:
	var points := cut_rect(rect, cut)
	var shade := PackedColorArray()
	for p in points:
		shade.append(fill.lerp(color, 0.14 + glow * 0.16).lerp(fill, clampf((p.y - rect.position.y) / rect.size.y, 0, 1)))
	ci.draw_polygon(points, shade)
	points.append(points[0])
	if glow > 0.0:
		ci.draw_polyline(points, Color(color, 0.12 * glow), 12.0, true)
		ci.draw_polyline(points, Color(color, 0.22 * glow), 6.0, true)
	ci.draw_polyline(points, Color(color, lerpf(0.4, 1.0, glow)), 1.5, true)
	# Bright ticks on the square corners.
	var c := Vector2(rect.end.x, rect.position.y)
	ci.draw_polyline(PackedVector2Array([c + Vector2(-20, 0), c, c + Vector2(0, 20)]), color, 2.5, true)
	c = Vector2(rect.position.x, rect.end.y)
	ci.draw_polyline(PackedVector2Array([c + Vector2(20, 0), c, c + Vector2(0, -20)]), color, 2.5, true)


## Slanted bar in segments. `trail` is the pale part that shows recent damage.
static func bar(ci: CanvasItem, rect: Rect2, ratio: float, color: Color, segments := 20, trail := 0.0) -> void:
	var gap := 3.0
	var width := (rect.size.x - gap * (segments - 1)) / segments
	var slant := minf(rect.size.y * 0.35, width * 0.5)
	for i in segments:
		var x := rect.position.x + i * (width + gap)
		_segment(ci, x, rect, width, slant, Color(1, 1, 1, 0.07))
		var lost := clampf(trail * segments - i, 0.0, 1.0)
		if lost > 0.02:
			_segment(ci, x, rect, width * lost, slant, Color(1, 1, 1, 0.55))
		var full := clampf(ratio * segments - i, 0.0, 1.0)
		if full > 0.02:
			_segment(ci, x, rect, width * full, slant, color)


static func _segment(ci: CanvasItem, x: float, rect: Rect2, width: float, slant: float, color: Color) -> void:
	var y := rect.position.y
	var h := rect.size.y
	var dark := color.darkened(0.35)
	ci.draw_polygon(PackedVector2Array([Vector2(x + slant, y), Vector2(x + width + slant, y),
		Vector2(x + width, y + h), Vector2(x, y + h)]), PackedColorArray([color, color, dark, dark]))


static func keycap(ci: CanvasItem, label: String, right: float, middle: float, lit := false) -> float:
	var width := maxf(26.0, ThemeDB.fallback_font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 14.0)
	var rect := Rect2(right - width, middle - 11, width, 22)
	ci.draw_rect(rect, Color("2a3d54") if not lit else Color(GOLD, 0.9))
	ci.draw_rect(Rect2(rect.position, Vector2(width, 19)), Color("17263a") if not lit else GOLD)
	text(ci, label, Vector2(rect.position.x, middle + 4), 13, TEXT if not lit else Color("241d00"), width,
		HORIZONTAL_ALIGNMENT_CENTER)
	return rect.position.x


static func soft_glow(ci: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	if _glow == null:
		var gradient := Gradient.new()
		gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
		_glow = GradientTexture2D.new()
		_glow.gradient = gradient
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 128
		_glow.height = 128
	ci.draw_texture_rect(_glow, Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, Color(color, 0.42))


## Upgrade badge: a hexagon in the rarity colour holding the icon, or the
## upgrade's initials until assets/upgrades/<id> exists.
static func badge(ci: CanvasItem, upgrade: Dictionary, at: Vector2, half: float) -> void:
	var color: Color = UpgradeData.RARITY_COLORS[upgrade.rarity]
	var points := PackedVector2Array()
	for p in Art.ngon(6):
		points.append(at + p * half)
	var top := color.darkened(0.45)
	var low := Color("0a1120")
	ci.draw_polygon(points, PackedColorArray([top, top, low, low, low, top]))
	points.append(points[0])
	if half > 20.0:
		ci.draw_polyline(points, Color(color, 0.2), 9.0, true)
	ci.draw_polyline(points, color, 2.5 if half > 20.0 else 1.5, true)
	var tex := Art.texture("upgrades/" + String(upgrade.id))
	if tex != null:
		var box := Vector2(tex.get_size()) * (half * 1.5 / maxf(tex.get_width(), tex.get_height()))
		ci.draw_texture_rect(tex, Rect2(at - box * 0.5, box), false)
		return
	var letters := ""
	for word: String in String(upgrade.name).split(" "):
		letters += word[0]
	var size := int(half * 0.62)
	text(ci, letters, Vector2(at.x - half, at.y + size * 0.36), size, Color.WHITE, half * 2.0,
		HORIZONTAL_ALIGNMENT_CENTER, true)
