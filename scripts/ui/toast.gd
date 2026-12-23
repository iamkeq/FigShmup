class_name Toast
extends Control
## Small "unlocked" notices in the bottom-right corner, shown one at a time.

const TIME := 4.0
const BOX := Rect2(956, 612, 308, 92)

var _queue: Array[Dictionary] = []
var _age := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func push(ship_id: String, paint_id: String) -> void:
	_queue.append({"ship": ShipData.painted(ship_id, paint_id), "paint": paint_id})


func _process(delta: float) -> void:
	if _queue.is_empty():
		return
	if _age == 0.0:
		Sfx.play("special")
	_age += delta
	if _age > TIME:
		_queue.pop_front()
		_age = 0.0
	queue_redraw()


func _draw() -> void:
	if _queue.is_empty():
		return
	var ship: Dictionary = _queue[0].ship
	var slide := (1.0 - clampf(minf(_age, TIME - _age) * 5.0, 0.0, 1.0)) * 330.0
	var box := Rect2(BOX.position + Vector2(slide, 0), BOX.size)
	DeckKit.plate(self, box, false)
	draw_rect(Rect2(box.position + Vector2(0, 8), Vector2(4, box.size.y - 16)), ship.color)
	var at := box.position + Vector2(52, 46)
	UiKit.soft_glow(self, at, 46, ship.color)
	Art.unit(self, ship.art, ship.shape, ship.color, 30.0, at)
	var left := box.position + Vector2(104, 0)
	DeckKit.text(self, "NEW CRAFT UNLOCKED" if _queue[0].paint == "" else "NEW COLOR UNLOCKED",
		left + Vector2(0, 32), 13, DeckKit.GOLD, 600, 196)
	DeckKit.text(self, ship.name, left + Vector2(0, 56), 19, Color.WHITE, 700, 196)
	if _queue[0].paint != "":
		DeckKit.text(self, ShipData.find_paint(_queue[0].paint).name, left + Vector2(0, 77), 14, ship.color, 500, 196)
