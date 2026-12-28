class_name Effects
extends Node3D
## Dust, fire, flashes, camera shake, slow motion and the noises. All sounds are made here from noise.

var shake := 0.0
var hero: Node3D
var _dust: Array[GPUParticles3D] = []
var _fire: Array[GPUParticles3D] = []
var _flash: Array[OmniLight3D] = []
var _voices: Array[AudioStreamPlayer] = []
var _d := 0; var _f := 0; var _v := 0
var _sounds: Dictionary[String, AudioStreamWAV] = {}
var _slow_until := 0
var _last: Dictionary[String, int] = {}


func _ready() -> void:
	for i in 40: _dust.append(_puff(Color(0.40, 0.33, 0.27, 0.62), 26, 3.2, 7.0, 6.0, false))
	for i in 14:
		_fire.append(_puff(Color(1.0, 0.36, 0.05, 0.8), 22, 1.0, 3.6, 10.0, true))
		var l := OmniLight3D.new(); l.light_color = Color(1, 0.55, 0.2); l.omni_range = 38; l.light_energy = 0.0; add_child(l); _flash.append(l)
	for i in 14:
		var p := AudioStreamPlayer.new(); add_child(p); _voices.append(p)
	_sounds = {thud = _noise(0.5, 90, 9.0, 55), crunch = _noise(0.7, 1400, 7.0, 0), fall = _noise(2.6, 420, 1.7, 38), boom = _noise(1.5, 700, 3.6, 45),
		groan = _groan(), swipe = _noise(0.35, 2500, 8.0, 0),
		siren = _tone(0.8, [620, 623], 0.4, 0.0, 1.5), shot = _noise(0.4, 1800, 11.0, 80), tick = _noise(0.09, 3000, 45.0, 0), saw = _tone(0.35, [110, 113, 221], 2.0, 0.5), beam = _tone(3.5, [92, 93.5, 184, 277], 0.0, 0.25),
		charge = _tone(1.6, [140, 281], -0.6, 0.05, 2.2), mind = _tone(2.2, [330, 349, 494], 0.8, 0.0, 0.5), riff = _riff()}


func _puff(c: Color, amount: int, life: float, size: float, speed: float, glow: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = amount; p.lifetime = life; p.one_shot = true; p.emitting = false; p.explosiveness = 0.9
	p.visibility_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 80, 80)); p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = 3.0
	m.direction = Vector3.UP; m.spread = 85; m.initial_velocity_min = speed * 0.4; m.initial_velocity_max = speed * 1.6
	m.gravity = Vector3(0, 1.2, 0); m.damping_min = 2.0; m.damping_max = 4.0
	m.angle_min = 0; m.angle_max = 360; m.scale_min = 0.6; m.scale_max = 1.4
	var grow := Curve.new(); grow.add_point(Vector2(0, 0.35)); grow.add_point(Vector2(0.3, 0.8)); grow.add_point(Vector2(1, 1))
	var gt := CurveTexture.new(); gt.curve = grow; m.scale_curve = gt
	var g := Gradient.new(); g.set_color(0, c); g.set_color(1, Color(c.r * (0.25 if glow else 1.0), c.g * (0.2 if glow else 1.0), c.b, 0)); g.add_point(0.35, Color(c.r, c.g * (0.6 if glow else 1.0), c.b, c.a * 0.75))
	var tx := GradientTexture1D.new(); tx.gradient = g; m.color_ramp = tx
	p.process_material = m
	var q := QuadMesh.new(); q.size = Vector2(size, size)
	var s := StandardMaterial3D.new(); s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	s.vertex_color_use_as_albedo = true; s.billboard_keep_scale = true; s.proximity_fade_enabled = true; s.proximity_fade_distance = 3.0
	s.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	if glow: s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; s.albedo_color = Color(1.5, 1.2, 1.0)
	var soft := GradientTexture2D.new(); soft.fill = GradientTexture2D.FILL_RADIAL; soft.fill_from = Vector2(0.5, 0.5); soft.fill_to = Vector2(0.95, 0.5)
	var sg := Gradient.new(); sg.set_color(0, Color.WHITE); sg.set_color(1, Color(1, 1, 1, 0)); soft.gradient = sg
	s.albedo_texture = soft; q.material = s; p.draw_pass_1 = q
	add_child(p); return p


func dust(at: Vector3, size: float) -> void:
	var p := _dust[_d]; _d = (_d + 1) % _dust.size()
	p.global_position = at; p.scale = Vector3.ONE * size; p.restart()


func collapse(at: Vector3, rooms: int) -> void:
	dust(at, clampf(0.7 + rooms * 0.04, 0.7, 2.6))
	play("crunch" if rooms < 12 else "fall", clampf(-14.0 + rooms * 0.5, -14, 0), at)
	add_shake(clampf(rooms * 0.03, 0.05, 1.0), at)


