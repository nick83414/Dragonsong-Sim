# Execute in a fresh profile against the installed v1.1 pack.
extends SceneTree

func _initialize():
	call_deferred("check")

func check():
	root.get_node("Global").encounter = 1
	root.get_node("DsrGlobal").p6_selected_seq = 2
	var ui = root.get_node("DragonTW")
	ui.strategy = 4
	change_scene_to_file("res://scenes/dsr/p6/p6_main.tscn")
	await scene_changed
	var seq = current_scene.find_child("Wroth")
	await create_timer(19).timeout
	var controller = seq.target_marker_controller
	assert(controller.active_markers.size() == 8)
	var order = ["sp1","sp2","sp3","sp4","st2","fr2","st1","fr1"]
	var expected = ["tar_1","tar_2","tar_3","tar_4","link_1","stop_1","link_2","stop_2"]
	for i in order.size():
		var node = seq.party_wroth[order[i]].get_node(controller.lockon_marker_path)
		assert(node.get_child_count() == 1)
		assert(node.get_child(0).scene_file_path == controller.marker_scene_paths[expected[i]])
	for row in ["sn_spread", "ss_spread"]:
		for cast in ["wing", "tail"]:
			var pos = seq.pc_positions[row][cast]
			assert(pos.sp1.x < pos.sp2.x and pos.sp2.x < pos.sp3.x and pos.sp3.x < pos.sp4.x)
			assert(pos.sp4.x <= 0 and pos.st2.x > 0 and pos.st2.x < pos.st1.x)
			assert(pos.st2.distance_to(pos.fr2) < 3 and pos.st1.distance_to(pos.fr1) < 3)
	await create_timer(17).timeout
	assert(controller.active_markers.is_empty())
	print("PASS: 8 markers, 4 layouts, cleanup")
	quit()
