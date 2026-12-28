class_name Weapons
extends Node3D
## What the parts DO. Main (or a test) sets `held` for the four keys and `aim`; the rest fires by itself.

const NEAREST := 46.0              ## nothing is aimed closer than this: the barrels need room
const CANNON_REACH := 130.0; const LASER_REACH := 100.0; const SNIPER_REACH := 420.0; const ROAR_REACH := 85.0; const QUAKE_REACH := 62.0
var city: City; var effects: Effects; var hero: Scorpion; var team: Team; var crowd: Crowd; var army: Army
var held := {claw_right = false, claw_left = false, tail = false, roar = false}
var aim := Vector3.ZERO            ## the spot under the crosshair
var charge := 0.0                  ## sniper, 0 to 1
var ready_in := {claw_right = 0.0, claw_left = 0.0, tail = 0.0, roar = 0.0, back = 2.0, turret = 0.5}
var laser_left := 0.0; var quake_left := 0.0
var _tick := 0; var _shots: Array[Dictionary] = []; var _beam: MeshInstance3D; var _hot: MeshInstance3D; var _spot: MeshInstance3D; var _side := 1.0; var _rooms := 0


func _ready() -> void:
	var t := TorusMesh.new(); t.inner_radius = 0.8; t.outer_radius = 1.0; t.material = _glow(Color(0.3, 1, 0.5)); (t.material as StandardMaterial3D).no_depth_test = true
	_spot = MeshInstance3D.new(); _spot.mesh = t; _spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_spot)
	_beam = _rod(Color(1, 0.25, 0.08), 1.5); _hot = _rod(Color(1, 0.9, 0.7), 0.7)
	city.broke.connect(func(n: int) -> void:
		if hero.model.worn.body == 1 and not hero.dead: hero.life = minf(Scorpion.LIFE, hero.life + n * 0.12))


func _glow(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = c * 2.5; m.albedo_color.a = 1.0; return m

func _rod(c: Color, wide: float) -> MeshInstance3D:
	var b := BoxMesh.new(); b.size = Vector3(wide, wide, 1); b.material = _glow(c); var g := MeshInstance3D.new(); g.mesh = b; g.visible = false; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g); return g

func _stretch(g: MeshInstance3D, a: Vector3, b: Vector3, thick := 1.0) -> void:
	var d := b - a
	if d.length() < 0.5: return
	g.global_transform = Transform3D(Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.99 else Vector3.RIGHT) * Basis.from_scale(Vector3(thick, thick, d.length())), (a + b) * 0.5)

func _ring(at: Vector3, c: Color, reach: float, secs: float) -> void:
	var t := TorusMesh.new(); t.inner_radius = 0.93; t.outer_radius = 1.0; t.material = _glow(c); (t.material as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var g := MeshInstance3D.new(); g.mesh = t; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g); g.global_position = at; g.scale = Vector3.ONE
	var w := create_tween(); w.tween_property(g, "scale", Vector3(reach, 8, reach), secs); w.parallel().tween_property(t.material, "albedo_color:a", 0.0, secs); w.tween_callback(g.queue_free)


## Any blow by a weapon: breaks the city, and hurts the team robot if it stands there.
func strike(p: Vector3, radius: float, push: Vector3, damage: float) -> int:
	if team.visible and Vector2(p.x - team.global_position.x, p.z - team.global_position.z).length() < radius + 7.0 and p.y < team.global_position.y + 56.0: team.hurt(damage)
	return city.hit(p, radius, push)

## Where the crosshair points. Closer than NEAREST it is pushed out along the same direction.
func take_aim(a: Vector3, b: Vector3) -> void:
	var p := trace(a, b); var flat := (p - hero.global_position) * Vector3(1, 0, 1); var ahead := (b - a) * Vector3(1, 0, 1)
	if flat.length() < NEAREST or flat.dot(ahead) < 0.0: var q := hero.global_position + ahead.normalized() * NEAREST; p = Vector3(q.x, maxf(p.y, city.land.height(q.x, q.z)), q.z)
	aim = p


