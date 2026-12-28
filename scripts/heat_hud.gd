class_name HeatHud
extends CanvasLayer
## Under the map: how angry the world is, and how noisy this sector is.
var army: Army; var _w := Label.new(); var _bars: Array[ProgressBar] = []; var _n := ProgressBar.new(); var _s := Label.new()
func _box(b: ProgressBar, c: Color, at: Vector2, size: Vector2) -> void:
	b.show_percentage = false; add_child(b); b.position = at; b.size = size
	for k: Array in [["background", Color("14141c")], ["fill", c]]: var s := StyleBoxFlat.new(); s.bg_color = k[1]; s.border_color = Color("f3ead6"); s.set_border_width_all(3); s.set_corner_radius_all(6); b.add_theme_stylebox_override(k[0], s)
func _word(l: Label, y: float) -> void:
	l.position = Vector2(1590, y); l.add_theme_font_size_override("font_size", 24); l.add_theme_color_override("font_outline_color", Color.BLACK); l.add_theme_constant_override("outline_size", 8); add_child(l)
func _ready() -> void:
	for i in 4: var b := ProgressBar.new(); b.max_value = 1.0; b.step = 0.0; _box(b, [Color("ffd34d"), Color("ff9d3b"), Color("ff5e36"), Color("e0202c")][i], Vector2(1590 + i * 76, 382), Vector2(72, 24)); _bars.append(b)
	_word(_w, 346); _word(_s, 412); _n.max_value = 100.0; _box(_n, Color("6fc7ff"), Vector2(1590, 448), Vector2(300, 18))
func _process(_d: float) -> void:
	var l := army.level(); _w.text = "HEAT %d: %s" % [l, ["", "THE LOCALS", "NATIONAL GUARD", "THE ARMY", "EVERYTHING"][l]]
	for i in 4: _bars[i].value = 1.0 if l > i + 1 else (0.0 if l < i + 1 else (1.0 if i == 3 else maxf(.06, (army.heat - Army.LEVELS[i]) / (Army.LEVELS[i + 1] - Army.LEVELS[i]))))
	_n.value = army.here(); _s.text = "NOISE HERE" + ("  (locals awake)" if army.here() >= Army.NOISY else "")
