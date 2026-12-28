class_name Scorpion
extends Node3D
## The scorpion you drive: walks on eight planted legs, breaks what it walks into, sweeps with the right claw. Looks: scorpion_model.gd.

const SPEED := 21.0
const BODY_Y := 11.5
const LEG := 1.12          ## leg scale
const THIGH := 10.0 * LEG
const SHIN := 14.1 * LEG
const ARM := 1.15
const LIFE := 100.0
const STRIDE := 9.0        ## metres a foot stays behind while the body passes over it
const STANCE := 0.62       ## share of the time a foot is on the ground

var city: City
var effects: Effects
var look := 0.0            ## where the camera looks, set by main
var steer := Vector2.ZERO  ## x = right, y = forward, set by main or the test
var sweep := -1.0
var speed_now := Vector3.ZERO
var _chew := 0.0
var _dip := 0.0; var _dip_v := 0.0
var _legs: Array[Dictionary] = []
var _tick := 0
var _lag := 0.0
var clock := 0.0           ## where we are in the stride, 0 to 1
var gait := 0.0            ## 0 standing, 1 walking properly
var steps := 0
var life := LIFE
var dead := false
var boost := 1.0           ## the next four are set by weapons.gd
var planted := false
var aim_at := Vector3.ZERO
var tail_aims := false
var _tail_k := 0.0; var _dig := 0.0
var _tilt := Vector2.ZERO  ## how the ground leans under it: forward, sideways
var _push := Vector3.ZERO  ## speed a moment ago, for leaning
var model := ScorpionModel.new()


func _ready() -> void:
	add_child(model); model.chassis.position.y = BODY_Y
	for s: float in [-1.0, 1.0]:
		for i in 4:
			var rest := Vector3(s * [15.5, 19.5, 16.0, 19.5][i], 0, -15.5 + i * 10.6)
			_legs.append({hip = Vector3(s * (6.4 if i < 3 else 5.1), -.4, -5.4 + i * 4.1), rest = rest, foot = to_global(rest), from = rest, to = rest, up = false, row = i, side = s,
				beat = fmod((i % 2) * 0.5 + (0.5 if s > 0 else 0.0) + i * 0.09, 1.0)})
	var l := OmniLight3D.new(); l.position = Vector3(0, 24, 9); l.omni_range = 48; l.light_energy = 5.0; l.light_color = Color(1, 0.86, 0.72); l.light_specular = 0.0; add_child(l)
	var under := OmniLight3D.new(); under.position = Vector3(0, 6, 0); under.omni_range = 26; under.light_specular = 0.0; under.light_energy = 2.5; under.light_color = Color(1, 0.4, 0.15); add_child(under)


func equip(slot: String, option: int) -> void:
	model.equip(slot, option)
	if option > 0:
		await get_tree().create_timer(0.27).timeout
		effects.play("boom", -8, global_position); effects.play("thud", 0, global_position); effects.add_shake(0.8, global_position); _dip_v -= 9.0


func _knee(a: Vector3, b: Vector3, l1: float, l2: float, bend: Vector3) -> Vector3:
	var d := b - a; var far := clampf(d.length(), 0.1, l1 + l2 - 0.05); var n := d.normalized()
	var x := (l1 * l1 - l2 * l2 + far * far) / (2.0 * far)
	var side := (bend - n * bend.dot(n)).normalized()
	return a + n * x + side * sqrt(maxf(l1 * l1 - x * x, 0.0))


func shove(v: Vector3) -> void: speed_now += Vector3(v.x, 0, v.z); _dip_v -= 4.0


## kind: "blast" (bullets, shells, falls) or "beam" (energy). The armour you chose halves one of them.
func hurt(amount: float, kind := "blast") -> void:
	if dead: return
	if model.worn.armour == (1 if kind == "blast" else 2): amount *= 0.5
	life = maxf(0.0, life - amount); _dip_v -= amount * 0.8; effects.add_shake(0.9, global_position); effects.play("boom", -2, global_position)
	if life <= 0.0: dead = true; effects.crash(global_position, 30.0)


func swing() -> void:
	if not dead and sweep < 0.0 and model.worn.claw_right == 1: sweep = 0.0; effects.play("swipe", -4, global_position)


