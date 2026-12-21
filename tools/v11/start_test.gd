extends SceneTree
func _initialize():call_deferred("check")
func check():
	root.get_node("Global").encounter=1
	var ui=root.get_node("DragonTW")
	change_scene_to_file("res://scenes/dsr/p3/p3_lc_main.tscn")
	await scene_changed
	await process_frame
	assert(current_scene.process_mode==Node.PROCESS_MODE_DISABLED)
	ui.get_node("PhasePicker").find_child("Phase5",true,false).pressed.emit()
	for i in 7:
		await scene_changed
		await process_frame
		var menu=current_scene.find_child("DSRSequenceSelectButton",true,false)
		var id=ui.PHASE_ORDER[i]
		print(i," ",menu.text," ",ui.room.phase)
		assert(menu.selected==i and menu.get_selected_id()==id and ui.room.phase==id)
		assert(not ui.has_node("PhasePicker"))
		if id>=5:assert(current_scene.get_node("Practice3D").exercise==id-5)
		if i<6:
			menu.select(i+1)
			menu.item_selected.emit(i+1)
	var pad=ui.pad
	pad.attack(4)
	pad.gcd.start(0.51)
	pad.attack(5)
	assert(pad.queued_skill==0)
	pad.gcd.start(0.5)
	pad.attack(6)
	assert(pad.queued_skill==6 and pad.next_skill==5)
	pad.attack(5)
	assert(pad.queued_skill==5)
	for i in 33:await process_frame
	assert(pad.next_skill==6 and pad.queued_skill==0 and pad.gcd.time_left>2.3)
	pad.gcd.start(0.4)
	pad.attack(6)
	current_scene.find_child("ReturnHome",true,false).pressed.emit()
	await scene_changed
	await process_frame
	assert(ui.has_node("PhasePicker") and pad.queued_skill==0 and pad.home)
	ui.get_node("PhasePicker").find_child("Phase5",true,false).pressed.emit()
	await scene_changed
	await process_frame
	assert(pad.gcd.is_stopped() and pad.next_skill==0 and ui.training==0)
	print("PASS queue and return")
	print("PASS picker and phase order")
	quit()
