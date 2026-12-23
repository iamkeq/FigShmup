class_name World
extends Node2D
## The playfield. Owns every object in a stage and steps them in a fixed order,
## which is also what lets the bot test run the game faster than real time.

signal stage_cleared
signal player_died

const SIZE := Vector2(600, 720)
const BANNER_TIME := 2.4

var run: RunState
var running := false
var player: Player
var enemies: Array[Enemy] = []
var bullets: Bullets
var pickups: Pickups
var fx: Fx
var boss: Boss
var jam := 0.0  # Seconds left in which enemies cannot shoot.
var banner := ""
var banner_time := 0.0

var _backdrop: Backdrop
var _enemy_layer: Node2D
var _queue: Array[Dictionary] = []
var _clock := 0.0
var _clear_timer := 0.0
var _dead_timer := 0.0
var _boss_timer := 0.0
var _boss_sent := false
var _shake := 0.0
var _origin := Vector2.ZERO


func _ready() -> void:
	_origin = position
	_backdrop = Backdrop.new()
	pickups = Pickups.new()
	_enemy_layer = Node2D.new()
	player = Player.new()
	bullets = Bullets.new()
	fx = Fx.new()
	for node: Node2D in [_backdrop, pickups, _enemy_layer, player, bullets, fx]:
		add_child(node)
	pickups.world = self
	player.world = self
	bullets.world = self
	player.visible = false


func _process(delta: float) -> void:
	_backdrop.step(delta)
	if running:
		step(minf(delta, 1.0 / 30.0))


## Shows a run in the side panels while its map is open.
func preview(state: RunState) -> void:
	run = state
	clear()
	player.begin(run)
	player.visible = false


func start_stage(state: RunState) -> void:
	run = state
	clear()
	_backdrop.set_sector(run.sector, run.sector_info().color)
	player.begin(run)
	player.visible = true
	_clock = 0.0
	jam = 0.0
	_clear_timer = 0.0
	_dead_timer = 0.0
	_boss_timer = 0.0
	_boss_sent = false
	_queue = WaveBuilder.build(run)
	if not run.is_mega():
		show_banner("%s\n%s" % [run.sector_info().name.to_upper(), run.node_info().name])
	running = true


func clear() -> void:
	for enemy in enemies:
		enemy.queue_free()
	enemies.clear()
	boss = null
	bullets.clear()
	pickups.clear()
	fx.clear()


func step(delta: float) -> void:
	_clock += delta
	run.time += delta
	jam = maxf(0.0, jam - delta)
	banner_time = maxf(0.0, banner_time - delta)
	player.step(delta)
	for enemy: Enemy in enemies.duplicate():
		if not enemy.dead:
			enemy.step(delta)
	bullets.step(delta)
	pickups.step(delta)
	fx.step(delta)
	_remove_dead()
	_spawn_due()
	_check_end(delta)
	_shake = maxf(0.0, _shake - delta * 24.0)
	position = _origin + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake


func show_banner(text: String) -> void:
	banner = text
	banner_time = BANNER_TIME


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func spawn(type: String, pos: Vector2, elite := false, slot_y := 150.0) -> Enemy:
	var enemy := Enemy.new()
	_enemy_layer.add_child(enemy)
	enemy.setup(self, type, pos, elite, slot_y)
	enemies.append(enemy)
	return enemy


func nearest_enemy(from: Vector2, max_distance := 2000.0) -> Enemy:
	var best: Enemy = null
	var best_distance := max_distance * max_distance
	for enemy in enemies:
		if enemy.dead or enemy.position.y < -enemy.radius:
			continue
		var distance := from.distance_squared_to(enemy.position)
		if distance < best_distance:
			best_distance = distance
			best = enemy
	return best