func _physics_process(delta: float) -> void:
	_tick += 1
	if dead: steer = Vector2.ZERO; look = rotation.y; _dip = move_toward(_dip, -7.5, delta * 14.0); _dip_v = 0.0
	var turn := wrapf(look - rotation.y, -PI, PI)
	var turning := clampf(turn * 4.0, -2.2, 2.2)
	rotation.y += turning * delta
	var want := Basis(Vector3.UP, look) * Vector3(steer.x, 0, -steer.y).limit_length(1.0) * SPEED * boost * (0.0 if planted else 1.0) * lerpf(1.0, 0.42, clampf(_chew / 14.0, 0, 1)) * (0.5 if position.y < -6.0 else 1.0)
	speed_now = speed_now.move_toward(want, 38.0 * delta)
	position += speed_now * delta
	position.x = clampf(position.x, -City.HALF + 15, City.HALF - 15); position.z = clampf(position.z, -City.HALF + 15, City.HALF - 15)
	var f := global_basis * Vector3(0, 0, -14); var r := global_basis * Vector3(14, 0, 0)
	var hf := _ground(position + f); var hb := _ground(position - f); var hr := _ground(position + r); var hl := _ground(position - r)
	var low := minf(minf(hf, hb), minf(hr, hl))
	for g in _legs: low = minf(low, _ground(_home(g)))
	position.y = lerpf(position.y, minf((hf + hb + hr + hl + _ground(position) * 2.0) / 6.0, low + 3.2), 1.0 - exp(-7.0 * delta))
	_tilt = _tilt.lerp(Vector2(atan2(hf - hb, 28.0), atan2(hr - hl, 28.0)) * 0.7, 1.0 - exp(-5.0 * delta))
	_chew = maxf(0.0, _chew - delta * 16.0)
	if _tick % 4 == 0 and speed_now.length() > 2.0:
		var n := speed_now.normalized()
		_chew = minf(16.0, _chew + city.hit(global_position + n * 5.0 + Vector3.UP * 7.0, 6.5, speed_now * 0.6))
	_walk(delta, turning)
	_swing_arm(delta)
	_dip_v += (-_dip * 60.0 - _dip_v * 9.0) * delta; _dip += _dip_v * delta
	_pose(delta)


## The gait. One clock turns with the distance walked; each leg lifts at its own moment, so the steps ripple from back to front.
## On the ground a foot never moves. In the air it reaches for where it will be needed half a stance from now.
func _walk(delta: float, turning: float) -> void:
	var pace := speed_now.length() + absf(turning) * 13.0
	var need := 0.0
	for g in _legs: need = maxf(need, _level(_home(g) - g.foot))
	var rate := pace * STANCE / STRIDE
	if need > 1.2 or _legs.any(func(g: Dictionary) -> bool: return g.up): rate = maxf(rate, 0.75)
	if need > STRIDE: rate = maxf(rate, 1.6)   # shoved or stopped badly: catch up
	clock = fmod(clock + rate * delta, 1.0)
	gait = lerpf(gait, clampf(pace / 12.0, 0.0, 1.0), 1.0 - exp(-5.0 * delta))
	var ahead := speed_now * (STANCE / maxf(rate, 0.3)) * 0.5
	for g in _legs:
		var t := fmod(clock + g.beat, 1.0)
		var air := (t - STANCE) / (1.0 - STANCE)
		if g.up:
			if air < 0.0: _land(g)
			else:
				var home := _home(g) + ahead.limit_length(STRIDE * 0.62) + (_home(g, turning * 0.22) - _home(g))
				g.to = (g.to as Vector3).lerp(home, 1.0 - exp(-14.0 * delta)) if air > 0.15 else home
				var along := smoothstep(0.05, 0.92, air)
				g.foot = (g.from as Vector3).lerp(g.to, along)
				g.foot.y = lerpf(g.from.y, _ground(g.to), along) + sin(PI * pow(air, 0.75)) * lerpf(2.2, 4.4, gait)   # quick lift, long reach, stab down
		elif air >= 0.0 and air < 0.5 and (pace > 1.5 or _level(_home(g) - g.foot) > 1.0):
			g.up = true; g.from = g.foot; g.to = g.foot


func _ground(p: Vector3) -> float: return city.land.height(p.x, p.z)
func _level(v: Vector3) -> float: return Vector2(v.x, v.z).length()


func _home(g: Dictionary, twist := 0.0) -> Vector3:
	return global_position + Basis(Vector3.UP, rotation.y + twist) * (g.rest as Vector3)


func _land(g: Dictionary) -> void:
	g.up = false; g.foot.y = _ground(g.foot)
	_dip_v -= 0.9; steps += 1
	city.hit(g.foot + Vector3.UP * 1.5, 2.6, Vector3.ZERO)
	effects.add_shake(0.05, g.foot); effects.play("thud", -13, g.foot)


func _swing_arm(delta: float) -> void:
	if sweep < 0.0: return
	var was := sweep
	sweep += delta * 1.7
	for k in 2:   # two samples a tick so the arc has no gaps
		var s := lerpf(was, sweep, (k + 1) * 0.5)
		if s > 0.28 and s < 0.72 and (_tick + k) % 2 == 0:
			var p := sweep_spot(s)
			city.hit(p, 6.0, global_basis * Vector3(-26, 6, -8))
	if sweep >= 1.0: sweep = -1.0


## Path of the right claw: wind back to the right, low arc across the front, return.
func sweep_spot(s: float) -> Vector3:
	var a := lerpf(-1.25, 1.35, smoothstep(0.25, 0.75, s))
	return to_global(Vector3(-sin(a) * 19.0, 5.5, -7.0 - cos(a) * 14.0))


