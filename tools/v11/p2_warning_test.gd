extends SceneTree
func _initialize():call_deferred("check")
func check():
	root.get_node("Global").encounter=1
	var ui=root.get_node("DragonTW")
	ui.training=0
	change_scene_to_file("res://scenes/dsr/p3/p3_lc_main.tscn")
	await scene_changed
	await process_frame
	var room=ui.room
	var w=current_scene.get_node("Practice3D")
	room.solo_meteor=true
	w.restart()
	assert(not w.eye_icons.any(func(e):return e[2].visible))
	w._process(w.time)
	assert(w.idx==1 and w.eye_icons.filter(func(e):return e[2].visible and e[3].text=="23").size()==3)
	w.actors[w.me].position=w.point(w.steps[1].fire[0],0)
	w._process(0.1)
	assert(w.failures.size()==1 and "火圈" in w.failures.back())
	w._process(0.1)
	assert(w.failures.size()==1)
	for i in 8:
		w.actors[i].position=w.point(w.steps[1].spots[i],0)
	w._process(w.time)
	w._process(0.1)
	assert(w.failures.size()==1)
	w.actors[w.me].position=Vector3.ZERO
	w._process(0.1)
	w.actors[w.me].position=w.point(w.steps[2].ice[0],0)
	w._process(0.1)
	assert("踩進冰圈" in w.failures.back())
	for i in 8:
		w.actors[i].position=w.point(w.steps[2].spots[i],0)
	w.actors[w.me].position=Vector3.ZERO
	w._process(w.time)
	assert(w.running and "第一輪漏踩塔" in w.failures.back())
	for k in 7:
		w._process(w.time)
		assert(w.running and w.idx==4+k)
	assert(w.meteor_overlap and w.steps[10].trail.size()==14)
	assert(w.failures.any(func(msg):return "隕石距離過近" in msg))
	assert(is_equal_approx(w.meteor_timer[w.me],2.0))
	w._process(1.99)
	assert(w.eye_icons.any(func(e):return e[2].visible and e[3].text=="1"))
	w._process(0.01)
	assert(not w.eye_icons.any(func(e):return e[2].visible))
	w._process(w.time)
	assert(not w.running and "第二輪漏踩塔" in w.failures.back())
	w.restart()
	assert(w.failures.is_empty() and w.running)
	print("PASS 23s mark, field entry, both missed towers, seven impacts and restart")
	quit()
