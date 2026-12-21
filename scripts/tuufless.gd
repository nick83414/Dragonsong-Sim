extends RefCounted

# Elemental DSR, D1/D2 = m1/m2, D3/D4 = r1/r2.
# https://tuufless.github.io/FFXIV-Elemental-Raid-Macros/elemental/dsr/06_double_dragons/
const PRIORITY = ["t1", "t2", "h1", "h2", "m1", "m2", "r1", "r2"]
const PAIRS = {"left": ["h1", "m1"], "right": ["h2", "m2"], "melee": ["r2", "r1"]}


static func first_breath(ice: Array) -> Dictionary:
	var slots := {}
	var swap: Array[String] = []
	for slot in PAIRS:
		var pair: Array = PAIRS[slot]
		for role in pair:
			slots[role] = slot
		if ice.has(pair[0]) == ice.has(pair[1]):
			swap.append(pair[1])
	# With three links of each color, either zero or two pairs need a swap.
	if swap.size() == 2:
		var original: String = slots[swap[0]]
		slots[swap[0]] = slots[swap[1]]
		slots[swap[1]] = original
	return slots


static func second_breath(ice: Array) -> Dictionary:
	var slots := {"r1": "south"}
	var counts := {"ice": 0, "fire": 0}
	# Assign melee first so a healer or caster takes the third link at north.
	for role in ["m1", "m2", "h1", "h2", "r2"]:
		var color := "ice" if ice.has(role) else "fire"
		counts[color] += 1
		slots[role] = "north" if counts[color] == 3 else color + str(counts[color])
	return slots


# Guide p. 47. Each group is numbered from the edge toward the center.
static func wroth_slots(roles: Array) -> Dictionary:
	var slots := {}
	var start := 0
	for group in ["st", "fr", "sp"]:
		var count := 4 if group == "sp" else 2
		var members := roles.slice(start, start + count)
		members.sort_custom(func(a, b): return PRIORITY.find(a) < PRIORITY.find(b))
		for i in count:
			slots[group + str(count - i)] = members[i]
		start += count
	return slots

# Static rows count the two pairs from the east edge. Number them west to east.
const WROTH_MARKERS := {
	"sp1":"tar_1", "sp2":"tar_2", "sp3":"tar_3", "sp4":"tar_4",
	"st2":"link_1", "fr2":"stop_1", "st1":"link_2", "fr1":"stop_2"
}
