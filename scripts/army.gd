class_name Army
extends Node3D
## Who fights back. Sector noise wakes the locals and fades when you leave; world heat calls the rest and never falls.
## Every kind has homes on the map: smash them all and that kind stops coming. Looks: army_looks.gd.

signal killed(scrap: int)
const LEVELS := [0.0, 700.0, 2600.0, 6000.0]     ## heat points where levels 1 to 4 begin
const NOISY := 45.0                              ## sector noise that wakes the locals
const SECTOR := 500.0
const MOST := 40
## level, homes, how many come together, most at once, seconds between groups, life, speed, scrap, first news
const KINDS := {
	pickup = [1, ["Gun club"], 5, 10, 24.0, 1.2, 31.0, 2, "LOCAL MAN: \"NO ROBOT BUG IS GONNA STEP ON MY TRUCK\""],
	patrol = [1, ["Police station"], 1, 2, 30.0, 1.2, 29.0, 2, "CHIEF OF POLICE: \"PLEASE STAY CALM. WE ARE FOLLOWING THE SCORPION\""],
	mortar = [2, ["Guard depot"], 2, 4, 32.0, 2.5, 24.0, 4, "NATIONAL GUARD ROLLS OUT MORTARS. WATCH FOR RED CIRCLES"],
	tank = [3, ["Army base"], 4, 8, 34.0, 5.0, 17.0, 6, "THE ARMY IS HERE: TANKS ON THE ROAD"],
	laser = [3, ["Army base", "Laboratory"], 2, 4, 38.0, 3.5, 19.0, 7, "SCIENTISTS: \"WE PUT A LASER ON A TRUCK\""],
	heli = [3, ["Airfield"], 2, 4, 36.0, 2.5, 36.0, 6, "ATTACK HELICOPTERS SEEN HIDING BEHIND TOWERS"],
	jet = [4, ["Airfield", "Carrier"], 2, 2, 20.0, 1.5, 190.0, 8, "GENERAL: \"SEND THE JETS\""],
	missile = [4, ["Missile silo"], 1, 1, 48.0, 999.0, 0.0, 0, "GENERAL: \"FIRE THE BIG ONE. WHAT LANDMARK?\""]}

class Unit extends Node3D:
	var kind := ""; var life := 1.0; var t := 0.0; var wait := 0.0; var group := 0; var home := Vector3.ZERO; var side := 1.0; var spin := 0.0
	var fleeing := false; var dazed := 0.0; var charmed := false; var spot := Vector3.INF; var cover: Building; var top: MeshInstance3D; var beam: MeshInstance3D; var lamps: Array[MeshInstance3D] = []; var shots := 0; var size := 4.0; var here := false

var city: City; var effects: Effects; var hero: Scorpion; var team: Team; var weapons: Weapons
var on := true
var heat := 0.0; var noise: Dictionary[Vector2i, float] = {}; var smashed: Dictionary[String, bool] = {}
var units: Array[Unit] = []; var flyers: Array[Unit] = []; var strikes: Array[Dictionary] = []
var _wait: Dictionary[String, float] = {}; var _met: Dictionary[String, bool] = {}; var _groups: Dictionary[int, int] = {}; var _g := 0; var _tick := 0; var _news := 0.0; var _said: Array[String] = []; var _level := 1; var _gate := 0.0; var _bits: Array[Dictionary] = []; var _blasts: Array[Vector3] = []
var _glows: Dictionary[Color, StandardMaterial3D] = {}


func _ready() -> void:
	city.broke.connect(func(n: int) -> void: heat += n; var s := sector(hero.global_position); noise[s] = minf(200.0, noise.get(s, 0.0) + n))
	city.struck.connect(_blow); city.landmarks.fell.connect(func(_w: String) -> void: heat += 900.0)
	for k: String in KINDS:
		_wait[k] = 3.0; ArmyLooks.mesh(k)
		if k in ["tank", "laser", "heli"]: ArmyLooks.mesh(k + "_top")
	for h in city.land.homes:
		var l := Label3D.new(); var p := city.land.homes[h]; l.text = h.to_upper(); l.font_size = 96; l.outline_size = 28; l.pixel_size = 0.09; l.modulate = Color("ff6a55"); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.name = h.validate_node_name()
		l.visibility_range_end = 650.0; add_child(l); l.global_position = Vector3(p.x, maxf(city.land.height(p.x, p.y), Land.SEA) + (62.0 if h == "Carrier" else 30.0), p.y)


