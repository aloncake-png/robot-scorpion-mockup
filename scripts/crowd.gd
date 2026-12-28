class_name Crowd
extends MultiMeshInstance3D
## Thousands of pill people. Each gets a new heading now and then; the walking in between is a formula in pill.gdshader.

const COUNT := 3000
const PER_TICK := 75
const FEAR := 75.0
const REACH := 270.0     ## people live this far round the scorpion; the ones left behind turn up ahead

var city: City
var squashed := 0
var _at := PackedVector3Array()
var _speed := PackedVector3Array()
var _since := PackedFloat32Array()
var _flat := PackedByteArray()
var _next := 0
var _scared_until := 0.0; var _scared_at := Vector3.ZERO; var _scared_reach := 0.0
var _climb := PackedFloat32Array()
var _cell: Array[Vector2i] = []
var _cells: Dictionary[Vector2i, Dictionary] = {}   ## who is in which 32 m square


func start() -> void:
	var pill := CapsuleMesh.new(); pill.radius = 0.55; pill.height = 2.5; pill.radial_segments = 8; pill.rings = 3
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/pill.gdshader"); pill.material = m
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true; mm.use_custom_data = true; mm.mesh = pill; mm.instance_count = COUNT
	multimesh = mm; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-City.HALF, -20, -City.HALF), Vector3(City.HALF * 2, 120, City.HALF * 2))
	_at.resize(COUNT); _speed.resize(COUNT); _since.resize(COUNT); _flat.resize(COUNT); _climb.resize(COUNT); _cell.resize(COUNT)
	for i in COUNT:
		_at[i] = _somewhere(25.0)
		mm.set_instance_color(i, Color.from_hsv(randf(), randf_range(0.5, 0.95), randf_range(0.6, 1.0), randf() * 0.99))
		_head(i)


func _somewhere(from: float) -> Vector3:
	var h := city.hero.global_position; var p := Vector3.ZERO
	for t in 14:
		var a := randf() * TAU; var d := sqrt(randf_range(from * from, REACH * REACH) / (REACH * REACH)) * REACH
		p = h + Vector3(cos(a), 0, sin(a)) * d; p.x = clampf(p.x, -City.HALF, City.HALF); p.z = clampf(p.z, -City.HALF, City.HALF)
		var k := city.land.kind_at(city.land.block_of(p.x, p.z))
		if randf() < [0.0, 0.03, 0.08, 0.7, 1.0, 1.0, 0.5, 0.5][k] and not city.blocked(p):
			p.y = city.land.height(p.x, p.z) + 1.25; return p
	return Vector3(p.x, -60.0, p.z)   # nobody lives here: wait below the ground


func where(i: int) -> Vector3:
	return _at[i] + _speed[i] * minf(city.now - _since[i], 2.0)


func _head(i: int) -> void:
	var p := where(i)
	var away := p - city.hero.global_position; away.y = 0
	var v := Vector3.ZERO
	var far := away.length()
	if far < FEAR * (0.6 + 0.9 * fmod(i * 0.618, 1.0)) or (city.now < _scared_until and p.distance_to(_scared_at) < _scared_reach):
		v = away.normalized().rotated(Vector3.UP, randf_range(-0.6, 0.6)) * randf_range(9.0, 14.0)
	elif randf() < 0.75:
		v = [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK].pick_random() * randf_range(1.5, 3.0)
	for k: float in [0.0, 1.0, -1.0, 2.0, -2.0]:
		var w := v.rotated(Vector3.UP, k * 0.8)
		if not city.blocked(p + w * 0.7): v = w; break
		if k == -2.0: v = Vector3.ZERO
	if far > REACH + 30.0: p = _somewhere(190.0); v = Vector3.ZERO
	if p.y < -50.0:
		if randf() < 0.3: p = _somewhere(190.0)
		_at[i] = p; _speed[i] = Vector3.ZERO; _climb[i] = 0.0; _since[i] = city.now; _show(i); return
	p.y = city.land.height(p.x, p.z) + 1.25
	_climb[i] = clampf((city.land.height(p.x + v.x * 0.7, p.z + v.z * 0.7) + 1.25 - p.y) / 0.7, -20.0, 20.0)
	_at[i] = p; _speed[i] = v; _since[i] = city.now
	_show(i)


func _show(i: int) -> void:
	multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, _at[i]))
	multimesh.set_instance_custom_data(i, Color(_speed[i].x, _speed[i].z, _since[i], 1.0 if _flat[i] else 100.0 + _climb[i]))
	var k := Vector2i(int(floor(_at[i].x / 32.0)), int(floor(_at[i].z / 32.0)))
	if k != _cell[i] or not _cells.has(k):
		if _cells.has(_cell[i]): _cells[_cell[i]].erase(i)
		if not _cells.has(k): _cells[k] = {}
		_cell[i] = k
	_cells[k][i] = true


## Everybody in reach runs, for a while.
func scare(at: Vector3, reach: float, secs: float) -> void:
	_scared_until = city.now + secs; _scared_at = at; _scared_reach = reach
	for i in COUNT: if not _flat[i] and where(i).distance_to(at) < reach: _head(i)


func squash(point: Vector3, radius: float) -> void:
	var near: Array = []; var c := Vector2i(int(floor(point.x / 32.0)), int(floor(point.z / 32.0)))
	for z in range(-1, 2):
		for x in range(-1, 2): near.append_array(_cells.get(c + Vector2i(x, z), {}).keys())
	for i: int in near:
		if _flat[i]: continue
		var p := where(i)
		if Vector2(p.x - point.x, p.z - point.z).length() < radius:
			_flat[i] = 1; squashed += 1
			_at[i] = Vector3(p.x, city.land.height(p.x, p.z), p.z); _speed[i] = Vector3.ZERO; _since[i] = city.now
			_show(i)


func _physics_process(_d: float) -> void:
	for n in PER_TICK:
		_next = (_next + 1) % COUNT
		if not _flat[_next]: _head(_next)
		elif where(_next).distance_to(city.hero.global_position) > REACH + 60.0: _flat[_next] = 0; _head(_next)
