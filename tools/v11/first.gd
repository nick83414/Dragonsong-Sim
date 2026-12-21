extends "res://scenes/dsr/p6/seq_wyrm1.gd"

const Routes = preload("res://tw/tuufless.gd")


func move_wyrm_pre() -> void:
	for tank in ["t1", "t2"]:
		party[tank].move_to(pc_positions.wyrm1.tanks)
	for slot in Routes.PAIRS:
		for role in Routes.PAIRS[slot]:
			party[role].move_to(pc_positions.wyrm1[slot])


func move_to_wyrm_pos() -> void:
	if orb_config != 2:
		for tank in ["t1", "t2"]:
			party[tank].move_to(pc_positions.wyrm1[tank])
	var ice := []
	for key in party_tether:
		if key.begins_with("ice"):
			ice.append(party.find_key(party_tether[key]))
	var slots := Routes.first_breath(ice)
	for role in slots:
		party[role].move_to(pc_positions.wyrm1[slots[role]])
