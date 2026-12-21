extends SceneTree
func _initialize():call_deferred("check")
func button(key):
	for down in [true,false]:
		var e=InputEventJoypadButton.new()
		e.button_index=key
		e.pressed=down
		Input.parse_input_event(e)
		await process_frame
func trigger(axis,value):
	var e=InputEventJoypadMotion.new()
	e.axis=axis
	e.axis_value=value
	Input.parse_input_event(e)
	await process_frame
func check():
	root.get_node("Global").encounter=1
	var ui=root.get_node("DragonTW")
	var pad=ui.pad
	change_scene_to_file("res://scenes/dsr/p3/p3_lc_main.tscn")
	await scene_changed
	await process_frame
	var mode=ui.find_child("InputMode",true,false)
	assert(mode.selected==0)
	mode.item_selected.emit(1)
	var edit=mode.get_parent().get_child(1)
	edit.pressed.emit()
	var form=ui.find_child("CrossSetup",true,false)
	form.find_child("Slot7",true,false).select(1)
	form.get_child(-1).get_child(2).pressed.emit()
	await process_frame
	assert(pad.slots[7]==1 and pad.slots[15]==5)
	ui.find_child("Phase3",true,false).pressed.emit()
	await scene_changed
	await process_frame
	var ctrl=current_scene.get_node("Controllers/TargetController")
	var pc=current_scene.get_node("Characters/Player")
	assert(pad.cells.size()==16)
	print("HUD ",pad.cells[0].get_global_rect())
	assert(pad.cells[0].get_child(0).texture==null)
	for cell in pad.cells:
		assert(cell.size==Vector2(40,40) and cell is Panel)
	for i in 650:
		if ctrl.valid_targets.size()>=2:break
		await process_frame
	print("targets ",ctrl.valid_targets)
	assert(ctrl.valid_targets.size()>=2)
	var delta=ctrl.valid_targets[0].global_position-pc.global_position
	pc.model.rotation.y=atan2(-delta.x,-delta.z)
	await button(JOY_BUTTON_A)
	assert(ctrl.current_target==ctrl.valid_targets[0])
	await button(JOY_BUTTON_DPAD_RIGHT)
	assert(ctrl.current_target==ctrl.valid_targets[1])
	pc.model.rotation.y=atan2(-delta.x,-delta.z)
	await button(JOY_BUTTON_A)
	assert(ctrl.current_target==ctrl.valid_targets[1])
	await button(JOY_BUTTON_DPAD_LEFT)
	assert(ctrl.current_target==ctrl.valid_targets[0])
	assert(not pad.actions[1].disabled)
	await button(JOY_BUTTON_B)
	assert(ctrl.current_target==null)
	pc.model.rotation.y=atan2(-delta.x,-delta.z)
	await button(JOY_BUTTON_A)
	for i in [5,6,7,15]:
		assert(pad.cells[i].get_child(0).texture!=null)
	await trigger(JOY_AXIS_TRIGGER_RIGHT,1)
	await button(JOY_BUTTON_Y)
	assert(not pad.jumping and not Input.is_action_pressed("jump"))
	await button(JOY_BUTTON_X)
	assert(pad.next_skill==5 and pad.cells[15].get_node("ComboFrame").visible)
	assert(pad.gcd.time_left>2.4 and pad.gcd.time_left<=2.5)
	await button(JOY_BUTTON_A)
	assert(pad.next_skill==5)
	for i in 126:await process_frame
	await button(JOY_BUTTON_A)
	assert(pad.queued_skill==5 and pad.next_skill==5)
	var display=pad.cells[15].get_child(0)
	assert(display.get_node("CooldownSweep").value>0)
	assert(display.get_node("CooldownMargin/CooldownLabel").text.strip_edges()=="1")
	for i in 26:await process_frame
	assert(pad.next_skill==6 and pad.cells[14].get_node("ComboFrame").visible)
	assert(not pad.cells[15].get_node("ComboFrame").visible)
	for i in 152:await process_frame
	await button(JOY_BUTTON_B)
	assert(pad.next_skill==0 and not pad.cells[14].get_node("ComboFrame").visible)
	await button(JOY_BUTTON_DPAD_DOWN)
	print("arms ",pc.kb_resist," held ",pad.held)
	assert(pc.kb_resist and ctrl.current_target==ctrl.valid_targets[0])
	await trigger(JOY_AXIS_TRIGGER_RIGHT,0)
	await trigger(JOY_AXIS_TRIGGER_LEFT,1)
	await button(JOY_BUTTON_A)
	assert(pad.actions[0].disabled)
	var c=pc.find_child("PlayerMovementController",true,false)
	var start=pc.global_position
	c.target_rotation=c.twist_pivot.rotation.y+PI/2
	pc.model.rotation.y=c.target_rotation
	var expected=Vector3.FORWARD.rotated(Vector3.UP,c.target_rotation)*c.dash_distance
	await button(JOY_BUTTON_DPAD_RIGHT)
	for i in 35:await process_frame
	print("dash ",pc.global_position-start," expected ",expected)
	assert((pc.global_position-start).distance_to(expected)<0.1)
	assert(ctrl.current_target==ctrl.valid_targets[0])
	await trigger(JOY_AXIS_TRIGGER_LEFT,0)
	var y=InputEventJoypadButton.new()
	y.button_index=JOY_BUTTON_Y
	y.pressed=true
	Input.parse_input_event(y)
	await process_frame
	assert(Input.is_action_pressed("jump"))
	y.pressed=false
	Input.parse_input_event(y)
	await process_frame
	assert(not Input.is_action_pressed("jump"))
	var old=current_scene.get_instance_id()
	await button(JOY_BUTTON_X)
	for i in 15:await process_frame
	assert(old!=current_scene.get_instance_id())
	await trigger(JOY_AXIS_TRIGGER_RIGHT,1)
	for pair in [[1,2],[3,0],[1,2],[2,3],[2,0],[1,2],[2,3],[1,2],[1,2]]:
		pad.gcd.stop()
		await button([JOY_BUTTON_X,JOY_BUTTON_A,JOY_BUTTON_B][pair[0]-1])
		assert(pad.cells[15].get_node("ComboFrame").visible==(pair[1]==2))
		assert(pad.cells[14].get_node("ComboFrame").visible==(pair[1]==3))
		print("attack ",pair[0]," next ",pair[1])
	print("PASS gamepad")
	quit()