func sector(p: Vector3) -> Vector2i: return Vector2i(int(floor((p.x + 1250.0) / SECTOR)), int(floor((p.z + 1250.0) / SECTOR)))
func here() -> float: return noise.get(sector(hero.global_position), 0.0)
func level() -> int:
	var n := 0
	for i in 4: if heat >= LEVELS[i]: n = i + 1
	return n
func hotter() -> void: if level() < 4: heat = LEVELS[level()]
func say(t: String) -> void: if not _said.has(t): _said.append(t)
func count(kind: String) -> int:
	var n := 0
	for u in units: if u.kind == kind: n += 1
	return n
func _flat(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()
func _floor(p: Vector3, up := 0.0) -> Vector3: return Vector3(p.x, maxf(city.land.height(p.x, p.z), Land.SEA) + up, p.z)
func _homes(kind: String) -> Array: return (KINDS[kind][1] as Array).filter(func(h: String) -> bool: return not smashed.has(h))


## A group sets out. near > 0: it starts that far from the scorpion instead of at home (for tests).
func send(kind: String, near := 0.0) -> bool:
	var from := _homes(kind); if from.is_empty(): return false
	from.sort_custom(func(a: String, b: String) -> bool: return city.land.homes[a].distance_to(Vector2(hero.position.x, hero.position.z)) < city.land.homes[b].distance_to(Vector2(hero.position.x, hero.position.z)))
	var k: Array = KINDS[kind]; var h: Vector2 = city.land.homes[from[0]]; var home := _floor(Vector3(h.x, 0, h.y)); _g += 1
	if not _met.has(kind): _met[kind] = true; say(k[8])
	if kind == "jet": _air_strike(home); return true
	if kind == "missile": _big_one(hero.global_position); return true
	_groups[_g] = k[2]
	for i: int in k[2]:
		var u := Unit.new(); u.kind = kind; u.life = k[5]; u.group = _g; u.home = home; u.side = 1.0 if i % 2 else -1.0; u.wait = 1.0 + i * 0.6; u.size = 6.0 if kind == "heli" else 4.0; u.shots = i
		var m := MeshInstance3D.new(); m.mesh = ArmyLooks.mesh(kind); u.add_child(m)
		if kind in ["tank", "laser", "heli"]: u.top = MeshInstance3D.new(); u.top.mesh = ArmyLooks.mesh(kind + "_top"); u.add_child(u.top)
		if kind == "laser" or kind == "tank": u.beam = _rod(Color(1, .2, .75) if kind == "laser" else Color(1, .15, .1)); add_child(u.beam)
		if kind == "patrol":
			for s: float in [-1.0, 1.0]: var q := _rod(Color(1, .1, .1) if s < 0 else Color(.15, .35, 1)); q.scale = Vector3(1.3, .8, 1.0); q.position = Vector3(s * .8, 4.0, .3); u.add_child(q); u.lamps.append(q)
		var tag := Label3D.new(); tag.text = "▼"; tag.font_size = 40; tag.outline_size = 14; tag.fixed_size = true; tag.pixel_size = .0009; tag.no_depth_test = true; tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED; tag.modulate = Color("ffd34d") if k[0] == 1 else Color("ff4a38"); tag.position.y = 9.0; tag.visibility_range_end = 300.0; u.add_child(tag)
		add_child(u); var a := randf() * TAU if near == 0.0 else hero.rotation.y + PI + randf_range(-.7, .7) + (0.0)
		u.global_position = home + Vector3(cos(a), 0, sin(a)) * randf_range(6, 26) if near == 0.0 else _floor(hero.global_position + Vector3(sin(a), 0, cos(a)) * (near + i * 6.0))
		if kind == "heli": u.global_position.y += 30.0; flyers.append(u)
		units.append(u)
	return true


func _glow(c: Color) -> StandardMaterial3D:
	if not _glows.has(c): var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(c.r * 2.4, c.g * 2.4, c.b * 2.4, c.a); _glows[c] = m; if c.a < 1.0: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.no_depth_test = true
	return _glows[c]
func _rod(c: Color) -> MeshInstance3D:
	var b := BoxMesh.new(); b.size = Vector3.ONE; b.material = _glow(c); var g := MeshInstance3D.new(); g.mesh = b; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return g
func _line(g: MeshInstance3D, a: Vector3, b: Vector3, thick: float) -> void:
	var d := b - a; g.visible = d.length() > 0.5
	if g.visible: g.global_transform = Transform3D(Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < .99 else Vector3.RIGHT) * Basis.from_scale(Vector3(thick, thick, d.length())), (a + b) * .5)
