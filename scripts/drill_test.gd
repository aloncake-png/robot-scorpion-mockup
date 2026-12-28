extends Node
## Films the tail drill from the side and checks that it goes into the ground behind the scorpion. Run: -- drill=<folder>
var main: Node
var folder := ""
func owns_camera() -> void: pass
func _ready() -> void:
	var h: Scorpion = main.hero; h.equip("tail", 2); var n := 0; var ok := false; var clear := 99.0
	for i in 60: await get_tree().physics_frame
	main.weapons.held.tail = true
	for f in 220:
		await get_tree().physics_frame
		if f == 3: main.weapons.held.tail = false
		var c := h.global_position + Vector3(0, 9, 0) + h.global_basis.z * 8.0; main.cam.global_position = c + h.global_basis.x * 66.0 + Vector3.UP * 7; main.cam.look_at(c)
		var end: Vector3 = h.to_local(h.model.tip.global_position - h.model.tip.global_basis.z.normalized() * 10.0)
		if f > 45 and f < 150 and end.z > 16.0 and end.y < 0.5: ok = true
		if f > 5 and f < 150: clear = minf(clear, Vector3(end.x, end.y, 0).length() if end.z < 11.0 and end.y < 14.0 else 99.0)
		if f in [2, 14, 24, 60, 150, 215]: await RenderingServer.frame_post_draw; main.get_viewport().get_texture().get_image().save_jpg("%s/d%d.jpg" % [folder, n], 0.9); n += 1
	print("PASS" if ok else "FAIL", " the drill is in the ground behind it"); print("PASS" if clear > 8.0 else "FAIL", " it never goes through the body"); get_tree().quit()
