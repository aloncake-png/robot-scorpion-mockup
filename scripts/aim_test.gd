extends Node
## Moves the real mouse and checks that every gun shoots where the crosshair is. Run: -- aim=<folder>
var main: Node
var folder := ""
var _bad := 0
func _say(what: String, ok: bool, more := "") -> void: print("PASS " if ok else "FAIL ", what, "  ", more); _bad += 0 if ok else 1
func _mouse(x: float, y: float) -> void:
	for i in 10: var e := InputEventMouseMotion.new(); e.relative = Vector2(x, y) / 10.0; Input.parse_input_event(e); await get_tree().physics_frame
	for i in 75: await get_tree().physics_frame
func _ready() -> void:
	var h: Scorpion = main.hero; var w: Weapons = main.weapons; var l: Land = main.city.land; main.let_input = true; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; w.ready_in.turret = 9999.0
	h.model.equip("claw_right", 2, false); h.model.equip("claw_left", 2, false); h.model.equip("tail", 1, false)
	for i in 40: await get_tree().physics_frame
	for place in 2:
		if place == 1: var p := l.cities[0] + Vector2(-230, 30); h.position = Vector3(p.x, l.height(p.x, p.y), p.y); main.city.fill_now(); for g in h._legs: g.foot = h.to_global(g.rest)
		var far: Array[float] = []
		for step: Array in [["level", 0, 0], ["down", 0, 110], ["up", 0, -200], ["right", 260, 60], ["left", -520, 0]]:
			await _mouse(step[1], step[2]); var name := "%s %s" % [["farm", "city"][place], step[0]]; far.append(Vector2(w.aim.x - h.position.x, w.aim.z - h.position.z).length())
			w.laser_left = 0.6
			for i in 20: await get_tree().physics_frame
			var mid: Vector2 = main.get_viewport().get_visible_rect().size * 0.5; var worst := 0.0; var bend := 0.0; var short := false
			for t: Array in [["claw_right", h.model.hands[1], 18.0, w.CANNON_REACH], ["claw_left", h.model.hands[0], 28.0, w.SNIPER_REACH], ["tail", h.model.tip, 9.0, w.LASER_REACH]]:
				var a := w._muzzle(t[1], t[2]); var b := w.landing(t[0]); bend = maxf(bend, rad_to_deg((-(t[1] as Node3D).global_basis.z).angle_to(b - a)))
				if far[-1] <= t[3]: worst = maxf(worst, ((main.cam.unproject_position(b) - mid) * Vector2(1, 1)).length()) if b.distance_to(w.aim) < 6.0 else worst
				else: short = true
				var side := Vector2(b.x - h.position.x, b.z - h.position.z).angle_to(Vector2(w.aim.x - h.position.x, w.aim.z - h.position.z)); if absf(side) > 0.35: bend = 99.0
			_say(name, worst < 45.0 and bend < 14.0, "aims %.0f m out, lands %.0f px from the crosshair, barrel off by %.0f deg%s" % [far[-1], worst, bend, ", some out of reach" if short else ""])
			await RenderingServer.frame_post_draw; main.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [folder, name.replace(" ", "_")], 0.88)
		_say("the mouse moves the aim near and far", far.max() - far.min() > 40.0, str(far.map(func(x: float) -> int: return int(x))))
	print("ALL GOOD" if _bad == 0 else "%d FAILED" % _bad); get_tree().quit()
