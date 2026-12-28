extends Node3D
## Wires the parts together, reads the keys, runs the camera. Args after --: test=<folder> films a scripted walk and measures it.

var city := City.new()
var crowd := Crowd.new()
var effects := Effects.new()
var hero := Scorpion.new()
var cam := Camera3D.new()
var hud := Label.new()
var upgrades := Upgrades.new()
var team := Team.new()
var weapons := Weapons.new()
var army := Army.new()
var dot := Label.new()
var yaw := 0.0
var pitch := -0.30
var let_input := false     ## a test that wants real mouse moves
var tester: Node


func _ready() -> void:
	seed(7)
	_sky()
	hero.city = city; hero.effects = effects; 
	city.hero = hero; city.effects = effects; city.crowd = crowd; effects.hero = hero; crowd.city = city
	add_child(effects); add_child(city); city.build("res://maps/map_3.json")
	var s := city.land.start; hero.position = Vector3(s.x, city.land.height(s.x, s.y), s.y); yaw = -PI * 0.5; hero.rotation.y = yaw; hero.look = yaw
	add_child(hero); city.fill_now(); add_child(crowd); crowd.start()
	add_child(cam); cam.fov = 62; cam.far = 3600; cam.near = 0.5
	var mini := MiniMap.new(); mini.main = self; add_child(mini)
	team.city = city; team.effects = effects; team.hero = hero; add_child(team)
	weapons.city = city; weapons.effects = effects; weapons.hero = hero; weapons.team = team; weapons.crowd = crowd; weapons.army = army; add_child(weapons)
	army.city = city; army.effects = effects; army.hero = hero; army.team = team; army.weapons = weapons; add_child(army)
	var angry := HeatHud.new(); angry.army = army; add_child(angry)
	var fight := FightHud.new(); fight.hero = hero; fight.team = team; add_child(fight)
	upgrades.hero = hero; add_child(upgrades); city.broke.connect(upgrades.earn); army.killed.connect(upgrades.earn)
	var layer := CanvasLayer.new(); add_child(layer); layer.add_child(hud)
	dot.text = "+"; dot.add_theme_font_size_override("font_size", 44); dot.add_theme_color_override("font_outline_color", Color.BLACK); dot.add_theme_constant_override("outline_size", 10); dot.size = Vector2(1920, 1080); dot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; dot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; layer.add_child(dot)
	hud.position = Vector2(36, 28); hud.add_theme_font_size_override("font_size", 26)
	hud.add_theme_color_override("font_outline_color", Color.BLACK); hud.add_theme_constant_override("outline_size", 8)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("gallery="):
			tester = load("res://scripts/gallery.gd").new(); tester.main = self; tester.folder = a.trim_prefix("gallery="); add_child(tester)
		for mode: String in ["photos", "board", "walk", "tour", "team", "fight", "weapons", "drill", "aim", "army"]:
			if a.begins_with(mode + "="):
				tester = load("res://scripts/%s.gd" % {photos = "photos", board = "board_test", walk = "walk_test", tour = "tour_test", team = "team_photos", fight = "fight_test", weapons = "weapon_test", drill = "drill_test", aim = "aim_test", army = "army_test"}[mode]).new(); tester.main = self; tester.folder = a.trim_prefix(mode + "="); add_child(tester)
		if a.begins_with("test="):
			tester = load("res://scripts/tester.gd").new(); tester.main = self; tester.folder = a.trim_prefix("test="); add_child(tester)
	army.on = tester == null or tester.get_script().resource_path.get_file() in ["army_test.gd", "tester.gd"]
	if tester == null: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _sky() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_SKY
	var sky := Sky.new(); var m := ProceduralSkyMaterial.new()
	m.sky_top_color = Color(0.02, 0.035, 0.10); m.sky_horizon_color = Color(0.13, 0.18, 0.33); m.ground_horizon_color = Color(0.10, 0.13, 0.22); m.ground_bottom_color = Color(0.03, 0.04, 0.06)
	sky.sky_material = m; e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.42, 0.52, 0.85); e.ambient_light_energy = 0.30
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_exposure = 1.15
	e.glow_enabled = true; e.glow_intensity = 0.7; e.glow_bloom = 0.05
	e.fog_enabled = true; e.fog_light_color = Color(0.13, 0.18, 0.33); e.fog_density = 0.00055
	e.ssao_enabled = true; e.ssao_radius = 2.5; e.ssao_intensity = 2.0
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	var moon := DirectionalLight3D.new(); moon.rotation_degrees = Vector3(-48, 38, 0); moon.light_color = Color(0.66, 0.78, 1.0); moon.light_energy = 0.55
	moon.shadow_enabled = true; moon.directional_shadow_max_distance = 150; moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; add_child(moon)


