class_name Boss
extends Enemy
## Guards the end of a map node. Cycles through the attack patterns of its
## current phase. The mega boss is the same thing, only bigger and longer.

const PATTERN_TIME := 5.0
const REST_TIME := 0.9
const BEAM_WARNING := 1.0
const BEAM_TIME := 0.8
const BEAM_HALF := 26.0
const MEGA_STRETCH := 1.85  # The mega boss is this much wider than it is tall.

var title := ""
var mega := false
var beams: Array[Vector2] = []  # x position, age

var _phases: Array = []
var _phase := 0
var _pattern_index := 0
var _pattern_clock := 0.0
var _resting := true
var _shot_timer := 0.0
var _turn := 0.0
var _heat := 1.0
var _guarded: Array = []
var _pylons: Array[Enemy] = []


func setup_boss(owner_world: World, data: Dictionary) -> void:
	world = owner_world
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	type = data.id
	title = data.name
	color = data.color
	shape = data.shape
	radius = data.radius
	mega = data.get("mega", false)
	hp = world.run.boss_health()
	max_hp = hp
	score = 12000 if mega else 1500
	position = Vector2(World.SIZE.x / 2.0, -60.0 - radius)
	_phases = data.phases
	_guarded = data.get("guarded", [])
	_art_id = "bosses/" + type
	_heat = 1.0 + world.run.sector * 0.12


func phase_count() -> int:
	return _phases.size()


func gap_to(point: Vector2) -> float:
	var offset := point - position
	if mega:
		offset.x /= MEGA_STRETCH
	return offset.length() - radius


func half_width() -> float:
	return radius * MEGA_STRETCH if mega else radius


func art_size() -> float:
	return radius * 1.4 if mega else radius * 1.12


func shielded() -> bool:
	return not _pylons.is_empty()


func take_damage(amount: float) -> void:
	if position.y < 60.0:
		return  # No free damage while it flies in.
	if shielded():
		_flash = maxf(_flash, 0.25)
		return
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
		if _phase in _guarded:
			_raise_shield()


## The boss can't be hurt until these are gone.
func _raise_shield() -> void:
	var count := 4 if mega else 2
	for i in count:
		var pylon := world.spawn("pylon", position)
		pylon._spin = TAU * i / count
		_pylons.append(pylon)
	world.show_banner("SHIELD UP\nDestroy the pylons")


func step(delta: float) -> void:
	_age += delta
	_flash = maxf(0.0, _flash - delta * 8.0)
	if shielded():
		_pylons = _pylons.filter(func(p: Variant) -> bool: return is_instance_valid(p) and not p.dead)
		if not shielded():
			world.fx.ring(position, color, 300.0)
			world.shake(6.0)
	_step_beams(delta)
	var sway := 60.0 if mega else 170.0
	var goal := Vector2(World.SIZE.x / 2.0 + sin(_age * 0.6) * sway, (190.0 if mega else 135.0) + sin(_age * 1.1) * 18.0)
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
	if not world.player.dead and gap_to(world.player.position) < world.player.hitbox() - radius * 0.2:
		world.player.hit(contact_damage())
	queue_redraw()


## Beams show where they will land first, then burn that column.
func _step_beams(delta: float) -> void:
	var player := world.player
	for i in range(beams.size() - 1, -1, -1):
		beams[i].y += delta
		if beams[i].y > BEAM_WARNING and not player.dead \
				and absf(player.position.x - beams[i].x) < BEAM_HALF + player.hitbox():
			player.hit(float(world.run.sector_info().shot_damage) * 1.2)
		if beams[i].y > BEAM_WARNING + BEAM_TIME:
			beams.remove_at(i)


func _draw() -> void:
	for beam in beams:
		var x := beam.x - position.x
		var top := -position.y
		if beam.y < BEAM_WARNING:
			var heat := beam.y / BEAM_WARNING
			draw_rect(Rect2(x - BEAM_HALF, top, BEAM_HALF * 2.0, World.SIZE.y), Color(1.0, 0.3, 0.4, 0.07 + heat * 0.12))
			for side: float in [-1.0, 1.0]:
				draw_line(Vector2(x + BEAM_HALF * side, top), Vector2(x + BEAM_HALF * side, top + World.SIZE.y), Color(1.0, 0.4, 0.5, 0.3 + heat * 0.5), 1.5)
		else:
			var width := BEAM_HALF * (1.0 - pow((beam.y - BEAM_WARNING) / BEAM_TIME, 4.0))
			draw_rect(Rect2(x - width, top, width * 2.0, World.SIZE.y), Color(1.0, 0.35, 0.55, 0.55))
			draw_rect(Rect2(x - width * 0.45, top, width * 0.9, World.SIZE.y), Color(1.0, 0.92, 0.96))
	super()
	if shielded():
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(half_width() / radius, 1.0))
		draw_circle(Vector2.ZERO, radius * 1.25, Color(0.4, 0.8, 1.0, 0.12))
		draw_arc(Vector2.ZERO, radius * 1.25, 0, TAU, 64, Color(0.5, 0.88, 1.0, 0.7 + sin(_age * 6.0) * 0.2), 3.0, true)
		draw_set_transform(Vector2.ZERO)
		for pylon in _pylons:
			if is_instance_valid(pylon):
				draw_line(Vector2.ZERO, pylon.position - position, Color(0.5, 0.88, 1.0, 0.25), 2.0)


## Fires one beat of a pattern and returns the seconds until the next beat.
func _attack_now(pattern: String) -> float:
	if world.jam > 0.0:
		return 0.3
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
				if mega:  # Out of its two big cannons.
					for side: float in [-1.0, 1.0]:
						var muzzle := position + Vector2(side * 0.7, 1.0) * radius
						world.bullets.add_hostile(muzzle, (world.player.position - muzzle).normalized() * (330.0 + i * 38.0), 7.0,
							world.run.sector_info().shot_damage, Color("ffd0f5"), "enemy_diamond")
				else:
					fire(to_player(), 380.0 + i * 38.0, 7.0, Color("ffd0f5"), "enemy_diamond")
			return 0.62
		"vortex":
			_turn += 0.17
			for i in 3:
				fire(Vector2.from_angle(_turn + TAU * i / 3.0), 170.0, 6.0, Color("8dfff2"), "enemy_diamond")
				fire(Vector2.from_angle(-_turn + TAU * i / 3.0), 215.0, 6.0, Color("d98bff"), "enemy_diamond")
			return 0.19
		"beams":
			# One where you are, and more around it.
			beams.append(Vector2(clampf(world.player.position.x, 40, World.SIZE.x - 40), 0.0))
			for i in 2 if mega else 1:
				beams.append(Vector2(randf_range(40, World.SIZE.x - 40), 0.0))
			return 1.75 if mega else 2.2
		"swarm":
			if world.enemies.size() < 14:
				for i in 4:
					world.spawn("swarmer", position + Vector2((i - 1.5) * 34.0, radius * 0.6))
			fire(to_player(), 260.0, 7.0)
			return 1.2
		"summon":
			if world.enemies.size() < 9:
				for i in 3:
					world.spawn("drone", Vector2(randf_range(60, 540), -30 - i * 30))
			for i in range(-1, 2):
				fire(to_player().rotated(i * 0.25), 220.0, 7.0)
			return 1.5
	return 1.0
