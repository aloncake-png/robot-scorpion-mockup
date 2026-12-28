class_name Landmarks
extends Node3D
## The three goals and the carrier. All are ordinary buildings cut into a figure, so they break like everything else.

signal fell(what: String)
const RED := Color("d8412f"); const WHITE := Color("e8e4da"); const GREEN := Color("5fae93"); const STONE := Color("b9a987"); const NAVY := Color("67717d"); const NONE := Color(0, 0, 0, 0)
var city: City
var fallen := 0
var spots: Dictionary[String, Vector3] = {}
var _watch: Dictionary[String, Array] = {}
var _done: Dictionary[String, bool] = {}
var _deck: Array[Building] = []; var _pylons: Array[Building] = []
var _cables: MultiMeshInstance3D; var _hangs: Array[Building] = []
var _t := 0


func build() -> void:
	var c := city.land.cities
	_watch["TV tower"] = [_put("TV tower", c[0], 7, 7, 58, _tower, _tower_paint)]
	_bridge(c[1])
	_watch["Giant statue"] = [_put("Giant statue", c[2], 11, 7, 32, _statue, _statue_paint)]
	_put("Carrier", city.land.homes["Carrier"], 10, 44, 9, _carrier, func(_x: int, _z: int, _f: int) -> Color: return NAVY)
	for n: String in _watch: _beacon(n)


func _put(what: String, p: Vector2, nx: int, nz: int, nf: int, shape: Callable, paint: Callable, lift := 0.0) -> Building:
	var dice := RandomNumberGenerator.new(); dice.seed = hash(what)
	var b := BuildingMaker.make(dice, nx, nz, nf, false, shape, paint)
	var g := city.land.height(p.x, p.y); b.position = Vector3(p.x, g + lift, p.y); b.landmark = what
	city.place(b, g); spots[what] = b.position; return b


func _tower(x: int, z: int, f: int) -> bool:
	var d := maxi(absi(x - 3), absi(z - 3))
	if f < 4: return d <= 3 and (absi(x - 3) + absi(z - 3) < 6)
	if f < 34: return d <= 1 or (d == 2 and f < 14 and (x == 3 or z == 3))
	if f < 39: return absi(x - 3) + absi(z - 3) <= 4 and d <= (2 if f == 34 or f == 38 else 3)
	return d <= 1 if f < 44 else d == 0
func _tower_paint(_x: int, _z: int, f: int) -> Color:
	return NONE if f >= 34 and f < 39 else (RED if (f / 4) % 2 == 0 else WHITE)


func _statue(x: int, z: int, f: int) -> bool:   # a figure with a torch, on a stone foot
	var a := x - 5; var b := z - 3
	if f < 5: return absi(a) <= 4 and absi(b) <= 3
	if f < 15: return absf(a) / lerpf(3.4, 2.3, (f - 5) / 10.0) <= 1.0 and absi(b) <= (2 if f < 10 else 1)
	if f < 20: return absi(a) <= (3 if f >= 18 else 2) and absi(b) <= 1 or (a == 4 and b == 0 and f >= 19) or (a == -3 and absi(b) <= 1)
	if f < 21: return (absi(a) <= 1 and absi(b) <= 1) or (a == 4 and b == 0)
	if f < 25: return (absi(a) <= 1 and absi(b) <= 1) or (a == 4 and b == 0)
	if f == 25: return (absi(a) == 1 and absi(b) <= 1) or (a == 0 and absi(b) == 1) or (a == 4 and b == 0)
	return a == 4 and b == 0 if f < 28 else (a >= 3 and absi(b) <= 1 if f < 30 else a == 4 and b == 0)
func _statue_paint(x: int, _z: int, f: int) -> Color:
	return STONE if f < 5 else (Color("ffb347") if f >= 28 else (Color("e8c860") if f == 25 and x < 8 else GREEN))


func _carrier(x: int, z: int, f: int) -> bool:
	if f < 4: return absi(x * 2 - 9) <= 7 and z >= 2 - f / 2 and z < 42 + f / 2
	if f == 4: return z >= 0
	return x >= 8 and z >= 20 and z < (28 if f < 7 else 24)


