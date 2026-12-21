extends SceneTree

const Strategy = preload("res://scripts/tuufless.gd")
const Names = preload("res://scripts/mechanics_zh_tw.gd")
const ROLES = ["h1", "h2", "m1", "m2", "r1", "r2"]


func _initialize() -> void:
	quit(1)
	var cases := 0
	for mask in range(64):
		var ice := []
		for i in ROLES.size():
			if mask & (1 << i):
				ice.append(ROLES[i])
		if ice.size() != 3:
			continue
		var first := Strategy.first_breath(ice)
		assert(first.h1 == "left" and first.h2 == "right" and first.r2 == "melee")
		for slot in Strategy.PAIRS:
			assert(first.values().count(slot) == 2)
			assert(ice.filter(func(role): return first[role] == slot).size() == 1)
		var second := Strategy.second_breath(ice)
		assert(second.r1 == "south")
		assert(second.find_key("north") in ["h1", "h2", "r2"])
		for slot in ["ice1", "ice2", "fire1", "fire2"]:
			assert(second.values().count(slot) == 1)
			assert(ice.has(second.find_key(slot)) == slot.begins_with("ice"))
		cases += 1
	assert(cases == 20)
	var slots := Strategy.wroth_slots(["r2", "t2", "m2", "h2", "m1", "r1", "h1", "t1"])
	assert(slots.st2 == "t2" and slots.fr2 == "h2")
	assert([slots.sp4, slots.sp3, slots.sp2, slots.sp1] == ["t1", "h1", "m1", "r1"])
	var marks := Strategy.WROTH_MARKERS
	assert([marks.sp1, marks.sp2, marks.sp3, marks.sp4] == ["tar_1","tar_2","tar_3","tar_4"])
	assert([marks.st2, marks.fr2, marks.st1, marks.fr1] == ["link_1","stop_1","link_2","stop_2"])
	assert(Names.display("Wroth Flames") == "邪念之炎")
	assert(Names.display("Spreading Flames") == "復仇之炎")
	assert(Names.display("Hot Tail") == "燃燒之尾")
	assert(Names.display("unknown") == "unknown")
	print("PASS: 20 tether combinations and TW Wroth priority, directions, display names")
	quit(0)
