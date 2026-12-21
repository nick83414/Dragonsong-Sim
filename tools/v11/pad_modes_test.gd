extends SceneTree
func _initialize():call_deferred("check")
func check():
	root.get_node("Global").encounter=1
	var ui=root.get_node("DragonTW")
	for enabled in [false,true]:
		ui.pad.enabled=enabled
		ui.training=0
		change_scene_to_file("res://scenes/dsr/p3/p3_lc_main.tscn")
		await scene_changed
		await process_frame
		var pc=current_scene.get_node("Characters/Player")
		var c=pc.find_child("PlayerMovementController",true,false)
		var angle=c.twist_pivot.rotation.y
		var start=pc.position
		for axis in [JOY_AXIS_LEFT_X,JOY_AXIS_RIGHT_X]:
			var e=InputEventJoypadMotion.new()
			e.axis=axis
			e.axis_value=0.85
			Input.parse_input_event(e)
		for frame in 20:await physics_frame
		print(enabled," ",Input.get_action_strength("move_right")," ",pc.position.distance_to(start)," ",angle," -> ",c.twist_pivot.rotation.y)
		assert((Input.get_action_strength("move_right")>0)==enabled)
		assert((angle!=c.twist_pivot.rotation.y)==enabled)
		assert(current_scene.find_child("ActionBar",true,false).visible!=enabled)
		if not enabled:
			var key=InputEventKey.new()
			key.keycode=KEY_5
			key.pressed=true
			Input.parse_input_event(key)
			await process_frame
			await process_frame
			assert(ui.pad.next_skill==5 and ui.pad.actions[4].get_node("ComboFrame").visible)
	print("PASS sticks")
	quit()
