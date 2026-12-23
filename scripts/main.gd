extends Node
## Game flow: title, ship select, then route > stage > upgrade until the run ends.

var world: World
var hud: Hud
var run: RunState

var _ui: CanvasLayer
var _menu: MenuScreen
var _paused := false


func _ready() -> void:
	world = World.new()
	world.position = Vector2(340, 0)
	add_child(world)
	_ui = CanvasLayer.new()
	add_child(_ui)
	hud = Hud.new()
	hud.world = world
	hud.best_score = Save.read("best_score", 0)
	_ui.add_child(hud)
	world.stage_cleared.connect(_on_stage_cleared)
	world.player_died.connect(_finish.bind(false))
	show_title()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if _paused:
			_resume("resume")
		elif world.running:
			_pause()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and world != null and world.running and not _paused:
		_pause()


func show_title() -> void:
	world.clear()
	world.run = null
	world.player.visible = false
	var best: int = Save.read("best_score", 0)
	var line := "Five sectors. One ship. No second chances."
	if best > 0:
		line += "\nBest score %d, reached sector %d" % [best, Save.read("best_sector", 1)]
	var buttons: Array[Array] = [["play", "Launch"]]
	if not OS.has_feature("web"):
		buttons.append(["quit", "Quit"])
	_open("FIG SHMUP", line, [], buttons, func(id: String) -> void:
		if id == "play":
			show_ship_select()
		else:
			get_tree().quit(), {"dim": 0.5, "lineup": true, "big": true})


func show_ship_select() -> void:
	var cards: Array[Dictionary] = []
	for ship in ShipData.ALL:
		var stats := ShipData.base_stats(ship)
		var dps := float(stats.damage) * float(stats.fire_rate) * int(stats.projectiles) + int(stats.drones) * 30.0
		cards.append({
			"id": ship.id, "name": ship.name, "color": ship.color, "shape": ship.shape,
			"art": "ships/" + String(ship.id), "size": Vector2(234, 478),
			"body_height": 72,
			"tag": String(ship.role) + ("  (won)" if Save.read("won_" + String(ship.id), false) else ""),
			"body": ship.desc,
			"bars": [["Hull", (stats.hull + stats.shield) / 210.0], ["Speed", stats.speed / 430.0], ["Power", dps / 165.0]],
			"footer": [ship.special_name, ship.special_desc],
		})
	_open("CHOOSE YOUR CRAFT", "", cards, [["back", "Back"]], func(id: String) -> void:
		if id == "back":
			show_title()
		else:
			start_run(id))


func start_run(ship_id: String) -> void:
	run = RunState.new(ship_id)
	_next_stage()


func _next_stage() -> void:
	if run.is_boss_stage():
		_begin_stage()
		return
	var pool := SectorData.ROUTES.keys()
	var first: String = pool.pop_at(run.rng.randi_range(0, pool.size() - 1))
	var second: String = pool.pop_at(run.rng.randi_range(0, pool.size() - 1))
	var cards: Array[Dictionary] = []
	for id: String in [first, second]:
		var route: Dictionary = SectorData.ROUTES[id]
		cards.append({"id": id, "name": route.name, "color": route.color, "body": route.desc,
			"art": route.art, "half": 34.0, "shape": EnemyData.ALL.asteroid.shape if id == "asteroids" else Art.ngon(4),
			"tag": "Stage %d of %d" % [run.stage + 1, SectorData.STAGES_PER_SECTOR], "size": Vector2(290, 330)})
	_open("PLOT YOUR ROUTE", "Sector %d: %s" % [run.sector + 1, run.sector_info().name], cards, [],
		func(id: String) -> void:
			run.route = id
			_begin_stage())


func _begin_stage() -> void:
	_close()
	world.start_stage(run)


func _on_stage_cleared() -> void:
	var was_boss := run.is_boss_stage()
	var lucky := was_boss or run.route == "elite"
	var no_upgrade := not was_boss and run.route == "supply"
	if was_boss:
		run.heal(float(run.stats.hull) * 0.35)
	elif no_upgrade:
		run.heal(40.0)
	if was_boss and run.sector == SectorData.ALL.size() - 1:
		_finish(true)
		return
	if no_upgrade:
		_advance()
		return
	var cards: Array[Dictionary] = []
	for upgrade in UpgradeData.roll(run.rng, run.upgrades, 3, lucky):
		var owned := int(run.upgrades.get(upgrade.id, 0))
		cards.append({"id": upgrade.id, "name": upgrade.name, "color": UpgradeData.RARITY_COLORS[upgrade.rarity],
			"tag": "%s   %d / %d" % [UpgradeData.RARITY_NAMES[upgrade.rarity], owned, upgrade.max],
			"body": upgrade.desc, "upgrade": upgrade, "size": Vector2(260, 280)})
	_open("BOSS DESTROYED" if was_boss else "STAGE CLEAR", "Choose an upgrade", cards, [], func(id: String) -> void:
		run.add_upgrade(id)
		_advance())


func _advance() -> void:
	run.advance()
	_next_stage()


func _finish(won: bool) -> void:
	Save.record(run, won)
	hud.best_score = Save.read("best_score", 0)
	var minutes := int(run.time) / 60
	var summary := "%s cleared all five sectors" % run.ship.name
	if not won:
		summary = "%s lost in sector %d, %s" % [run.ship.name, run.sector + 1, run.sector_info().name]
	var options := {"color": UiKit.GOLD if won else UiKit.DANGER, "stats": [["Score", str(run.score)],
		["Kills", str(run.kills)], ["Time", "%d:%02d" % [minutes, int(run.time) % 60]],
		["Upgrades", str(run.upgrades.values().reduce(func(a: int, b: int) -> int: return a + b, 0))]]}
	_open("YOU WIN" if won else "SHIP DESTROYED", summary, [],
		[["again", "Fly again"], ["ships", "Change craft"], ["title", "Title screen"]], _after_run, options)


func _after_run(id: String) -> void:
	match id:
		"again":
			start_run(run.ship.id)
		"ships":
			show_ship_select()
		"title":
			show_title()


func _pause() -> void:
	_paused = true
	world.running = false
	_open("PAUSED", "", [], [["resume", "Resume"], ["title", "Abandon run"]], _resume, {"dim": 0.6})


func _resume(id: String) -> void:
	_paused = false
	if id == "resume":
		_close()
		world.running = true
	else:
		show_title()


func _open(title: String, subtitle: String, cards: Array[Dictionary], buttons: Array[Array],
		on_pick: Callable, options := {}) -> void:
	_close()
	_menu = MenuScreen.new(title, subtitle, cards, buttons, options)
	_menu.picked.connect(on_pick, CONNECT_ONE_SHOT)
	_ui.add_child(_menu)


func _close() -> void:
	if _menu != null:
		_menu.queue_free()
		_menu = null