## The aim, brought down to the ground at the weapon's reach when the crosshair points further.
func _within(_from: Vector3, to: Vector3, reach: float) -> Vector3:
	var flat := (to - hero.global_position) * Vector3(1, 0, 1)
	if flat.length() <= reach: return to
	var q := hero.global_position + flat.normalized() * reach; return Vector3(q.x, maxf(city.land.height(q.x, q.z) + 0.5, minf(to.y, hero.global_position.y + 60.0)), q.z)


## Where a shot from this slot would land right now; INF when the slot has nothing to aim.
func landing(slot: String) -> Vector3:
	var w := hero.model.worn
	if slot == "claw_right" and w.claw_right == 2: var a := _muzzle(hero.model.hands[1], 18.0); return trace(a, _within(a, aim, CANNON_REACH))
	if slot == "claw_left" and w.claw_left == 2: var a := _muzzle(hero.model.hands[0], 28.0); return trace(a, _within(a, aim, SNIPER_REACH))
	if slot == "tail" and w.tail == 1: var a := _muzzle(hero.model.tip, 9.0); return trace(a, _within(a, aim, LASER_REACH))
	return Vector3.INF


func _mark() -> void:
	var best := Vector3.INF
	for s: String in ["tail", "claw_right", "claw_left"]:
		var p := landing(s)
		if p != Vector3.INF and (best == Vector3.INF or held[s]): best = p
	_spot.visible = best != Vector3.INF and not hero.dead
	if _spot.visible: _spot.global_position = best + Vector3.UP * 0.6; _spot.scale = Vector3.ONE * (4.5 + sin(_tick * 0.15) * 0.4)

func _on_ground(p: Vector3, up := 3.0) -> Vector3: return Vector3(p.x, maxf(p.y, city.land.height(p.x, p.z) + up), p.z)

## First thing in the way between two points: a standing building, the team robot, or the ground.
func trace(a: Vector3, b: Vector3) -> Vector3:
	var n := int(a.distance_to(b) / 2.5) + 1
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / n)
		if p.y < city.land.height(p.x, p.z) + 0.5: return p
		for u in army.flyers: if u.global_position.distance_squared_to(p) < 42.0 and a.distance_squared_to(u.global_position) > 200.0: return p
		var q := city.building_at(p)
		if q and q.left > 0 and p.y < q.height() and p.y > q.global_position.y - 1.0 and Vector2(p.x - hero.global_position.x, p.z - hero.global_position.z).length() > 12.0: return p
		if team.visible and Vector2(p.x - team.global_position.x, p.z - team.global_position.z).length() < 7.0 and p.y < team.global_position.y + 50.0: return p
	return b

func _bolt(a: Vector3, b: Vector3, c: Color, thick: float, speed: float, then: Callable, arc := 0.0) -> void:
	_shots.append({a = a, b = b, t = 0.0, secs = maxf(a.distance_to(b) / speed, 0.03), then = then, arc = arc, g = _rod(c, thick)})

func _muzzle(n: Node3D, out: float) -> Vector3: return n.global_position - n.global_basis.z.normalized() * out

func _someone(reach: float, chance: bool) -> Vector3:   # what the guns that fire by themselves shoot at
	if team.visible and team.state > Team.JOINING and team.state != Team.BROKEN and team.global_position.distance_to(hero.global_position) < reach: return team.global_position + Vector3(0, randf_range(12, 38), 0)
	for u in army.flyers: if u.global_position.distance_to(hero.global_position) < reach + 30.0: return u.global_position
	var close: Array[Army.Unit] = army.units.filter(func(u: Army.Unit) -> bool: return u.global_position.distance_to(hero.global_position) < reach)
	if not close.is_empty() and randf() < 0.75: return (close.pick_random() as Army.Unit).global_position + Vector3.UP * 2.0
	for again in 14:
		var a := randf() * TAU; var d := randf_range(20.0, reach); var p := hero.global_position + Vector3(cos(a), 0, sin(a)) * d; var q := city.building_at(p)
		if q and q.left > 0: return Vector3(p.x, q.global_position.y + (randf_range(2.0, minf(q.nf * 3.5, 40.0)) if chance else 5.0), p.z)
	return Vector3.INF


