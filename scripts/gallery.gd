extends Node
## Photographs the scorpion in several outfits. Not part of the game.
var main: Node
var folder := ""
var _n := 0; var _wait := 0
## claw_right, claw_left, tail, roar, back, armour, body, then camera angle, height, distance
const SETS := [[0,0,0,0,0,0,0, 2.6, 18.0, 48.0], [1,1,1,1,1,1,1, 2.6, 20.0, 76.0], [2,2,2,2,2,2,2, 2.6, 20.0, 76.0], [1,1,1,1,1,1,1, .55, 26.0, 74.0],
	[2,2,2,2,2,2,2, 1.57, 16.0, 78.0], [1,1,1,1,1,1,1, 3.14, 14.0, 80.0]]
func owns_camera() -> void: pass
func _process(_d: float) -> void:
	if _wait == 0:
		if _n == SETS.size(): get_tree().quit(); return
		for i in 7: main.hero.model.equip(ScorpionModel.SLOTS.keys()[i], SETS[_n][i], false)
		var s: Array = SETS[_n]
		var c: Vector3 = main.hero.global_position + Vector3(0, 13, 0)
		main.cam.global_position = c + Vector3(sin(s[7]) * s[9], s[8] - 6, cos(s[7]) * s[9]); main.cam.look_at(c); main.cam.fov = 48
		RenderingServer.global_shader_parameter_set("eye_pos", main.cam.global_position); RenderingServer.global_shader_parameter_set("hero_pos", main.hero.global_position)
	_wait += 1
	if _wait == 12:
		main.get_viewport().get_texture().get_image().save_png("%s/g%d.png" % [folder, _n]); _n += 1; _wait = 0
