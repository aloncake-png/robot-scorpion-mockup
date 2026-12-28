extends Node
## Jumps round the country and photographs it. Run: -- tour=<folder>
var main: Node
var folder := ""
func _go(p: Vector2, look_at: Vector2, n: String, pitch := -0.35) -> void:
	var h: Scorpion = main.hero; var d := look_at - p
	h.position = Vector3(p.x, main.city.land.height(p.x, p.y), p.y); main.yaw = atan2(-d.x, -d.y); h.look = main.yaw; h.rotation.y = main.yaw; main.pitch = pitch; h.speed_now = Vector3.ZERO
	for g in h._legs: g.foot = h.to_global(g.rest); g.foot.y = h._ground(g.foot); g.up = false
	main.cam.global_position = Vector3.ZERO
	var t := Time.get_ticks_msec(); main.city.fill_now(); t = Time.get_ticks_msec() - t
	for i in 50: await get_tree().process_frame
	main.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [folder, n], 0.9)
	print(n, ": loaded in ", t, " ms, buildings ", main.city.buildings.size(), ", pieces ", main.city.pieces, ", fps ", Engine.get_frames_per_second())
func _ready() -> void:
	await get_tree().process_frame
	var l: Land = main.city.land; var c := l.cities
	await _go(l.start, c[0], "1_start", -0.12)
	await _go(c[0] + Vector2(-190, 150), c[0], "2_capital")
	await _go(c[2] + Vector2(330, 260), c[2], "3_statue_hill", -0.15)
	await _go(c[2] + Vector2(75, 75), c[2], "4_statue", -0.1)
	await _go(c[1] + Vector2(-170, 20), c[1], "5_bridge", -0.2)
	await _go(l.homes["Carrier"] + Vector2(-190, 60), l.homes["Carrier"], "6_carrier", -0.3)
	get_tree().quit()
