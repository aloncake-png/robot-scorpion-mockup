class_name City
extends Node3D
## The district: where everything stands, what a hit touches, and the score of the damage.

signal broke(rooms: int)
signal struck(point: Vector3, radius: float)   ## every blow, whoever gave it
var ours := true          ## false while the enemy does the damage: no scrap, no noise

const HALF := Land.HALF
const NEAR := 235.0      ## real rooms this far round the scorpion
const GONE := 320.0      ## untouched blocks beyond this are put away

var now := 1.0
var hero: Node3D
var effects: Effects
var crowd: Crowd
var buildings: Array[Building] = []
var toppling: Array[Building] = []
var rooms_broken := 0
var flattened := 0
var pieces := 0
var _grid: Dictionary[Vector2i, Building] = {}
var _down: Dictionary[Building, bool] = {}
var land := Land.new()
var landmarks: Landmarks
var _blocks: Dictionary[Vector2i, Dictionary] = {}      ## loaded: {node, buildings, props}
var _asked: Dictionary[Vector2i, int] = {}
var _ready_blocks: Array[Dictionary] = []
var _lock := Mutex.new()
var _far: MultiMesh; var _roofs: MultiMesh
var _prop_grid: Dictionary[Vector2i, Array] = {}
var _tick := 0


func build(map: String) -> void:
	BuildingMaker.setup()
	add_child(land); land.load_map(map)
	_far_view()
	landmarks = Landmarks.new(); landmarks.city = self; add_child(landmarks); landmarks.build()


## Every building of the country as one plain box, and a roof for the houses.
func _far_view() -> void:
	var all: Array[Dictionary] = []
	for list in land.plans: all.append_array(list)
	var made: Array[MultiMesh] = []
	for roof: bool in [false, true]:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true
		var mat: Material
		if roof:
			var pm := PrismMesh.new(); pm.size = Vector3.ONE; mm.mesh = pm; var sm := StandardMaterial3D.new(); sm.albedo_color = Color(0.13, 0.08, 0.07); sm.roughness = 1.0; mat = sm
		else:
			mm.mesh = BoxMesh.new(); var sh := ShaderMaterial.new(); sh.shader = load("res://shaders/far.gdshader"); mat = sh
		mm.instance_count = all.size(); made.append(mm)
		var g := MultiMeshInstance3D.new(); g.multimesh = mm; g.material_override = mat; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.custom_aabb = AABB(Vector3(-HALF, -20, -HALF), Vector3(HALF * 2, 260, HALF * 2)); add_child(g)
	_far = made[0]; _roofs = made[1]
	for i in all.size():
		all[i].far = i; _show_far(all[i], true); _far.set_instance_color(i, Color(0.36, 0, 0))


func _show_far(p: Dictionary, yes: bool) -> void:
	var size := Vector3(p.nx * 4.0, p.nf * 3.5, p.nz * 4.0) if yes else Vector3.ZERO
	_far.set_instance_transform(p.far, Transform3D(Basis.from_scale(size), p.at + Vector3(0, p.nf * 1.75, 0)))
	var tall: float = (p.nz * 2.0 + 0.7) * tan(0.6)
	var roof := Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(p.nz * 4.0 + 1.4, tall, p.nx * 4.0)) if yes and p.pitched else Basis.from_scale(Vector3.ZERO)
	_roofs.set_instance_transform(p.far, Transform3D(roof, p.at + Vector3(0, p.nf * 3.5 + tall * 0.5, 0)))


# ---- blocks come and go. Building one happens on a worker thread; only putting it in place happens here.

func _keep_near() -> void:
	var h := hero.global_position; var ahead: Vector3 = h + (hero.speed_now as Vector3) * 2.0
	var b := land.block_of(ahead.x, ahead.z); var n := int(NEAR / Land.PITCH) + 1; var want: Array[Vector2i] = []
	for z in range(-n, n + 1):
		for x in range(-n, n + 1):
			var k := b + Vector2i(x, z)
			if k.x < 0 or k.y < 0 or k.x >= Land.SIDE or k.y >= Land.SIDE or _blocks.has(k) or _asked.has(k) or land.kind_at(k) == Land.WATER: continue
			if _flat(land.middle(k), ahead) < NEAR: want.append(k)
	want.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return _flat(land.middle(p), h) < _flat(land.middle(q), h))
	for k in want:
		if _asked.size() >= 12: break
		_asked[k] = WorkerThreadPool.add_task(_make_block.bind(k), false, "block")
	for k: Vector2i in _blocks.keys():
		if _flat(land.middle(k), h) > GONE and _asked.is_empty() and not _blocks[k].buildings.any(func(q: Building) -> bool: return q.touched) and not _blocks[k].props.any(func(q: Dictionary) -> bool: return not q.whole):
			_put_away(k); break


