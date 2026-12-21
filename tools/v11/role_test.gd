extends SceneTree
func _initialize():call_deferred("check")
func check():
	root.get_node("Global").encounter=1
	root.get_node("DragonTW").training=1
	change_scene_to_file("res://scenes/dsr/p3/p3_lc_main.tscn")
	await scene_changed
	await process_frame
	for j in range(8):
		var w = current_scene.get_node("Practice3D")
		print("ROLE ",w.me," ",w.actors[w.me].name)
		assert(w.me==j)
		var actor=w.actors[j]
		var start=actor.global_position
		Input.action_press("move_forward")
		await create_timer(0.55).timeout
		Input.action_release("move_forward")
		print("MOVE ",actor.global_position-start)
		assert(actor.global_position.distance_to(start)>1.0)
		assert(abs(actor.global_position.z-start.z)>1.0)
		if j==7:
			break
		var b=current_scene.find_child("RoleSelectButton",true,false)
		b.select(j+1)
		b.item_selected.emit(j+1)
		await scene_changed
		await process_frame
	print("PASS roles")
	quit()
