extends SceneTree
func _initialize():call_deferred("check")
func check():
	root.get_node("Global").encounter = 1
	change_scene_to_file("res://scenes/dsr/p3/p3_lc_main.tscn")
	await scene_changed
	for index in [5,6,1,2,3,4,0]:
		var b=current_scene.find_child("DSRSequenceSelectButton",true,false)
		assert(b.item_count==7)
		assert(not b.get_item_text(b.get_item_index(index)).contains("3D"))
		b.select(b.get_item_index(index))
		b.item_selected.emit(b.get_item_index(index))
		await scene_changed
		await process_frame
		print("CHECK ",index," ",current_scene.name)
		assert(current_scene.find_child("DSRSequenceSelectButton",true,false).get_selected_id()==index)
		assert(current_scene.find_children("HealthBar","",true,false).size()==8)
		if index<5:
			assert(not current_scene.has_node("Practice3D"))
			continue
		var w=current_scene.get_node("Practice3D")
		assert(w.exercise==index-5 and w.actors.size()==8)
		assert(root.get_camera_3d()!=null)
		assert(w.running and w.idx==0)
		assert(w.find_children("*","ColorRect",true,false).is_empty())
		if index==5:
			for i in 8:
				assert(w.steps[0].spots[i]==w.at([0,4,6,2,6,2,0,4][i],210))
				assert(w.badges[i].text=="")
			assert(w.steps[1].marked.size()==2)
			for i in w.steps[1].marked:
				assert(abs(w.steps[1].spots[i].x)<0.01)
		var start=w.actors[1].position
		await create_timer(1).timeout
		assert(w.actors[1].position.distance_to(start)>0.2)
		if index==5:
			while w.idx==0:
				await process_frame
			assert(w.idx==1)
			for i in w.steps[1].marked:
				assert(w.badges[i].text.contains("隕石"))
		var ttl=100
		while w.running and ttl>0:
			await create_timer(1).timeout
			ttl-=1
		assert(not w.running and w.failures.size()>0)
		assert(not current_scene.find_child("LimitCutSeq").is_playing())
		print("PASS ",index," errors recorded ",w.failures.size())
	print("PASS 3D")
	quit()
