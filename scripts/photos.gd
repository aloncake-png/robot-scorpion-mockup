extends Node
## Takes the pictures of the parts for the upgrade screen. Run: -- photos=<project folder>/ui/parts . Not part of the game.
var main: Node
var folder := ""
func owns_camera() -> void: pass
func _ready() -> void:
	var v := SubViewport.new(); v.size = Vector2i(512, 400); v.transparent_bg = true; v.own_world_3d = true; v.msaa_3d = Viewport.MSAA_8X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v)
	var cam := Camera3D.new(); v.add_child(cam); cam.fov = 24; cam.far = 900
	for slot: String in ScorpionModel.SLOTS:
		for option: int in [1, 2]:
			var m := ScorpionModel.new(); v.add_child(m); m.equip(slot, option, false)
			var keep: Array = m._held[slot]
			if slot == "body" and option == 2: keep = [m.thighs[0]]
			if slot == "tail" and option == 1: m.tip.position = Vector3.ZERO
			if slot == "armour" or (slot == "body" and option == 1): keep = keep + [m.chassis.get_child(0)]
			for n in m.find_children("*", "MeshInstance3D", true, false):
				var mine := false
				for k: Node in keep: if n == k or k.is_ancestor_of(n): mine = true
				if not mine: (n as MeshInstance3D).mesh = null
			var box := AABB(); var first := true
			for n: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
				if n.mesh == null: continue
				var b := n.global_transform * n.get_aabb(); box = b if first else box.merge(b); first = false
			var c := box.get_center(); var way := Vector3(-0.75, 0.55, -1.0).normalized()
			if slot == "claw_right" and option == 1: way = Vector3(-0.35, 1.1, -0.8).normalized()
			if slot == "claw_left" and option == 1: way = Vector3(-1.0, 0.35, -0.45).normalized()
			if (slot == "claw_right" and option == 2) or (slot == "claw_left" and option == 2) or (slot == "body" and option == 2): way = Vector3(-1.0, 0.5, -0.35).normalized()
			if slot == "body" and option == 1: way = Vector3(-0.6, 0.6, 1.0).normalized()
			cam.position = c + way * box.size.length() * 2.05; cam.look_at(c)
			for i in 5: await get_tree().process_frame
			v.get_texture().get_image().save_png("%s/%s_%d.png" % [folder, slot, option])
			m.queue_free(); await get_tree().process_frame
	get_tree().quit()