func explode(at: Vector3) -> void:
	var p := _fire[_f]; var l := _flash[_f]; _f = (_f + 1) % _fire.size()
	p.global_position = at; p.restart(); l.global_position = at + Vector3.UP * 4; l.light_energy = 14.0
	play("boom", -7, at); add_shake(0.3, at)


func groan(at: Vector3, tall: float) -> void:
	play("groan", 0, at); add_shake(0.5, at)
	if tall > 35: Engine.time_scale = 0.45; _slow_until = Time.get_ticks_msec() + 650


func crash(at: Vector3, tall: float) -> void:
	play("fall", 5, at); play("boom", 0, at); add_shake(clampf(tall * 0.035, 0.8, 2.6), at)


func add_shake(a: float, at: Vector3) -> void:
	shake = minf(3.0, maxf(shake, a * clampf(1.4 - at.distance_to(hero.global_position) / 220.0, 0.15, 1.0)))


func play(what: String, db: float, at: Vector3) -> void:
	var t := Time.get_ticks_msec()
	if t - _last.get(what, -999) < 70: return
	_last[what] = t
	var v := _voices[_v]; _v = (_v + 1) % _voices.size()
	v.stream = _sounds[what]; v.pitch_scale = randf_range(0.82, 1.15)
	v.volume_db = db - at.distance_to(hero.global_position) * 0.05; v.play()


func _process(delta: float) -> void:
	shake = move_toward(shake, 0.0, delta * (0.8 + shake * 1.6))
	for l in _flash: l.light_energy = maxf(0.0, l.light_energy - delta * 26.0)
	if _slow_until and Time.get_ticks_msec() > _slow_until: _slow_until = 0; Engine.time_scale = 1.0


func _wav(data: PackedFloat32Array) -> AudioStreamWAV:
	var top := 0.001
	for x in data: top = maxf(top, absf(x))
	var bytes := PackedByteArray(); bytes.resize(data.size() * 2)
	for i in data.size(): bytes.encode_s16(i * 2, int(data[i] / top * 30000))
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 22050; w.data = bytes
	return w


func _noise(secs: float, cut: float, fade: float, hum: float) -> AudioStreamWAV:
	var n := int(secs * 22050); var d := PackedFloat32Array(); d.resize(n)
	var a := 0.0; var b := 0.0; var k := clampf(cut / 3500.0, 0.01, 0.9); var grit := 1.0
	for i in n:
		var t := i / 22050.0
		if i % 700 == 0: grit = randf_range(0.35, 1.0)
		a += (randf_range(-1, 1) - a) * k; b += (a - b) * k
		d[i] = (b * grit / sqrt(k) + (sin(TAU * hum * t * (1.0 - t * 0.15)) * 0.5 if hum > 0 else 0.0)) * exp(-t * fade) * minf(1.0, t * 200)
	return _wav(d)


## A buzzing chord. bend = how far the pitch slides, 1 = stays.
func _tone(secs: float, notes: Array, fade: float, grit: float, bend := 1.0) -> AudioStreamWAV:
	var n := int(secs * 22050); var d := PackedFloat32Array(); d.resize(n); var ph := PackedFloat32Array(); ph.resize(notes.size())
	for i in n:
		var t := i / 22050.0; var x := 0.0; var b := lerpf(1.0, bend, t / secs)
		for k in notes.size(): ph[k] = fmod(ph[k] + notes[k] * b / 22050.0, 1.0); x += ph[k] - 0.5
		d[i] = clampf(x * 2.2, -1, 1) * (1.0 - grit * randf()) * exp(-t * fade) * minf(1.0, t * 60) * minf(1.0, (secs - t) * 20)
	return _wav(d)


## Four power chords, for the rock and roll scorpion.
func _riff() -> AudioStreamWAV:
	var d := PackedFloat32Array()
	for c: Array in [[82.4, 0.24], [98.0, 0.24], [110.0, 0.36], [82.4, 0.9]]:
		var a := 0.0; var b := 0.0; var o := 0.0; var n := int(c[1] * 22050)
		for i in n:
			var t := i / 22050.0; a = fmod(a + c[0] / 22050.0, 1.0); b = fmod(b + c[0] * 1.4983 / 22050.0, 1.0); o = fmod(o + c[0] * 2.004 / 22050.0, 1.0)
			d.append(tanh((a + b + o - 1.5) * 5.0) * exp(-t * 1.6) * minf(1.0, t * 300) * minf(1.0, (c[1] - t) * 60))
	return _wav(d)


func _groan() -> AudioStreamWAV:
	var n := int(1.8 * 22050); var d := PackedFloat32Array(); d.resize(n); var ph := 0.0
	for i in n:
		var t := i / 22050.0
		ph += (70.0 + 25.0 * sin(t * 5.0) + randf_range(-6, 6)) / 22050.0
		d[i] = (fmod(ph, 1.0) - 0.5) * (0.6 + 0.4 * sin(t * 31.0)) * sin(PI * t / 1.8)
	return _wav(d)
