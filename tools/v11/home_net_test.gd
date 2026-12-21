extends SceneTree
func _initialize():call_deferred("check")
func check():
	var host=OS.get_cmdline_user_args().has("server")
	root.get_node("Global").encounter=1
	var ui=root.get_node("DragonTW")
	change_scene_to_file("res://scenes/dsr/p3/p3_lc_main.tscn")
	await scene_changed
	await process_frame
	var room=ui.room
	assert(ui.has_node("PhasePicker") and room.visible)
	if not host:ui.find_child("MovementMode",true,false).item_selected.emit(1)
	room.toggle.pressed.emit()
	assert(room.panel.visible)
	room.port.text="24844"
	room.address.text="127.0.0.1"
	room.job.select(0 if host else 3)
	if host:room.create.pressed.emit()
	else:room.join.pressed.emit()
	for phase in [5,2]:
		while not room.started or room.members.size()!=2 or room.phase!=phase:
			await process_frame
		assert(not ui.has_node("PhasePicker") and not room.panel.visible)
		assert(ui.cfg.get_value("ui","turn_on_move",false)==(not host))
		print("PASS home ",phase," ",host)
		await create_timer(1.5).timeout
		if host and phase==5:ui.switch_phase(2)
	quit()
