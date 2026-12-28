class_name BuildingMaker
## The kit: fills a Building with walls, floors, partitions and furniture. Add a new kind of building here.

const PAINTS: Array[Color] = [Color("f2a7b8"), Color("8fd3c8"), Color("f6d36b"), Color("9db8f2"), Color("e98a5b"), Color("b7e08a"), Color("cfa3ea"), Color("f3e3c3")]
const FLOORS: Array[Color] = [Color("a8713f"), Color("c99a63"), Color("7d8c99"), Color("b0524a"), Color("d8d2c4")]
const THINGS: Array[Color] = [Color("e2483d"), Color("2f86d6"), Color("f2f2f2"), Color("ffcf3f"), Color("37a86b"), Color("8a4fc7"), Color("ff8a3d")]
const ROOFS: Array[Color] = [Color("7a4038"), Color("55565e"), Color("6b4a3a"), Color("44525e")]
const SPREAD := 45.0

static var see_through: ShaderMaterial   ## only for buildings between the camera and the scorpion, it is dear
static var material: ShaderMaterial
static var box: BoxMesh


static func setup() -> void:
	see_through = ShaderMaterial.new(); see_through.shader = load("res://shaders/piece.gdshader")
	var code := see_through.shader.code; var a := code.find("/*SEE*/"); var b := code.find("/*END*/")
	material = ShaderMaterial.new(); material.shader = Shader.new(); material.shader.code = code.substr(0, a) + code.substr(b)
	box = BoxMesh.new(); box.material = material


## Uploads everything in one go. The one single set before it makes Godot keep its own copy, so later hits don't have to fetch it back.
static func fill(mmi: MultiMeshInstance3D, forms: Array[Transform3D], tints: PackedColorArray, grow: AABB) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true; mm.use_custom_data = true
	mm.mesh = box; mm.instance_count = forms.size(); mm.custom_aabb = grow
	mmi.multimesh = mm; mmi.custom_aabb = grow
	if forms.is_empty(): return
	mm.set_instance_custom_data(0, Color(0, 0, 0, 0))
	var a := PackedFloat32Array(); a.resize(forms.size() * 20); var k := 0
	for i in forms.size():
		var t := forms[i]; var b := t.basis; var c := tints[i]
		a[k] = b.x.x; a[k + 1] = b.y.x; a[k + 2] = b.z.x; a[k + 3] = t.origin.x
		a[k + 4] = b.x.y; a[k + 5] = b.y.y; a[k + 6] = b.z.y; a[k + 7] = t.origin.y
		a[k + 8] = b.x.z; a[k + 9] = b.y.z; a[k + 10] = b.z.z; a[k + 11] = t.origin.z
		a[k + 12] = c.r; a[k + 13] = c.g; a[k + 14] = c.b; a[k + 15] = c.a
		k += 20
	mm.buffer = a


static func tint(c: Color, kind: int, land: float) -> Color:
	return Color(c.r, c.g, c.b, kind + clampf(land, 0.05, 9.8) / 10.0)


