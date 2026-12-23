class_name Enemy
extends Node2D
## A regular enemy. Behaviour comes from its "ai" and "attack" in EnemyData.

var world: World
var type := ""
var color := Color.WHITE
var shape: PackedVector2Array
var hp := 1.0
var max_hp := 1.0
var radius := 16.0
var speed := 100.0
var score := 0
var elite := false
var dead := false
var burst := 0

var _ai := ""
var _attack := ""
var _fire_gap := 0.0
var _fire_timer := 0.0
var _age := 0.0
var _flash := 0.0
var _slot := Vector2.ZERO
var _aim := Vector2.DOWN
var _spin := 0.0
var _state := 0
var _art_id := ""


func setup(owner_world: World, id: String, pos: Vector2, is_elite: bool, slot_y: float) -> void:
	world = owner_world
	type = id
	elite = is_elite
	position = pos
	var data: Dictionary = EnemyData.ALL[id]
	var sector := world.run.sector
	color = data.color
	shape = data.shape
	radius = data.radius
	speed = float(data.speed) * (1.0 + sector * 0.05)
	score = data.score
	hp = float(data.hp) * float(world.run.sector_info().hp)
	_ai = data.ai
	_attack = data.get("attack", "")
	burst = data.get("burst", 0)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_fire_gap = float(data.fire) * (0.9 - sector * 0.11)
	if elite:
		hp *= 2.6
		radius *= 1.25
		score *= 3
		_fire_gap *= 0.72
	max_hp = hp
	_fire_timer = _fire_gap * randf_range(0.4, 1.0)
	_slot = Vector2(pos.x, slot_y)
	_art_id = "enemies/" + id
	if data.has("art"):
		_art_id = "enemies/" + String(data.art.pick_random())


func step(delta: float) -> void:
	_age += delta
	_flash = maxf(0.0, _flash - delta * 8.0)
	match _ai:
		"dive":
			position.y += speed * delta
			_try_fire(delta)
		"weave":
			position.y += speed * delta
			position.x = clampf(_slot.x + sin(_age * 2.4) * 90.0, radius, World.SIZE.x - radius)
			_try_fire(delta)
		"swarm":
			# Buzzes down while leaning toward the player.
			position.y += speed * delta
			var lean := clampf(world.player.position.x - position.x, -70.0, 70.0)
			position.x += (lean + sin(_age * 7.0 + _slot.x) * 110.0) * delta
			position.x = clampf(position.x, radius, World.SIZE.x - radius)
		"drift":
			position += Vector2(sin(_slot.x) * 40.0, speed) * delta
			rotation += delta * cos(_slot.x)
		"charge":
			_charge(delta)
		"hover":
			_hover(delta)
		"orbit":
			_orbit(delta)
	if position.y > World.SIZE.y + 50.0 or position.y < -160.0:
		dead = true
	if not dead and not world.player.dead \
			and position.distance_to(world.player.position) < radius * 0.75 + world.player.hitbox():
		world.player.hit(contact_damage())
		if not self is Boss:
			take_damage(60.0)
	queue_redraw()


## Distance from a point to the edge of the hull, negative when inside.
func gap_to(point: Vector2) -> float:
	return position.distance_to(point) - radius


func half_width() -> float:
	return radius


func art_size() -> float:
	return radius


func contact_damage() -> float:
	return float(world.run.sector_info().shot_damage) * 2.0


func take_damage(amount: float) -> void:
	if dead:
		return
	hp -= amount
	_flash = 1.0
	if hp <= 0.0:
		dead = true
		world.on_enemy_killed(self)


func fire(direction: Vector2, shot_speed: float, shot_radius := 6.0, tint := Color("ff5c8a"),
		art := "enemy") -> void:
	if world.jam > 0.0:
		return
	world.bullets.add_hostile(position, direction * shot_speed, shot_radius,
		world.run.sector_info().shot_damage, tint, art)


func to_player() -> Vector2:
	return (world.player.position - position).normalized()


func _can_fire() -> bool:
	return position.y > 0.0 and position.y < World.SIZE.y * 0.62 and not world.player.dead


func _try_fire(delta: float) -> void:
	_fire_timer -= delta
	if _fire_gap > 0.0 and _fire_timer <= 0.0 and _can_fire():
		_fire_timer = _fire_gap
		fire(to_player(), 215.0 + world.run.sector * 22.0)


