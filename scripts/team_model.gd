class_name TeamModel
extends Node3D
## The team robot's looks and pose. Five machines (chest, two arms, two legs) that can stand apart and lock together.
## Set the numbers below from outside; everything is placed from them every frame. Front = -Z, feet at y 0.

const HIP := 29.6; const THIGH := 11.6; const SHIN := 15.0; const UPPER := 8.6; const FORE := 9.4
var feet: Array[Vector3] = [Vector3(5.2, 0, 1.5), Vector3(-5.2, 0, -1.5)]     ## right, left; own space
var hands: Array[Vector3] = [Vector3(13, 29, -7), Vector3(-13, 31, -9)]
var hand_way: Array[Vector3] = [Vector3(0.25, 0.75, -1), Vector3(0, -0.15, -1)]   ## where each fist points
var crouch := 0.0; var lean := Vector3.ZERO; var twist := 0.0; var nod := 0.0
var apart: Array[float] = [0, 0, 0, 0, 0]          ## 0 = locked. chest, right arm, left arm, right leg, left leg
var from: Array[Vector3] = [Vector3(0, 230, 60), Vector3(240, 90, 40), Vector3(-240, 110, 20), Vector3(150, 160, 160), Vector3(-150, 130, 190)]
var sword_out := 1.0
var p: Dictionary[String, MeshInstance3D] = {}


func _ready() -> void:
	var m := ToyParts.meshes("res://models/team_robot.glb")
	for n: String in m:
		var g := MeshInstance3D.new(); g.mesh = m[n]; g.name = n; add_child(g); p[n] = g
	p.rifle.visible = false


func _between(a: Vector3, b: Vector3, l1: float, l2: float, bend: Vector3) -> Vector3:
	var d := b - a; var far := clampf(d.length(), 0.1, l1 + l2 - 0.05); var n := d.normalized(); var x := (l1 * l1 - l2 * l2 + far * far) / (2.0 * far)
	return a + n * x + (bend - n * bend.dot(n)).normalized() * sqrt(maxf(l1 * l1 - x * x, 0.0))

func _aim(n: String, a: Vector3, b: Vector3, up: Vector3, off: Vector3) -> void:
	var d := (b - a).normalized()
	if absf(d.dot(up.normalized())) > 0.995: up += Vector3(0.05, 0.1, 0.1)
	p[n].transform = Transform3D(Basis.looking_at(d, up), a + off)


func pose() -> void:
	var o: Array[Vector3] = []
	for i in 5: var k := apart[i]; o.append(from[i] * k * k)
	var hips := Vector3(0, HIP - crouch, 0) + lean * Vector3(8, 0, 8) * Vector3(1, 0, -1)
	var hb := Basis.from_euler(Vector3(lean.z * -0.3, twist * 0.4, -lean.x * 0.3)); var tb := Basis.from_euler(Vector3(-lean.z, twist, -lean.x))
	p.pelvis.transform = Transform3D(hb, hips + o[0]); var waist := hips + hb * Vector3(0, 2.6, 0)
	p.torso.transform = Transform3D(tb, waist + o[0]); p.back.transform = p.torso.transform
	p.head.transform = Transform3D(tb * Basis.from_euler(Vector3(nod, -twist * 0.8, 0)), waist + tb * Vector3(0, 12.6, 0) + o[0] * 1.4)
	for i in 2:
		var s := 1.0 if i == 0 else -1.0; var q := "r" if i == 0 else "l"
		var hip := hips + hb * Vector3(s * 4.0, 0, 0); var ankle := feet[i] + Vector3(0, 2.6, 0)
		var knee := _between(hip, ankle, THIGH, SHIN, Vector3(s * 0.25, 0, -1)); var off := o[3 + i]
		_aim("thigh_" + q, hip, knee, Vector3(s * 0.15, 0, -1), off); _aim("shin_" + q, knee, ankle, Vector3(s * 0.15, 0, -1), off)
		p["foot_" + q].transform = Transform3D(Basis(Vector3.UP, -s * 0.18), ankle + off)
		var sh := waist + tb * Vector3(s * 8.4, 9.0, 0); off = o[1 + i]
		var hand := hands[i]; if sh.distance_to(hand) > UPPER + FORE - 0.3: hand = sh + (hand - sh).normalized() * (UPPER + FORE - 0.3)
		var elbow := _between(sh, hand, UPPER, FORE, tb * Vector3(s * 0.7, -0.6, 0.8))
		var lift := clampf((hand.y - sh.y) / 14.0, 0.0, 1.0)
		p["shoulder_" + q].transform = Transform3D(tb * Basis(Vector3.BACK, s * (0.08 + lift * 0.5)), sh + off)
		_aim("arm_" + q, sh, elbow, tb * Vector3(0, 0.2, -1), off); _aim("fore_" + q, elbow, hand, tb * Vector3(s, 0.4, 0), off)
		var way := hand_way[i].normalized(); _aim("hand_" + q, hand, hand + (hand - elbow), tb * Vector3(s, 0.4, 0), off)
		if i == 0:
			_aim("sword", hand + (hand - elbow).normalized() * 1.8, hand + (hand - elbow).normalized() * 1.8 + way, Vector3.UP, off); p.sword_beam.transform = p.sword.transform.scaled_local(Vector3(1, 1, maxf(sword_out, 0.01))); p.sword_beam.visible = sword_out > 0.03
		else:
			var mid := elbow.lerp(hand, 0.55); _aim("shield", mid + tb * Vector3(-2.7, 0, -1.2), mid + tb * Vector3(-2.7, 0, -1.2) + Vector3(0, -1, -0.12), tb * Vector3(-0.75, 0, -1), off)
