extends SceneTree
func _initialize():call_deferred("check")
func check():
	root.get_node("Global").encounter=1
	root.get_node("DragonTW").training=0
	change_scene_to_file("res://scenes/dsr/p3/p3_lc_main.tscn")
	await scene_changed
	var w=current_scene.get_node("Practice3D")
	for k in [2,10]:
		for scenario in 4:
			w.restart()
			w.idx=k
			w.begin_step()
			var s=w.steps[k]
			for i in 8:
				w.actors[i].position=w.point(s.spots[i],0)
			match scenario:
				0:
					w.actors[4].position=w.point(s.spots[7],0)
					w.actors[7].position=w.point(s.spots[4],0)
				1:
					w.actors[4].position=w.point(s.spots[7],0)
				2:
					w.actors[2].position=Vector3.ZERO
					w.actors[6].position=Vector3.ZERO
				3:
					w.actors[0].position=Vector3.ZERO
					w._process(0.1)
					assert(w.running)
					w.actors[0].position=w.point(s.spots[0],0)
			w._process(w.time+0.1)
			if scenario in [1,2]:
				assert(w.warning_kind and w.running==(k==2))
				assert(w.failures.back().begins_with("【D1】" if scenario==1 else "【H1、D3】"))
				print(w.failures.back())
			else:
				assert(not w.warning_kind and w.failures.is_empty())
	print("PASS tower warnings, swaps and recovery")
	quit()