func _pose(delta: float) -> void:
	_lag = lerpf(_lag, clampf(wrapf(look - rotation.y, -PI, PI), -0.6, 0.6), 1.0 - exp(-4.0 * delta))
	var body := model.chassis
	var swing := clock * TAU
	_push = _push.lerp(speed_now, 1.0 - exp(-3.0 * delta))
	var lean := global_basis.inverse() * (speed_now - _push)       # squats back when it starts, dives when it stops
	body.position = Vector3(sin(swing) * 0.55 * gait, BODY_Y + _dip + (cos(swing * 2.0) * 0.38 + 0.2) * gait, 0)
	var want := Vector3(_tilt.x - lean.z * 0.009 + sin(swing * 2.0) * 0.012 * gait, cos(swing) * 0.035 * gait, _tilt.y + sin(swing) * 0.04 * gait - _lag * 0.10)
	body.rotation = body.rotation.lerp(want, 1.0 - exp(-12.0 * delta))
	for i in 8:
		var g := _legs[i]
		var hip: Vector3 = body.to_global(g.hip)
		var out: Vector3 = global_basis * Vector3(g.side, 0, 0)
		var k := _knee(hip, g.foot, THIGH, SHIN, Vector3.UP * 1.6 + out * 0.5 + global_basis.z * (g.row - 1.5) * 0.28)
		ScorpionModel.aim(model.thighs[i], hip, k, Vector3.UP, LEG); ScorpionModel.aim(model.shins[i], k, g.foot, out, LEG)
	var t := Time.get_ticks_msec() * 0.001
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var goal := to_global(Vector3(s * 12.0, 8.5 + sin(t * 1.3 + s) * 0.5 + _dip + sin(swing + s) * 0.7 * gait, -21.0 + cos(swing + s * 1.4) * 0.9 * gait))
		var way: Vector3 = global_basis * Vector3(-s * 0.12, -0.2, -1)
		if (s > 0 and model.worn.claw_right == 2) or (s < 0 and model.worn.claw_left == 2):   # guns are held in close and point at the target
			goal = to_global(Vector3(s * 13.0, 13.0 + _dip, -12.0)); way = (aim_at - goal).normalized()
			if way.dot(-global_basis.z) < 0.3: way = -global_basis.z
		if s > 0 and sweep >= 0.0 and model.worn.claw_right == 1:
			var w := smoothstep(0.0, 0.2, sweep) * (1.0 - smoothstep(0.8, 1.0, sweep))
			goal = goal.lerp(sweep_spot(sweep), w)
			way = way.lerp(((goal - global_position) * Vector3(1, 0, 1)).normalized(), w)
		var a: Vector3 = body.to_global(Vector3(s * 6.1, 0.6, -8.7))
		if a.distance_to(goal) > 22.0: goal = a + (goal - a).normalized() * 22.0
		var k := _knee(a, goal, 8.6 * ARM, 11.0 * ARM, global_basis * Vector3(s, 0.8, 0))
		ScorpionModel.aim(model.uppers[i], a, k, Vector3.UP, ARM); ScorpionModel.aim(model.fores[i], k, goal, Vector3.UP, ARM)
		ScorpionModel.aim(model.hands[i], goal, goal + way, Vector3.UP, 1.3)
	var open := 0.32 + sin(t * 1.7) * 0.06
	if sweep >= 0.0: open = lerpf(0.7, 0.05, smoothstep(0.3, 0.7, sweep))
	for i in model.fingers.size(): model.fingers[i].rotation.y = open * (-1.0 if i == 0 else 1.0)
	for i in 2: model.jaws[i].rotation.y = (0.1 + sin(t * 2.3) * 0.1) * (-1.0 if i == 0 else 1.0)
	var at := body.to_global(Vector3(0, 0.9, 11.0)); var ang := 0.05; var curl := 0.36
	_dig = move_toward(_dig, 1.0 if planted else 0.0, delta * 2.6); var dig := smoothstep(0.0, 1.0, _dig)
	ang = lerpf(ang, 0.95 + sin(t * 26.0) * 0.03 * dig, dig); curl = lerpf(curl, -0.35, dig)   # digging: up, over backwards and down behind it
	_tail_k = move_toward(_tail_k, 1.0 if tail_aims else 0.0, delta * 5.0)
	for i in ScorpionModel.LINKS:
		var yaw := Basis(Vector3.UP, rotation.y + _lag * i * 0.09 + sin(t * 1.1 - i * 0.4) * 0.02 * i - sin(swing - i * 0.35) * 0.011 * i * gait)
		var way := yaw * Vector3(0, sin(ang), cos(ang)); var size := 1.02 - i * 0.045
		ScorpionModel.aim(model.links[i], at, at + way, way.cross(yaw.x), size)
		at += way * 3.6 * size; ang += curl
		if i == ScorpionModel.LINKS - 1:
			way = yaw * Vector3(0, sin(ang + lerpf(0.35, 0.0, dig)), cos(ang + lerpf(0.35, 0.0, dig))); ScorpionModel.aim(model.tip, at, at + way, way.cross(yaw.x), 0.95)
			if _tail_k > 0.0:   # the laser looks where you look
				var to := way.slerp((aim_at - at).normalized(), _tail_k); ScorpionModel.aim(model.tip, at, at + to, to.cross(yaw.x), 0.95)
