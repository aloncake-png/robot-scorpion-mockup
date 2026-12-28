class_name ScorpionModel
extends Node3D
## The looks: takes the parts from models/scorpion.glb, hangs them on fixed sockets, swaps them.
## Slots and options. Option 0 = nothing there yet.

const SLOTS := {
	"claw_right": ["", "sweep", "autocannon"], "claw_left": ["", "buzzsaw", "sniper"], "tail": ["", "laser", "drill"],
	"roar": ["", "speakers", "mind"], "back": ["", "guns", "missiles"], "armour": ["", "plate", "energy"], "body": ["", "furnace", "boost"]}
const LINKS := 8

static var _meshes: Dictionary[String, Mesh] = {}
static var _paints: Dictionary[String, Material] = {}

var worn: Dictionary[String, int] = {}
var thighs: Array[Node3D] = []; var shins: Array[Node3D] = []
var uppers: Array[Node3D] = []; var fores: Array[Node3D] = []; var hands: Array[Node3D] = []
var links: Array[Node3D] = []; var tip := Node3D.new()
var chassis := Node3D.new()
var saw_speed := 16.0
var jaws: Array[Node3D] = []
var _caps: Array[Node3D] = []; var _stub: Node3D
var _held: Dictionary[String, Array] = {}
var _spin: Array[Node3D] = []        ## things that turn: x = wheel, z = drill
var fingers: Array[Node3D] = []


func _ready() -> void:
	_load()
	add_child(chassis)
	part("body", chassis); var head := part("head", chassis, Vector3(0, .9, -11.0))
	jaws = [part("jaw_r", head, Vector3(1.5, -1.3, -3.2)), part("jaw_l", head, Vector3(-1.5, -1.3, -3.2))]
	for at: Vector3 in [Vector3(-5.3, 3.5, .9), Vector3(5.3, 3.5, .9), Vector3(-4.5, 3.1, 6.6), Vector3(4.5, 3.1, 6.6)]: part("turret", chassis, at).scale = Vector3.ONE * 1.35
	for i in 8: thighs.append(loose("thigh")); shins.append(loose("shin"))
	for s: float in [-1.0, 1.0]:
		uppers.append(loose("arm_upper")); fores.append(loose("arm_fore"))
		var h := Node3D.new(); h.top_level = true; add_child(h); hands.append(h)
		var cap := part("arm_cap", chassis, Vector3(s * 6.1, .6, -8.7)); cap.rotation.y = -s * .85; _caps.append(cap)
	for i in LINKS: links.append(loose("tail_link"))
	tip.top_level = true; add_child(tip)
	_stub = part("tail_stub", chassis, Vector3(0, .9, 11.0)); _stub.rotation.y = PI
	for slot: String in SLOTS: worn[slot] = 0
	_refresh()


static func _load() -> void:
	if not _meshes.is_empty(): return
	var root: Node = (load("res://models/scorpion.glb") as PackedScene).instantiate()
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = n.mesh
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i) as StandardMaterial3D
			if not _paints.has(m.resource_name):
				if m.resource_name == "outline":
					var o := StandardMaterial3D.new(); o.albedo_color = Color(.01, .01, .02); o.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; o.cull_mode = BaseMaterial3D.CULL_BACK
					_paints["outline"] = o
				else:
					var c := ShaderMaterial.new(); c.shader = load("res://shaders/toon.gdshader")
					c.set_shader_parameter("paint", m.albedo_color); c.set_shader_parameter("glow", 1.0 if m.emission_enabled else 0.0)
					_paints[m.resource_name] = c
			mesh.surface_set_material(i, _paints[m.resource_name])
		_meshes[String(n.name)] = mesh
	root.free()


func part(what: String, to: Node3D, at := Vector3.ZERO, size := 1.0) -> Node3D:
	var n := MeshInstance3D.new(); n.mesh = _meshes[what]; n.position = at; n.scale = Vector3.ONE * size; to.add_child(n); return n

func loose(what: String) -> Node3D:
	var n := part(what, self); n.top_level = true; return n


func equip(slot: String, option: int, slam := true) -> void:
	worn[slot] = option
	for n: Node3D in _held.get(slot, []): _spin.erase(n); n.queue_free()
	var got: Array[Node3D] = []
	match [slot, option]:
		["claw_right", 1]:
			got.append(part("claw_palm", hands[1])); fingers = [part("claw_r", hands[1], Vector3(1.9, 0, -5.0)), part("claw_l", hands[1], Vector3(-1.9, 0, -5.0))]; got.append_array(fingers)
		["claw_right", 2]: got.append(part("autocannon", hands[1]))
		["claw_left", 1]: got.append(part("saw_arm", hands[0])); got.append(part("saw_disc", hands[0], Vector3(0, 0, -7.8))); _spin.append(got[1])
		["claw_left", 2]: got.append(part("sniper", hands[0]))
		["tail", 1]: got.append(part("tail_laser", tip))
		["tail", 2]: got.append(part("tail_drill", tip)); got.append(part("drill_bit", tip, Vector3(0, 0, -4.4))); _spin.append(got[1])
		["roar", 1]: got.append(part("roar_speakers", chassis, Vector3(0, 4.5, -4.0), 1.3))
		["roar", 2]: got.append(part("roar_mind", chassis, Vector3(0, 4.5, -4.0), 1.3))
		["back", 1]: got.append(part("back_guns", chassis, Vector3(0, 4.6, 3.4), 1.25))
		["back", 2]: got.append(part("back_missiles", chassis, Vector3(0, 4.6, 3.4), 1.25))
		["armour", 1]: got.append(part("armour_plate", chassis, Vector3(0, .3, 0), 1.2))
		["armour", 2]: got.append(part("armour_energy", chassis, Vector3(0, .5, 0), 1.25))
		["body", 1]: got.append(part("furnace", chassis, Vector3(0, .6, 0), 1.25))
		["body", 2]: for t in thighs: got.append(part("leg_boost", t, Vector3(0, .3, 0), 1.45))
	if slot != "claw_right" or option != 1: if slot == "claw_right": fingers = []
	_held[slot] = got
	_refresh()
	if slam:
		for n in got:
			var fit := n.scale
			n.scale = fit * 2.2
			create_tween().tween_property(n, "scale", fit, .28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _refresh() -> void:
	for i in 2:
		var on: bool = worn["claw_left" if i == 0 else "claw_right"] > 0
		uppers[i].visible = on; fores[i].visible = on; hands[i].visible = on; _caps[i].visible = not on
	for l in links: l.visible = worn.tail > 0
	tip.visible = worn.tail > 0; _stub.visible = worn.tail == 0


func _process(delta: float) -> void:
	for n in _spin:
		if worn.claw_left == 1 and n.get_parent() == hands[0]: n.rotate_object_local(Vector3.RIGHT, delta * saw_speed)
		else: n.rotate_object_local(Vector3.BACK, delta * 9.0)


static func aim(n: Node3D, from: Vector3, to: Vector3, up: Vector3, size := 1.0) -> void:
	var d := (to - from).normalized()
	if absf(d.dot(up.normalized())) > .995: up = up + Vector3(.1, .05, .1)
	n.global_transform = Transform3D(Basis.looking_at(d, up) * Basis.from_scale(Vector3.ONE * size), from)
