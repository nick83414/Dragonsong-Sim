extends SceneTree
func _initialize():call_deferred("check")
func check():
	root.get_node("Global").encounter=1
	var ui=root.get_node("DragonTW")
	for index in 7:
		ui.training=index-5 if index>=5 else -1
		change_scene_to_file("res://scenes/dsr/"+ui.BASE_SCENES[index if index<5 else 0]+".tscn")
		await scene_changed
		await process_frame
		await process_frame
		var menus=[ui.strategy_button]
		for key in ["P5Practice","P5Post","Dice"]:
			var b=current_scene.find_child(key,true,false)
			if b:menus.append(b)
		if index==5:
			var w=current_scene.get_node("Practice3D")
			menus.append_array([w.angle_menu,w.target_menu])
			if w.pair_menus.is_empty():w.add_pair_menus(ui.room)
			menus.append_array(w.pair_menus)
		for menu in menus:
			print(index," ",menu.name," ",menu.get_global_rect())
			assert(menu.size==Vector2(191,32))
			assert(abs(menu.get_global_rect().position.x-current_scene.find_child("DSRSequenceSelectButton",true,false).get_global_rect().position.x)<1)
			menu.fit_to_longest_item=true
			assert(menu.get_combined_minimum_size().x<=191)
	print("PASS")
	quit()
