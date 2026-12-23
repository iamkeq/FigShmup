extends Node
## Plays whole runs with a simple dodging bot, much faster than real time.
##   godot --headless --path . res://tests/bot_run.tscn -- ship=interceptor runs=2 god=1 react=12
## react is how many frames pass between the bot's decisions; 12 is roughly human.
## god=1 stops the bot from dying, which checks that every stage can be finished.

const STEP := 1.0 / 60.0
const STAGE_LIMIT := 240.0  # Game seconds before a stage counts as stuck.

var world: World
var done := ""
var frame := 0
var react := 12
var choice := {}


func _ready() -> void:
	Save.enabled = false
	var args := {"ship": "interceptor", "runs": "1", "god": "0", "react": "12"}
	for arg in OS.get_cmdline_user_args():
		var pair := arg.split("=")
		if pair.size() == 2:
			args[pair[0]] = pair[1]
	react = maxi(1, int(args.react))
	world = World.new()
	add_child(world)
	world.set_process(false)
	world.player.control = _bot
	world.stage_cleared.connect(func() -> void: done = "clear")
	world.player_died.connect(func() -> void: done = "dead")
	var failed := false
	for i in int(args.runs):
		failed = not _play(args.ship, 100 + i, args.god == "1") or failed
	get_tree().quit(1 if failed else 0)


func _play(ship: String, run_seed: int, god: bool) -> bool:
	seed(run_seed)
	var run := RunState.new(ship, run_seed)
	var peak := 0
	var slowest := 0
	while true:
		if not run.is_boss_stage():
			run.route = SectorData.ROUTES.keys()[run.rng.randi_range(0, 3)]
		done = ""
		world.start_stage(run)
		var start := run.time
		var hull := run.hull
		while done == "" and run.time - start < STAGE_LIMIT:
			if god:
				run.hull = run.stats.hull
			var before := Time.get_ticks_usec()
			world.step(STEP)
			slowest = maxi(slowest, Time.get_ticks_usec() - before)
			peak = maxi(peak, world.bullets.hostile.size())
		var label := "boss" if run.is_boss_stage() else run.route
		print("%s %d-%d %-9s %5.1fs hull %3d>%3d" % [ship, run.sector + 1, run.stage + 1, label,
			run.time - start, hull, run.hull])
		if done == "":
			print("FAIL %s stuck in %d-%d" % [ship, run.sector + 1, run.stage + 1])
			return false
		if done == "dead":
			break
		var was_boss := run.is_boss_stage()
		if was_boss:
			run.heal(run.stats.hull * 0.35)
		if run.route == "supply" and not was_boss:
			run.heal(40.0)
		else:
			var picks := UpgradeData.roll(run.rng, run.upgrades, 3, was_boss or run.route == "elite")
			run.add_upgrade(picks[0].id)
		if not run.advance():
			done = "won"
			break
	print("RESULT %s seed=%d %s sector=%d time=%.0fs score=%d kills=%d peak_shots=%d worst_step=%.1fms" % [
		ship, run_seed, done, mini(run.sector + 1, 5), run.time, run.score, run.kills, peak, slowest / 1000.0])
	return true


func _bot() -> Dictionary:
	frame += 1
	if frame % react != 0 and not choice.is_empty():
		choice.special = false
		return choice
	var me := world.player.position
	var push := Vector2.ZERO
	for shot in world.bullets.hostile:
		var ahead := shot.pos + shot.vel * 0.22
		for point: Vector2 in [shot.pos, ahead]:
			var away := me - point
			var distance := maxf(away.length(), 4.0)
			if distance < 85.0:
				push += away / distance * (85.0 - distance) / 14.0
	for enemy in world.enemies:
		var away := me - enemy.position
		if away.length() < enemy.radius + 90.0:
			push += away.normalized() * 5.0
	var reach: float = world.run.stats.range
	var target := world.nearest_enemy(me)
	var goal := Vector2(300, 590)
	if target != null:
		goal.x = target.position.x
		goal.y = clampf(target.position.y + reach * 0.8, 330, 600)
	push += (goal - me).limit_length(60.0) / 60.0
	choice = {"move": push.limit_length(1.0), "fire": true, "focus": false,
		"special": target != null}
	return choice
