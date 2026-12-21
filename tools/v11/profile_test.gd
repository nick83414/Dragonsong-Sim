extends SceneTree
func _initialize():call_deferred("check")
func button(key):return current_scene.find_child(key,true,false)
func check():
	root.get_node("Global").encounter=1
	var ui=root.get_node("DragonTW")
	var sv=root.get_node("DsrSavedVariables")
	var data=sv.save_data
	data.p6.merge({"wb_1":2,"wb_2":0,"first_vow":3,"wroth":1,"t_markers":2},true)
	data.p5.lineup.reverse()
	data.p5.dooms=1
	var saved=data.duplicate(true)
	change_scene_to_file("res://scenes/dsr/"+ui.BASE_SCENES[0]+".tscn")
	await scene_changed
	for i in [3,4,3,0]:
		ui.select_strategy(i)
		await scene_changed
		await process_frame
		assert(button("StratButton").disabled==(i>=3))
		assert(not button("ArrowButton").disabled and not button("InLineButton").disabled)
		for phase in [1,2,3,4,0]:
			ui.switch_phase(phase)
			await scene_changed
			await process_frame
			if phase==2:
				assert(button("StratButton").disabled==(i>=3))
				assert(button("DothLineupButton").disabled==(i==4))
				if i!=4:assert(data.p5.lineup==saved.p5.lineup)
			if phase==3:
				for key in ["WB1Button","WB2Button"]:
					assert(button(key).disabled==(i>=3))
				for key in ["WrothSpreadButton","WrothMarkersButton"]:
					assert(button(key).disabled==(i==4))
				assert(not button("VowButton").disabled and button("VowButton").selected==3)
				print("LABEL ",button("WB1Button").get_parent().get_node("Opt1Label").text," ",button("WB1Button").text)
		print("PASS strategy ",i)
	assert(data.p6==saved.p6 and data.p5==saved.p5 and data.p3.nidhogg==saved.p3.nidhogg)
	print("PASS restore")
	quit()
