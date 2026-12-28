class_name Building
extends MultiMeshInstance3D
## One building: a grid of rooms, each room a handful of boxes. Owns what stands, what holds it up and how it comes down.
## Filled by BuildingMaker. The falling itself is a formula in piece.gdshader.

const CELL := 4.0
const FLOOR_H := 3.5
const TIPS_FROM := 5   ## this many floors above a cut and the top goes over in one piece

var ours := true      ## who hit it last: the scorpion, or the enemy
var city: City
var nx := 1; var nz := 1; var nf := 1
var alive := PackedByteArray()
var rooms: Array[PackedInt32Array] = []      ## piece numbers per cell
var spots := PackedVector3Array()            ## piece centre, local
var walls := PackedByteArray()
var standing := PackedByteArray()
var left := 0                                ## cells still standing
var total := 0
var full := PackedInt32Array()               ## rooms on each floor when it was whole
var touched := false                         ## a touched building is never unloaded
var landmark := ""
var cells: Array[Vector2i] = []              ## its squares in the city's grid
var dirty_from := -1
var shell := 0                               ## how many pieces are walls and roof; the rest shows once opened

# the part that is toppling over
var _top: MultiMeshInstance3D
var _top_ids := PackedInt32Array()
var _axis := Vector3.RIGHT
var _dir := Vector3.FORWARD
var _angle := 0.0
var _spin := 0.0
var _tall := 0.0
var _low := 0.0


func height() -> float:
	return global_position.y + nf * FLOOR_H if left > 0 else -100.0

func cell_id(x: int, z: int, f: int) -> int:
	return x + nx * (z + nz * f)

func cell_spot(x: int, z: int, f: int) -> Vector3:
	return Vector3((x + 0.5 - nx * 0.5) * CELL, (f + 0.5) * FLOOR_H, (z + 0.5 - nz * 0.5) * CELL)


## Break everything within `radius` of a world point. Returns the number of rooms destroyed.
func hit(point: Vector3, radius: float, push: Vector3) -> int:
	if left == 0: return 0
	if multimesh.visible_instance_count >= 0: _maybe_open(point, radius)
	var p := point - global_position
	var ring := radius + 3.4
	var x0 := maxi(0, int(floor((p.x - ring) / CELL + nx * 0.5)))
	var x1 := mini(nx - 1, int(floor((p.x + ring) / CELL + nx * 0.5)))
	var z0 := maxi(0, int(floor((p.z - ring) / CELL + nz * 0.5)))
	var z1 := mini(nz - 1, int(floor((p.z + ring) / CELL + nz * 0.5)))
	var f0 := maxi(0, int(floor((p.y - ring) / FLOOR_H)))
	var f1 := mini(nf - 1, int(floor((p.y + ring) / FLOOR_H)))
	var broken := 0
	var middle := Vector3.ZERO
	for f in range(f0, f1 + 1):
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				var id := cell_id(x, z, f)
				if not alive[id]: continue
				var at := cell_spot(x, z, f)
				var far := at.distance_to(p)
				if far < radius + 0.6:
					alive[id] = 0; left -= 1; broken += 1; middle += at
					_drop(id, push, p, 0.0, false)
					if dirty_from < 0 or f < dirty_from: dirty_from = f
				elif far < ring:
					_drop(id, push * 0.35, p, 0.0, true)   # strip the walls only, the room stays
	if broken:
		city.report(self, global_position + middle / broken, broken)
	return broken


func _maybe_open(point: Vector3, radius: float) -> void:
	var p := (point - global_position).abs()
	if p.x < nx * CELL * 0.5 + radius + 4.0 and p.z < nz * CELL * 0.5 + radius + 4.0: multimesh.visible_instance_count = -1


func _drop(id: int, push: Vector3, from: Vector3, delay: float, only_walls: bool) -> void:
	touched = true
	for i in rooms[id]:
		if not standing[i] or (only_walls and not walls[i]): continue
		standing[i] = 0
		var out := (spots[i] - from); out.y = absf(out.y) * 0.3
		var v := push * randf_range(0.4, 1.1) + out.normalized() * randf_range(1.0, 7.0) + Vector3(0, randf_range(0.0, 6.0), 0)
		multimesh.set_instance_custom_data(i, Color(v.x, v.y, v.z, city.now + delay + 0.001))