## `shape` (x, z, floor) -> bool cuts the block into a figure; `paint_at` (x, z, floor) -> Color paints its outside, transparent = ordinary walls.
static func make(dice: RandomNumberGenerator, nx: int, nz: int, nf: int, pitched: bool, shape := Callable(), paint_at := Callable()) -> Building:
	var b := Building.new()
	b.nx = nx; b.nz = nz; b.nf = nf
	var count := nx * nz * nf
	b.alive.resize(count); b.alive.fill(1); b.full.resize(nf); b.full.fill(nx * nz); b.left = count
	if shape.is_valid():
		b.full.fill(0); b.left = 0
		for f in nf:
			for z in nz:
				for x in nx:
					var on: bool = shape.call(x, z, f); b.alive[b.cell_id(x, z, f)] = 1 if on else 0
					if on: b.full[f] += 1; b.left += 1
	b.total = b.left
	var there := func(x: int, z: int, f: int) -> bool: return x >= 0 and z >= 0 and f >= 0 and x < nx and z < nz and f < nf and b.alive[b.cell_id(x, z, f)] == 1
	var forms: Array[Transform3D] = []
	var tints := PackedColorArray()
	var C := Building.CELL; var H := Building.FLOOR_H
	var pile := clampf(nf * 0.35, 0.5, 7.0)
	var roof_paint: Color = ROOFS[dice.randi() % ROOFS.size()]
	var add := func(room: PackedInt32Array, at: Vector3, size: Vector3, yaw: float, c: Color, kind: int, tilt := 0.0) -> void:
		room.append(forms.size())
		var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt)
		forms.append(Transform3D(basis.scaled_local(size), at))
		tints.append(tint(c, kind, dice.randf() * dice.randf() * pile + 0.2))
		b.spots.append(at); b.standing.append(1); b.walls.append(1 if (kind >= 1 and kind <= 3) or kind == 7 else 0)
	for f in nf:
		for z in nz:
			for x in nx:
				var room := PackedInt32Array()
				if not b.alive[b.cell_id(x, z, f)]: b.rooms.append(room); continue
				var at := b.cell_spot(x, z, f)
				var under := at - Vector3(0, H * 0.5, 0)
				var paint: Color = PAINTS[dice.randi() % PAINTS.size()]
				var boards: Color = FLOORS[dice.randi() % FLOORS.size()]
				for s: float in [-0.25, 0.25]:
					add.call(room, under + Vector3(s * C, 0.12, 0), Vector3(C * 0.5, 0.25, C), 0.0, boards, 4)
				# outside walls, two pieces a side; local +Z of a wall looks out
				var sides: Array[Vector2i] = []
				if not there.call(x - 1, z, f): sides.append(Vector2i(-1, 0))
				if not there.call(x + 1, z, f): sides.append(Vector2i(1, 0))
				if not there.call(x, z - 1, f): sides.append(Vector2i(0, -1))
				if not there.call(x, z + 1, f): sides.append(Vector2i(0, 1))
				var skin: Color = paint_at.call(x, z, f) if paint_at.is_valid() else Color(0, 0, 0, 0)
				for side in sides:
					var out := Vector3(side.x, 0, side.y)
					var along := Vector3(side.y, 0, -side.x)
					var kind := 2 if dice.randf() < 0.42 else 3
					for s: float in [-0.25, 0.25]:
						add.call(room, at + out * (C * 0.5 - 0.15) + along * s * C, Vector3(C * 0.5, H, 0.3), atan2(out.x, out.z), skin if skin.a > 0.5 else paint, 7 if skin.a > 0.5 else (kind if dice.randf() < 0.85 else 1))
				# partitions between rooms
				if x < nx - 1 and dice.randf() < 0.5:
					add.call(room, at + Vector3(C * 0.5, 0, 0), Vector3(0.18, H * 0.95, C), 0.0, paint, 0)
				if z < nz - 1 and dice.randf() < 0.5:
					add.call(room, at + Vector3(0, 0, C * 0.5), Vector3(C, H * 0.95, 0.18), 0.0, paint, 0)
				_furnish(dice, add, room, under + Vector3(0, 0.25, 0))
				if not there.call(x, z, f + 1):
					if not pitched:
						add.call(room, at + Vector3(0, H * 0.5 + 0.15, 0), Vector3(C, 0.3, C), 0.0, skin if skin.a > 0.5 else Color("6a6c72"), 5)
						if skin.a < 0.5 and dice.randf() < 0.22: add.call(room, at + Vector3(0, H * 0.5 + 1.0, 0), Vector3(2.0, 1.6, 1.6), 0.0, Color("8b8f96"), 0)
					else:   # two slopes meeting over the middle of the depth
						var deep := nz * C * 0.5 + 0.7
						var slope := 0.6
						var near: float = absf(at.z) / deep
						var sgn := signf(at.z) if absf(at.z) > 0.1 else 0.0
						var top := at + Vector3(0, H * 0.5 + (1.0 - near) * deep * tan(slope), 0)
						if sgn == 0.0:
							for q: float in [-1.0, 1.0]:
								add.call(room, top + Vector3(0, -0.55, q * C * 0.25), Vector3(C, 0.3, C * 0.5 / cos(slope) + 0.1), 0.0, roof_paint, 5, q * slope)
						else:
							add.call(room, top, Vector3(C, 0.3, C / cos(slope) + 0.4), 0.0, roof_paint, 5, sgn * slope)
				b.rooms.append(room)
	_shell_first(b, forms, tints)
	fill(b, forms, tints, AABB(Vector3(-nx * C * 0.5 - SPREAD, -2, -nz * C * 0.5 - SPREAD), Vector3(nx * C + SPREAD * 2, nf * H + 30, nz * C + SPREAD * 2)))
	b.multimesh.visible_instance_count = b.shell
	return b


