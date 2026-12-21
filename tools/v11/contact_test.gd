extends SceneTree
func _initialize():call_deferred("check")
func check():
	root.get_node("Global").encounter=1
	root.get_node("DragonTW").training=1
	change_scene_to_file("res://scenes/dsr/p3/p3_lc_main.tscn")
	await scene_changed
	await process_frame
	var w=current_scene.get_node("Practice3D")
	w.red_team=[0,1,2,3]
	w.agents=w.ring(300)
	for red in [false,true]:
		var eye=w.arena.get_node("RedEye" if red else "BlueEye")
		assert(eye.position==w.eye_anchor(red))
		assert(eye.basis.z.normalized().dot(eye.position.direction_to(Vector3.UP*3))>0.99)
		var part=eye.find_children("*","MeshInstance3D",true,false)[0]
		assert((part.get_active_material(0) is ShaderMaterial)==(not red))
	print("PASS eye models")
	w.agents[1]=w.agents[0]
	w.agents[5]=w.agents[4]
	w.update_lines(0)
	assert(w.red_team==[0,1,2,3] and w.cooldown.max()==0)
	w.agents=w.ring(300)
	w.agents[4]=w.agents[0]
	w.update_lines(0)
	assert(4 in w.red_team and 0 not in w.red_team)
	assert(w.cooldown[0]==3 and w.cooldown[4]==3)
	w.agents[0]=w.agents[1]
	w.agents[4]=w.agents[5]
	w.agents[0]=w.agents[6]
	w.agents[4]=w.agents[2]
	w.update_lines(1)
	assert(w.cooldown[0]==2 and w.cooldown[4]==2 and w.cooldown[6]==0 and w.cooldown[2]==0)
	print("PASS same color without lockout or refresh")
	w.agents[0]=w.agents[1]
	w.agents[4]=w.agents[5]
	w.update_lines(1.99)
	assert(4 in w.red_team and 0 not in w.red_team)
	w.agents=w.ring(300)
	w.update_lines(0.02)
	w.agents[0]=w.agents[1]
	w.agents[4]=w.agents[5]
	w.update_lines(0)
	assert(0 in w.red_team and 4 not in w.red_team)
	print("PASS contact")
	w.restart()
	w.idx=2
	w.begin_step()
	assert(get_nodes_in_group("preview_orbs").size()==6)
	for k in [3,6]:
		w.idx=k
		w.begin_step()
		assert(w.orb_size(w.steps[k])==14)
		w.time*=0.4
		assert(w.orb_size(w.steps[k])==23 and w.orb_size(w.steps[k+1])==32)
	for k in [8,10,12,14]:
		w.idx=k
		w.begin_step()
		if k==8:
			assert(w.time==12.0 and not w.dive_bar)
			w._process(9.89)
			assert(not w.dive_bar)
			w._process(0.01)
		assert(w.dive_bar.visible and is_equal_approx(w.time,2.1) and is_zero_approx(w.dive_progress.ratio))
		assert(w.dive_bar.is_in_group("cast_bar"))
		var panel=w.dive_bar.get_node("MarginContainer")
		assert(panel.get_node("VBoxContainer/Label").text=="幻象衝")
		assert(panel.scale==Vector2(2,2) and panel.get_global_rect().get_center().distance_to(root.get_visible_rect().get_center())<2)
		w._process(0.5)
		assert(abs(w.dive_progress.ratio-0.5/2.1)<0.01)
	w.restart()
	assert(not w.dive_bar.visible)
	print("PASS orb preview, two growths and cast bars")
	for k in [3,6]:
		w.restart()
		w.idx=k
		var s=w.steps[k]
		w.begin_step()
		w.actors[w.me].position=w.point(s.get("yellow",s.get("balls"))[0],0)
		w._process(0.1)
		assert(w.failures.size()==1 and "過早碰到" in w.failures[0])
		assert(w.burst.is_empty() and w.spheres.size()==(2 if k==3 else 4) and w.fire_vuln.max()==0)
		w._process(0.1)
		assert(w.failures.size()==1)
	for key in ["small_yellow","small_blue"]:
		w.restart()
		w.idx=2
		w.begin_step()
		w.actors[w.me].position=w.point(w.steps[2][key][0],0)
		w._process(0.05)
		w._process(0.05)
		var color="黃球" if key=="small_yellow" else "藍球"
		assert(w.failures.size()==1 and w.failures[0].begins_with("【%s】過早碰到%s"%[w.JOB[w.me],color]))
		assert(w.burst.is_empty() and w.fire_vuln.max()==0)
	print("PASS early collision")
	w.restart()
	for i in 4:
		var impact=w.steps[4].spots[i]
		assert(w.steps[5].spots[i]==impact and w.steps[5].spots[[4,7,5,6][i]]==impact)
	print("PASS blue to red at yellow impact")
	for trial in 100:
		w.restart()
		for role in 8:
			var correct=(role in w.steps[2].red)==(role<4)
			var dest=w.steps[2].spots[role]
			assert(dest==(w.steps[3].spots[role] if correct else Vector2.ZERO))
			if correct and role<4:
				assert(dest.distance_to(w.steps[4].spots[role])>32)
	print("PASS opening tether routes")
	var last=-1
	while w.running:
		var s=w.steps[w.idx]
		if w.idx==2:
			for role in 8:
				assert(s.spots[role].is_zero_approx()==((role in s.red)!=(role in w.steps[w.idx+1].red)))
		var pc=w.actors[w.me]
		var dest = w.steps[w.idx+1] if w.me in w.departed else s
		pc.position=w.point(dest.spots[w.me],0)
		if w.idx==5 and w.time<0.3:
			assert(w.departed.size()==8)
			assert(w.goal.position.is_equal_approx(w.point(dest.spots[w.me],0.45)))
		if w.idx!=last:
			last=w.idx
			print(last, " ", w.red_team, " ",w.failures)
		if s.has("hold") and w.time<2:
			assert(w.burst.is_empty())
			for orb in s.get("yellow",s.get("balls",[])):
				for actor in w.actors:
					assert(Vector2(actor.position.x,actor.position.z).distance_to(orb*0.1)>3.2)
		await process_frame
	print("FINISH ",w.failures)
	assert(w.failures.is_empty())
	print("PASS waits")
	quit()
