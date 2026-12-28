extends Node
## Checks the upgrade screen by pressing the real keys and buttons, and photographs it. Run: -- board=<folder>
var main: Node
var folder := ""
func _shot(n: String) -> void:
	for i in 3: await get_tree().process_frame
	main.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, n])
func _key(k: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = k; e.pressed = down; Input.parse_input_event(e)
	for i in 3: await get_tree().process_frame
func _click(c: Control) -> void:
	var at := main.get_viewport().get_screen_transform() * c.get_global_rect().get_center()
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = at; e.global_position = at; Input.parse_input_event(e)
		for i in 2: await get_tree().process_frame
func _say(what: String, ok: bool) -> void: print("PASS " if ok else "FAIL ", what)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 40: await get_tree().process_frame
	var u: Upgrades = main.upgrades
	await _key(KEY_TAB); _say("board opens and the game stops", u._board.visible and get_tree().paused); await _shot("cheatsheet")
	var fits := true
	for c: Button in u._cards.values():
		for l in c.get_children(): fits = fits and Rect2(Vector2.ZERO, c.size).encloses((l as Control).get_rect())
	_say("all words stay on their cards", fits)
	await _click(u._cards["tail_1"]); _say("cannot buy without scrap", main.hero.model.worn.tail == 0)
	await _key(KEY_ESCAPE); _say("Esc closes it", not u._board.visible and not get_tree().paused)
	main.city.broke.emit(45); _say("smashing fills the bar", u.ready_to_buy()); await _shot("bar")
	await _key(KEY_TAB); await _click(u._cards["tail_1"])
	_say("click buys and closes", main.hero.model.worn.tail == 1 and u.scrap == 5 and not get_tree().paused)
	u.earn(200); await _key(KEY_TAB); await _click(u._cards["tail_2"]); _say("a taken slot stays taken", main.hero.model.worn.tail == 1); await _shot("bought")
	await _key(KEY_ESCAPE); await get_tree().create_timer(1.0).timeout; await _shot("after")
	var w: Weapons = main.weapons; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for t: Array in [["left mouse", "claw_right", MOUSE_BUTTON_LEFT], ["right mouse", "claw_left", MOUSE_BUTTON_RIGHT]]:
		var e := InputEventMouseButton.new(); e.button_index = t[2]; e.pressed = true; Input.parse_input_event(e); Input.flush_buffered_events(); main.read_keys(); _say(t[0] + " fires its arm", w.held[t[1]]); e = e.duplicate(); e.pressed = false; Input.parse_input_event(e)
	for t: Array in [["Q", "tail", KEY_Q], ["E", "roar", KEY_E]]:
		var e := InputEventKey.new(); e.physical_keycode = t[2]; e.pressed = true; Input.parse_input_event(e); Input.flush_buffered_events(); main.read_keys(); _say(t[0] + " fires", w.held[t[1]]); e = e.duplicate(); e.pressed = false; Input.parse_input_event(e)
	get_tree().quit()
