class_name ArmyLooks
## Boxy toy vehicles made from a list of boxes, with the scorpion's flat tones and a black outline. Front is -Z.
const K := Color("23262e"); const GLASS := Color("7fc4e8"); const OLIVE := Color("6f8048"); const SAND := Color("b59a62"); const STEEL := Color("8b95a3"); const HOT := Color("ff3a20")
static var _made: Dictionary[String, ArrayMesh] = {}

static func boxes(what: String) -> Array:   # [middle, size, colour, glows]
	var wheels := func(w: float, l: float) -> Array: return [[Vector3(0, .8, -l), Vector3(w, 1.6, 1.7), K], [Vector3(0, .8, l), Vector3(w, 1.6, 1.7), K]]
	match what:
		"pickup": return wheels.call(3.7, 2.4) + [[Vector3(0, 1.7, 0), Vector3(3.3, 1.3, 7.6), Color("d2622e")], [Vector3(0, 2.9, -.7), Vector3(3.0, 1.4, 2.4), GLASS], [Vector3(0, 3.65, -.7), Vector3(3.1, .3, 2.5), Color("d2622e")], [Vector3(0, 3.2, 2.2), Vector3(.5, 2.2, .5), K], [Vector3(0, 4.3, 1.2), Vector3(.5, .5, 3.6), K], [Vector3(.9, 3.2, 2.7), Vector3(.9, 1.8, .9), Color("5a8f4a")], [Vector3(.9, 4.4, 2.7), Vector3(.9, .7, .9), Color("e8b48a")]]
		"patrol": return wheels.call(3.6, 2.3) + [[Vector3(0, 1.6, 0), Vector3(3.3, 1.3, 7.4), Color("f0f0ee")], [Vector3(0, 1.6, 0), Vector3(3.5, 1.0, 2.6), Color("23345e")], [Vector3(0, 2.8, .3), Vector3(2.9, 1.3, 3.4), GLASS], [Vector3(0, 3.5, .3), Vector3(3.0, .25, 3.5), Color("f0f0ee")]]
		"mortar": return wheels.call(4.0, 2.4) + [[Vector3(0, 1.7, 0), Vector3(3.8, 1.3, 7.8), OLIVE], [Vector3(0, 3.1, -2.6), Vector3(3.6, 2.0, 2.0), OLIVE], [Vector3(0, 3.4, -3.6), Vector3(3.0, 1.0, .3), GLASS], [Vector3(0, 4.4, 1.6), Vector3(1.6, 5.0, 1.6), K], [Vector3(0, 6.9, 1.6), Vector3(2.0, .6, 2.0), SAND]]
		"tank": return [[Vector3(-2.3, 1.2, 0), Vector3(1.6, 2.4, 9.4), K], [Vector3(2.3, 1.2, 0), Vector3(1.6, 2.4, 9.4), K], [Vector3(0, 2.2, 0), Vector3(4.6, 1.7, 9.0), OLIVE], [Vector3(0, 2.4, -4.6), Vector3(4.4, 1.2, .6), SAND]]
		"tank_top": return [[Vector3(0, 4.0, .3), Vector3(4.0, 1.9, 4.6), OLIVE.lightened(.12)], [Vector3(0, 4.1, -4.8), Vector3(.8, .8, 6.4), K], [Vector3(0, 4.1, -8.0), Vector3(1.3, 1.2, 1.3), K], [Vector3(.9, 5.2, .8), Vector3(1.4, .6, 1.4), SAND]]
		"laser": return wheels.call(4.0, 3.2) + [[Vector3(0, 1.8, 0), Vector3(3.8, 1.4, 10.0), STEEL], [Vector3(0, 3.2, -3.7), Vector3(3.6, 2.0, 2.2), STEEL], [Vector3(0, 3.5, -4.8), Vector3(3.0, 1.0, .3), GLASS]]
		"laser_top": return [[Vector3(0, 4.0, 1.6), Vector3(2.6, 2.6, 2.6), K], [Vector3(0, 5.8, .4), Vector3(2.8, 2.4, 4.4), STEEL.lightened(.2)], [Vector3(0, 5.8, -2.0), Vector3(1.8, 1.6, .7), Color("ff50d0"), true]]
		"heli": return [[Vector3(0, 0, -1), Vector3(3.0, 3.2, 6.4), OLIVE], [Vector3(0, .5, -4.2), Vector3(2.4, 2.0, 1.4), GLASS], [Vector3(0, .6, 5.2), Vector3(.9, 1.0, 7.0), OLIVE], [Vector3(0, 2.0, 8.4), Vector3(.5, 3.0, 1.4), SAND], [Vector3(0, -.4, -.6), Vector3(7.6, .5, 1.6), OLIVE], [Vector3(-3.6, -1.0, -.8), Vector3(1.2, 1.2, 3.2), K], [Vector3(3.6, -1.0, -.8), Vector3(1.2, 1.2, 3.2), K], [Vector3(0, 2.1, -.8), Vector3(.7, 1.2, .7), K]]
		"heli_top": return [[Vector3(0, 2.8, -.8), Vector3(15.0, .2, .9), K], [Vector3(0, 2.8, -.8), Vector3(.9, .2, 15.0), K]]
		"jet": return [[Vector3(0, 0, 0), Vector3(2.4, 2.2, 15.0), STEEL], [Vector3(0, .1, -8.4), Vector3(1.3, 1.2, 2.6), K], [Vector3(0, 1.4, -3.6), Vector3(1.4, 1.0, 3.0), GLASS], [Vector3(0, 0, 2.0), Vector3(13.0, .4, 4.4), STEEL.darkened(.1)], [Vector3(-1.6, 1.8, 6.4), Vector3(.4, 3.4, 2.4), HOT], [Vector3(1.6, 1.8, 6.4), Vector3(.4, 3.4, 2.4), HOT], [Vector3(0, 0, 8.0), Vector3(1.8, 1.6, .8), Color("ffb040"), true]]
		"missile": return [[Vector3(0, 0, 0), Vector3(5.0, 5.0, 26.0), Color("eeeae0")], [Vector3(0, 0, -14.2), Vector3(3.2, 3.2, 4.0), HOT], [Vector3(0, 0, -6), Vector3(5.3, 5.3, 2.0), HOT], [Vector3(0, 0, 11), Vector3(12.0, .8, 5.0), HOT], [Vector3(0, 0, 11), Vector3(.8, 12.0, 5.0), HOT], [Vector3(0, 0, 14.4), Vector3(4.0, 4.0, 3.0), Color("ffb040"), true]]
	return []

