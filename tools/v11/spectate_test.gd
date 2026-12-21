extends SceneTree
func _initialize():call_deferred("check")
func toggle(b,on):
	b.button_pressed=on
	b.pressed.emit()
func check():
	var k=int(OS.get_cmdline_user_args()[0])
	root.get_node("Global").encounter=1
	var ui=root.get_node("DragonTW")
	ui.training=1 if k in [3,4] else 0
	ui.room.solo_meteor=k<3
	ui.angle_index=k%3
	root.get_node("SavedVariables").save_data.settings.player_role=5 if k==4 else 0
	change_scene_to_file("res://scenes/dsr/p3/p3_lc_main.tscn")
	await scene_changed
	await process_frame
	var w=current_scene.get_node("Practice3D")
	var b=current_scene.find_child("SpectateButton",true,false)
	var pc=w.actors[w.me]
	var speed=pc.move_speed
	if k==5:
		while w.me in w.steps[9].knock:w.restart()
	toggle(b,true)
	await process_frame
	await process_frame
	assert(w.spectating)
	if k==1:
		while w.idx<4:await process_frame
		toggle(b,false)
		await process_frame
		await process_frame
		assert(not w.spectating and pc.move_speed==speed and not w.runner_speeds.has(pc))
		toggle(b,true)
		w.restart()
	while w.running:await process_frame
	print("RESULT ",k," ",w.me," ",w.failures)
	assert(w.failures.is_empty() and pc.move_speed==speed)
	toggle(b,false)
	await process_frame
	assert(not pc.spectate_mode)
	print("PASS ",k)
	quit()
