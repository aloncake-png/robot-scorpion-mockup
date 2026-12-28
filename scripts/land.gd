class_name Land
extends Node3D
## The country: which kind of block lies where, how high it is, what is planned on it, and the ground you see.
## Made from maps/map_N.json (grown by grow_map.py in the Workshop). Blocks are flat; the streets between them carry the slopes.

const PITCH := 64.0
const SIDE := 39
const HALF := PITCH * SIDE * 0.5
const STEP_UP := 9.0
const BED := -12.0
const SEA := -3.0
enum {WATER, FIELD, FARM, SUBURB, TOWN, TOWERS, INDUSTRY, PARK}

var data: Dictionary
var kind := PackedByteArray()
var high := PackedFloat32Array()
var plans: Array[Array] = []          ## per block: what stands there, {nx, nz, nf, pitched, at, seed, far}
var cities: Array[Vector2] = []
var homes: Dictionary[String, Vector2] = {}
var start := Vector2.ZERO
var _lines: Array[PackedVector2Array] = []
var _near_line: Dictionary[Vector2i, Array] = {}


func world(p: Array) -> Vector2: return Vector2(p[0], p[1]) - Vector2.ONE * 1250.0
func block_of(x: float, z: float) -> Vector2i: return Vector2i(clampi(int(floor((x + HALF) / PITCH)), 0, SIDE - 1), clampi(int(floor((z + HALF) / PITCH)), 0, SIDE - 1))
func middle(b: Vector2i) -> Vector3: return Vector3((b.x + 0.5) * PITCH - HALF, high[b.x + b.y * SIDE], (b.y + 0.5) * PITCH - HALF)
func kind_at(b: Vector2i) -> int: return kind[b.x + b.y * SIDE]


## Height of the ground. Flat on a block, a straight slope across the 16 m street.
func height(x: float, z: float) -> float:
	var u := clampf((x + HALF) / PITCH - 0.5, 0.0, SIDE - 1.001); var v := clampf((z + HALF) / PITCH - 0.5, 0.0, SIDE - 1.001)
	var i := int(u); var j := int(v)
	var a := clampf((u - i - 0.375) * 4.0, 0.0, 1.0); var b := clampf((v - j - 0.375) * 4.0, 0.0, 1.0)
	var k := i + j * SIDE
	return lerpf(lerpf(high[k], high[k + 1], a), lerpf(high[k + SIDE], high[k + SIDE + 1], a), b)


func load_map(path: String) -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string(path))
	kind.resize(SIDE * SIDE); high.resize(SIDE * SIDE); plans.resize(SIDE * SIDE)
	var lev := PackedInt32Array(); lev.resize(SIDE * SIDE)
	for z in SIDE:
		for x in SIDE:
			var cx := clampi(int((x + 0.5) * PITCH / 25.0), 0, 99); var cz := clampi(int((z + 0.5) * PITCH / 25.0), 0, 99)
			kind[x + z * SIDE] = int((data.K[cz] as String)[cx]); lev[x + z * SIDE] = int((data.H[cz] as String)[cx])
	for again in 6:   # never two steps between neighbours, corners included
		for z in SIDE:
			for x in SIDE:
				for q: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
					var n := Vector2i(x, z) + q
					if n.x >= 0 and n.y >= 0 and n.x < SIDE and n.y < SIDE: lev[x + z * SIDE] = mini(lev[x + z * SIDE], (0 if kind[n.x + n.y * SIDE] == WATER else lev[n.x + n.y * SIDE] + 1))
	for i in kind.size(): high[i] = BED if kind[i] == WATER else lev[i] * STEP_UP
	for c: Array in data.cities: cities.append(world(c))
	for h: String in data.homes: homes[h] = world(data.homes[h])
	start = world(data.start) + Vector2(45, 0)
	for r: Array in data.roads: _lines.append(_curve(r))
	_lines.append(_curve(data.rail))
	for l in _lines:
		for p in l:
			var k := Vector2i(int(floor(p.x / 32.0)), int(floor(p.y / 32.0)))
			if not _near_line.has(k): _near_line[k] = []
			_near_line[k].append(p)
	for z in SIDE:
		for x in SIDE: plans[x + z * SIDE] = _plan(Vector2i(x, z))
	_show_ground()


