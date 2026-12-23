class_name UiKit
## Colours, lettering and picture helpers shared by the HUD and menus. The metal
## parts are in DeckKit.

const TEXT := Color("dfe5ea")
const DIM := Color("a9b4bf")
const ACCENT := Color("ffbe63")
const GOLD := Color("ffd84a")
const DANGER := Color("ff5d5d")

static var _glow: GradientTexture2D


static func text(ci: CanvasItem, content: String, at: Vector2, size: int, color: Color,
		width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT, bold := false) -> void:
	DeckKit.text(ci, content, at, size, color, 700 if bold else 500, width, align)


static func paragraph(ci: CanvasItem, content: String, at: Vector2, size: int, color: Color, width: float,
		lines: int, align := HORIZONTAL_ALIGNMENT_LEFT, weight := 500) -> void:
	ci.draw_multiline_string(DeckKit.font(weight), at, content, align, width, size, lines, color)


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


## Upgrade badge: a round dial ringed in the rarity colour holding the icon, or
## the upgrade's initials until assets/upgrades/<id> exists.
static func badge(ci: CanvasItem, upgrade: Dictionary, at: Vector2, half: float) -> void:
	DeckKit.round_well(ci, at, half, UpgradeData.RARITY_COLORS[upgrade.rarity], 4.0 if half > 30.0 else 2.0)
	var tex := Art.texture("upgrades/" + String(upgrade.id))
	if tex != null:
		var box := Vector2(tex.get_size()) * (half * 1.3 / maxf(tex.get_width(), tex.get_height()))
		ci.draw_texture_rect(tex, Rect2(at - box * 0.5, box), false)
		return
	var letters := ""
	for word: String in String(upgrade.name).split(" "):
		letters += word[0]
	var size := int(half * 0.62)
	text(ci, letters, Vector2(at.x - half, at.y + size * 0.36), size, Color.WHITE, half * 2.0,
		HORIZONTAL_ALIGNMENT_CENTER, true)
