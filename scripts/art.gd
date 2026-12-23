class_name Art
## Single place where everything on screen gets its look.
## If res://assets/<id>.png (or .webp / .svg) exists it is used, otherwise a
## simple neon placeholder shape is drawn. See assets/README.md for the ids.

const FRAME_MSEC := 110

static var _textures := {}
static var _strips := {}
static var _orb: Texture2D


static func texture(id: String) -> Texture2D:
	if not _textures.has(id):
		var found: Texture2D = null
		for ext: String in ["png", "webp", "svg"]:
			var path := "res://assets/%s.%s" % [id, ext]
			if ResourceLoader.exists(path):
				found = load(path)
				break
		_textures[id] = found
	return _textures[id]


## Art for a ship or enemy: a single image, or an animation saved as one row of
## frames named <id>_strip<count>, for example vanguard_strip5.png.
static func strip(id: String) -> Dictionary:
	if not _strips.has(id):
		var found := {"texture": texture(id), "frames": 1}
		if found.texture == null:
			for count in range(2, 17):
				var tex := texture("%s_strip%d" % [id, count])
				if tex != null:
					found = {"texture": tex, "frames": count}
					break
		_strips[id] = found
	return _strips[id]


## Soft round dot shared by bullets, particles and stars.
static func orb() -> Texture2D:
	if _orb == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.55, 0.75, 1.0])
		gradient.colors = PackedColorArray([
			Color.WHITE, Color.WHITE, Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
		var tex := GradientTexture2D.new()
		tex.gradient = gradient
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.width = 32
		tex.height = 32
		_orb = tex
	return _orb


static func dot(ci: CanvasItem, pos: Vector2, radius: float, color: Color) -> void:
	ci.draw_texture_rect(orb(), Rect2(pos - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, color)


## Draws a ship, enemy or icon. `size` is the half-height in pixels, `shape`
## holds placeholder points in the -1..1 range, `flash` whitens it when hit.
static func unit(ci: CanvasItem, id: String, shape: PackedVector2Array, color: Color,
		size: float, pos := Vector2.ZERO, flash := 0.0, core := true) -> void:
	var sheet := strip(id)
	if sheet.texture != null:
		var tex: Texture2D = sheet.texture
		var frames: int = sheet.frames
		var frame_size := Vector2(tex.get_width() / float(frames), tex.get_height())
		var frame := (Time.get_ticks_msec() / FRAME_MSEC) % frames
		# Wide and tall art both end up covering about the same area.
		var box := frame_size * (size * 2.3 / sqrt(frame_size.x * frame_size.y))
		var tint := Color(1, 1, 1, color.a).lerp(Color(2.5, 2.5, 2.5, color.a), flash)
		ci.draw_texture_rect_region(tex, Rect2(pos - box * 0.5, box),
			Rect2(Vector2(frame * frame_size.x, 0), frame_size), tint)
		return
	var points := PackedVector2Array()
	for p in shape:
		points.append(pos + p * size)
	var fill := color.darkened(0.62).lerp(Color.WHITE, flash)
	ci.draw_colored_polygon(points, fill)
	points.append(points[0])
	ci.draw_polyline(points, Color(color, 0.25), 6.0, true)
	ci.draw_polyline(points, color.lerp(Color.WHITE, flash), 2.0, true)
	if core:
		dot(ci, pos, size * 0.28, color.lightened(0.45))


static func ngon(sides: int, inner := 1.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in sides:
		var r := inner if i % 2 == 1 else 1.0
		points.append(Vector2.from_angle(TAU * i / sides - PI / 2.0) * r)
	return points