## Walls and roof get the first numbers, so a building nobody has opened draws only those.
static func _shell_first(b: Building, forms: Array[Transform3D], tints: PackedColorArray) -> void:
	var order := PackedInt32Array()
	for outer: bool in [true, false]:
		for i in forms.size():
			if (b.walls[i] == 1 or int(tints[i].a) == 5) == outer: order.append(i)
		if outer: b.shell = order.size()
	var new_id := PackedInt32Array(); new_id.resize(order.size())
	var f2 := forms.duplicate(); var t2 := tints.duplicate(); var s2 := b.spots.duplicate(); var w2 := b.walls.duplicate()
	for n in order.size():
		var i := order[n]; new_id[i] = n
		forms[n] = f2[i]; tints[n] = t2[i]; b.spots[n] = s2[i]; b.walls[n] = w2[i]
	for r in b.rooms.size():
		var room := b.rooms[r]
		for k in room.size(): room[k] = new_id[room[k]]
		b.rooms[r] = room


static func _furnish(dice: RandomNumberGenerator, add: Callable, room: PackedInt32Array, floor_at: Vector3) -> void:
	var c: Color = THINGS[dice.randi() % THINGS.size()]
	var o := Vector3(dice.randf_range(-0.7, 0.7), 0, dice.randf_range(-0.7, 0.7))
	var yaw := (dice.randi() % 4) * PI * 0.5
	var turn := Basis(Vector3.UP, yaw)
	match dice.randi() % 6:
		0:   # bed
			add.call(room, floor_at + o + Vector3(0, 0.35, 0), Vector3(1.5, 0.6, 2.2), yaw, c, 0)
			add.call(room, floor_at + o + turn * Vector3(0, 0.75, -0.8), Vector3(1.2, 0.25, 0.5), yaw, Color.WHITE, 0)
		1:   # table and chair
			add.call(room, floor_at + o + Vector3(0, 0.75, 0), Vector3(1.6, 0.15, 1.1), yaw, Color("b9824c"), 0)
			add.call(room, floor_at + o + turn * Vector3(0, 0.5, 1.0), Vector3(0.6, 1.0, 0.5), yaw, c, 0)
		2:   # sofa
			add.call(room, floor_at + o + Vector3(0, 0.35, 0), Vector3(2.1, 0.65, 0.9), yaw, c, 0)
			add.call(room, floor_at + o + turn * Vector3(0, 0.8, -0.4), Vector3(2.1, 0.8, 0.25), yaw, c, 0)
		3:   # shelves
			add.call(room, floor_at + o + Vector3(0, 1.1, 0), Vector3(1.6, 2.2, 0.45), yaw, Color("8a5a34"), 0)
		4:   # bath
			add.call(room, floor_at + o + Vector3(0, 0.4, 0), Vector3(1.0, 0.8, 2.0), yaw, Color.WHITE, 0)
		5:   # lamp
			add.call(room, floor_at + o + Vector3(0, 1.0, 0), Vector3(0.1, 2.0, 0.1), 0.0, Color("333333"), 0)
			add.call(room, floor_at + o + Vector3(0, 2.1, 0), Vector3(0.6, 0.45, 0.6), 0.0, Color("ffd890"), 6)
