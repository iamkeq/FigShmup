class_name Player
extends Node2D
## The player's craft: movement, guns, drones, shield and the five specials.

const SHIELD_DELAY := 2.5
const DASH_TIME := 0.18

var world: World
var run: RunState
var color := Color.WHITE
var shield := 0.0
var special_timer := 0.0
var dead := false
## The bot test sets this to a function returning move, fire, focus and special.
var control := Callable()

var _fire_timer := 0.0
var _drone_timer := 0.0
var _invulnerable := 0.0
var _since_hit := 10.0
var _overdrive := 0.0
var _beam := 0.0
var _dash := 0.0
var _dash_direction := Vector2.UP
var _focus := false
var _flash := 0.0
var _age := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func begin(state: RunState) -> void:
	run = state
	color = run.ship.color
	position = Vector2(World.SIZE.x / 2.0, World.SIZE.y - 110.0)
	shield = run.stats.shield
	special_timer = 0.0
	dead = false
	_invulnerable = 1.5
	_overdrive = 0.0
	_beam = 0.0
	_dash = 0.0
	_fire_timer = 0.0


func hitbox() -> float:
	return run.stats.hitbox


func step(delta: float) -> void:
	if dead:
		return
	_age += delta
	_since_hit += delta
	_invulnerable = maxf(0.0, _invulnerable - delta)
	_flash = maxf(0.0, _flash - delta * 5.0)
	_overdrive = maxf(0.0, _overdrive - delta)
	special_timer = maxf(0.0, special_timer - delta)
	if _since_hit > SHIELD_DELAY:
		shield = minf(run.stats.shield, shield + float(run.stats.shield_regen) * delta)

	var input := _read_input()
	_focus = input.focus
	_move(input.move, delta)
	_fire_timer -= delta * (2.0 if _overdrive > 0.0 else 1.0)
	_drone_timer -= delta * (2.0 if _overdrive > 0.0 else 1.0)
	if input.fire and _dash <= 0.0:
		_fire_guns()
	if input.special and special_timer <= 0.0:
		_use_special(input.move)
	if _beam > 0.0:
		_burn(delta)
	queue_redraw()


## Returns true when the hit counted, false while invulnerable.
func hit(damage: float) -> bool:
	if dead or _invulnerable > 0.0:
		return false
	_since_hit = 0.0
	_invulnerable = 0.7
	_flash = 1.0
	var absorbed := minf(shield, damage)
	shield -= absorbed
	run.hull -= damage - absorbed
	world.shake(5.0)
	world.fx.burst(position, color, 14, 240.0)
	Sfx.play("hurt")
	if run.hull <= 0.0:
		if run.revives_used < int(run.stats.revives):
			run.revives_used += 1
			run.hull = float(run.stats.hull) * 0.5
			_invulnerable = 3.0
			world.bullets.clear_hostile(position, 5000.0)
			world.fx.ring(position, Color("ffb35c"), 400.0)
			world.show_banner("PHOENIX CORE")
		else:
			run.hull = 0.0
			dead = true
			world.on_player_died()
	return true


func graze(at: Vector2) -> void:
	run.score += 10
	special_timer = maxf(0.0, special_timer - float(run.stats.graze_charge))
	world.fx.spark(at, Color.WHITE)


func special_ratio() -> float:
	return 1.0 - special_timer / maxf(0.1, float(run.stats.special_cooldown))


func _read_input() -> Dictionary:
	if control.is_valid():
		return control.call()
	return {
		"move": Input.get_vector("move_left", "move_right", "move_up", "move_down"),
		"fire": Input.is_action_pressed("fire"),
		"focus": Input.is_action_pressed("focus"),
		"special": Input.is_action_just_pressed("special"),
	}


func _move(direction: Vector2, delta: float) -> void:
	if _dash > 0.0:
		_dash -= delta
		position += _dash_direction * 1050.0 * delta
		world.bullets.clear_hostile(position, 55.0)
		world.damage_area(position, 34.0, 900.0 * _special_damage() * delta)
		world.fx.spark(position, color)
	else:
		position += direction * float(run.stats.speed) * (0.45 if _focus else 1.0) * delta
	var margin: float = run.stats.size
	position = position.clamp(Vector2(margin, margin), World.SIZE - Vector2(margin, margin))


func _fire_guns() -> void:
	var stats := run.stats
	if _fire_timer <= 0.0:
		_fire_timer = 1.0 / float(stats.fire_rate)
		var base_count: int = stats.projectiles
		var count: int = base_count + int(stats.volley)
		# Each Split Muzzle adds 35% to the whole volley, however many shots it has.
		var damage := float(stats.damage) * base_count * (1.0 + 0.35 * int(stats.volley)) / count
		var spread := deg_to_rad(float(stats.spread) + 3.0 * int(stats.volley))
		for i in count:
			var offset := i - (count - 1) / 2.0
			var angle := offset * (spread / maxf(1.0, count - 1.0))
			_shoot(position + Vector2(offset * float(stats.gap), -float(stats.size) * 0.7), angle, damage)
		for i in int(stats.side_shots):
			for side: float in [-1.0, 1.0]:
				_shoot(position + Vector2(side * 16, 0), side * (0.4 + 0.3 * i), float(stats.damage) * 0.5)
		Sfx.play("shoot")
	var drones: int = stats.drones
	if drones > 0 and _drone_timer <= 0.0:
		_drone_timer = 0.3
		for i in drones:
			var from := position + _drone_offset(i, drones)
			var target := world.nearest_enemy(from)
			var aim := (target.position - from).normalized() if target != null else Vector2.UP
			world.bullets.add_friendly(from, aim * 720.0, 4.0, 9.0 * run.damage_scale(), 900.0,
				Color("fff3a8"), int(stats.pierce), 4.0, "drone")


