extends Node
## Tries all 14 parts one by one in the capital, checks each did its job, takes a picture of each. Run: -- weapons=<folder>
var main: Node
var folder := ""
var _fails := 0
func _say(what: String, ok: bool, more := "") -> void: print("PASS " if ok else "FAIL ", what, "  ", more); _fails += 0 if ok else 1
func _ready() -> void: _run()
func _wait(s: float) -> void: for i in int(s * 60): await get_tree().physics_frame
func _snap(n: String) -> void:
	await RenderingServer.frame_post_draw; main.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [folder, n], 0.88)
func _go(k: int) -> void:   # a fresh street each time
	var l: Land = main.city.land; var h: Scorpion = main.hero; var p := l.cities[0] + Vector2(190, 0).rotated(k * 0.45); var d := l.cities[0] - p
	h.position = Vector3(p.x, l.height(p.x, p.y), p.y); main.yaw = atan2(-d.x, -d.y) + 0.35; h.rotation.y = main.yaw; h.look = main.yaw; main.pitch = -0.42; h.speed_now = Vector3.ZERO
	for g in h._legs: g.foot = h.to_global(g.rest); g.foot.y = h._ground(g.foot); g.up = false
	main.cam.global_position = Vector3.ZERO; main.city.fill_now()
	for s: String in ScorpionModel.SLOTS: h.model.equip(s, 0, false)
	await _wait(0.15)
func _run() -> void:
	await _wait(0.3); var w: Weapons = main.weapons; var h: Scorpion = main.hero; var c: City = main.city; var n := 0
	w.ready_in.turret = 9999.0
	for t: Array in [["claw_right", 1, 1.0], ["claw_right", 2, 1.8], ["claw_left", 1, 1.6], ["claw_left", 2, 1.9], ["tail", 1, 3.0], ["tail", 2, 2.6], ["back", 1, 2.0], ["back", 2, 2.4]]:
		await _go(n); h.model.equip(t[0], t[1], false); w.ready_in[t[0]] = 0.0; await _wait(0.1); var before := c.rooms_broken
		if t[0] == "claw_left" and t[1] == 1: h.steer = Vector2(0, 1); 
		if w.held.has(t[0]): w.held[t[0]] = true
		if t[0] == "tail" and t[1] == 1:   # sweep it across the street, as a player would
			var from: float = main.yaw
			for i in int(t[2] * 60): main.yaw = from + sin(i * 0.035) * 0.6; await get_tree().physics_frame; if i == 100: await _snap("tail_1")
		else: await _wait(t[2] * 0.6); await _snap("%s_%d" % [t[0], t[1]]); await _wait(t[2] * 0.4)
		if w.held.has(t[0]): w.held[t[0]] = false
		h.steer = Vector2.ZERO; await _wait(0.25); if t[1] == 2 and t[0] == "claw_left": await _snap("claw_left_2b")
		_say(PartsList.PARTS[t[0]][t[1] - 1][0] + " breaks buildings", c.rooms_broken > before, "%d rooms" % (c.rooms_broken - before)); n += 1
	await _go(n); w.ready_in.turret = 0.0; var shots := 0
	for i in 60: await get_tree().physics_frame; shots = maxi(shots, w._shots.size())
	_say("the four small turrets fire", shots > 0); w.ready_in.turret = 9999.0
	main.team.call_now(); await _wait(5.6); main.team._cool = 0.0
	for o: int in [1, 2]:
		h.model.equip("roar", o, false); w.ready_in.roar = 0.0; main.team.global_position = h.global_position + Vector3(50, 0, 0); main.team.state = Team.WALKING; w.held.roar = true; await _wait(0.25); w.held.roar = false; await _snap("roar_%d" % o)
		_say(PartsList.PARTS.roar[o - 1][0] + " stops the team robot", main.team.state == Team.DAZED); await _wait(0.2)
	var was: float = main.team.life; w.strike(main.team.global_position + Vector3.UP * 20, 4.0, Vector3.ZERO, 10.0); _say("weapons hurt the team robot", main.team.life < was); main.team.state = Team.AWAY; main.team.visible = false
	h.model.equip("armour", 0, false); var lost: Array[float] = []
	for a: Array in [[0, "blast"], [1, "blast"], [0, "beam"], [2, "beam"]]: h.model.equip("armour", a[0], false); h.life = 100.0; h.hurt(20.0, a[1]); lost.append(100.0 - h.life)
	_say("Thick Plate halves blasts", lost[1] == lost[0] * 0.5); _say("Mirror Ribs halve beams", lost[3] == lost[2] * 0.5)
	h.model.equip("armour", 0, false); h.model.equip("body", 1, false); h.life = 50.0; c.broke.emit(40); _say("Rubble Furnace heals", h.life > 50.0, "%.1f" % (h.life - 50.0))
	var far: Array[float] = []
	for o: int in [0, 2]:
		var l := c.land; h.position = Vector3(l.start.x, l.height(l.start.x, l.start.y), l.start.y); h.model.equip("body", o, false); main.yaw = -PI * 0.5; h.rotation.y = main.yaw; h.speed_now = Vector3.ZERO; c.fill_now(); await _wait(0.1); h.steer = Vector2(0, 1); await _wait(0.8); var a := h.position; await _wait(0.8); far.append(h.position.distance_to(a)); h.steer = Vector2.ZERO
	_say("Hot Legs are faster", far[1] > far[0] * 1.2, "%.0f m against %.0f" % [far[1], far[0]])
	print("ALL GOOD" if _fails == 0 else "%d FAILED" % _fails); get_tree().quit()
