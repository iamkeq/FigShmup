class_name Pickups
extends Node2D
## Scrap (score, and a little special charge) and repair kits.


class Item:
	var pos: Vector2
	var vel: Vector2
	var repair := false
	var pulled := false


var world: World
var items: Array[Item] = []


func drop(at: Vector2, scrap: int, repairs: int) -> void:
	for i in scrap + repairs:
		var item := Item.new()
		item.pos = at.clamp(Vector2(10, 10), World.SIZE - Vector2(10, 10))
		item.vel = Vector2.from_angle(randf() * TAU) * randf_range(30, 130)
		item.repair = i >= scrap
		items.append(item)


func clear() -> void:
	items.clear()
	queue_redraw()


func collect_all() -> void:
	for item in items:
		item.pulled = true


func step(delta: float) -> void:
	var player := world.player
	var kept: Array[Item] = []
	for item in items:
		var distance := item.pos.distance_to(player.position)
		if not player.dead and distance < float(world.run.stats.magnet):
			item.pulled = true
		if item.pulled and not player.dead:
			item.pos = item.pos.move_toward(player.position, 620.0 * delta)
			if distance < 22.0:
				_collect(item)
				continue
		else:
			item.vel = item.vel.lerp(Vector2(0, 85), minf(1.0, delta * 2.0))
			item.pos += item.vel * delta
			item.pos.x = clampf(item.pos.x, 8, World.SIZE.x - 8)
		if item.pos.y < World.SIZE.y + 20.0:
			kept.append(item)
	items = kept
	queue_redraw()


func _collect(item: Item) -> void:
	Sfx.play("pickup")
	if item.repair:
		world.run.heal(15.0)
		world.fx.ring(world.player.position, Color("6dffb0"), 50.0)
	else:
		world.run.score += 25
		world.player.special_timer = maxf(0.0, world.player.special_timer - 0.08)


func _draw() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for item in items:
		if item.repair:
			Art.unit(self, "pickups/repair", PackedVector2Array([Vector2(-1, -1), Vector2(1, -1),
				Vector2(1, 1), Vector2(-1, 1)]), Color("6dffb0"), 15.0, item.pos)
		elif Art.texture("pickups/scrap") != null:
			Art.unit(self, "pickups/scrap", PackedVector2Array(), Color.WHITE, 10.0, item.pos)
		else:
			Art.dot(self, item.pos, 6.0, Color("7fe9ff"))