## Two towers, a deck hung between them in eleven slabs, and a hanger for every slab.
func _bridge(p: Vector2) -> void:
	var lo := p.y; var hi := p.y   # the shores north and south of the water
	while city.land.height(p.x, lo) < -0.5: lo -= 2.0
	while city.land.height(p.x, hi) < -0.5: hi += 2.0
	var portal := func(x: int, _z: int, f: int) -> bool: return x == 0 or x == 6 or f in [5, 6, 15, 16, 24, 25]
	for z: float in [lerpf(lo, hi, 0.2), lerpf(lo, hi, 0.8)]:
		_pylons.append(_put("pylon", Vector2(p.x, z), 7, 2, 26, portal, func(_x: int, _z: int, _f: int) -> Color: return RED))
	var forms: Array[Transform3D] = []; var tints := PackedColorArray(); var n := int(ceil((hi - lo + 40.0) / 16.0)); var road := -city.land.height(p.x, (lo + hi) * 0.5) + 12.0
	var rope := func(a: Vector3, b: Vector3, thick: float) -> void:
		var d := b - a; var up := Vector3.RIGHT; var y := d.normalized(); forms.append(Transform3D(Basis(up, y, up.cross(y)).scaled_local(Vector3(thick, d.length(), thick)), (a + b) * 0.5)); tints.append(BuildingMaker.tint(Color("ff8a5c"), 6, 0.4))
	var tops := _pylons.map(func(b: Building) -> float: return b.position.z); var high := _pylons[0].position.y + 90.0
	var sag := func(z: float) -> float:
		if z < tops[0]: return lerpf(road + city.land.BED, high, clampf((z - lo + 30.0) / (tops[0] - lo + 30.0), 0, 1))
		if z > tops[1]: return lerpf(road + city.land.BED, high, clampf((hi + 30.0 - z) / (hi + 30.0 - tops[1]), 0, 1))
		var t: float = (z - (tops[0] + tops[1]) * 0.5) / ((tops[1] - tops[0]) * 0.5); return lerpf(road + city.land.BED + 7.0, high, t * t)
	for i in n:
		var z := lo - 20.0 + 8.0 + i * 16.0; var g := city.land.height(p.x, z)
		var d := _put("deck%d" % i, Vector2(p.x, z), 5, 4, 1, Callable(), func(_x: int, _z: int, _f: int) -> Color: return RED, city.land.BED + road - g)
		_deck.append(d); _hangs.append(d)
		for x: float in [-12.0, 12.0]:
			rope.call(Vector3(p.x + x, sag.call(z - 8.0), z - 8.0), Vector3(p.x + x, sag.call(z + 8.0), z + 8.0), 1.1)
			rope.call(Vector3(p.x + x, d.position.y + 3.0, z), Vector3(p.x + x, sag.call(z), z), 0.4)
	_cables = MultiMeshInstance3D.new(); BuildingMaker.fill(_cables, forms, tints, AABB(Vector3(p.x - 80, -20, lo - 90), Vector3(160, 170, hi - lo + 180))); add_child(_cables); _cables.set_instance_shader_parameter("ground", Land.BED)
	spots["Suspension bridge"] = Vector3(p.x, 0, p.y); _watch["Suspension bridge"] = _deck.duplicate()


func _beacon(what: String) -> void:   # floodlight, so the goal shows across the country
	var l := OmniLight3D.new(); l.position = spots[what] + Vector3(30, 30, 30); l.omni_range = 130; l.light_energy = 6.0; l.light_color = Color(1, 0.9, 0.7); add_child(l)


func _snap(i: int) -> void:
	for k in 4:
		var v := Vector3(randf_range(-14, 14), randf_range(4, 20), randf_range(-14, 14)); _cables.multimesh.set_instance_custom_data(i * 4 + k, Color(v.x, v.y, v.z, city.now + randf() * 0.4 + 0.001))
	city.effects.play("swipe", 2, _deck[i].global_position); city.effects.add_shake(0.5, _deck[i].global_position)


func _physics_process(_d: float) -> void:
	_t += 1
	if _t % 12: return
	for i in _deck.size():   # a slab falls when it is half broken, or when the nearest tower no longer stands; it drags the next one after a moment
		if _hangs[i] == null: continue
		var b := _deck[i]; var tower := _pylons[0] if absf(b.position.z - _pylons[0].position.z) < absf(b.position.z - _pylons[1].position.z) else _pylons[1]
		if b.left < b.total * 0.6 or tower.left < tower.total * 0.72:
			_hangs[i] = null; _snap(i)
			if b.left > 0: b.hit(b.global_position + Vector3.UP * 2.0, 16.0, Vector3.DOWN * 3.0)
			break
	for n: String in _watch:
		if _done.has(n): continue
		var left := 0; var all := 0
		for b: Building in _watch[n]: left += b.left; all += b.total
		if left < all * 0.45: _done[n] = true; fallen += 1; fell.emit(n)