func _physics_process(delta: float) -> void:
	_tick += 1
	for i in range(_shots.size() - 1, -1, -1):
		var s := _shots[i]; s.t += delta / s.secs; var k := minf(s.t, 1.0); var p: Vector3 = (s.a as Vector3).lerp(s.b, k) + Vector3.UP * sin(k * PI) * s.arc; var k0 := maxf(0.0, k - minf(0.5, 7.0 / maxf(1.0, (s.a as Vector3).distance_to(s.b))))
		s.g.visible = true; _stretch(s.g, (s.a as Vector3).lerp(s.b, k0) + Vector3.UP * sin(k0 * PI) * s.arc, p)
		if s.t >= 1.0: s.g.queue_free(); _shots.remove_at(i); s.then.call()
	for k: String in ready_in: ready_in[k] = maxf(0.0, ready_in[k] - delta)
	var w := hero.model.worn; hero.boost = 1.35 if w.body == 2 else 1.0; hero.planted = quake_left > 0.0; hero.aim_at = aim; hero.tail_aims = laser_left > 0.0
	if hero.dead: _beam.visible = false; _hot.visible = false; return
	if _tick % 2 == 0: _mark()
	_right(w); _left(w, delta); _tail(w, delta); _roar(w); _back(w); _turrets()


func _right(w: Dictionary) -> void:
	if not held.claw_right: return
	if w.claw_right == 1: hero.swing()
	elif w.claw_right == 2 and ready_in.claw_right <= 0.0:
		ready_in.claw_right = 0.3; _side = -_side; var h := hero.model.hands[1]; var a := _muzzle(h, 18.0) + h.global_basis.x.normalized() * _side * 1.1
		var b := landing("claw_right"); effects.play("shot", 0, a); effects.add_shake(0.14, a)
		_bolt(a, b, Color(1, 0.75, 0.25), 0.9, 330.0, func() -> void: strike(b, 4.2, (b - a).normalized() * 12.0, 3.0); effects.explode(b))


func _left(w: Dictionary, delta: float) -> void:
	var h := hero.model.hands[0]
	if w.claw_left == 1 and _tick % 5 == 0:
		var hard: bool = held.claw_left; var p := _muzzle(h, 10.0); var n := strike(p, 6.5 if hard else 4.0, Vector3(randf_range(-9, 9), 12, randf_range(-9, 9)), 1.6 if hard else 0.7)
		if hard or n: effects.play("saw", -6 if hard else -12, p)
		if hard: effects.add_shake(0.12, p)
	hero.model.saw_speed = 38.0 if held.claw_left else 16.0
	if w.claw_left != 2: charge = 0.0; return
	if held.claw_left and ready_in.claw_left <= 0.0:
		if charge == 0.0: effects.play("charge", -4, h.global_position)
		charge = minf(1.0, charge + delta / 1.6)
	elif charge > 0.0:
		if charge >= 1.0:
			var a := _muzzle(h, 28.0); var b := landing("claw_left"); ready_in.claw_left = 1.2; effects.play("boom", 4, a); effects.play("shot", 5, a); effects.add_shake(1.1, a); hero.shove(global_basis * (a - b).normalized() * 9.0)
			_bolt(a, b, Color(0.3, 0.9, 1.0), 1.8, 900.0, func() -> void: strike(b, 11.0, (b - a).normalized() * 24.0, 32.0); effects.explode(b); effects.crash(b, 20.0))
		charge = 0.0


