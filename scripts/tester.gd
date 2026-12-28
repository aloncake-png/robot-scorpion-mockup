extends Node
## Plays a fixed route, takes pictures, prints frame times. Not part of the game.
var main: Node
var folder := ""
var _gpu := PackedFloat32Array(); var _cpu := PackedFloat32Array(); var _phy := PackedFloat32Array(); var _rid: RID
var _t := 0.0; var _shot := 0; var _times := PackedFloat32Array(); var _last := 0
## seconds, yaw, forward, claw
const PLAN := [[2.0, -1.57, 0.0, false], [9.0, -1.57, 1.0, false], [16.0, -1.45, 1.0, true], [28.0, -1.57, 1.0, true], [36.0, -2.4, 0.6, true]]

func _ready() -> void:
	for slot: String in ScorpionModel.SLOTS: main.hero.model.equip.call_deferred(slot, 1, false)
	_rid = main.get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(_rid, true)
	var l: Land = main.city.land; var p := l.cities[0] + Vector2(-330, 30)   # walk into the capital, up to the TV tower
	main.hero.position = Vector3(p.x, l.height(p.x, p.y), p.y); main.city.fill_now()
	for g in main.hero._legs: g.foot = main.hero.to_global(g.rest)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)

func _process(delta: float) -> void:
	var n := Time.get_ticks_usec()
	if _last and _t > 1.0: _times.append((n - _last) / 1000.0)
	_last = n
	if _t > 1.0:
		_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(_rid)); _cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(_rid)); _phy.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	_t += delta
	for p: Array in PLAN:
		if _t < p[0]:
			main.yaw = lerp_angle(main.yaw, p[1], 1.0 - exp(-2.0 * delta)); main.hero.steer = Vector2(0, p[2])
			for k: String in main.weapons.held: main.weapons.held[k] = p[3]
			if _t > 14.0: main.team.call_now()
			main.hero.life = 100.0; main.army.heat = maxf(main.army.heat, 6000.0)
			break
	if _t > 1.0 + _shot * 1.4:
		_shot += 1
		main.get_viewport().get_texture().get_image().save_jpg("%s/s%02d.jpg" % [folder, _shot], 0.85); _last = 0
	if _t > 34.0:
		var s := _times.duplicate(); s.sort()
		print("pieces %d  rooms %d  flattened %d  squashed %d" % [main.city.pieces, main.city.rooms_broken, main.city.flattened, main.crowd.squashed])
		print("median-slowest ", main.army.slow, main.city.slow)
		print("frames %d  median %.1f ms  95%% %.1f  99%% %.1f  worst %.1f" % [s.size(), s[s.size() / 2], s[int(s.size() * 0.95)], s[int(s.size() * 0.99)], s[-1]])
		for k: Array in [["gpu", _gpu], ["draw cpu", _cpu], ["physics", _phy]]:
			var a: PackedFloat32Array = k[1]; a.sort(); print("%s median %.1f  95%% %.1f  worst %.1f" % [k[0], a[a.size() / 2], a[int(a.size() * 0.95)], a[-1]])
		get_tree().quit()
