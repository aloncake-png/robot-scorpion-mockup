class_name Upgrades
extends CanvasLayer
## The scrap bar and the workshop board. Scrap comes from rooms smashed. A full bar buys one part; each slot is chosen once.

const INK := Color("14141c"); const CREAM := Color("f3ead6"); const RED := Color("e0342b"); const GOLD := Color("ffb52e")

var hero: Scorpion
var scrap := 0
var bought := 0
var _bar := ProgressBar.new(); var _word := Label.new()
var _board := Control.new(); var _title := Label.new()
var _cards: Dictionary[String, Button] = {}
var _beat := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; layer = 5
	_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); _bar.position = Vector2(-330, -84); _bar.size = Vector2(660, 44); _bar.show_percentage = false
	_bar.add_theme_stylebox_override("background", _box(INK, CREAM, 4)); _bar.add_theme_stylebox_override("fill", _box(RED, CREAM, 4))
	_word.set_anchors_preset(Control.PRESET_FULL_RECT); _word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_letters(_word, 24, CREAM); _bar.add_child(_word); add_child(_bar)
	_build_board(); _show()


func _box(fill: Color, line: Color, wide: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = fill; s.border_color = line; s.set_border_width_all(wide); s.set_corner_radius_all(10); return s

func _letters(l: Label, size: int, c: Color) -> void:
	l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", INK); l.add_theme_constant_override("outline_size", 8)


func _build_board() -> void:
	_board.set_anchors_preset(Control.PRESET_FULL_RECT); _board.visible = false; add_child(_board)
	var back := ColorRect.new(); back.color = Color(0.05, 0.05, 0.09, 0.86); back.set_anchors_preset(Control.PRESET_FULL_RECT); _board.add_child(back)
	_title.position = Vector2(0, 44); _title.size = Vector2(1920, 70); _title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _letters(_title, 50, GOLD); _board.add_child(_title)
	var x := 47.0
	for slot: String in ScorpionModel.SLOTS:
		var head := Label.new(); head.text = PartsList.SLOTS[slot][0]; head.position = Vector2(x, 138); head.size = Vector2(250, 36); head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _letters(head, 28, CREAM); _board.add_child(head)
		var how := Label.new(); how.text = PartsList.SLOTS[slot][1]; how.position = Vector2(x, 176); how.size = Vector2(250, 30); how.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _letters(how, 20, GOLD); _board.add_child(how)
		for option: int in [1, 2]:
			var card := Button.new(); card.position = Vector2(x, 220 + (option - 1) * 390); card.size = Vector2(250, 372); card.focus_mode = Control.FOCUS_NONE
			card.pressed.connect(_pick.bind(slot, option)); _board.add_child(card); _cards["%s_%d" % [slot, option]] = card
			var pic := TextureRect.new(); pic.position = Vector2(8, 10); pic.size = Vector2(234, 184); pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if ResourceLoader.exists(PartsList.picture(slot, option)): pic.texture = load(PartsList.picture(slot, option))
			card.add_child(pic)
			var words: Array = PartsList.PARTS[slot][option - 1]
			var nm := Label.new(); nm.text = words[0]; nm.position = Vector2(8, 200); nm.size = Vector2(234, 36); nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _letters(nm, 26, CREAM); card.add_child(nm)
			var tx := Label.new(); tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; tx.text = words[1]; tx.position = Vector2(16, 242); tx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _letters(tx, 20, Color("d9d4c8")); tx.size = Vector2(218, 120); tx.add_theme_constant_override("outline_size", 0); card.add_child(tx)
		x += 262.0
	var foot := Label.new(); foot.text = "Tab or Esc: back to smashing"; foot.position = Vector2(0, 1012); foot.size = Vector2(1920, 40); foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _letters(foot, 24, CREAM); _board.add_child(foot)


func price() -> int:
	return PartsList.COST[mini(bought, PartsList.COST.size() - 1)]

func ready_to_buy() -> bool:
	return bought < PartsList.COST.size() and scrap >= price()

func earn(rooms: int) -> void:
	scrap += rooms; _show()


func _show() -> void:
	var done := bought >= PartsList.COST.size()
	_bar.max_value = price(); _bar.value = price() if done else mini(scrap, price())
	_word.text = "FULLY LOADED" if done else ("PRESS TAB: NEW PART!" if ready_to_buy() else "SCRAP  %d / %d" % [scrap, price()])
	_title.text = "PICK ONE NEW PART" if ready_to_buy() else ("FULLY LOADED" if done else "PARTS     next one in %d scrap" % (price() - scrap))
	for slot: String in ScorpionModel.SLOTS:
		var on: int = hero.model.worn.get(slot, 0)
		for option: int in [1, 2]:
			var card := _cards["%s_%d" % [slot, option]]
			var mine := on == option
			card.disabled = on > 0 or not ready_to_buy()
			card.modulate = Color(1, 1, 1, 0.32) if on > 0 and not mine else Color.WHITE
			card.add_theme_stylebox_override("normal", _box(Color("2a2d3d"), CREAM, 3)); card.add_theme_stylebox_override("hover", _box(Color("5a2430"), GOLD, 6)); card.add_theme_stylebox_override("pressed", _box(RED, GOLD, 6))
			card.add_theme_stylebox_override("disabled", _box(Color("4a3a1c") if mine else Color("2a2d3d"), GOLD if mine else Color("8a8678"), 5 if mine else 2))


func open(yes: bool) -> void:
	_show(); _board.visible = yes; _bar.visible = not yes; get_parent().hud.visible = not yes; get_tree().paused = yes
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if yes else Input.MOUSE_MODE_CAPTURED


func _pick(slot: String, option: int) -> void:
	if not ready_to_buy() or hero.model.worn[slot] > 0: return
	scrap -= price(); bought += 1
	open(false); hero.equip(slot, option); _show()


func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.physical_keycode == KEY_TAB or (ev.physical_keycode == KEY_ESCAPE and _board.visible):
			open(not _board.visible); get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_beat += delta
	_word.modulate = Color.WHITE.lerp(GOLD, 0.5 + 0.5 * sin(_beat * 7.0)) if ready_to_buy() else Color.WHITE