func _ring(p: Vector3, reach: float) -> MeshInstance3D:
	var t := TorusMesh.new(); t.inner_radius = .9; t.outer_radius = 1.0; t.rings = 48; t.ring_segments = 4; t.material = _glow(Color(1, .12, .08, .85)); var g := MeshInstance3D.new(); g.mesh = t; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g); g.global_position = _floor(p, 1.0); g.scale = Vector3(reach, 4, reach); return g

## A shot you can see: flies from a to b, then does something.
func _shoot(a: Vector3, b: Vector3, c: Color, thick: float, speed: float, then: Callable, arc := 0.0) -> void:
	var g := _rod(c); add_child(g); g.visible = false; _bits.append({a = a, b = b, t = 0.0, secs = maxf(.04, a.distance_to(b) / speed), g = g, thick = thick, then = then, arc = arc})
## The enemy breaks the city too, but you are not paid for it and nobody blames you.
func _smash(p: Vector3, radius: float, push: Vector3) -> void:
	city.ours = false; city.hit(p, radius, push); city.ours = true
func _burst(p: Vector3, radius: float, hurts: float, reach: float) -> void:
	_smash(p, radius, Vector3.UP * 8.0); effects.explode(p)
	if _flat(p, hero.global_position) < reach: hero.hurt(hurts, "blast")


## Every blow in the city passes here: claws, feet, falling towers, their own bombs.
func _blow(p: Vector3, radius: float) -> void:
	for i in range(units.size() - 1, -1, -1):
		var u := units[i]
		if absf(u.global_position.x - p.x) < radius + u.size and absf(u.global_position.z - p.z) < radius + u.size and absf(u.global_position.y + 2.0 - p.y) < radius + u.size + 2.0:
			var hard := radius / 3.0
			if u.kind == "tank" and (p - u.global_position).dot(-u.global_basis.z) > 1.5: hard *= .5   # thick in front
			hurt(u, hard)

func hurt(u: Unit, amount: float) -> void:
	if u.life <= 0.0: return
	u.life -= amount
	if u.life > 0.0: return
	for c in u.get_children(): if c is Label3D: c.queue_free()
	units.erase(u); flyers.erase(u); effects.explode(u.global_position + Vector3.UP * 2); killed.emit(KINDS[u.kind][7]); _groups[u.group] -= 1
	if u.beam: u.beam.queue_free(); u.beam = null
	var up := u.global_position + Vector3(randf_range(-9, 9), randf_range(9, 20), randf_range(-9, 9)); var w := create_tween()   # the wreck tumbles away
	w.tween_property(u, "global_position", up, .45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); w.parallel().tween_property(u, "rotation", u.rotation + Vector3(randf_range(-4, 4), 2, randf_range(-4, 4)), 1.0)
	w.tween_property(u, "global_position:y", city.land.height(up.x, up.z) - 5.0, .6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); w.tween_callback(u.queue_free)
	if u.kind == "pickup" and _groups[u.group] <= 2:
		for o in units: if o.group == u.group: o.fleeing = true


func _friendly(id: int) -> void:
	var foe := instance_from_id(id) as Unit
	if foe and foe.life > 0.0: effects.explode(foe.global_position); hurt(foe, 1.5)


## The scorpion's roar. Rock stuns; mind control makes them shoot each other.
func daze(at: Vector3, reach: float, secs: float, charm: bool) -> void:
	for u in units: if u.global_position.distance_to(at) < reach: u.dazed = secs; u.charmed = charm; u.t = 0.0; if u.beam: u.beam.visible = false


func _physics_process(delta: float) -> void:
	var t0 := Time.get_ticks_usec(); _tick += 1; _flights(delta); clock("shots", t0); t0 = Time.get_ticks_usec(); _strikes(delta); clock("strikes", t0); t0 = Time.get_ticks_usec(); _run(delta); clock("units", t0)


var slow: Dictionary[String, float] = {}      ## worst milliseconds per part, for the speed test
func clock(what: String, t0: int) -> void: slow[what] = maxf(slow.get(what, 0.0), (Time.get_ticks_usec() - t0) / 1000.0)