func _flat(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()


## Load everything round the start before the first picture.
func fill_now() -> void:
	for again in 40:
		_keep_near()
		if _asked.is_empty(): break
		for k in _asked.keys(): WorkerThreadPool.wait_for_task_completion(_asked[k]); _asked[k] = -1
		while not _ready_blocks.is_empty(): _take_one()


func _make_block(k: Vector2i) -> void:   # worker thread: touches nothing but its own things
	var dice := RandomNumberGenerator.new(); dice.seed = hash([k.x, k.y, 77])
	var plan: Array = land.plans[k.x + k.y * Land.SIDE]; var made: Array[Building] = []
	for p: Dictionary in plan:
		dice.seed = p.seed; var q := BuildingMaker.make(dice, p.nx, p.nz, p.nf, p.pitched); q.position = p.at; made.append(q)
	var pr := BlockProps.new(); pr.fill(k, land, dice, plan)
	_lock.lock(); _ready_blocks.append({k = k, buildings = made, props = pr}); _lock.unlock()


func _take_one() -> void:
	_lock.lock(); var d: Dictionary = _ready_blocks.pop_front(); _lock.unlock()
	var k: Vector2i = d.k; var task: int = _asked[k]
	if task >= 0: WorkerThreadPool.wait_for_task_completion(task)
	_asked.erase(k)
	var pr: BlockProps = d.props; var ground := land.middle(k).y
	for b: Building in d.buildings: place(b, ground)
	add_child(pr); pr.set_instance_shader_parameter("ground", ground)
	for q in pr.items:
		var g := Vector2i(int(floor(q.at.x / 16.0)), int(floor(q.at.z / 16.0)))
		if not _prop_grid.has(g): _prop_grid[g] = []
		_prop_grid[g].append(q)
	for p: Dictionary in land.plans[k.x + k.y * Land.SIDE]: _show_far(p, false)
	_blocks[k] = {node = pr, buildings = d.buildings, props = pr.items}


func _put_away(k: Vector2i) -> void:
	var d := _blocks[k]
	for b: Building in d.buildings:
		for g in b.cells: _grid.erase(g)
		pieces -= b.multimesh.instance_count; buildings.erase(b); b.queue_free()
	for q: Dictionary in d.props: _prop_grid.erase(Vector2i(int(floor(q.at.x / 16.0)), int(floor(q.at.z / 16.0))))
	d.node.queue_free(); _blocks.erase(k)
	for p: Dictionary in land.plans[k.x + k.y * Land.SIDE]: _show_far(p, true)


## Puts a finished building into the world. `ground` = the height its rubble lands on.
func place(b: Building, ground: float) -> void:
	b.city = self; add_child(b); b.set_instance_shader_parameter("ground", ground)
	buildings.append(b); pieces += b.multimesh.instance_count
	for z in range(-b.nz, b.nz + 1):
		for x in range(-b.nx, b.nx + 1):
			var k := _key(b.position + Vector3(x * 1.98, 0, z * 1.98))
			if not _grid.has(k): _grid[k] = b; b.cells.append(k)


func _key(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x / 4.0)), int(floor(p.z / 4.0)))


func building_at(p: Vector3) -> Building:
	return _grid.get(_key(p))


func blocked(p: Vector3) -> bool:
	var b: Building = _grid.get(_key(p))
	return (b != null and b.left > 0) or land.height(p.x, p.z) < -1.0


