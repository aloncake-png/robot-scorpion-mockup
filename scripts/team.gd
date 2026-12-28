class_name Team
extends Node3D
## Team Macross: five machines fly in, lock into one robot, fight the scorpion, are blown apart, come back later. Looks: team_model.gd.

signal says(text: String)
const LIFE := 120.0
const COMES_AFTER := 12.0     ## seconds after the first landmark fell
const COMES_BACK := 45.0
const WALK := 17.0
enum {AWAY, JOINING, WALKING, RAISING, STRIKING, RESTING, FLYING, DAZED, BROKEN}

var city: City; var effects: Effects; var hero: Scorpion
var model := TeamModel.new()
var state := AWAY; var life := LIFE; var wins := 0
var _t := 0.0; var _next := -1.0; var _hit_by_sweep := false; var _struck := false; var _flinch := 0.0; var _cool := 0.0; var _dazed := 0.0; var _bang := 0.0
var _foot: Array[Dictionary] = []; var _going := Vector3.ZERO; var _a := Vector3.ZERO; var _b := Vector3.ZERO; var _bits: Array[bool] = [false, false, false, false, false]
const GUARD := [Vector3(13, 30, -8), Vector3(0.2, 0.8, -0.8)]


func _ready() -> void:
	add_child(model); visible = false
	var l := OmniLight3D.new(); l.position = Vector3(0, 40, -16); l.omni_range = 70; l.light_energy = 3.0; l.light_color = Color(0.8, 0.85, 1); l.light_specular = 0.0; add_child(l)
	city.landmarks.fell.connect(func(_w: String) -> void: if state == AWAY and _next < 0.0: _next = COMES_AFTER; says.emit("BREAKING NEWS: FIVE COLOURFUL PILOTS SEEN RUNNING TO THEIR ROBOTS"))


func call_now() -> void: if state == AWAY: _arrive()

func _level(p: Vector3) -> Vector3: return Vector3(p.x, city.land.height(p.x, p.z), p.z)

func _arrive() -> void:
	var d := -hero.global_basis.z; d.y = 0; var at := hero.global_position
	for far: float in [105.0, 85.0, 65.0, -80.0]:
		var p := _level(hero.global_position + d.normalized() * far); at = p
		if p.y > -1.0 and absf(p.x) < City.HALF - 30 and absf(p.z) < City.HALF - 30: break
	global_position = at; _face(1.0); life = LIFE; state = JOINING; _t = 0.0; visible = true; model.sword_out = 0.0
	for i in 5: model.apart[i] = 1.0; _bits[i] = false
	_foot.clear()
	for s: float in [1.0, -1.0]: var f := _level(to_global(Vector3(s * 7.0, 0, -s * 2.0))); _foot.append({at = f, from = f, to = f, t = 1.0, s = s})
	city.hit(at + Vector3.UP * 6, 13.0, Vector3.UP * 6.0)
	says.emit("TEAM MACROSS, UNITE!"); _pose(0.0)


func _face(k: float) -> void:
	var d := hero.global_position - global_position
	rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), k)

func _gap() -> float: return Vector2(hero.global_position.x - global_position.x, hero.global_position.z - global_position.z).length()


## The scorpion's claw reaches it. Behind the shield it hurts half.
func hurt(amount: float) -> void:
	if state in [AWAY, JOINING, BROKEN]: return
	var open := state in [RAISING, STRIKING, RESTING, FLYING, DAZED]
	life -= amount if open else amount * 0.5; _flinch = 1.0 if open else 0.45
	_flinch = _flinch if amount >= 5.0 else 0.15
	if amount >= 5.0 or _bang <= 0.0: _bang = 0.25; effects.play("boom" if open else "thud", -4, global_position); effects.explode(global_position + Vector3(0, 22, 0) + (hero.global_position - global_position).normalized() * 6.0); effects.add_shake(0.5, global_position)
	if life <= 0.0:
		state = BROKEN; _t = 0.0; wins += 1; says.emit("TEAM MACROSS: \"FALL BACK! FALL BACK!\"")
		for k in 5: effects.explode(global_position + Vector3(randf_range(-9, 9), randf_range(8, 42), randf_range(-9, 9)))
		effects.crash(global_position, 40.0)


