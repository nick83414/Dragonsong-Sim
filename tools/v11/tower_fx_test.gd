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
	w.set_process(false)
	w.idx=2
	w.begin_step()
	assert(not w.effects.has_node("TowerChime"))
	for i in 8:
		w.actors[i].position=w.point(w.steps[2].spots[i],0)
	w._process(w.time)
	assert(w.idx==3 and is_equal_approx(w.time,1.426))
	assert(w.effects.get_node("TowerChime").stream.get_length()>0.4)
	var towers=get_nodes_in_group("RisingTower")
	assert(towers.size()==8 and towers[0].scale.y<0.1)
	assert(get_nodes_in_group("TowerPulse").size()==16)
	await create_timer(0.36).timeout
	assert(is_equal_approx(towers[0].scale.y,1.0))
	assert(get_nodes_in_group("TowerPulse").size()==8)
	await create_timer(0.22).timeout
	assert(get_nodes_in_group("TowerPulse").is_empty())
	w._process(w.time)
	assert(w.idx==4 and not w.effects.has_node("TowerChime"))
	assert(get_nodes_in_group("RisingTower").is_empty())
	print("PASS one tower transition and timing")
	quit()