func _curve(points: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points.size() - 1:
		var a := world(points[i]); var b := world(points[i + 1]); var n := maxi(1, int(a.distance_to(b) / 4.0))
		for k in n: out.append(a.lerp(b, float(k) / n))
	out.append(world(points[-1])); return out


func on_line(x: float, z: float, room: float) -> bool:
	var k := Vector2i(int(floor(x / 32.0)), int(floor(z / 32.0)))
	for j in range(-1, 2):
		for i in range(-1, 2):
			for p: Vector2 in _near_line.get(k + Vector2i(i, j), []):
				if p.distance_squared_to(Vector2(x, z)) < room * room: return true
	return false


## What stands on a block. The same block always gives the same answer.
func _plan(b: Vector2i) -> Array:
	var out: Array = []; var r := RandomNumberGenerator.new(); r.seed = hash([data.seed, b.x, b.y])
	var c := middle(b); var here := Vector2(c.x, c.z)
	for p in cities: if here.distance_to(p) < 62.0: return out        # room for the landmark
	var put := func(x: float, z: float, nx: int, nz: int, nf: int, pitched: bool) -> void:
		if not on_line(c.x + x, c.z + z, maxi(nx, nz) * 2.0 + 9.0): out.append({nx = nx, nz = nz, nf = nf, pitched = pitched, at = c + Vector3(x, 0, z), seed = r.randi(), far = -1})
	for h: String in homes:
		if h != "Carrier" and here.distance_to(homes[h]) < 46.0:
			for q: float in [-13.0, 13.0]:
				for w: float in [-12.0, 12.0]: put.call(w, q, 5, 4, r.randi_range(2, 3), false)
			return out
	match kind_at(b):
		SUBURB:
			for z: float in [-12.0, 12.0]:
				for x: float in [-15.5, 0.0, 15.5]:
					if r.randf() < 0.88: put.call(x, z + r.randf_range(-1.5, 1.5), 2 if r.randf() < 0.5 else 3, 2 if r.randf() < 0.6 else 3, 2, true)
		TOWN:
			for z: float in [-12.0, 12.0]:
				for x: float in [-12.0, 12.0]: put.call(x, z, r.randi_range(3, 5), r.randi_range(3, 4), r.randi_range(3, 8), false)
		TOWERS:
			var near := 1.0 - clampf(cities.map(func(p: Vector2) -> float: return here.distance_to(p)).min() / 330.0, 0.0, 1.0)
			put.call(-9.0, -8.0, r.randi_range(5, 6), r.randi_range(5, 6), int(lerpf(11, 27, near)) + r.randi_range(-3, 4), false)
			put.call(14.0, 10.0, 4, 5, r.randi_range(6, 13), false)
			put.call(-10.0, 16.0, 4, 3, r.randi_range(3, 6), false)
		INDUSTRY:
			put.call(-1.0, -11.0, r.randi_range(8, 11), 5, 3, false)
			put.call(-11.0, 13.0, 5, 4, r.randi_range(2, 4), false); put.call(13.0, 13.0, 2, 2, r.randi_range(6, 9), false)
		FARM:
			if r.randf() < 0.55: put.call(r.randf_range(-13, 13), -12.0, 3, 2, 2, true)
			if r.randf() < 0.45: put.call(r.randf_range(-10, 10), 12.0, 5, 3, 2, true)
	return out


func _paint(b: Vector2i) -> Color:
	var n := fmod(b.x * 0.37 + b.y * 0.61, 1.0) * 0.02
	match kind_at(b):
		WATER: return Color(0.05, 0.08, 0.08)
		FIELD: return Color(0.075 + n, 0.12 + n, 0.05)
		FARM: return Color(0.11 + n * 2, 0.105 + n, 0.045)
		SUBURB: return Color(0.07, 0.13, 0.06)
		PARK: return Color(0.05, 0.14, 0.055)
		INDUSTRY: return Color(0.13, 0.12, 0.11)
		_: return Color(0.14, 0.14, 0.16)


func _show_ground() -> void:
	var at := PackedFloat32Array([-HALF - 2500.0])
	for i in SIDE: at.append(i * PITCH - HALF + 8.0); at.append(i * PITCH - HALF + 56.0)
	at.append(HALF + 2500.0)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in at.size() - 1:
		for i in at.size() - 1:
			var b := Vector2i(clampi((i - 1) / 2, 0, SIDE - 1), clampi((j - 1) / 2, 0, SIDE - 1)); var c := _paint(b)
			if i % 2 == 0 or j % 2 == 0:   # a street, if somebody lives beside it
				var n := Vector2i(mini(b.x + (1 if i % 2 == 0 else 0), SIDE - 1), mini(b.y + (1 if j % 2 == 0 else 0), SIDE - 1))
				if kind_at(b) >= SUBURB and kind_at(n) >= SUBURB: c = Color(0.10, 0.105, 0.12)
			var p: Array[Vector3] = []
			for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var x := at[i + q.x]; var z := at[j + q.y]; p.append(Vector3(x, height(x, z), z))
			st.set_color(c)
			for k: int in ([0, 1, 2, 0, 2, 3] if absf(p[0].y - p[2].y) <= absf(p[1].y - p[3].y) else [1, 2, 3, 1, 3, 0]): st.add_vertex(p[k])
	st.generate_normals()
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/ground.gdshader")
	var g := MeshInstance3D.new(); g.mesh = st.commit(); g.material_override = m; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g)
	for i in _lines.size():
		if i < _lines.size() - 1: _ribbon(_lines[i], 7.0, Color(0.20, 0.205, 0.225), 0.25); _ribbon(_lines[i], 0.35, Color(0.8, 0.7, 0.4), 0.42)
		else:
			_ribbon(_lines[i], 3.2, Color(0.12, 0.09, 0.07), 0.55)
			for s: float in [-1.2, 1.2]: _ribbon(_lines[i], 0.22, Color(0.55, 0.57, 0.62), 0.9, s)
	var w := PlaneMesh.new(); w.size = Vector2(7500, 7500); var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.02, 0.07, 0.13, 0.86); wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; wm.roughness = 0.12; wm.metallic = 0.3; w.material = wm
	var water := MeshInstance3D.new(); water.mesh = w; water.position.y = SEA; add_child(water)


func _ribbon(line: PackedVector2Array, wide: float, c: Color, lift: float, aside := 0.0) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); var open := false
	for i in line.size():
		var d := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized().orthogonal(); var p := line[i] + d * aside
		if height(p.x, p.y) < -0.5:   # over water: the bridge carries it
			if open: _close(st, c); st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); open = false
			continue
		open = true
		for s: float in [-1.0, 1.0]:
			var e := p + d * wide * s; st.set_normal(Vector3.UP); st.add_vertex(Vector3(e.x, maxf(height(e.x, e.y), height(p.x, p.y)) + lift, e.y))
	if open: _close(st, c)


func _close(st: SurfaceTool, c: Color) -> void:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.9; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var g := MeshInstance3D.new(); g.mesh = st.commit(); g.material_override = m; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g)
