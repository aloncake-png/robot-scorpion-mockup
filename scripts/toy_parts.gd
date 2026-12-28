class_name ToyParts
## Takes a model file made of loose parts and gives every part the toon look with a black outline. Used by all robots.
static var _done: Dictionary[String, Dictionary] = {}

static func meshes(file: String) -> Dictionary:
	if _done.has(file): return _done[file]
	var out := {}; var paints: Dictionary[String, Material] = {}
	var root: Node = (load(file) as PackedScene).instantiate()
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = n.mesh
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i) as StandardMaterial3D; var k := m.resource_name
			if not paints.has(k):
				if k == "outline":
					var o := StandardMaterial3D.new(); o.albedo_color = Color(.01, .01, .02); o.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; paints[k] = o
				else:
					var c := ShaderMaterial.new(); c.shader = load("res://shaders/toon.gdshader"); c.set_shader_parameter("paint", m.albedo_color); c.set_shader_parameter("glow", 1.0 if m.emission_enabled else 0.0); paints[k] = c
			mesh.surface_set_material(i, paints[k])
		out[String(n.name)] = mesh
	root.free(); _done[file] = out; return out