static func mesh(what: String) -> ArrayMesh:
	if _made.has(what): return _made[what]
	var by: Dictionary[String, SurfaceTool] = {}; var paint: Dictionary[String, Material] = {}; var edge := SurfaceTool.new(); edge.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b: Array in boxes(what):
		var c: Color = b[2]; var glow := b.size() > 3; var k := c.to_html() + str(glow); var one := BoxMesh.new(); one.size = b[1]; var big := BoxMesh.new(); big.size = b[1] + Vector3.ONE * .32
		if not by.has(k):
			by[k] = SurfaceTool.new(); by[k].begin(Mesh.PRIMITIVE_TRIANGLES); var m := ShaderMaterial.new(); m.shader = load("res://shaders/toon.gdshader"); m.set_shader_parameter("paint", c); m.set_shader_parameter("glow", 1.0 if glow else 0.0); paint[k] = m
		by[k].append_from(one, 0, Transform3D(Basis(), b[0])); edge.append_from(big, 0, Transform3D(Basis(), b[0]))
	var out := ArrayMesh.new()
	for k in by: by[k].set_material(paint[k]); by[k].commit(out)
	var o := StandardMaterial3D.new(); o.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; o.albedo_color = Color(.01, .01, .02); o.cull_mode = BaseMaterial3D.CULL_FRONT; edge.set_material(o); edge.commit(out)
	_made[what] = out; return out
