extends Node
## Photographs the team robot beside the scorpion. Run: -- team=<folder>
var main: Node
var folder := ""
func owns_camera() -> void: pass
func _ready() -> void:
	var h: Node3D = main.hero; for i in 7: h.model.equip(ScorpionModel.SLOTS.keys()[i], 1, false)
	var m := TeamModel.new(); main.add_child(m); m.position = h.position + Vector3(20, 0, -62); m.position.y = main.city.land.height(m.position.x, m.position.z); m.rotation.y = PI
	m.lean = Vector3(0, 0, 0.06); m.twist = -0.15; m.pose()
	var c := m.position + Vector3(0, 27, 0); var n := 0
	for v: Array in [[Vector3(-26, 0, 62), 0.0, 50.0], [Vector3(30, 14, -66), 0.0, 50.0], [Vector3(-8, 21, 17), 19.0, 50.0], [Vector3(96, 16, 58), -8.0, 55.0]]:
		main.cam.global_position = c + v[0]; main.cam.fov = v[2]; main.cam.look_at(c + Vector3(0, v[1], 0) + (Vector3(-10, 0, 25) if n == 3 else Vector3.ZERO))
		for i in 12: await get_tree().process_frame
		main.get_viewport().get_texture().get_image().save_png("%s/t%d.png" % [folder, n]); n += 1
	get_tree().quit()
