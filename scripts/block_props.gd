class_name BlockProps
extends MultiMeshInstance3D
## Cars, trees, fences, lamps and crops of one block. Made on a worker thread, falls apart by the same formula as buildings.

const PAINTS: Array[Color] = [Color("c8402f"), Color("d8d8d8"), Color("3566b8"), Color("e0b32e"), Color("30343c"), Color("6fae7a")]
var items: Array[Dictionary] = []
var _forms: Array[Transform3D] = []
var _tints := PackedColorArray()
var _land: Land; var _d: RandomNumberGenerator; var _c: Vector3; var _plan: Array


func fill(k: Vector2i, land: Land, dice: RandomNumberGenerator, plan: Array) -> void:
	_land = land; _d = dice; _c = land.middle(k); _plan = plan
	var kind := land.kind_at(k)
	match kind:
		Land.SUBURB:
			for z: float in [-12.0, 12.0]:
				for x: float in [-8.0, 7.5, 22.0]: _tree(x, z + _d.randf_range(-9, 9))
			for x in range(-11, 12):
				if x % 4 != 0: _prop([[Vector3(0, 0.6, 0), Vector3(2.0, 1.2, 0.12), Color("8a6a48"), 0]], x * 2.1, 0, 0.0, "fence")
		Land.PARK:
			for i in 16: _tree(_d.randf_range(-22, 22), _d.randf_range(-22, 22))
		Land.FARM:
			for i in 11: _prop([[Vector3(0, 0.7, 0), Vector3(44.0, 1.4, 1.1), Color(0.55, 0.46, 0.16).lightened(_d.randf() * 0.1), 0]], 0, -21 + i * 4.2, 0.0, "crop")
			_tree(-23, _d.randf_range(-20, 20)); _tree(23, _d.randf_range(-20, 20))
		Land.FIELD:
			for i in _d.randi_range(0, 7): _tree(_d.randf_range(-27, 27), _d.randf_range(-27, 27))
	if kind >= Land.SUBURB and kind != Land.PARK: _street()
	BuildingMaker.fill(self, _forms, _tints, AABB(_c - Vector3(60, 8, 60), Vector3(120, 60, 120)))
	visibility_range_end = 420.0


func _street() -> void:
	for i in 4:
		for s: float in [-27.4, 27.4]:
			if _d.randf() < 0.5: _car(-18 + i * 12 + _d.randf_range(-2, 2), s, PI * 0.5)
			if _d.randf() < 0.5: _car(s, -18 + i * 12 + _d.randf_range(-2, 2), 0.0)
	for s: float in [-22.5, 22.5]:
		if _prop([[Vector3(0, 3.5, 0), Vector3(0.25, 7, 0.25), Color("50545c"), 0], [Vector3(0, 7, 0), Vector3(1.6, 0.3, 0.6), Color("ffc070"), 6]], s, -s, 0.0, "lamp"):
			var l := OmniLight3D.new(); l.position = items[-1].at + Vector3(0, 7.5, 0); l.light_color = Color(1, 0.72, 0.4)
			l.omni_range = 20; l.light_energy = 3.0; l.distance_fade_enabled = true; l.distance_fade_begin = 150; l.distance_fade_length = 40
			add_child(l); items[-1].light = l


func _car(x: float, z: float, yaw: float) -> void:
	if absf(_land.height(_c.x + x * 1.15, _c.z + z * 1.15) - _c.y) > 0.4: return   # not parked on a slope
	_prop([[Vector3(0, 0.75, 0), Vector3(1.9, 0.8, 4.4), PAINTS[_d.randi() % PAINTS.size()], 0], [Vector3(0, 1.45, -0.2), Vector3(1.6, 0.7, 2.2), Color("20242c"), 0],
		[Vector3(0, 0.35, 1.4), Vector3(2.0, 0.6, 0.7), Color("111111"), 0], [Vector3(0, 0.35, -1.4), Vector3(2.0, 0.6, 0.7), Color("111111"), 0],
		[Vector3(0, 0.8, 2.2), Vector3(1.6, 0.2, 0.1), Color("fff0c0"), 6]], x, z, yaw, "car")


func _tree(x: float, z: float) -> void:
	var g := Color(0.16, 0.36 + _d.randf() * 0.12, 0.14); var h := _d.randf_range(0.8, 1.35)
	_prop([[Vector3(0, 1.6 * h, 0), Vector3(0.5, 3.4 * h, 0.5), Color("5a3f28"), 0], [Vector3(0, 4.2 * h, 0), Vector3(3.6, 3.0, 3.6) * h, g, 0],
		[Vector3(0.5, 6.0 * h, 0.3), Vector3(2.4, 2.2, 2.4) * h, g.lightened(0.1), 0]], x, z, _d.randf() * TAU, "tree")


func _prop(parts: Array, x: float, z: float, yaw: float, what: String) -> bool:
	var at := Vector3(_c.x + x, 0, _c.z + z)
	if _land.on_line(at.x, at.z, 24.0 if what == "crop" else 9.0): return false
	if what != "car" and what != "lamp":
		for p: Dictionary in _plan:
			if absf(at.x - p.at.x) < p.nx * 2.0 + (22.0 if what == "crop" else 0.6) and absf(at.z - p.at.z) < p.nz * 2.0 + 0.6: return false
	at.y = _land.height(at.x, at.z)
	var ids := PackedInt32Array(); var turn := Basis(Vector3.UP, yaw)
	for p: Array in parts:
		ids.append(_forms.size())
		_forms.append(Transform3D(turn.scaled_local(p[1]), at + turn * (p[0] as Vector3)))
		_tints.append(BuildingMaker.tint(p[2], p[3], 0.3 + _d.randf() * 0.5))
	items.append({ids = ids, at = at, kind = what, whole = true, light = null, owner = self})
	return true
