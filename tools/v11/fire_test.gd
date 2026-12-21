extends SceneTree
func _initialize():call_deferred("check")
func check():
	root.get_node("Global").encounter=1
	root.get_node("DragonTW").training=1
	change_scene_to_file("res://scenes/dsr/p3/p3_lc_main.tscn")
	await scene_changed
	await process_frame
	var w=current_scene.get_node("Practice3D")
	for first in [4,7]:
		for second in [4,7]:
			for elapsed in [9.99,10.0]:
				w.restart()
				w.running=false
				w.idx=first
				w.time=2.0
				w.agents.fill(Vector2.ZERO)
				var center=w.steps[first].get("yellow",w.steps[first].get("balls"))[0]
				w.agents[1]=center
				w.agents[w.me]=center+Vector2(45,0)
				w.advance(0.01,w.me)
				assert(w.fire_vuln[w.me]==10 and w.fire_vuln[1]==10 and w.fire_vuln[2]==0)
				w.sync_eye_icons()
				assert(w.eye_icons.filter(func(e):return e[0]==w.me and e[1]==2 and e[2].visible and e[3].text=="10").size()==2)
				w.advance(0.1,w.me)
				assert(w.failures.is_empty() and is_equal_approx(w.fire_vuln[w.me],9.9))
				w.tick_vuln(elapsed-0.11)
				w.idx=second
				w.burst.clear()
				w.agents.fill(Vector2.ZERO)
				w.agents[w.me]=w.steps[second].get("yellow",w.steps[second].get("balls"))[1]
				w.advance(0.01,w.me)
				assert(w.failures.is_empty()==(elapsed==10.0))
				if elapsed<10:assert("火屬性易傷" in w.failures.back())
	w.restart()
	assert(w.fire_vuln.max()==0)
	print("PASS all orb combinations, splash, single application, icons, 9.99/10s and reset")
	quit()
