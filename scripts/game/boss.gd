class_name Boss
extends Enemy
## Sector boss. Cycles through the attack patterns of its current phase.

const PATTERN_TIME := 5.0
const REST_TIME := 0.9

var title := ""

var _phases: Array = []
var _phase := 0
var _pattern_index := 0
var _pattern_clock := 0.0
var _resting := true
var _shot_timer := 0.0
var _turn := 0.0
var _heat := 1.0


func setup_boss(owner_world: World, data: Dictionary) -> void:
	world = owner_world
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	type = data.id
	title = data.name
	color = data.color
	shape = data.shape
	radius = data.radius
	hp = data.hp
	max_hp = hp
	score = 3000
	position = Vector2(World.SIZE.x / 2.0, -90)
	_phases = data.phases
	_art_id = "bosses/" + type
	_heat = 1.05 + world.run.sector * 0.2


func phase_count() -> int:
	return _phases.size()


func take_damage(amount: float) -> void:
	if position.y < 60.0:
		return  # No free damage while it flies in.
	super(amount)
	if dead:
		return
	var phase := clampi(int((1.0 - hp / max_hp) * _phases.size()), 0, _phases.size() - 1)
	if phase > _phase:
		_phase = phase
		_pattern_index = 0
		_pattern_clock = 0.0
		_resting = true
		world.bullets.clear_hostile(position, 5000.0)
		world.fx.ring(position, color, 420.0)
		world.shake(8.0)
		Sfx.play("warning")


func step(delta: float) -> void:
	_age += delta
	_flash = maxf(0.0, _flash - delta * 8.0)
	var goal := Vector2(World.SIZE.x / 2.0 + sin(_age * 0.6) * 170.0, 135.0 + sin(_age * 1.1) * 18.0)
	position = position.move_toward(goal, 130.0 * delta)
	if position.y > 90.0 and not world.player.dead:
		_pattern_clock += delta
		if _resting:
			if _pattern_clock > REST_TIME:
				_resting = false
				_pattern_clock = 0.0
				_shot_timer = 0.0
		else:
			_shot_timer -= delta
			if _shot_timer <= 0.0:
				var patterns: Array = _phases[_phase]
				_shot_timer = _attack_now(patterns[_pattern_index % patterns.size()]) / _heat
			if _pattern_clock > PATTERN_TIME:
				_resting = true
				_pattern_clock = 0.0
				_pattern_index += 1
	if not world.player.dead and position.distance_to(world.player.position) < radius * 0.8 + world.player.hitbox():
		world.player.hit(contact_damage())
	queue_redraw()


## Fires one beat of a pattern and returns the seconds until the next beat.
func _attack_now(pattern: String) -> float:
	var pace := 1.0 + world.run.sector * 0.07
	match pattern:
		"fan":
			for i in range(-3, 4):
				fire(to_player().rotated(i * 0.17), 235.0 * pace, 7.0)
			return 0.85
		"ring":
			_turn += 0.13
			for i in 20:
				fire(Vector2.from_angle(TAU * i / 20.0 + _turn), 175.0 * pace, 7.0, Color("ff9d5c"), "enemy_fire")
			return 0.95
		"spiral":
			_turn += 0.23
			for i in 3:
				fire(Vector2.from_angle(_turn + TAU * i / 3.0), 185.0 * pace, 6.0, Color("d98bff"), "enemy_diamond")
			return 0.09
		"cross":
			_turn += 0.055
			for i in 4:
				fire(Vector2.from_angle(_turn + TAU * i / 4.0), 260.0, 6.0, Color("ff7be5"), "enemy_diamond")
				fire(Vector2.from_angle(-_turn * 0.7 + TAU * i / 4.0), 150.0, 6.0, Color("ffb35c"))
			return 0.17
		"wall":
			# A row of shots with one gap to slip through.
			var gap := randf_range(90, World.SIZE.x - 90)
			var x := 12.0
			while x < World.SIZE.x:
				if absf(x - gap) > 62.0:
					world.bullets.add_hostile(Vector2(x, -10), Vector2(0, 190), 7.0,
						world.run.sector_info().shot_damage, Color("ffd45c"), "enemy_fire")
				x += 32.0
			return 1.7
		"rain":
			world.bullets.add_hostile(Vector2(randf_range(0, World.SIZE.x), -10),
				Vector2(randf_range(-35, 35), randf_range(170, 270)), 7.0,
				world.run.sector_info().shot_damage, Color("ffa05c"), "enemy_fire")
			return 0.085
		"lance":
			for i in 5:
				fire(to_player(), 380.0 + i * 38.0, 7.0, Color("ffd0f5"), "enemy_diamond")
			return 0.62
		"summon":
			if world.enemies.size() < 9:
				for i in 3:
					world.spawn("drone", Vector2(randf_range(60, 540), -30 - i * 30))
			for i in range(-1, 2):
				fire(to_player().rotated(i * 0.25), 220.0, 7.0)
			return 1.5
	return 1.0
