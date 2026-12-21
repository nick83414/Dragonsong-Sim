extends SceneTree
func _initialize():call_deferred("check")
func press(code):
	var event=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	Input.parse_input_event(event)
	await process_frame
	await process_frame
func check():
	root.get_node("Global").encounter=1
	var ui=root.get_node("DragonTW")
	change_scene_to_file("res://scenes/dsr/p3/p3_lc_main.tscn")
	await scene_changed
	await process_frame
	ui.find_child("KeyboardSettings",true,false).pressed.emit()
	var pad=ui.pad
	pad.fields_keys[0].pressed.emit()
	await press(KEY_J)
	pad.fields_keys[3].pressed.emit()
	await press(KEY_K)
	ui.find_child("KeyboardSetup",true,false).get_child(-1).get_child(2).pressed.emit()
	await process_frame
	var mode=ui.find_child("InputMode",true,false)
	var keyboard=ui.find_child("KeyboardSettings",true,false)
	var gamepad=ui.find_child("GamepadSettings",true,false)
	assert(keyboard.is_visible_in_tree() and not gamepad.visible)
	mode.item_selected.emit(1)
	assert(gamepad.is_visible_in_tree() and not keyboard.visible)
	gamepad.pressed.emit()
	var form=ui.find_child("CrossSetup",true,false)
	form.find_child("Slot7",true,false).select(1)
	form.get_child(-1).get_child(2).pressed.emit()
	await process_frame
	mode.item_selected.emit(0)
	assert(keyboard.is_visible_in_tree() and not gamepad.visible)
	assert(pad.slots[7]==1 and pad.attack_keys[0]==KEY_K)
	print("PASS mode-specific settings")
	ui.find_child("Phase5",true,false).pressed.emit()
	await scene_changed
	await process_frame
	assert(pad.actions[0].get_node("KeybindMargin/KeybindLabel").text=="J")
	var b=pad.actions[3]
	assert(b.get_node("KeybindMargin/KeybindLabel").text=="K")
	await press(KEY_K)
	assert(pad.next_skill==5)
	assert(b.get_node("CooldownSweep").value>80)
	assert(b.get_node("CooldownMargin/CooldownLabel").text.strip_edges()=="3")
	assert(b.get_node("KeybindMargin/KeybindLabel").visible)
	print("PASS keyboard and cooldown")
	quit()
