class_name Bullets
extends Node2D
## All shots from both sides. Kept as plain data in two lists and drawn here,
## because hundreds of separate nodes would be far slower.


class Shot:
	var pos: Vector2
	var vel: Vector2
	var radius := 5.0
	var damage := 10.0
	var life := 5.0
	var color := Color.WHITE
	var pierce := 0
	var homing := 0.0
	var hit_ids: Array[int] = []
	var grazed := false


var world: World
var friendly: Array[Shot] = []
var hostile: Array[Shot] = []


func add_friendly(pos: Vector2, vel: Vector2, radius: float, damage: float, reach: float,
		color: Color, pierce := 0, homing := 0.0) -> void:
	var shot := Shot.new()
	shot.pos = pos
	shot.vel = vel
	shot.radius = radius
	shot.damage = damage
	shot.life = reach / maxf(1.0, vel.length())
	shot.color = color
	shot.pierce = pierce
	shot.homing = homing
	friendly.append(shot)


func add_hostile(pos: Vector2, vel: Vector2, radius: float, damage: float, color: Color) -> void:
	var shot := Shot.new()
	shot.pos = pos
	shot.vel = vel
	shot.radius = radius
	shot.damage = damage
	shot.life = 12.0
	shot.color = color
	hostile.append(shot)


func clear() -> void:
	friendly.clear()
	hostile.clear()
	queue_redraw()


func clear_hostile(center: Vector2, radius: float) -> void:
	for shot in hostile:
		if shot.pos.distance_to(center) < radius:
			shot.life = 0.0
			world.fx.spark(shot.pos, shot.color)


func step(delta: float) -> void:
	_step_friendly(delta)
	_step_hostile(delta)
	queue_redraw()


func _step_friendly(delta: float) -> void:
	var bounds := Rect2(-20, -20, World.SIZE.x + 40, World.SIZE.y + 40)
	var kept: Array[Shot] = []
	for shot in friendly:
		shot.life -= delta
		if shot.homing > 0.0:
			var target := world.nearest_enemy(shot.pos, 420.0)
			if target != null and not shot.hit_ids.has(target.get_instance_id()):
				var wanted := (target.position - shot.pos).angle()
				var angle := rotate_toward(shot.vel.angle(), wanted, shot.homing * delta)
				shot.vel = Vector2.from_angle(angle) * shot.vel.length()
		var from := shot.pos
		shot.pos += shot.vel * delta
		for enemy in world.enemies:
			if enemy.dead or enemy.position.y < -enemy.radius:
				continue
			var closest := Geometry2D.get_closest_point_to_segment(enemy.position, from, shot.pos)
			var reach := enemy.radius + shot.radius
			if closest.distance_squared_to(enemy.position) > reach * reach:
				continue
			if shot.hit_ids.has(enemy.get_instance_id()):
				continue
			world.fx.spark(closest, shot.color)
			world.shot_hit(enemy, shot.damage)
			if shot.pierce <= 0:
				shot.life = 0.0
				break
			shot.pierce -= 1
			shot.hit_ids.append(enemy.get_instance_id())
		if shot.life > 0.0 and bounds.has_point(shot.pos):
			kept.append(shot)
	friendly = kept


func _step_hostile(delta: float) -> void:
	var bounds := Rect2(-20, -40, World.SIZE.x + 40, World.SIZE.y + 60)
	var player := world.player
	var kept: Array[Shot] = []
	for shot in hostile:
		shot.life -= delta
		shot.pos += shot.vel * delta
		if shot.life <= 0.0 or not bounds.has_point(shot.pos):
			continue
		if not player.dead:
			var distance := shot.pos.distance_to(player.position)
			if distance < shot.radius * 0.75 + player.hitbox():
				if player.hit(shot.damage):
					continue
			elif not shot.grazed and distance < shot.radius + 24.0:
				shot.grazed = true
				player.graze(shot.pos)
		kept.append(shot)
	hostile = kept


func _draw() -> void:
	var tex := Art.texture("bullets/player")
	for shot in friendly:
		if tex != null:
			_sprite(tex, shot, shot.radius * 2.4)
		else:
			var tail := shot.vel.normalized() * shot.radius * 2.6
			draw_line(shot.pos - tail, shot.pos + tail, Color(shot.color, 0.75), shot.radius)
	tex = Art.texture("bullets/enemy")
	for shot in hostile:
		if tex != null:
			_sprite(tex, shot, shot.radius * 1.6)
		else:
			Art.dot(self, shot.pos, shot.radius * 1.9, shot.color)
	if tex == null:
		for shot in hostile:
			Art.dot(self, shot.pos, shot.radius * 0.95, Color.WHITE)
	draw_set_transform(Vector2.ZERO)


## Shot art is drawn facing up.
func _sprite(tex: Texture2D, shot: Shot, half: float) -> void:
	draw_set_transform(shot.pos, shot.vel.angle() + PI / 2.0)
	draw_texture_rect(tex, Rect2(-half, -half, half * 2, half * 2), false)