## Everything a blow does. Returns rooms destroyed.
func hit(point: Vector3, radius: float, push: Vector3) -> int:
	var seen: Dictionary[Building, bool] = {}
	var reach := radius + 4.0
	var steps := int(ceil(reach / 4.0))
	for z in range(-steps, steps + 1):
		for x in range(-steps, steps + 1):
			var b: Building = _grid.get(_key(point + Vector3(x * 4.0, 0, z * 4.0)))
			if b: seen[b] = true
	var n := 0
	for b in seen:
		var was := b.ours; b.ours = ours; var got := b.hit(point, radius, push); n += got
		if got == 0: b.ours = was   # what falls later still belongs to whoever hit it last
	struck.emit(point, radius)
	if point.y - radius < land.height(point.x, point.z) + 4.0:
		_hit_props(point, radius, push)
		crowd.squash(point, radius * 0.8)
	return n


func _hit_props(point: Vector3, radius: float, push: Vector3) -> void:
	var k := Vector2i(int(floor(point.x / 16.0)), int(floor(point.z / 16.0)))
	for z in range(-1, 2):
		for x in range(-1, 2):
			for p: Dictionary in _prop_grid.get(k + Vector2i(x, z), []):
				if not p.whole: continue
				var away: Vector3 = p.at - point; away.y = 0
				if away.length() > radius + 1.0: continue
				p.whole = false
				var v := push * 0.7 + away.normalized() * randf_range(4, 10) + Vector3(0, randf_range(7, 15), 0)
				if p.kind == "fence": v *= 0.5
				for id: int in p.ids:
					var o := v + Vector3(randf_range(-2, 2), randf_range(-1, 3), randf_range(-2, 2))
					p.owner.multimesh.set_instance_custom_data(id, Color(o.x, o.y, o.z, now + 0.001))
				if p.light: p.light.queue_free(); p.light = null
				if p.kind == "car": effects.explode(p.at + Vector3.UP * 1.5)


func report(b: Building, at: Vector3, rooms: int) -> void:
	rooms_broken += rooms
	if b.ours: broke.emit(rooms)
	effects.collapse(at, rooms)
	if b.left < b.total * 0.2 and not _down.has(b):
		_down[b] = true; flattened += 1


func away_from_hero(p: Vector3) -> Vector3:
	var d := p - hero.global_position; d.y = 0
	return d.normalized() if d.length() > 0.1 else Vector3.FORWARD


func big_moment(at: Vector3, tall: float) -> void:
	effects.groan(at, tall)


func crash_line(from: Building, foot: Vector3, up: Vector3, tall: float, dir: Vector3) -> void:
	var before := ours; ours = from.ours
	var n := int(tall / 9.0) + 1
	for i in n:
		var s := foot + up * tall * (i + 0.5) / n; s.y = land.height(s.x, s.z) + 4.0
		effects.dust(s, 2.4)
		hit(s, 6.5, dir * 8.0 + Vector3.DOWN * 4.0)
	ours = before
	effects.crash(foot + up * tall * 0.5, tall)
	if not _down.has(from) and from.left < from.total * 0.4: _down[from] = true; flattened += 1


## Only buildings near the line from the camera to the scorpion get the see-through surface.
func _clear_the_view() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var a := Vector2(cam.global_position.x, cam.global_position.z); var h := Vector2(hero.global_position.x, hero.global_position.z)
	for b in buildings:
		var p := Vector2(b.position.x, b.position.z)
		var near := Geometry2D.get_closest_point_to_segment(p, a, h).distance_to(p) < 20.0 + maxi(b.nx, b.nz) * 3.0
		var want: Material = BuildingMaker.see_through if near else null
		if b.material_override != want: b.material_override = want


func _process(delta: float) -> void:
	now += delta
	RenderingServer.global_shader_parameter_set("game_time", now)


func _physics_process(delta: float) -> void:
	_tick += 1; var t0 := Time.get_ticks_usec()
	if _tick % 8 == 0: _keep_near()
	if not _ready_blocks.is_empty(): _take_one()
	clock("blocks", t0); t0 = Time.get_ticks_usec()
	var budget := 5
	for b in buildings:
		if b.dirty_from >= 0:
			b.settle(); budget -= 1
			if budget <= 0: break
	clock("settle", t0); t0 = Time.get_ticks_usec()
	if _tick % 6 == 0: _clear_the_view()
	for b: Building in toppling.duplicate():
		if b.topple(delta): toppling.erase(b)
	clock("topple", t0)


var slow: Dictionary[String, float] = {}
func clock(what: String, t0: int) -> void: slow[what] = maxf(slow.get(what, 0.0), (Time.get_ticks_usec() - t0) / 1000.0)