func _run(delta: float) -> void:
	if not on: return
	if not hero.dead: heat += delta * 1.5
	_news -= delta
	if _news <= 0.0 and not _said.is_empty(): team.says.emit(_said.pop_front()); _news = 7.0
	if level() != _level: _level = level(); effects.play("mind", 2, hero.global_position)
	var mine := sector(hero.global_position); var watched := false
	for u in units: if u.kind == "patrol" and u.here: watched = true
	for s in noise: if s != mine or not watched: noise[s] = maxf(0.0, noise[s] - delta * (1.2 if s == mine else 3.5))
	if _tick % 30 == 0: _look_at_homes()
	for i in range(units.size() - 1, -1, -1):
		if i < units.size(): var t0 := Time.get_ticks_usec(); var k := units[i].kind; _act(units[i], delta); clock(k, t0)
	if hero.dead: return
	_gate -= delta
	for k: String in KINDS: _wait[k] -= delta
	for k: String in KINDS:
		if _wait[k] > 0.0 or _gate > 0.0: continue
		var r: Array = KINDS[k]
		if level() < r[0] or (r[0] == 1 and here() < NOISY) or count(k) + r[2] > r[3] or units.size() + r[2] > MOST: continue
		if (k == "jet" or k == "missile") and strikes.size() > 0: continue
		var t0 := Time.get_ticks_usec(); send(k); clock("send " + k, t0); _wait[k] = r[4]; _gate = 1.2; return


func _look_at_homes() -> void:
	for h in city.land.homes:
		var p := city.land.homes[h]
		if smashed.has(h) or p.distance_to(Vector2(hero.global_position.x, hero.global_position.z)) > 210.0: continue
		var left := 0; var total := 0
		for b in city.buildings: if Vector2(b.position.x, b.position.z).distance_to(p) < (75.0 if h == "Carrier" else 46.0): left += b.left; total += b.total
		if total > 0 and left < total * .35:
			smashed[h] = true; heat += 350.0; say("%s DESTROYED. NOTHING MORE COMES FROM THERE" % h.to_upper()); effects.crash(hero.global_position, 20.0)
			var l: Label3D = get_node_or_null(h.validate_node_name()); if l: l.text += "\nDESTROYED"; l.modulate = Color("8a8a8a")


func _go(u: Unit, goal: Vector3, speed: float, delta: float) -> void:
	var d := (goal - u.global_position) * Vector3(1, 0, 1); var far := _flat(u.global_position, hero.global_position) > 260.0
	if d.length() < 3.0: return
	var want := atan2(-d.x, -d.z)
	if not far:
		for off: float in [0.0, .5, -.5, 1.0, -1.0, 1.6, -1.6, 2.4]:
			var q := want + off * u.side; var way := Vector3(-sin(q), 0, -cos(q))
			if not city.blocked(u.global_position + way * 5.0) and not city.blocked(u.global_position + way * 11.0): want = q; break
	u.rotation.y = rotate_toward(u.rotation.y, want, delta * 3.4)
	var p := u.global_position - u.global_basis.z * speed * (1.6 if far else 1.0) * clampf(cos(angle_difference(u.rotation.y, want)), .15, 1.0) * delta; u.global_position = _floor(p)


