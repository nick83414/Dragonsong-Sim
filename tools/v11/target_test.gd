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
	assert(w.target_menu.selected==0 and w.target_menu.position.y>w.angle_menu.position.y)
	room.flip()
	await process_frame
	var click=InputEventMouseButton.new()
	click.pressed=true
	click.button_index=MOUSE_BUTTON_LEFT
	click.position=room.panel.get_global_rect().get_center()
	room._input(click)
	assert(room.panel.visible)
	click.position=Vector2(8,500)
	room._input(click)
	assert(not room.panel.visible)
	print("PASS outside click")
	for mode in [2,3,4]:
		w.target_menu.item_selected.emit(mode)
		await scene_changed
		await process_frame
		w=current_scene.get_node("Practice3D")
		assert(w.target_menu.selected==mode)
		if mode<4:
			for trial in 40:
				w.restart()
				var ids=w.steps[1].marked
				assert(ids.size()==2 and ids[0]!=ids[1])
				for id in ids:
					assert((id<4)==(mode==2))
	for n in 2:
		assert(w.pair_menus[n].is_item_disabled(room.solo_pair[1-n]))
		w.pair_menus[n].item_selected.emit(4 if n==0 else 7)
		await scene_changed
		await process_frame
		w=current_scene.get_node("Practice3D")
		assert(w.pair_menus.size()==2 and w.pair_menus[1].is_item_disabled(0))
		for id in room.solo_pair:
			assert(id in w.steps[1].marked)
	assert(room.solo_pair==[4,7])
	print("PASS TH DPS custom")
	w.target_menu.item_selected.emit(1)
	await scene_changed
	await process_frame
	w=current_scene.get_node("Practice3D")
	assert(w.target_menu.selected==1 and w.me in w.steps[1].marked)
	w.running=false
	for i in 8:
		var partners={}
		for k in 40:
			w.steps.clear()
			w.meteors(1<<i)
			var ids=w.steps[1].marked
			assert(ids.size()==2 and i in ids)
			for j in ids:
				if j!=i:
					assert((j<4)==(i<4))
					partners[j]=true
		assert(partners.size()==3)
	assert(not room.valid_meteors(17) and not room.valid_meteors(7))
	print("PASS all forced roles")
	for success in [false,true]:
		w.failures.clear()
		w.steps.clear()
		w.meteors()
		w.idx=9
		w.time=0.1
		var s=w.steps[9]
		s.locked={}
		for id in s.marked: s.locked[id]=w.steps[8].spots[id]
		var role=0
		while role in s.knock:
			role+=1
		w.agents=s.spots.duplicate()
		w.agents[role]=w.agents[role].rotated(0.5)
		w.advance(0.2,role)
		assert(w.failures.is_empty() and w.agents[role].distance_to(w.steps[10].spots[role])>w.SOAK_RADIUS)
		for i in 8:
			if i!=role or success:
				w.agents[i]=w.steps[10].spots[i]
		w.advance(3.1,role)
		assert((w.warning_kind==0)==success)
	print("PASS late recovery and missed tower")
	quit()