func _shoot(from: Vector2, angle: float, damage: float) -> void:
	var stats := run.stats
	world.bullets.add_friendly(from, Vector2.UP.rotated(angle) * float(stats.bullet_speed),
		stats.bullet_radius, damage, stats.range, color, stats.pierce, stats.homing, run.ship.id)


func _drone_offset(index: int, count: int) -> Vector2:
	return Vector2.from_angle(_age * 1.8 + TAU * index / count) * Vector2(56, 34)


func _special_damage() -> float:
	return run.damage_scale() * float(run.stats.special_power)


func _use_special(direction: Vector2) -> void:
	special_timer = run.stats.special_cooldown
	var power: float = run.stats.special_power
	Sfx.play("special")
	match String(run.ship.special):
		"overdrive":
			_overdrive = 4.0 * power
			world.fx.ring(position, color, 90.0)
		"dash":
			_dash = DASH_TIME * (1.0 + (power - 1.0) * 0.5)
			_dash_direction = direction.normalized() if direction.length() > 0.1 else Vector2.UP
			_invulnerable = maxf(_invulnerable, _dash + 0.45)
		"aegis":
			var reach := 210.0 * sqrt(power)
			world.bullets.clear_hostile(position, reach)
			world.damage_area(position, reach, 260.0 * _special_damage())
			world.fx.ring(position, color, reach)
			world.shake(7.0)
			_invulnerable = maxf(_invulnerable, 1.2)
		"beam":
			_beam = 1.6
		"swarm":
			for i in 14:
				var angle := lerpf(-1.3, 1.3, i / 13.0)
				world.bullets.add_friendly(position, Vector2.UP.rotated(angle) * 460.0, 6.0,
					42.0 * _special_damage(), 1500.0, Color("ffb35c"), 0, 7.0, "swarm")


func _burn(delta: float) -> void:
	_beam -= delta
	for enemy in world.enemies:
		if not enemy.dead and enemy.position.y < position.y \
				and absf(enemy.position.x - position.x) < enemy.half_width() + 20.0:
			enemy.take_damage(420.0 * _special_damage() * delta)
	world.shake(2.0)


func _draw() -> void:
	if run == null:
		return
	if _beam > 0.0:
		var pulse := 1.0 + sin(_age * 60.0) * 0.12
		draw_rect(Rect2(-22 * pulse, -position.y, 44 * pulse, position.y - 20), Color(color, 0.35))
		draw_rect(Rect2(-9 * pulse, -position.y, 18 * pulse, position.y - 20), Color.WHITE)
	var size: float = run.stats.size
	if _overdrive > 0.0:
		_aura("fx/charge", Vector2.ZERO, size * 2.6, 0.55)
	var flame := size * randf_range(0.5, 0.9)
	Art.dot(self, Vector2(0, size * 1.05), flame * 0.6, Color("ff9d4a") if _overdrive <= 0.0 else Color("ff4fd8"))
	if shield > 1.0:
		var strength := shield / maxf(1.0, float(run.stats.shield))
		draw_arc(Vector2.ZERO, size * 1.35, 0, TAU, 40, Color(0.5, 0.85, 1.0, 0.15 + strength * 0.35), 2.0, true)
	var blink := _invulnerable > 0.0 and fmod(_age, 0.14) < 0.07
	Art.unit(self, "ships/" + String(run.ship.id), run.ship.shape,
		Color(color, 0.45) if blink else color, size, Vector2.ZERO, _flash)
	var drones: int = run.stats.drones
	for i in drones:
		Art.unit(self, "ships/drone", Art.ngon(4), Color("ffe45c"), 10.0, _drone_offset(i, drones))
	if _dash > 0.0 or (_invulnerable > 0.0 and run.ship.special == "dash" and special_ratio() < 0.12):
		_aura("fx/dash", Vector2.ZERO, size * 2.8, 0.6)
	if _beam > 0.0:
		_aura("fx/charge", Vector2(0, -size), size * 1.7, 1.0)
	# The part that can actually be hit.
	draw_circle(Vector2.ZERO, hitbox() + 1.5, Color(0, 0, 0, 0.8))
	draw_circle(Vector2.ZERO, hitbox(), Color.WHITE if _focus else Color(color.lightened(0.6), 0.85))


func _aura(id: String, at: Vector2, half: float, alpha: float) -> void:
	var tex := Art.texture(id)
	if tex == null:
		return
	draw_set_transform(at, _age * 5.0)
	draw_texture_rect(tex, Rect2(-half, -half, half * 2.0, half * 2.0), false, Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO)
