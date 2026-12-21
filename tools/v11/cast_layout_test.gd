extends SceneTree
func _initialize():call_deferred("check")
func check():
	root.get_node("Global").encounter=1
	var ui=root.get_node("DragonTW")
	change_scene_to_file("res://scenes/dsr/p3/p3_lc_main.tscn")
	await scene_changed
	for i in 5:
		if i:
			ui.switch_phase(i)
			await scene_changed
		await process_frame
		await process_frame
		var bars=get_nodes_in_group("cast_bar")+get_nodes_in_group("target_cast_bar")
		print("BARS ",i,bars)
		assert(bars.size()>0)
		for bar in bars:
			var panel=bar.get_node("MarginContainer")
			print(panel.get_global_rect(),root.get_visible_rect())
			assert(panel.scale==Vector2(2,2) and panel.get_global_rect().get_center().distance_to(root.get_visible_rect().get_center())<2)
	print("PASS all main casts")
	quit()
