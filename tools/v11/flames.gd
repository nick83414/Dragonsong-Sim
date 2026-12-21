extends "res://scenes/dsr/p6/seq_wroth.gd"

const Routes = preload("res://tw/tuufless.gd")


func assign_debuffs() -> void:
	super()
	var roles := []
	for slot in wroth_keys:
		roles.append(party.find_key(party_wroth[slot]))
	var assignments := Routes.wroth_slots(roles)
	for slot in assignments:
		party_wroth[slot] = party[assignments[slot]]


func add_player_markers() -> void:
	for slot in Routes.WROTH_MARKERS:
		target_marker_controller.add_marker(Routes.WROTH_MARKERS[slot], party_wroth[slot])


func move_to_spread() -> void:
	move_party("sn_spread" if south_orb else "ss_spread", "wing" if hot_wing else "tail")
