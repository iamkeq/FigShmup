class_name Backdrop
extends Node2D
## Scrolling space. Uses assets/backgrounds/sector_<1-5> when present
## (a vertically tiling image), otherwise a gradient with three star layers.

## Used when a sector has no "shade" of its own.
const SHADE := Color(0.52, 0.52, 0.58)

var _stars: Array[Vector3] = []  # x, y, depth
var _tint := Color("1c3f66")
var _sector := 0
var _scroll := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for i in 130:
		_stars.append(Vector3(randf() * World.SIZE.x, randf() * World.SIZE.y, randf_range(0.2, 1.0)))


func set_sector(index: int, tint: Color) -> void:
	_sector = index
	_tint = tint


func step(delta: float) -> void:
	_scroll += delta * 70.0
	for i in _stars.size():
		var star := _stars[i]
		star.y += delta * (30.0 + 230.0 * star.z * star.z)
		if star.y > World.SIZE.y:
			star.y = 0.0
			star.x = randf() * World.SIZE.x
		_stars[i] = star
	queue_redraw()


func _draw() -> void:
	var tex := Art.texture("backgrounds/sector_%d" % (_sector + 1))
	if tex != null:
		var height: float = World.SIZE.x * tex.get_height() / tex.get_width()
		var shade: Color = SectorData.ALL[_sector].get("shade", SHADE)
		var y := fmod(_scroll, height) - height
		while y < World.SIZE.y:
			draw_texture_rect(tex, Rect2(0, y, World.SIZE.x, height), false, shade)
			y += height
		return
	var top := _tint.darkened(0.45)
	var bottom := Color("05060d")
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(World.SIZE.x, 0), World.SIZE, Vector2(0, World.SIZE.y)]),
		PackedColorArray([top, top, bottom, bottom]))
	for star in _stars:
		Art.dot(self, Vector2(star.x, star.y), 0.8 + star.z * 1.8, Color(0.8, 0.9, 1.0, 0.2 + star.z * 0.55))
