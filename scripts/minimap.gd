class_name MiniMap
extends CanvasLayer
## Small map in the corner: the country, the three goals, enemy homes, you.
const SIZE := 300.0
var main: Node
var _pad := Control.new(); var _pic := TextureRect.new()

func _ready() -> void:
	var land: Land = main.city.land; var img := Image.create(100, 100, false, Image.FORMAT_RGB8)
	for z in 100:
		for x in 100: img.set_pixel(x, z, Color(land.data.colours[int((land.data.K[z] as String)[x])]).darkened(0.25).lightened(int((land.data.H[z] as String)[x]) * 0.07))
	_pad.set_anchors_preset(Control.PRESET_TOP_RIGHT); _pad.position = Vector2(-SIZE - 30, 30); _pad.size = Vector2(SIZE, SIZE); add_child(_pad)
	var edge := ColorRect.new(); edge.color = Color("f3ead6"); edge.position = Vector2(-4, -4); edge.size = Vector2(SIZE + 8, SIZE + 8); _pad.add_child(edge)
	_pic.texture = ImageTexture.create_from_image(img); _pic.size = Vector2(SIZE, SIZE); _pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; _pad.add_child(_pic)
	_pic.draw.connect(_draw_on)

func _spot(x: float, z: float) -> Vector2: return Vector2(x + 1250.0, z + 1250.0) / 2500.0 * SIZE

func _draw_on() -> void:
	var land: Land = main.city.land; var marks: Landmarks = main.city.landmarks
	for h in land.homes: _pic.draw_rect(Rect2(_spot(land.homes[h].x, land.homes[h].y) - Vector2(4, 4), Vector2(8, 8)), Color("555555") if main.army.smashed.has(h) else Color("e0342b"))
	for u: Army.Unit in main.army.units: _pic.draw_circle(_spot(u.global_position.x, u.global_position.z), 3.5, Color("ff8f80"))
	for s: Dictionary in main.army.strikes: _pic.draw_arc(_spot(s.at.x, s.at.z), 9.0, 0, TAU, 20, Color.RED, 3.0)
	for n: String in marks._watch: var c := _spot(marks.spots[n].x, marks.spots[n].z); _pic.draw_circle(c, 9, Color.BLACK); _pic.draw_circle(c, 7, Color("555555") if marks._done.has(n) else Color("ffc83d"))
	var h: Node3D = main.hero; var at := _spot(h.position.x, h.position.z); var f := Vector2(-sin(h.rotation.y), -cos(h.rotation.y)); var s := f.orthogonal()
	_pic.draw_colored_polygon(PackedVector2Array([at + f * 13, at - f * 8 + s * 8, at - f * 8 - s * 8]), Color("4df06a")); 

func _process(_d: float) -> void: _pic.queue_redraw()