## Roars and mind control: it stands there and can be hit for full.
func daze(secs: float) -> void:
	if state in [WALKING, RAISING, STRIKING, RESTING]: state = DAZED; _t = 0.0; _dazed = secs


func _physics_process(delta: float) -> void:
	if state == AWAY:
		if _next > 0.0:
			_next -= delta
			if _next <= 0.0: _next = -1.0; _arrive()
		return
	_t += delta; _cool -= delta; _bang -= delta; _flinch = maxf(0.0, _flinch - delta * 2.2); _going = Vector3.ZERO
	var gap := _gap(); var toward := (hero.global_position - global_position) * Vector3(1, 0, 1)
	match state:
		JOINING: _join()
		WALKING:
			_face(1.0 - exp(-2.5 * delta))
			if hero.dead: pass
			elif gap > 95.0 and _cool < 0.0: state = FLYING; _t = 0.0; _a = global_position; _b = _level(hero.global_position - toward.normalized() * 26.0); effects.play("boom", 0, _a); effects.dust(_a, 4.0)
			elif gap > 33.0: _going = toward.normalized() * WALK
			elif _cool < 0.0: state = RAISING; _t = 0.0; effects.play("swipe", -8, global_position)
		RAISING:
			_face(1.0 - exp(-1.6 * delta))
			if _t > 0.85: state = STRIKING; _t = 0.0; _struck = false; effects.play("swipe", 3, global_position)
		STRIKING:
			if _t > 0.12 and not _struck: _strike()
			if _t > 0.3: state = RESTING; _t = 0.0
		DAZED:
			if _t > _dazed: state = WALKING; _cool = 0.6
		RESTING:
			if _t > 1.1: state = WALKING; _cool = randf_range(0.5, 1.4)
		FLYING:
			var k := minf(_t / 1.25, 1.0); global_position = _a.lerp(_b, k) + Vector3.UP * sin(k * PI) * 62.0; _face(0.2)
			if k >= 1.0:
				state = RESTING; _t = 0.0; _cool = 5.0; effects.crash(global_position, 35.0); effects.add_shake(1.2, global_position); city.hit(global_position + Vector3.UP * 4, 15.0, Vector3.UP * 9.0)
				for f in _foot: f.at = _level(to_global(Vector3(f.s * 7.0, 0, 0))); f.t = 1.0
				if gap < 32.0: hero.hurt(10.0)
		BROKEN:
			for i in 5: model.apart[i] = pow(maxf(0.0, _t - 0.25 - i * 0.1) / 2.4, 1.3)
			if _t > 4.0: state = AWAY; visible = false; _next = COMES_BACK; return
	if state != FLYING:
		global_position += _going * delta; global_position.y = lerpf(global_position.y, city.land.height(global_position.x, global_position.z), 1.0 - exp(-8.0 * delta))
	_claw(); _steps(delta); _pose(delta)


func _join() -> void:   # legs, chest, arms: each arrives with a bang
	var order := [3, 4, 0, 1, 2]
	for n in 5:
		var i: int = order[n]; var k := clampf((_t - n * 0.62) / 1.1, 0.0, 1.0); model.apart[i] = 1.0 - k * k * (3.0 - 2.0 * k) if k < 1.0 else 0.0
		if k >= 1.0 and not _bits[i]: _bits[i] = true; effects.play("thud", 4, global_position); effects.play("boom", -9, global_position); effects.add_shake(0.6, global_position)
	model.sword_out = clampf((_t - 4.3) * 4.0, 0.0, 1.0)
	if _t > 4.3 and _t < 4.33: effects.play("swipe", 4, global_position)
	if _t > 5.2: state = WALKING; _cool = 0.8


func _strike() -> void:
	_struck = true
	for r: float in [16.0, 26.0, 36.0]: city.hit(to_global(Vector3(0, 7, -r)), 6.5, global_basis * Vector3(0, 6, -16))
	effects.add_shake(0.8, global_position); effects.dust(to_global(Vector3(0, 3, -30)), 3.0)
	var p := to_local(hero.global_position)
	if p.z < 0.0 and p.z > -46.0 and absf(p.x) < 17.0: hero.hurt(14.0, "beam"); effects.explode(hero.global_position + Vector3.UP * 14)


