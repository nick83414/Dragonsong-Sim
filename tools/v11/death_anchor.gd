extends "res://scenes/dsr/p5/death/seq_death.gd"

func manual_actor(pc):
	if pc.is_player():
		return true
	var room = get_node("/root/DragonTW/Room")
	if room.active():
		for member in room.members.values():
			if room.players.get(member[0]) == pc:
				return true
	return false

# impact_2 appends the puddles in free1..free4 order. Match their lanes
# to the original anchor knockback positions, including the flex swap.
func anchor_slots():
	var middle = [party_ps2.triangle2,party_ps2.square2]
	if middle[0] != party_doom.doom2:
		middle.reverse()
	return [party_ps2.circle1,middle[0],middle[1],party_ps2.circle2]

func move_to_cleanse() -> void:
	if not doom_anchor:
		super()
		return
	var slots = anchor_slots()
	for i in mini(slots.size(),cleanse_puddles.size()):
		var pc = slots[i]
		if manual_actor(pc) or not is_instance_valid(cleanse_puddles[i]):
			continue
		var puddle = cleanse_puddles[i]
		if not puddle.is_queued_for_deletion():
			pc.move_to(v2(puddle.global_position))

func on_cleanse_puddle_entered(body: CharacterBody3D, puddle: CircleAoe) -> void:
	if doom_anchor and not manual_actor(body):
		var slot = anchor_slots().find(body)
		if slot < 0 or slot >= cleanse_puddles.size() or cleanse_puddles[slot] != puddle:
			return
	super(body,puddle)

func tuufless_death() -> bool:
	return get_node("/root/DragonTW").strategy in [3,4]

func move_to_impact_3() -> void:
	if tuufless_death():
		# Both axes follow Guerrique, including when he spawns south or west.
		var north = rtd_pc_positions.ps2_anchor.cross1
		var east = north.normalized().rotated(PI/2.0)*3.0
		for i in 4:
			rtd_pc_positions.impact_3["free%d"%(i+1)] = north + east*(i-1.5)
	super()

func assign_ps2() -> void:
	super()
	if not tuufless_death():return
	# Both actors already have X. Only order their knockback destinations.
	var first = party_ps2.cross1
	var second = party_ps2.cross2
	if party_doom.find_key(first) > party_doom.find_key(second):
		party_ps2.cross1 = second
		party_ps2.cross2 = first
