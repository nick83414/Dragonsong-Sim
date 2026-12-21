extends SceneTree
func _initialize():call_deferred("check")
func check():
	root.get_node("Global").encounter=1
	var ui=root.get_node("DragonTW")
	for m in 2:
		ui.training=m
		change_scene_to_file("res://scenes/dsr/p3/p3_lc_main.tscn")
		await scene_changed
		await process_frame
		var w=current_scene.get_node("Practice3D")
		var pc=w.actors[w.me]
		for s in w.steps:
			for i in 8:
				w.actors[i].position=w.point(s.spots[i],0)
			pc.position=w.point(s.spots[w.me],0)
			pc.kb_resist=w.me in s.get("knock",[])
			w._process(w.time+0.01)
		print("ROUTE ",m," ",w.failures)
		assert(w.failures.is_empty())
	print("PASS ideal positions")
	quit()
