extends Node
## Films the walk from the side in an open park and measures it. Run: --fixed-fps 60 -- walk=<folder>
var main: Node
var folder := ""
var _f := 0; var _n := 0; var _slide := 0.0; var _stretch := 0.0; var _close := 99.0; var _air: Dictionary = {}; var _was: Array = []
func owns_camera() -> void: pass
func _physics_process(_d: float) -> void:
	var h: Scorpion = main.hero
	_f += 1
	if _f == 1:
		main.city.fill_now(); for g in h._legs: g.foot = h.to_global(g.rest); g.foot.y = h._ground(g.foot)
		for slot: String in ScorpionModel.SLOTS: h.model.equip(slot, 1, false)
	h.steer = Vector2(0, 1.0 if _f > 60 and _f < 330 else 0.0)
	main.yaw = -PI * 0.5 if _f < 200 else -PI * 0.5 + 0.9
	var c := h.global_position + Vector3(0, 9, 0)
	main.cam.global_position = c + Vector3(34, 14, 78); main.cam.look_at(c); main.cam.fov = 44
	var up := 0
	for i in 8:
		var g: Dictionary = h._legs[i]
		if g.up: up += 1
		elif _was.size() == 8 and not _was[i][1]: _slide = maxf(_slide, (g.foot as Vector3).distance_to(_was[i][0]))
		var hip: Vector3 = h.model.chassis.to_global(g.hip)
		if _f > 50: _stretch = maxf(_stretch, hip.distance_to(g.foot) / (Scorpion.THIGH + Scorpion.SHIN))
		if i % 4 < 3 and _f > 50: _close = minf(_close, (g.foot as Vector3).distance_to(h._legs[i + 1].foot))
	_was = h._legs.map(func(g: Dictionary) -> Array: return [g.foot, g.up])
	if _f > 80 and _f < 320: _air[up] = _air.get(up, 0) + 1
	if _f > 110 and _f % 5 == 0 and _n < 12: _shoot("w%02d" % _n); _n += 1
	if _f == 262: _shoot("turn")
	if _f == 460:
		print("%s planted feet slide %.3f m" % ["PASS" if _slide < 0.01 else "FAIL", _slide])
		print("%s longest leg stretch %.2f of full" % ["PASS" if _stretch < 0.985 else "FAIL", _stretch])
		print("%s closest two feet on one side %.1f m" % ["PASS" if _close > 2.0 else "FAIL", _close])
		print("legs in the air, ticks: ", _air, "  steps ", h.steps, "  still lifting at rest: ", up)
		get_tree().quit()
func _shoot(n: String) -> void:
	await RenderingServer.frame_post_draw
	main.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [folder, n], 0.9)