func _act(u: Unit, delta: float) -> void:
	var gap := _flat(u.global_position, hero.global_position); var speed: float = KINDS[u.kind][6]; var at := hero.global_position; u.here = gap < 170.0; u.wait -= delta
	if u.kind == "heli": u.top.rotation.y += delta * 30.0
	if u.dazed > 0.0:
		u.dazed -= delta; u.rotation.z = sin(_tick * .5) * .08
		if u.dazed <= 0.0: u.rotation.z = 0.0; u.charmed = false
		elif u.charmed and _tick % 40 == u.shots * 7:
			var foe: Unit = null
			for o in units: if o != u and o.global_position.distance_to(u.global_position) < 90.0 and (foe == null or o.global_position.distance_to(u.global_position) < foe.global_position.distance_to(u.global_position)): foe = o
			if foe: _shoot(u.global_position + Vector3.UP * 4, foe.global_position + Vector3.UP * 2, Color(.2, .9, 1), .6, 200.0, _friendly.bind(foe.get_instance_id()))
		return
	if u.fleeing or hero.dead:
		if u.beam: u.beam.visible = false
		if u.kind != "heli": _go(u, u.home, speed, delta)
		if gap > 330.0: units.erase(u); flyers.erase(u); if u.beam: u.beam.queue_free(); u.queue_free()
		return
	match u.kind:
		"pickup":
			var a := atan2(u.global_position.x - at.x, u.global_position.z - at.z) + .55 * u.side; _go(u, at + Vector3(sin(a), 0, cos(a)) * 44.0, speed, delta)
			if gap < 80.0 and u.wait <= 0.0:
				u.wait = randf_range(.35, .75); var hit := randf() < .6; var b := at + Vector3(randf_range(-4, 4), randf_range(6, 14), randf_range(-4, 4)); effects.play("tick", -14, u.global_position)
				_shoot(u.global_position + Vector3.UP * 4.3, b, Color(1, .85, .4), .3, 230.0, func() -> void: if hit: hero.hurt(.25, "blast"))
		"patrol":
			if gap > 62.0: _go(u, at, speed, delta)
			elif gap < 45.0: _go(u, u.global_position * 2.0 - at, speed, delta)
			for i in 2: u.lamps[i].visible = (_tick / 9) % 2 == i
			if u.here and _tick % 50 == 0: effects.play("siren", -13, u.global_position)
		"mortar":
			if u.spot == Vector3.INF or gap > 210.0:
				if gap > 150.0: _go(u, at, speed, delta); return
				u.spot = u.global_position
			if u.wait <= 0.0:
				u.wait = 4.2; var b := _floor(at + hero.speed_now * 1.4 + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9))); var g := _ring(b, 13.0); effects.play("shot", -4, u.global_position); effects.dust(u.global_position + Vector3.UP * 7, .5)
				_shoot(u.global_position + Vector3.UP * 7, b, Color(1, .6, .2), 1.0, u.global_position.distance_to(b) / 2.3, func() -> void: g.queue_free(); _burst(b, 7.0, 6.0, 15.0), 95.0)
		"tank":
			if gap > 92.0: _go(u, at + (u.global_position - at).normalized().cross(Vector3.UP) * u.side * 14.0, speed, delta)
			elif gap < 66.0:   # backs away, front towards you
				var q := (u.global_position - at) * Vector3(1, 0, 1); u.rotation.y = rotate_toward(u.rotation.y, atan2(q.x, q.z), delta * 1.6); var p := u.global_position + q.normalized() * 10.0 * delta
				if not city.blocked(p + q.normalized() * 6.0): u.global_position = _floor(p)
			u.top.global_rotation.y = rotate_toward(u.top.global_rotation.y, atan2(u.global_position.x - at.x, u.global_position.z - at.z), delta * 1.8)
			var a := u.global_position + Vector3.UP * 4.1
			if u.wait < 1.0 and gap < 115.0:   # a thin red line first, then the shell, to where you WERE
				if u.spot == Vector3.INF or u.wait > .35: u.spot = at + Vector3.UP * 11
				var b := weapons.trace(a, u.spot); _line(u.beam, a, b, .22)
				if u.wait <= 0.0:
					u.wait = randf_range(3.6, 5.0); u.beam.visible = false; u.spot = Vector3.INF; effects.play("shot", 0, a); effects.dust(a - u.top.global_basis.z * 9.0, .4)
					_shoot(a, b, Color(1, .7, .3), .9, 190.0, func() -> void: _burst(b, 3.6, 4.0, 14.0))
			else: u.beam.visible = false; u.wait = maxf(u.wait, 0.0)
		"laser":
			var a := u.global_position + Vector3.UP * 5.8; u.top.global_rotation.y = lerp_angle(u.top.global_rotation.y, atan2(u.global_position.x - at.x, u.global_position.z - at.z), .1)
			if gap > 105.0: u.beam.visible = false; u.t = 0.0; _go(u, at, speed, delta); return
			if u.wait > 0.0: u.beam.visible = false; u.t = 0.0; return
			u.t += delta; u.spot = at + Vector3.UP * 11 if u.spot == Vector3.INF or u.t < delta * 1.5 else u.spot.lerp(at + Vector3.UP * 11, 1.0 - exp(-delta * 2.6))
			var b := weapons.trace(a, u.spot)   # a building in between takes it
			if u.t < 2.0: _line(u.beam, a, b, .25)
			else:
				_line(u.beam, a, b, 1.5 + sin(_tick * 2.0) * .3)
				if u.t < 2.0 + delta * 1.5: effects.play("beam", -5, a)
				if _tick % 6 == 0:
					if _flat(b, at) < 14.0: hero.hurt(.7, "beam")
					elif b.distance_to(u.spot) > 4.0: _smash(b, 3.4, (b - a).normalized() * 6.0)
				if u.t > 3.4: u.t = 0.0; u.wait = 3.5
		"heli": _heli(u, at, gap, speed, delta)


