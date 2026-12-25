extends SceneTree
func _initialize():call_deferred("check")
func check():
	root.get_node("Global").encounter=1
	var ui=root.get_node("DragonTW")
	change_scene_to_file("res://scenes/dsr/p5/death/p5_death_main.tscn")
	await scene_changed
	await process_frame
	ui.select_strategy(4)
	await scene_changed
	await create_timer(29).timeout
	var n=current_scene.find_child("Death")
	var positions=n.rtd_pc_positions
	var north=positions.ps2_anchor.cross1
	print("actual ",positions.impact_3)
	for i in 4:
		assert(positions.impact_3["free%d"%(i+1)].is_equal_approx(north+north.normalized().rotated(PI/2)*3.0*(i-1.5)))
	var free=[]
	for i in 4:free.append(n.party_doom["free%d"%(i+1)])
	var count=0
	for strategy in 5:
		ui.strategy=strategy
		for axis in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]:
			positions.ps2_anchor.cross1=axis*2.5
			positions.ps2_anchor.cross2=-axis*2.5
			var east=axis.rotated(PI/2)
			for i in 4:positions.impact_3["free%d"%(i+1)]=axis*i
			n.move_to_impact_3()
			for i in 4:
				var expected=axis*2.5+east*3.0*(i-1.5) if strategy>=3 else axis*i
				assert(positions.impact_3["free%d"%(i+1)].is_equal_approx(expected))
			for a in 4:
				for b in 4:
					if a==b:continue
					n.no_dooms.clear()
					n.no_dooms.append_array([free[a],free[b]])
					for pc in free:
						if pc not in n.no_dooms:n.no_dooms.append(pc)
					for i in 4:
						var pc=n.party_doom["doom%d"%(i+1)]
						pc.global_position=Vector3(10 if i==a else (-10 if i==b else 0),0,i)
					n.assign_ps2()
					assert(n.party_ps2.cross1==free[mini(a,b) if strategy>=3 else a])
					assert(n.party_ps2.cross2==free[maxi(a,b) if strategy>=3 else b])
					for i in 4:
						var key=n.party_ps2.find_key(n.party_doom["doom%d"%(i+1)])
						assert(key.begins_with("circle")==(i in [a,b]))
						if i not in [a,b]:
							assert(n.party_ps2.find_key(free[i]) in ["triangle1","square1"])
							assert(key in ["triangle2","square2"])
					count+=1
	print("PASS lineup and shapes ",count)
	quit()
