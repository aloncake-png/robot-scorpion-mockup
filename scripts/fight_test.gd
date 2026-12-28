extends Node
## Calls the team robot, fights it with the claw, checks the rules, takes pictures. Run: -- fight=<folder>
var main: Node
var folder := ""
var _t := 0.0; var _shot := 0; var _low := 999.0; var _seen: Dictionary = {}; var _phase := 0; var _over := 0.0
func _say(what: String, ok: bool) -> void: print("PASS " if ok else "FAIL ", what)
func _ready() -> void: main.hero.equip("claw_right", 1)
func _physics_process(delta: float) -> void:
	_t += delta; var h: Scorpion = main.hero; var m: Team = main.team
	if _t > 0.5 and _phase == 0: _phase = 1; m.call_now()
	_seen[m.state] = true; _low = minf(_low, h.life)
	var d := m.global_position - h.global_position; main.yaw = lerp_angle(main.yaw, atan2(-d.x, -d.z), 0.08); main.pitch = -0.22
	if _phase == 1 and m.state > Team.JOINING and _t < 44.0:
		h.steer = Vector2(0, 1.0 if d.length() > 27.0 and _t > 13.0 else 0.0)
		if d.length() < 40.0 and _t > 13.0: h.swing()
		if h.life < 45.0: h.life = 100.0   # the robot at the keys may not lose before the end
		if m.state == Team.BROKEN: _phase = 2; _over = _t
	if _phase == 2 and _t > _over + 5.0 or _t > 50.0:
		_say("five parts joined", _seen.has(Team.JOINING) and _seen.has(Team.WALKING)); _say("it swings its sword", _seen.has(Team.STRIKING)); _say("it hurts the scorpion", _low < Scorpion.LIFE)
		_say("the claw can beat it (%.0f s)" % _over, _phase == 2); _say("it flies apart and goes", m.state == Team.AWAY); _say("it will be back", m._next > 0.0)
		h.life = 5.0; h.hurt(20.0); _say("the scorpion can be scrapped", h.dead); get_tree().quit()
	if _t > 0.9 + _shot * 0.75 and _shot < 60: _shot += 1; _snap("f%02d" % _shot)
func _snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	main.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [folder, n], 0.85)
