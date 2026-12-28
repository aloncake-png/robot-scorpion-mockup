extends Node
## Calls every enemy in the capital and checks what it does. Run: -- army=<folder>
var main: Node
var folder := ""
var _bad := 0
func _say(what: String, ok: bool, more := "") -> void: print("PASS " if ok else "FAIL ", what, "  ", more); _bad += 0 if ok else 1
func _wait(s: float) -> void: for i in int(s * 60): await get_tree().physics_frame
func _snap(n: String) -> void: await RenderingServer.frame_post_draw; main.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [folder, n], .88)
func _clear() -> void:
	var a: Army = main.army
	for u in a.units.duplicate(): a.units.erase(u); a.flyers.erase(u); if u.beam: u.beam.queue_free(); u.queue_free()
func _stand(p: Vector2, look: Vector2) -> void:
	var h: Scorpion = main.hero; h.position = Vector3(p.x, main.city.land.height(p.x, p.y), p.y); var d := look - p; main.yaw = atan2(-d.x, -d.y); h.rotation.y = main.yaw; h.look = main.yaw; h.speed_now = Vector3.ZERO; main.pitch = -.22; main.cam.global_position = Vector3.ZERO
	for g in h._legs: g.foot = h.to_global(g.rest); g.foot.y = h._ground(g.foot); g.up = false
	main.city.fill_now()
func _ready() -> void:
	var a: Army = main.army; var h: Scorpion = main.hero; var l: Land = main.city.land; var c: City = main.city; main.weapons.ready_in.turret = 9999.0
	for k in a._wait: a._wait[k] = 9999.0
	a.noise[a.sector(h.global_position)] = 100.0; a._wait.pickup = 0.0; await _wait(.2); _say("noise wakes the locals at their own home", a.count("pickup") == 5 and a._flat(a.units[0].global_position, a.units[0].home) < 40.0)
	await _wait(4.0); _say("they come to you", a.units.any(func(u: Army.Unit) -> bool: return a._flat(u.global_position, h.global_position) < 260.0), "nearest %.0f m" % a.units.map(func(u: Army.Unit) -> float: return a._flat(u.global_position, h.global_position)).min()); _clear()
	var mid := l.cities[0]; var n := 0; Engine.time_scale = 1.0
	for t: Array in [["pickup", 60.0, 4.0], ["mortar", 120.0, 4.5], ["tank", 80.0, 4.5], ["laser", 85.0, 5.5], ["heli", 100.0, 9.0], ["jet", 0.0, 4.6]]:
		if t[0] in ["tank", "laser"]: _stand(l.start, l.start + Vector2(100, 0))   # in the open; in town the houses take the shells
		else: _stand(mid + Vector2(235, 0).rotated(n * .8), mid + Vector2(420, 0).rotated(n * .8))
		n += 1; h.life = 100.0; var low := 100.0; a.send(t[0], t[1]); var was := c.rooms_broken; var paid: int = main.upgrades.scrap
		for i in int(t[2] * 60):
			await get_tree().physics_frame; low = minf(low, h.life)
			if i == int(t[2] * 60 * .62): await _snap(t[0])
		_say(t[0] + " hurts you", low < 100.0, "%.1f lost, they broke %d rooms, you were paid %d" % [100.0 - low, c.rooms_broken - was, main.upgrades.scrap - paid])
		if t[0] != "jet":
			var u: Army.Unit = a.units[0]; var had := a.units.size()
			for i in 12: if a.units.has(u): c.hit(u.global_position + Vector3.UP * 2, 4.2, Vector3.ZERO)
			_say(t[0] + " can be killed", a.units.size() < had)
		_clear()
	_stand(l.start, l.start + Vector2(100, 0)); await _wait(1.0); a.send("patrol", 60.0); a.noise[a.sector(h.global_position)] = 60.0; await _wait(1.5); await _snap("patrol"); _say("patrol car keeps the noise up", a.here() >= 59.9, "%.1f" % a.here()); _clear(); await _wait(1.0); _say("without it the noise fades", a.here() < 59.9, "%.1f" % a.here())
	a.send("tank", 60.0); await _wait(.3); var before := a.units.size(); a.daze(h.global_position, 200.0, 5.0, true); await _wait(3.5); var hurt := a.units.size() < before or a.units.any(func(u: Army.Unit) -> bool: return u.life < 5.0); _say("mind control makes them shoot each other", hurt); _clear()
	var p := l.homes["Gun club"]; _stand(p + Vector2(0, 70), p); await _wait(.3); await _snap("home"); for b in c.buildings.duplicate(): if Vector2(b.position.x, b.position.z).distance_to(p) < 50: for i in 14: c.hit(b.global_position + Vector3(randf_range(-9, 9), randf_range(1, 9), randf_range(-8, 8)), 8.0, Vector3.UP * 5)
	await _wait(1.2); _say("smashed home sends nobody", a.smashed.has("Gun club") and not a.send("pickup"))
	_stand(mid + Vector2(95, 0), mid); h.life = 100.0; a._big_one(Vector3(mid.x, 0, mid.y)); await _wait(8.6); await _snap("missile"); await _wait(2.4); await _snap("missile_hit"); await _wait(3.0); _say("the big one takes a landmark", c.landmarks.fallen >= 1, "%d down, life %.0f" % [c.landmarks.fallen, h.life])
	_stand(l.start, l.start + Vector2(100, 0)); main.set_process(false); var k := 0   # a line-up, to see what they look like
	for t: String in ["pickup", "patrol", "mortar", "tank", "laser", "heli", "jet"]:
		for part: String in [t, t + "_top"]:
			if ArmyLooks.boxes(part).is_empty(): continue
			var m := MeshInstance3D.new(); m.mesh = ArmyLooks.mesh(part); main.add_child(m); m.position = h.position + Vector3(-45 + k * 14, 2 if k < 5 else 5, -60); m.rotation.y = PI + .6
		k += 1
	main.cam.global_position = h.position + Vector3(-3, 16, -15); main.cam.look_at(h.position + Vector3(-3, 3, -60)); await _wait(.3); await _snap("zz_lineup")
	print("ALL GOOD" if _bad == 0 else "%d FAILED" % _bad); get_tree().quit()
