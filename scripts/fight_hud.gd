class_name FightHud
extends CanvasLayer
## Your health, the team robot's health, and the line of news across the screen.
var hero: Scorpion; var team: Team
var _me := ProgressBar.new(); var _them := ProgressBar.new(); var _name := Label.new(); var _news := Label.new(); var _strip := ColorRect.new(); var _left := 0.0; var _dead := Label.new()

func _bar(b: ProgressBar, c: Color, size: Vector2) -> void:
	b.size = size; b.show_percentage = false; add_child(b)
	for k: Array in [["background", Color("14141c")], ["fill", c]]:
		var s := StyleBoxFlat.new(); s.bg_color = k[1]; s.border_color = Color("f3ead6"); s.set_border_width_all(3); s.set_corner_radius_all(8); b.add_theme_stylebox_override(k[0], s)

func _text(l: Label, size: int, c: Color) -> void:
	l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", c); l.add_theme_color_override("font_outline_color", Color("14141c")); l.add_theme_constant_override("outline_size", 10)

func _ready() -> void:
	_bar(_me, Color("4fbf5a"), Vector2(660, 24)); _me.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); _me.position = Vector2(630, 962); _me.size = Vector2(660, 24); _me.max_value = Scorpion.LIFE
	_bar(_them, Color("8a5cf0"), Vector2(760, 30)); _them.position = Vector2(580, 74); _them.max_value = Team.LIFE
	_name.text = "TEAM MACROSS"; _name.position = Vector2(580, 26); _name.size = Vector2(760, 40); _name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _text(_name, 32, Color("ffd34d")); add_child(_name)
	_strip.color = Color("c8202a"); _strip.position = Vector2(0, 1040); _strip.size = Vector2(1920, 40); add_child(_strip); _text(_news, 26, Color.WHITE); _news.position = Vector2(1920, 1041); add_child(_news)
	_dead.text = "SCRAPPED\nR to try again"; _dead.size = Vector2(1920, 1080); _dead.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _dead.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; _text(_dead, 90, Color("ff5a4d")); add_child(_dead)
	team.says.connect(func(t: String) -> void: _news.text = t; _news.position.x = 1920; _left = 9.0)

func _process(delta: float) -> void:
	_me.value = hero.life; _dead.visible = hero.dead
	var on := team.state != Team.AWAY and team.state != Team.JOINING; _them.visible = on; _name.visible = on; _them.value = maxf(0.0, team.life)
	_left -= delta; _strip.visible = _left > 0.0; _news.visible = _left > 0.0
	if _left > 0.0: _news.position.x -= delta * 420.0 if _news.position.x > 180.0 else delta * 60.0