func _heli(u: Unit, at: Vector3, gap: float, speed: float, delta: float) -> void:
	if u.cover and (not is_instance_valid(u.cover) or u.cover.left < u.cover.total * .5 or city.toppling.has(u.cover)):
		var caught := is_instance_valid(u.cover) and u.global_position.distance_to(u.cover.global_position) < 45.0; u.cover = null
		if caught: hurt(u, 99.0); return   # it went down with its tower
	if u.cover == null and gap < 200.0 and _tick % 20 == 0:
		var best := 0.0
		for b in city.buildings:
			var d := _flat(b.global_position, at)
			if d > 55.0 and d < 135.0 and b.nf >= 7 and b.left > b.total * .7 and b.nf + randf() * 9.0 > best and not units.any(func(o: Unit) -> bool: return o != u and o.cover == b): best = b.nf + 5.0; u.cover = b; u.t = 0.0
	var goal := at + (u.global_position - at).normalized() * 85.0 + Vector3.UP * 48.0; var up := true
	if u.cover:
		u.t += delta; up = u.t > 3.2; var away := ((u.cover.global_position - at) * Vector3(1, 0, 1)).normalized(); var high := u.cover.height()
		goal = u.cover.global_position + away * 21.0; goal.y = high + 13.0 if up else maxf(u.cover.global_position.y + 9.0, high - 14.0)
		if u.t > 7.0: u.cover = null
	var d := goal - u.global_position; u.global_position += d.limit_length(1.0) * minf(speed * (2.0 if gap > 260.0 else 1.0), d.length() * 1.6) * delta
	u.rotation.y = lerp_angle(u.rotation.y, atan2(u.global_position.x - at.x, u.global_position.z - at.z), 1.0 - exp(-3.0 * delta)); u.rotation.x = clampf(-d.length() * .006, -.3, 0)
	if up and gap < 150.0 and absf(d.y) < 7.0 and u.wait <= 0.0:
		u.wait = .45 if u.shots % 4 != 3 else 2.6; u.shots += 1; u.side = -u.side; var a := u.to_global(Vector3(3.6 * u.side, -1, -3)); var b := at + Vector3(randf_range(-7, 7), randf_range(3, 14), randf_range(-7, 7)); effects.play("swipe", -8, a)
		_shoot(a, b, Color(1, .5, .2), .7, 95.0, func() -> void: effects.explode(b); if _flat(b, hero.global_position) < 12.0: hero.hurt(1.5, "blast"))


func _air_strike(home: Vector3) -> void:   # a strip lights up, then two jets burn it
	var at := _floor(hero.global_position + hero.speed_now * 1.2, 1.5); var way := ((at - home) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, randf_range(-.5, .5)); var g := _rod(Color(1, .12, .08, .30)); add_child(g); g.global_transform = Transform3D(Basis.looking_at(way) * Basis.from_scale(Vector3(24, .6, 190)), at)
	var s := {kind = "jet", t = 0.0, at = at, way = way, g = g, done = 0, jets = []}
	for i in 2: var u := Unit.new(); u.kind = "jet"; u.life = KINDS.jet[5]; u.size = 9.0; u.group = _g; u.home = home; var m := MeshInstance3D.new(); m.mesh = ArmyLooks.mesh("jet"); u.add_child(m); add_child(u); u.global_transform = Transform3D(Basis.looking_at(way), at - way * 900.0); s.jets.append(u); flyers.append(u)
	_groups[_g] = 2; strikes.append(s); effects.play("siren", 0, hero.global_position)