## Once per tick when damaged: what is no longer held up comes down.
func settle() -> void:
	if dirty_from < 0: return
	var base := dirty_from
	dirty_from = -1
	if _top == null and _try_topple(base): return
	var held := PackedByteArray(); held.resize(nx * nz)
	for z in nz:
		for x in nx: held[x + z * nx] = 1 if base == 0 else alive[cell_id(x, z, base - 1)]
	var fell := 0; var middle := Vector3.ZERO
	for f in range(base, nf):
		var now := PackedByteArray(); now.resize(nx * nz)
		var count := 0; var here := 0
		for z in nz:
			for x in nx:
				var id := cell_id(x, z, f)
				if alive[id]:
					here += 1
					if held[x + z * nx]: now[x + z * nx] = 1; count += 1
		if here == 0: break
		var pancake := count < full[f] * 0.3 and f > 0 and full[f] > 4
		for z in nz:
			for x in nx:
				var id := cell_id(x, z, f)
				if not alive[id]: continue
				var i := x + z * nx
				var ok := now[i] == 1
				if not ok and not pancake:   # one room may hang off a neighbour that is held
					ok = (x > 0 and now[i - 1] == 1) or (x < nx - 1 and now[i + 1] == 1) or (z > 0 and now[i - nx] == 1) or (z < nz - 1 and now[i + nx] == 1)
				if pancake: ok = false
				held[i] = 1 if ok else 0
				if not ok:
					alive[id] = 0; left -= 1; fell += 1
					var at := cell_spot(x, z, f); middle += at
					_drop(id, Vector3(randf_range(-2, 2), -2, randf_range(-2, 2)), at + Vector3.UP * 3, 0.12 + (f - base) * 0.07 + randf() * 0.1, false)
		for i in nx * nz:
			if held[i] and not alive[i + nx * nz * f]: held[i] = 0
	if fell:
		city.report(self, global_position + middle / fell, fell)


func _try_topple(base: int) -> bool:
	if nf - base < TIPS_FROM: return false
	for f in range(base, mini(base + 4, nf - TIPS_FROM)):
		var count := 0; var sum := Vector3.ZERO
		for z in nz:
			for x in nx:
				if alive[cell_id(x, z, f)]:
					count += 1; sum += cell_spot(x, z, f)
		if count == 0 or count > full[f] * 0.55: continue
		var lean := sum / count; lean.y = 0.0
		var dir := -lean
		if dir.length() < 0.5: dir = city.away_from_hero(global_position)
		_start_topple(f + 1, dir.normalized())
		return true
	return false


func _start_topple(from: int, dir: Vector3) -> void:
	_dir = dir; _axis = Vector3.UP.cross(dir).normalized()
	_low = from * FLOOR_H; _tall = (nf - from) * FLOOR_H + 4.0
	_top_ids = PackedInt32Array()
	for f in range(from, nf):
		for z in nz:
			for x in nx:
				var id := cell_id(x, z, f)
				if not alive[id]: continue
				alive[id] = 0; left -= 1
				for i in rooms[id]:
					if standing[i]: _top_ids.append(i)
	var half := absf(dir.x) * nx * CELL * 0.5 + absf(dir.z) * nz * CELL * 0.5
	multimesh.visible_instance_count = -1
	var pivot := Vector3(dir.x * half * 0.6, _low, dir.z * half * 0.6)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true; mm.use_custom_data = true
	mm.mesh = multimesh.mesh; mm.instance_count = _top_ids.size()
	var gone := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
	for n in _top_ids.size():
		var i := _top_ids[n]
		var t := multimesh.get_instance_transform(i); t.origin -= pivot
		mm.set_instance_transform(n, t)
		mm.set_instance_color(n, multimesh.get_instance_color(i))
		mm.set_instance_custom_data(n, Color(0, 0, 0, 0))
		multimesh.set_instance_transform(i, gone); standing[i] = 0
	_top = MultiMeshInstance3D.new(); _top.multimesh = mm
	_top.custom_aabb = AABB(Vector3(-_tall, -_tall, -_tall) * 1.3, Vector3.ONE * _tall * 2.6)
	_top.material_override = BuildingMaker.see_through
	add_child(_top); _top.position = pivot; _top.set_instance_shader_parameter("ground", city.land.height(global_position.x, global_position.z))
	_angle = 0.05; _spin = 0.06
	city.toppling.append(self)
	city.big_moment(global_position + Vector3.UP * _low, _tall)


## Runs while the top is going over. Returns true when it is finished.
func topple(delta: float) -> bool:
	_spin += sin(_angle) * 48.0 / _tall * delta
	_angle += _spin * delta
	_top.basis = Basis(_axis, _angle)
	var up := _top.basis.y
	var foot := _top.global_position
	var crash := _angle > 1.5
	if _angle > 0.35 and not crash:
		for k in 5:
			var s := foot + up * _tall * (k + 1) / 5.0
			var other := city.building_at(s)
			if other and other != self and other.left > 0 and other.height() > s.y:
				other.ours = ours
				if other.hit(s, 7.0, _dir * 12.0) and other.nf >= 8: crash = true
	if not crash: return false
	var mm := _top.multimesh
	var w := _axis * _spin
	for n in mm.instance_count:
		var r := _top.basis * mm.get_instance_transform(n).origin
		var v := w.cross(r) * randf_range(0.25, 0.6)
		mm.set_instance_custom_data(n, Color(v.x + randf_range(-6, 6), v.y * 0.4 + randf_range(0, 9), v.z + randf_range(-6, 6), city.now + randf() * 0.12))
	city.crash_line(self, foot, up, _tall, _dir)
	return true
