extends Node
## Checks that Space and the left mouse button both fire, and that a click on a
## menu does not carry over into the stage.
##   godot --headless --path . res://tests/fire_check.tscn

var main: Node
var failed := false


func _ready() -> void:
	Save.enabled = false
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.start_run("interceptor")
	await _wait(0.7)
	_mouse(true, MapScreen.PROMPT.get_center())
	await _wait(0.1)
	_mouse(false, MapScreen.PROMPT.get_center())
	await _wait(0.3)
	_expect("clicking the launch bar starts the stage", main.world.running)
	if failed:
		get_tree().quit(1)
		return
	_expect("the menu click fires nothing", _shots() == 0)
	_mouse(true)
	await _wait(0.4)
	_expect("holding left click fires", _shots() > 1)
	main._pause()
	await _wait(0.1)
	main.world.bullets.clear()
	main._resume("resume")
	await _wait(0.4)
	_expect("a button held through a menu fires nothing", _shots() == 0)
	_mouse(false)
	await _wait(0.1)
	_mouse(true)
	await _wait(0.3)
	_expect("pressing again fires", _shots() > 0)
	_mouse(false)
	await _wait(0.1)
	main.world.bullets.clear()
	await _wait(0.3)
	_expect("letting go stops", _shots() == 0)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.pressed = true
	Input.parse_input_event(key)
	await _wait(0.3)
	_expect("Space still fires", _shots() > 0)
	print("RESULT fire ", "FAILED" if failed else "ok")
	get_tree().quit(1 if failed else 0)


func _shots() -> int:
	return main.world.bullets.friendly.size()


func _mouse(pressed: bool, at := Vector2(640, 300)) -> void:
	at = get_viewport().get_final_transform() * at  # Headless windows are tiny.
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	Input.parse_input_event(move)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = pressed
	click.position = at
	click.global_position = at
	Input.parse_input_event(click)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _expect(what: String, good: bool) -> void:
	print("ok   " if good else "FAIL ", what)
	failed = failed or not good
