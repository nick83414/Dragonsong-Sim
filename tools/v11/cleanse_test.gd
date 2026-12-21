extends SceneTree
func _initialize():call_deferred("check")
func check():
	root.get_node("Global").encounter=1
	var ui=root.get_node("DragonTW")
	ui.strategy=4
	for mode in [1,2]:
		ui.p5_choice["死刻"]=mode
		change_scene_to_file("res://scenes/dsr/p5/death/p5_death_main.tscn")
		await scene_changed
		await process_frame
		var n=current_scene.find_child("Death")
		print(n.get_script().resource_path)
		assert(n.has_method("anchor_slots") and n.doom_anchor)
		await create_timer(17.5).timeout
		var pc=current_scene.get_node("Characters/Player")
		if mode==2:
			var k=n.party_doom.find_key(pc)
			var pos=n.rtd_pc_positions.impact_1[k]
			pc.global_position=Vector3(pos.x,0,pos.y)
		await create_timer(5).timeout
		print("drops ",n.cleanse_puddles.size())
		pc.global_position=Vector3(8,0,4)
		await create_timer(15).timeout
		var slots=n.anchor_slots()
		for i in 4:
			var left=is_instance_valid(n.cleanse_puddles[i])
			print(mode," ",i," ",slots[i].name," ",left," ",slots[i].global_position)
			assert(left==slots[i].is_player())
			var auras=slots[i].party_list.find_children("*","",true,false)
			assert(auras.any(func(a):return a.get("debuff_name")=="doom" and a.get("owner_key")==slots[i].get_role())==left)
		print("PASS ",mode)
	quit()