## A player shot landing: rolls the critical, then splash and chain upgrades.
func shot_hit(enemy: Enemy, damage: float) -> void:
	if randf() < float(run.stats.crit):
		damage *= 2.5
		fx.burst(enemy.position, Color.WHITE, 5, 160.0)
	var at := enemy.position
	enemy.take_damage(damage)
	Sfx.play("hit")
	var blast: float = run.stats.blast
	if blast > 0.0:
		for other in enemies:
			if other != enemy and not other.dead and at.distance_to(other.position) < 80.0 + other.radius:
				other.take_damage(damage * blast)
	var arcs: int = run.stats.chain
	if arcs > 0:
		for other in enemies:
			if arcs <= 0:
				break
			if other != enemy and not other.dead and at.distance_to(other.position) < 190.0:
				fx.bolt(at, other.position, Color("9ff3ff"))
				other.take_damage(damage * 0.4)
				arcs -= 1


func damage_area(center: Vector2, radius: float, damage: float) -> void:
	for enemy in enemies:
		if not enemy.dead and enemy.gap_to(center) < radius:
			enemy.take_damage(damage)


func on_enemy_killed(enemy: Enemy) -> void:
	run.kills += 1
	run.score += int(enemy.score * (1.0 + run.sector * 0.25))
	var nanites: int = run.stats.repair_kills
	if nanites > 0 and run.kills % 10 == 0:
		run.heal(4.0 * nanites)
	if enemy is Boss:
		boss = null
		bullets.clear_hostile(enemy.position, 5000.0)
		for other in enemies:
			if other != enemy and not other.dead:
				other.take_damage(1e9)
		fx.explosion(enemy.position, enemy.color, 90, 520.0)
		shake(16.0)
		Sfx.play("boom")
		pickups.drop(enemy.position, 20, 0)
		return
	if enemy.burst > 0 and not _boss_sent:
		for i in enemy.burst:
			enemy.fire(Vector2.from_angle(TAU * i / enemy.burst), 150.0, 6.0, enemy.color, "enemy_fire")
	fx.explosion(enemy.position, enemy.color, int(8 + enemy.radius * 0.6), 220.0)
	shake(enemy.radius * 0.08)
	Sfx.play("explode")
	var drops: float = 1.0 if _boss_sent else float(run.node_info().drops)
	var scrap := 1 + int(enemy.radius / 16.0) + (2 if enemy.elite else 0)
	var repair := 1 if randf() < (0.2 if enemy.elite else 0.035) * drops else 0
	pickups.drop(enemy.position, int(scrap * drops), repair)


func on_player_died() -> void:
	fx.explosion(player.position, player.color, 70, 380.0)
	shake(14.0)
	Sfx.play("boom")
	player.visible = false
	_dead_timer = 1.4


func _remove_dead() -> void:
	for i in range(enemies.size() - 1, -1, -1):
		if enemies[i].dead:
			enemies[i].queue_free()
			enemies.remove_at(i)


func _spawn_due() -> void:
	# Nothing left to fight: bring the next wave forward.
	if enemies.is_empty() and not _queue.is_empty() and _clock > 2.0:
		_clock = maxf(_clock, float(_queue[0].time) - 0.4)
	while not _queue.is_empty() and float(_queue[0].time) <= _clock:
		var entry: Dictionary = _queue.pop_front()
		spawn(entry.type, entry.pos, entry.elite, entry.slot_y)


## Once the waves are gone: a warning, then the boss that guards this node.
func _call_boss(delta: float) -> void:
	if _boss_timer == 0.0:
		show_banner("WARNING\n%s" % run.node.boss.name)
		Sfx.play("warning")
	_boss_timer += delta
	if _boss_timer > 2.2:
		_boss_sent = true
		boss = Boss.new()
		_enemy_layer.add_child(boss)
		boss.setup_boss(self, run.node.boss)
		enemies.append(boss)


func _check_end(delta: float) -> void:
	if _dead_timer > 0.0:
		_dead_timer -= delta
		if _dead_timer <= 0.0:
			running = false
			player_died.emit()
		return
	if player.dead or not enemies.is_empty() or not _queue.is_empty():
		return
	if not _boss_sent:
		_call_boss(delta)
		return
	if _clear_timer == 0.0:
		bullets.clear_hostile(player.position, 5000.0)
		pickups.collect_all()
	_clear_timer += delta
	if _clear_timer > 1.6:
		running = false
		stage_cleared.emit()
