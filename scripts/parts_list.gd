class_name PartsList
## Names and words for the 14 parts. The one place to change them.
const COST: Array[int] = [40, 80, 130, 190, 260, 340, 430]   ## scrap (rooms smashed) for each next part
const SLOTS := {
	claw_right = ["RIGHT CLAW", "Left mouse"], claw_left = ["LEFT CLAW", "Right mouse"], tail = ["TAIL", "Q"], roar = ["ROAR", "E"],
	back = ["BACK", "Fires by itself"], armour = ["ARMOUR", "Always on"], body = ["BODY", "Always on"]}
const PARTS := {
	claw_right = [["Big Swipe", "One huge low sweep. Clears a street corner."], ["Autocannon", "Badoom, badoom, badoom. Short range, steady."]],
	claw_left = [["Buzzsaw", "Always spinning. Hold for overdrive: nastier, louder."], ["Sniper Cannon", "Slow charge, one enormous hit, very far."]],
	tail = [["Tail Laser", "A long beam. Steer it by looking."], ["Quake Drill", "Plant yourself, shake everything around you to bits."]],
	roar = [["Rock Speakers", "Stuns soldiers. Little people run for it."], ["Mind Control", "For a moment the army shoots itself."]],
	back = [["Flak Guns", "Swats jets, helicopters and missiles."], ["Missile Barrage", "Rockets rain down all around you."]],
	armour = [["Thick Plate", "Against bullets and shells. Some missiles bounce."], ["Mirror Ribs", "Against energy. Some lasers bend away."]],
	body = [["Rubble Furnace", "Eats rubble to heal you."], ["Hot Legs", "Overcharged. You move faster."]]}

static func picture(slot: String, option: int) -> String:
	return "res://ui/parts/%s_%d.png" % [slot, option]