func _unhandled_input(ev: InputEvent) -> void:
	if tester and not let_input: return
	if ev is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= ev.relative.x * 0.0028; pitch = clampf(pitch - ev.relative.y * 0.0024, -1.0, 0.40)
	elif ev is InputEventMouseButton and ev.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.physical_keycode == KEY_ESCAPE:
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			else: get_tree().quit()
		elif ev.physical_keycode >= KEY_1 and ev.physical_keycode <= KEY_7:
			var slot: String = ScorpionModel.SLOTS.keys()[ev.physical_keycode - KEY_1]
			hero.equip(slot, (hero.model.worn[slot] + 1) % 3); upgrades._show()
		elif ev.physical_keycode == KEY_H: army.hotter()
		elif ev.physical_keycode == KEY_M: team.call_now()
		elif ev.physical_keycode == KEY_R: Engine.time_scale = 1.0; get_tree().reload_current_scene()


## The keys and mouse buttons, straight from the hardware.
func read_keys() -> void:
	var k := func(a: Key) -> float: return 1.0 if Input.is_physical_key_pressed(a) else 0.0
	hero.steer = Vector2(k.call(KEY_D) - k.call(KEY_A), k.call(KEY_W) - k.call(KEY_S))
	if Input.is_physical_key_pressed(KEY_F) and upgrades.scrap > 0 and hero.life < Scorpion.LIFE and not hero.dead and Engine.get_physics_frames() % 6 == 0: upgrades.earn(-1); hero.life = minf(Scorpion.LIFE, hero.life + 1.0)
	var on := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	weapons.held.claw_right = on and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT); weapons.held.claw_left = on and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	weapons.held.tail = on and Input.is_physical_key_pressed(KEY_Q); weapons.held.roar = on and Input.is_physical_key_pressed(KEY_E)


func _physics_process(_delta: float) -> void:
	if tester == null: read_keys()
	hero.look = yaw
	var from := cam.global_position; var way := -cam.global_basis.z
	weapons.take_aim(from + way * 88.0, from + way * 560.0)


func _process(delta: float) -> void:
	if tester and tester.has_method("owns_camera"): return
	var focus := hero.global_position + Vector3(0, 15, 0)
	var turn := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var eye := focus + turn * Vector3(7, 23, 76); eye.y = maxf(eye.y, maxf(city.land.height(eye.x, eye.z), Land.SEA) + 2.0)
	cam.global_position = cam.global_position.lerp(eye, 1.0 - exp(-14.0 * delta)) if cam.global_position != Vector3.ZERO else eye
	cam.global_basis = turn   # looks exactly where the mouse points; the scorpion stands low in the picture
	dot.text = "+" if weapons.charge == 0.0 else ("[ + ]" if weapons.charge >= 1.0 else "( + )"); dot.modulate = Color(0.4, 1, 1) if weapons.charge >= 1.0 else Color.WHITE
	var s := effects.shake
	cam.h_offset = randf_range(-1, 1) * s * 0.55; cam.v_offset = randf_range(-1, 1) * s * 0.55; cam.rotation.z += randf_range(-1, 1) * s * 0.006
	RenderingServer.global_shader_parameter_set("hero_pos", hero.global_position + Vector3(0, 9, 0))
	RenderingServer.global_shader_parameter_set("eye_pos", cam.global_position)
	hud.text = "Rooms smashed  %d\nBuildings flattened  %d\nPeople squashed  %d\nLandmarks  %d of 3\n\nWASD walk   Mouse look   Left / right mouse, Q, E: weapons   Tab parts   Hold F repair\n1-7 free parts   M call Team Macross   H more heat   R restart   Esc quit      %d fps" % [city.rooms_broken, city.flattened, crowd.squashed, city.landmarks.fallen, Engine.get_frames_per_second()]
