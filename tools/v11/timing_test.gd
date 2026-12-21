extends SceneTree
func _initialize():call_deferred("check")
func check():
	root.get_node("Global").encounter=1
	var ui=root.get_node("DragonTW")
	ui.training=0
	ui.angle_index=2
	change_scene_to_file("res://scenes/dsr/p3/p3_lc_main.tscn")
	await scene_changed
	var w=current_scene.get_node("Practice3D")
	for seed_value in range(1,7):
		w.rng.seed=seed_value
		w.restart()
		assert(w.steps[9].has("knock") and not w.steps[7].has("knock"))
		for s in w.steps.slice(3,10):
			assert(is_equal_approx(s.duration,1.426))
		while w.running:
			var s=w.steps[w.idx]
			var pc=w.actors[w.me]
			pc.position=w.point(s.spots[w.me],0)
			pc.kb_resist=w.me in s.get("knock",[])
			await process_frame
		print("P2 ",seed_value," ",w.failures)
		assert(not w.meteor_overlap and w.steps[10].trail.size()==14)
	w.restart()
	w.idx=1
	w.time=0.01
	var step=w.steps[1]
	w.agents=step.spots.duplicate()
	var victim=step.ice_targets[0]
	w.agents[victim]=Vector2.ZERO
	w.advance(0.02,victim)
	assert("冰圈" in w.failures.back() and w.steps[3].ice[0]==Vector2.ZERO)
	print("PASS moving ice and 120 degree paths")
	ui.switch_phase(6)
	await scene_changed
	w=current_scene.get_node("Practice3D")
	w.running=false
	var p=w.steps
	assert(p[8].has("dives") and is_equal_approx(p[8].duration,12.0))
	for i in 4:
		assert(p[5].spots[i]==p[5].spots[[4,7,5,6][i]])
		assert(p[7].spots[[4,7,5,6][i]]==p[7].balls[i])
	for i in [9,11,13]:
		assert(is_equal_approx(p[i].duration+p[i+1].duration,5.1))
	w.red_team=[0,1,2,3]
	w.agents=p[4].spots.duplicate()
	w.agents[2]=Vector2.ZERO
	w.record_orb(p[4],p[4].yellow[0])
	assert("兩人" in w.orb_error(p[4],0))
	w.burst.clear()
	w.agents=p[7].spots.duplicate()
	w.red_team=[4,5,6,7]
	w.agents[5]=w.agents[4]
	w.record_orb(p[7],p[7].balls[0])
	assert("波及" in w.orb_error(p[7],4))
	w.agents=w.ring(250)
	var dive={"dives":[0,4]}
	w.resolve_dives(dive,4)
	assert(dive.dives.size()==2 and 0 not in dive.dives)
	assert("突刺" in w.resolve_dives(dive,4))
	w.tick_vuln(12.99)
	assert("突刺" in w.resolve_dives(dive,4))
	w.tick_vuln(13.0)
	assert(w.resolve_dives(dive,4)=="")
	w.agents[1]=w.agents[4]
	assert("波及" in w.resolve_dives(dive,1))
	assert("突刺" in w.resolve_dives(dive,1))
	w.restart()
	assert(w.dive_vuln.max()==0)
	w.agents=w.ring(250)
	for mask in 256:
		var red=range(8).filter(func(i):return mask & (1<<i))
		if red.size()!=4:continue
		w.red_team=red
		for a in 8:
			for b in range(a+1,8):
				var wave={"dives":[a,b]}
				w.dive_vuln.fill(0.0)
				w.resolve_dives(wave,0)
				assert(wave.dives.size()==2 and wave.dives[0]!=wave.dives[1])
				for target_id in wave.dives:assert(target_id in red)
	print("PASS red-only targeting across 1960 cases")
	print("PASS 13s vulnerability, splash and reset")
	print("PASS orb sharing, blue splash, red-only dive and repeat hits")
	quit()
