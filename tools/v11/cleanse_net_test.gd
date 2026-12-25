extends SceneTree
func _initialize():call_deferred("check")
func check():
	var host=OS.get_cmdline_user_args()[0]=="server"
	root.get_node("Global").encounter=1
	var ui=root.get_node("DragonTW")
	ui.strategy=4
	ui.p5_choice["死刻"]=1
	change_scene_to_file("res://scenes/dsr/p5/death/p5_death_main.tscn")
	await scene_changed
	await process_frame
	var room=ui.room
	room.flip()
	room.port.text="24833"
	room.address.text="127.0.0.1"
	room.job.select(0 if host else 3)
	room.connect_room(host)
	while not room.started or room.members.size()!=2 or room.phase!=2:
		await process_frame
	var n=current_scene.find_child("Death")
	print("SYNC ",room.assignments(current_scene)," ",n.get_script().resource_path)
	assert(n.doom_anchor and n.has_method("anchor_slots"))
	var pc=room.players[room.local_job]
	await create_timer(17).timeout
	var pos=n.rtd_pc_positions.impact_1[n.party_doom.find_key(pc)]
	pc.global_position=Vector3(pos.x,0,pos.y)
	await create_timer(6).timeout
	pc.global_position=Vector3(8,0,4)
	await create_timer(14.5).timeout
	var left=n.party_doom.find_key(n.party_ps2.cross1)
	var right=n.party_doom.find_key(n.party_ps2.cross2)
	print("CROSSES ",left," ",right)
	assert(left<right)
	var slots=n.anchor_slots()
	for i in 4:
		var human=slots[i].get_role() in ["t1","h2"]
		print(i," ",slots[i].get_role()," ",is_instance_valid(n.cleanse_puddles[i]))
		assert(n.manual_actor(slots[i])==human)
		assert(is_instance_valid(n.cleanse_puddles[i])==human)
	print("PASS network")
	await create_timer(2).timeout
	quit()
