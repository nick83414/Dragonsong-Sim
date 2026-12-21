extends SceneTree
func _initialize():call_deferred("check")
func check():
	root.get_node("Global").encounter=1
	root.get_node("DragonTW").training=0
	change_scene_to_file("res://scenes/dsr/p3/p3_lc_main.tscn")
	await scene_changed
	var w=current_scene.get_node("Practice3D")
	for choice in [0,1,2,3]:
		w.angle_menu.select(choice)
		w.rng.seed=456+choice
		w.restart()
		var bots=w.steps[3].marked.duplicate()
		bots.erase(w.me)
		var angle=w.steps[3].angle
		for role in w.steps[3].marked:
			var tower=w.steps[2].towers[role]
			var start=w.steps[2].spots[role]
			assert(start.distance_to(tower)<w.SOAK_RADIUS)
			var other=w.steps[3].marked.filter(func(id):return id!=role)[0]
			var long_side=angle==120 and tower.angle_to(w.steps[2].towers[other])<0
			var expected=0.0 if angle==180 else (5.5 if long_side else -5.5)
			assert(abs(rad_to_deg(tower.angle_to(start))-expected)<0.001)
		var stops=0
		var low=400.0
		var high=0.0
		while w.running and w.idx<10:
			var s=w.steps[w.idx]
			w.actors[w.me].position=w.point(s.spots[w.me],0)
			w.actors[w.me].kb_resist=w.me in s.get("knock",[])
			if s.has("drop") and s.number>1:
				for role in bots:
					var bot=w.actors[role]
					assert(w.runner_speeds.has(bot))
					var v=Vector2(bot.position.x,bot.position.z)/w.SCALE
					low=minf(low,v.length())
					high=maxf(high,v.length())
					assert(w.field_error(s,v,role)=="",str(angle,v))
					if bot.at_target and w.time>0.08:
						stops+=1
			await process_frame
		print("AI ",angle," stops ",stops," radial range ",low," - ",high," wipe ",w.meteor_overlap)
		assert(w.idx==10 and not w.meteor_overlap and w.runner_speeds.is_empty())
		assert(stops>0 if angle==120 else stops==0)
		if angle==150:
			assert(high-low>15 and high<w.ARENA_RADIUS)
	print("PASS meteor AI")
	quit()