func _charge(delta: float) -> void:
	# Slide in, lock on, then launch at where the player was.
	if _state == 0:
		position.y += 150.0 * delta
		_aim = _aim.slerp(to_player(), minf(1.0, delta * 6.0))
		if position.y > 110.0:
			_state = 1
			_age = 0.0
	elif _state == 1:
		_aim = _aim.slerp(to_player(), minf(1.0, delta * 4.0))
		if _age > 0.65:
			_state = 2
	else:
		position += _aim * speed * delta
		if position.x < -50.0 or position.x > World.SIZE.x + 50.0:
			dead = true
	rotation = _aim.angle() - PI / 2.0


## Circles the boss that called it.
func _orbit(delta: float) -> void:
	if world.boss == null:
		return
	_spin += delta * 0.9
	var goal := world.boss.position + Vector2.from_angle(_spin) * Vector2(world.boss.radius + 95.0, world.boss.radius * 0.5 + 75.0)
	goal = goal.clamp(Vector2(radius, radius + 60.0), World.SIZE - Vector2(radius, 250.0))
	position = position.move_toward(goal, 420.0 * delta)
	_try_fire(delta)


func _hover(delta: float) -> void:
	if _age > 14.0:
		position.y -= speed * 1.5 * delta  # Bored: leaves so a stage always ends.
		return
	var goal := _slot + Vector2(sin(_age * 0.9) * 55.0, sin(_age * 1.7) * 10.0)
	goal.x = clampf(goal.x, radius, World.SIZE.x - radius)
	position = position.move_toward(goal, speed * delta)
	if position.y < _slot.y - 25.0 or world.player.dead:
		return
	_fire_timer -= delta
	match _attack:
		"spin":
			if _fire_timer <= 0.0:
				_fire_timer = _fire_gap
				_spin += 0.42
				for i in 2:
					fire(Vector2.from_angle(_spin + PI * i), 170.0, 6.0, Color("d98bff"), "enemy_diamond")
		"fan":
			if _fire_timer <= 0.0:
				_fire_timer = _fire_gap
				for i in range(-1, 2):
					fire(to_player().rotated(i * 0.22), 230.0 + world.run.sector * 18.0)
		"snipe":
			if _fire_timer > 0.35:
				_aim = to_player()  # Aim locks just before the shot.
				rotation = _aim.angle() - PI / 2.0
			if _fire_timer <= 0.0:
				_fire_timer = _fire_gap
				for i in 3:
					fire(_aim, 520.0 + i * 45.0, 6.0, Color("ffd0f5"), "enemy_diamond")
		"bombs":
			if _fire_timer <= 0.0:
				_fire_timer = _fire_gap
				if world.enemies.size() < 22:
					world.spawn("mine", position + Vector2(-40, 24))
					world.spawn("mine", position + Vector2(40, 24))


func _draw() -> void:
	if _attack == "snipe" and _fire_timer < 1.1 and position.y >= _slot.y - 25.0:
		var heat := 1.0 - _fire_timer / 1.1
		draw_line(Vector2.ZERO, _aim.rotated(-rotation) * 900.0, Color(1, 0.4, 0.8, 0.12 + heat * 0.4), 1.0 + heat * 2.0)
	if elite:
		draw_arc(Vector2.ZERO, radius * 1.4, 0, TAU, 32, Color("ffd54a"), 2.0, true)
	if _ai == "orbit":
		draw_arc(Vector2.ZERO, radius * 1.5, 0, TAU, 32, Color(0.5, 0.88, 1.0, 0.65 + sin(_age * 8.0) * 0.3), 3.0, true)
	Art.unit(self, _art_id, shape, color, art_size(), Vector2.ZERO, _flash * (0.25 if self is Boss else 0.7))
	if hp < max_hp and not self is Boss and max_hp > 100.0:
		draw_set_transform(Vector2.ZERO, -rotation)
		draw_rect(Rect2(-radius, -radius - 12, radius * 2, 3), Color(1, 1, 1, 0.2))
		draw_rect(Rect2(-radius, -radius - 12, radius * 2 * hp / max_hp, 3), color)