func _tail(w: Dictionary, delta: float) -> void:
	if held.tail and ready_in.tail <= 0.0 and w.tail > 0:
		if w.tail == 1: laser_left = 3.5; ready_in.tail = 9.0; effects.play("beam", 2, hero.global_position)
		else: quake_left = 2.9; ready_in.tail = 10.0; effects.play("fall", 5, hero.global_position)
	if w.tail != 1: laser_left = 0.0
	laser_left -= delta; var on := laser_left > 0.0; _beam.visible = on; _hot.visible = on
	if on:
		var a := _muzzle(hero.model.tip, 9.0); var b := landing("tail"); var f := 1.0 + sin(_tick * 1.9) * 0.2; _stretch(_beam, a, b, f); _stretch(_hot, a, b, f)
		if _tick % 3 == 0: strike(b, 5.0, (b - a).normalized() * 9.0 + Vector3.UP * 5.0, 1.0)
		if _tick % 9 == 0: effects.explode(b)
		effects.add_shake(0.15, b)
	if quake_left > 0.0:
		var was := quake_left; quake_left -= delta; var step := 0.4
		var bite := _muzzle(hero.model.tip, 9.0)
		if quake_left < 2.45 and _tick % 6 == 0: effects.dust(_on_ground(bite, 0.5), 1.1); effects.add_shake(0.4, bite)
		if quake_left < 2.41 and int(was / step) != int(quake_left / step):
			var k := clampf(1.0 - quake_left / 2.4, 0.0, 1.0); var reach := lerpf(18.0, QUAKE_REACH, k); var n := int(reach / 7.0) + 2; _ring(_on_ground(hero.global_position, 1.0), Color(1, 0.6, 0.2), reach, 0.4)
			for i in n:
				var a := TAU * i / n + k * 2.0; var p := hero.global_position + Vector3(cos(a), 0, sin(a)) * reach; p.y = city.land.height(p.x, p.z) + 4.0; strike(p, 6.5, Vector3.UP * 11.0, 4.0)
				if i % 3 == 0: effects.dust(p, 2.0)
			effects.add_shake(1.3, hero.global_position); effects.play("thud", 6, hero.global_position)


func _roar(w: Dictionary) -> void:
	if not held.roar or ready_in.roar > 0.0 or w.roar == 0: return
	var rock: bool = w.roar == 1; ready_in.roar = 12.0; var at := hero.global_position
	effects.play("riff" if rock else "mind", 6, at); effects.add_shake(1.0, at)
	for i in 3: get_tree().create_timer(i * 0.22).timeout.connect(func() -> void: _ring(hero.global_position + Vector3.UP * 14, Color(1, 0.7, 0.1) if rock else Color(0.2, 0.9, 1), ROAR_REACH, 0.7))
	if rock: crowd.scare(at, 170.0, 6.0)
	army.daze(at, ROAR_REACH, 4.0 if rock else 6.0, not rock)
	if team.global_position.distance_to(at) < ROAR_REACH: team.daze(2.6 if rock else 4.0)


func _back(w: Dictionary) -> void:
	if w.back == 0 or ready_in.back > 0.0: return
	if w.back == 1:
		ready_in.back = 0.16; var p := _someone(75.0, true)
		if p != Vector3.INF: _gun(p, 9.0, 2.2, 0.8)
	else:
		ready_in.back = 6.0
		for i in 9:
			var p := _someone(80.0, false)
			if p == Vector3.INF: continue
			get_tree().create_timer(i * 0.11).timeout.connect(func() -> void:
				var a := hero.model.chassis.to_global(Vector3(randf_range(-4, 4), 8.0, 4)); effects.play("swipe", -4, a)
				_bolt(a, p, Color(1, 0.5, 0.15), 0.9, 62.0, func() -> void: strike(p, 5.5, Vector3.UP * 8.0, 5.0); effects.explode(p), 34.0))


func _turrets() -> void:   # the four small ones you start with
	if ready_in.turret > 0.0: return
	ready_in.turret = 0.45; var p := _someone(48.0, true)
	if p != Vector3.INF: _gun(p, 4.5, 1.2, 0.3)

func _gun(p: Vector3, high: float, radius: float, damage: float) -> void:
	var a := hero.model.chassis.to_global(Vector3([-5.0, 5.0].pick_random(), high, randf_range(-1, 6))); effects.play("tick", -15, a)
	_bolt(a, p, Color(1, 0.9, 0.5), 0.35, 260.0, func() -> void: strike(p, radius, (p - a).normalized() * 6.0, damage))
