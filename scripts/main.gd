extends Node
## Game flow: title, ship select, then map > node > upgrade until the run ends.

var world: World
var hud: Hud
var run: RunState

var _ui: CanvasLayer
var _menu: Control
var _paused := false


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("05060d"))  # Shows when the screen shakes.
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
	world.preview(run)
	_show_map()


func _show_map() -> void:
	_close()
	var map := MapScreen.new(run)
	map.picked.connect(_fly_to, CONNECT_ONE_SHOT)
	_menu = map
	_ui.add_child(map)


func _fly_to(node: StarMap.MapNode) -> void:
	_close()
	run.enter(node)
	world.start_stage(run)


func _on_stage_cleared() -> void:
	if run.is_mega():
		_finish(true)
		return
	run.heal(float(run.stats.hull) * RunState.HEAL_PER_NODE)
	if run.node.type == "supply":
		run.heal(float(run.stats.hull) * RunState.HEAL_SUPPLY)
		_show_map()
		return
	var cards: Array[Dictionary] = []
	for upgrade in UpgradeData.roll(run.rng, run.upgrades, 3, run.node.type == "elite"):
		var owned := int(run.upgrades.get(upgrade.id, 0))
		cards.append({"id": upgrade.id, "name": upgrade.name, "color": UpgradeData.RARITY_COLORS[upgrade.rarity],
			"tag": "%s   %d / %d" % [UpgradeData.RARITY_NAMES[upgrade.rarity], owned, upgrade.max],
			"body": upgrade.desc, "upgrade": upgrade, "size": Vector2(260, 280)})
	_open("BOSS DESTROYED", "Choose an upgrade", cards, [], func(id: String) -> void:
		run.add_upgrade(id)
		_show_map())


func _finish(won: bool) -> void:
	Save.record(run, won)
	hud.best_score = Save.read("best_score", 0)
	var minutes := int(run.time) / 60
	var summary := "%s took down %s" % [run.ship.name, SectorData.MEGA_BOSS.name.capitalize()]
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
	var menu := MenuScreen.new(title, subtitle, cards, buttons, options)
	menu.picked.connect(on_pick, CONNECT_ONE_SHOT)
	_menu = menu
	_ui.add_child(menu)


func _close() -> void:
	if _menu != null:
		_menu.queue_free()
		_menu = null
