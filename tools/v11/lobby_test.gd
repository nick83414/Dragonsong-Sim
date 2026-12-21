extends SceneTree
func _initialize():call_deferred("check")
func check():
	root.get_node("Global").encounter=1
	change_scene_to_file("res://scenes/dsr/p3/p3_lc_main.tscn")
	await scene_changed
	await process_frame
	var ui=root.get_node("DragonTW")
	var r=ui.room
	r.port.text="24972"
	r.connect_room(true)
	await scene_changed
	for phase in [0,1,2,3,3,3,3,3,4]:
		if phase!=0:
			if phase==3:
				ui.strategy=4
				root.get_node("DsrGlobal").p6_selected_seq=seq
				seq+=1
			ui.switch_phase(phase)
			await scene_changed
		print("CASE ",phase," ",seq)
		await create_timer([17,26,28,16,15][phase]).timeout
		print("DONE ",phase)
	r.disconnect_room("done")
	await scene_changed
	print("PASS LOBBY")
	quit()
var seq=0