func _big_one(p: Vector3) -> void:
	var at := _floor(p); var r := _ring(at, 58.0); var g := _ring(at, 58.0); var m := MeshInstance3D.new(); m.mesh = ArmyLooks.mesh("missile"); m.visible = false; add_child(m)
	var l := Label3D.new(); l.font_size = 200; l.outline_size = 50; l.pixel_size = .09; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.modulate = Color("ff4030"); add_child(l); l.global_position = at + Vector3.UP * 42
	strikes.append({kind = "missile", t = 0.0, at = at, g = g, r = r, m = m, l = l, done = 0})

func _strikes(delta: float) -> void:
	for i in range(strikes.size() - 1, -1, -1):
		var s := strikes[i]; s.t += delta
		if s.kind == "jet":
			var x: float = (s.t - 3.0) * 190.0; var alive := 0
			for n in 2:
				var u: Unit = s.jets[n]
				if not is_instance_valid(u) or u.life <= 0.0: continue
				alive += 1; u.global_position = s.at + s.way * (x - n * 26.0) + Vector3.UP * 58.0 + (s.way as Vector3).cross(Vector3.UP) * (n * 18.0 - 9.0)
			if s.t > 2.5 and s.done == 0: s.done = 1; effects.play("fall", 4, s.at)
			while alive > 0 and s.done > 0 and s.done < 11 and x > -95.0 + (s.done - 1) * 19.0 + 12.0:
				var b := _floor(s.at + s.way * (-95.0 + (s.done - 1) * 19.0), 4.0); _smash(b, 8.5, s.way * 12.0 + Vector3.UP * 6); effects.explode(b); effects.explode(b + (s.way as Vector3).cross(Vector3.UP) * 8.0); effects.add_shake(.8, b)
				if _flat(b, hero.global_position) < 15.0: hero.hurt(8.0, "blast")
				s.done += 1
			if s.done >= 11 or alive == 0: s.g.visible = false
			if s.t > 8.0 or alive == 0:
				for u: Variant in s.jets: if is_instance_valid(u) and u.life > 0.0: flyers.erase(u); u.queue_free()
				s.g.queue_free(); strikes.remove_at(i)
		else:
			var k: float = s.t / 10.0
			if s.t < 10.0:
				var c := maxf(.05, 1.0 - k) * 58.0; s.g.scale = Vector3(c, 4, c); s.l.text = str(int(ceil(10.0 - s.t)))
				if int(s.t) != int(s.t - delta): effects.play("siren", 3, hero.global_position)
				if s.t > 7.6: s.m.visible = true; s.m.global_transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.RIGHT), s.at + Vector3.UP * (10.0 - s.t) * 420.0)
			elif s.done == 0:
				s.done = 1; s.m.visible = false; s.l.visible = false; s.g.visible = false; s.r.visible = false; effects.crash(s.at, 90.0); effects.play("boom", 8, hero.global_position); effects.add_shake(3.0, hero.global_position)
				if _flat(s.at, hero.global_position) < 60.0: hero.hurt(45.0, "blast")
				_blasts.append(s.at + Vector3.UP * 5)
				for n in 6: _blasts.append(_floor(s.at + Vector3.FORWARD.rotated(Vector3.UP, n * TAU / 6) * 22.0, 5))
				for n in 12: _blasts.append(_floor(s.at + Vector3.FORWARD.rotated(Vector3.UP, n * TAU / 12) * 44.0, 5))
			elif _blasts.is_empty(): for g: String in ["g", "r", "m", "l"]: s[g].queue_free()
			if s.done == 1 and _blasts.is_empty(): strikes.remove_at(i)
	if not _blasts.is_empty(): var b: Vector3 = _blasts.pop_front(); _smash(b, 12.0, Vector3.UP * 15.0); _smash(b + Vector3.UP * 16, 10.0, Vector3.UP * 10.0); effects.explode(b); effects.dust(b, 4.0)

func _flights(delta: float) -> void:
	for i in range(_bits.size() - 1, -1, -1):
		var s := _bits[i]; s.t += delta / s.secs; var k := minf(s.t, 1.0); var k0 := maxf(0.0, k - minf(.4, 6.0 / maxf(1.0, (s.a as Vector3).distance_to(s.b))))
		_line(s.g, (s.a as Vector3).lerp(s.b, k0) + Vector3.UP * sin(k0 * PI) * s.arc, (s.a as Vector3).lerp(s.b, k) + Vector3.UP * sin(k * PI) * s.arc, s.thick)
		if s.t >= 1.0: s.g.queue_free(); _bits.remove_at(i); s.then.call()
