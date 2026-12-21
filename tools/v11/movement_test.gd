extends SceneTree
func _initialize():call_deferred("check")
func check():
	root.get_node("Global").encounter=1
	var ui=root.get_node("DragonTW")
	change_scene_to_file("res://scenes/dsr/p3/p3_lc_main.tscn")
	await scene_changed
	await process_frame
	var menu=ui.find_child("MovementMode",true,false)
	assert(menu.selected==0)
	menu.item_selected.emit(1)
	var cfg=ConfigFile.new()
	assert(cfg.load(ui.SAVE)==OK and cfg.get_value("ui","turn_on_move"))
	ui.find_child("Phase2",true,false).pressed.emit()
	await scene_changed
	await process_frame
	var pc=current_scene.get_node("Characters/Player")
	var c=pc.find_child("PlayerMovementController",true,false)
	c.twist_pivot.rotation.y=0.7
	for pair in [["left",90],["backward",180],["forward",0],["right",-90],["right", -45]]:
		Input.action_press("move_"+pair[0])
		if pair[1]==-45:Input.action_press("move_forward")
		for frame in 4:await physics_frame
		var angle=pc.get_model_rotation().y
		print(pair," ",angle," ",c.twist_pivot.rotation.y)
		assert(abs(angle_difference(0.7+deg_to_rad(pair[1]),angle))<0.01)
		Input.action_release("move_"+pair[0])
		Input.action_release("move_forward")
		for frame in 4:await physics_frame
		assert(abs(angle_difference(angle,pc.get_model_rotation().y))<0.01)
	print("PASS movement")
	quit()