func _claw() -> void:
	if hero.sweep < 0.0: _hit_by_sweep = false; return
	if _hit_by_sweep or hero.sweep < 0.28 or hero.sweep > 0.72: return
	var c := hero.sweep_spot(hero.sweep)
	if Vector2(c.x - global_position.x, c.z - global_position.z).length() < 15.0: _hit_by_sweep = true; hurt(12.0)


func _steps(delta: float) -> void:
	for n in 2:
		var f := _foot[n]; var home := _level(to_global(Vector3(f.s * 7.0, 0, -f.s * 2.0)) + _going * 0.42)
		if f.t < 1.0:
			f.t = minf(1.0, f.t + delta / 0.46); var k: float = f.t; f.to = home; f.at = (f.from as Vector3).lerp(f.to, smoothstep(0, 1, k)) + Vector3.UP * sin(k * PI) * 4.2
			if k >= 1.0: city.hit(f.at + Vector3.UP * 2, 4.6, Vector3.ZERO); effects.play("thud", -3, f.at); effects.add_shake(0.16, f.at)
		elif state != FLYING and _foot[1 - n].t >= 1.0 and (f.at as Vector3).distance_to(home) > 5.0 and (f.at as Vector3).distance_to(home) >= (_foot[1 - n].at as Vector3).distance_to(_level(to_global(Vector3(-f.s * 7.0, 0, f.s * 2.0)) + _going * 0.42)) - 0.01:
			f.from = f.at; f.t = 0.0


func _pose(delta: float) -> void:
	var hand: Vector3 = GUARD[0]; var way: Vector3 = GUARD[1]; var twist := -0.12; var lean := Vector3(0, 0, 0.05 + _going.length() * 0.008); var crouch := 2.2 + sin(_t * 1.8) * 0.3; var left := Vector3(-13, 31, -10)
	match state:
		RAISING: hand = Vector3(9, 53, 2); way = Vector3(-0.1, 0.8, 0.6); twist = -0.5; lean = Vector3(0, 0, -0.12); crouch = 1.0
		STRIKING, RESTING:
			var k := 1.0 if state == RESTING else smoothstep(0.0, 0.16, _t); var back := smoothstep(0.55, 1.05, _t) if state == RESTING else 0.0; k *= 1.0 - back
			hand = Vector3(9, 53, 2).lerp(Vector3(0, 24, -14), k) if state == STRIKING else hand.lerp(Vector3(0, 24, -14), k)
			way = Vector3(-0.1, 0.8, 0.6).slerp(Vector3(-0.1, -0.55, -1), k) if state == STRIKING else way.lerp(Vector3(-0.1, -0.55, -1), k)
			twist = lerpf(-0.12, 0.45, k); lean = Vector3(0, 0, lerpf(0.05, 0.34, k)); crouch = lerpf(2.2, 6.0, k)
		DAZED: hand = Vector3(15, 21, -2); way = Vector3(0.3, -0.5, -1); twist = sin(_t * 9.0) * 0.18; lean = Vector3(sin(_t * 5.0) * 0.1, 0, 0.3); crouch = 5.0
		FLYING: hand = Vector3(12, 46, 4); way = Vector3(0.1, 0.9, 0.7); lean = Vector3(0, 0, 0.25); crouch = 3.0
		JOINING: hand = Vector3(13, 25, -4) if _t < 4.2 else Vector3(12, 46, -4); way = Vector3(0.1, 1, -0.15); left = Vector3(-14, 27, -4)
	lean.z -= _flinch * 0.22; twist += _flinch * 0.2
	var q := 1.0 if delta == 0.0 else 1.0 - exp(-(26.0 if state == STRIKING else 7.0) * delta)
	model.hands[0] = model.hands[0].lerp(hand, q); model.hand_way[0] = model.hand_way[0].lerp(way, q); model.hands[1] = model.hands[1].lerp(left, q)
	model.twist = lerpf(model.twist, twist, q); model.lean = model.lean.lerp(lean, q); model.crouch = lerpf(model.crouch, crouch, q)
	for n in 2:
		model.feet[n] = to_local(_foot[n].at) if state != FLYING else Vector3(_foot[n].s * 5.0, 3.0 + n * 4.0, 5.0)
	model.pose()
