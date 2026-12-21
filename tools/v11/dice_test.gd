extends SceneTree
func _initialize():call_deferred("check")
func check():
	root.get_node("Global").encounter=1
	var ui=root.get_node("DragonTW")
	change_scene_to_file("res://scenes/dsr/p3/p3_lc_main.tscn")
	await scene_changed
	await process_frame
	assert(not current_scene.get_node("QuickSelectTW/ForceArrow").button_pressed)
	for enabled in [true,false]:
		current_scene.get_node("QuickSelectTW/ForceArrow").button_pressed=enabled
		await scene_changed
		await process_frame
		for i in [1,2,3,0]:
			ui.strategy=4 if i%2 else 0
			current_scene.get_node("QuickSelectTW/Dice").item_selected.emit(i)
			await scene_changed
			await process_frame
			var lc=current_scene.find_child("LimitCut")
			var pc=current_scene.get_node("Characters/Player")
			assert(current_scene.get_node("QuickSelectTW/Dice").selected==i)
			assert(current_scene.get_node("QuickSelectTW/ForceArrow").button_pressed==enabled)
			lc.assign_arrows()
			var count=0
			assert([lc.party.lc1.size(),lc.party.lc2.size(),lc.party.lc3.size()]==[3,2,3])
			assert((lc.party.lc1.values()+lc.party.lc2.values()+lc.party.lc3.values()).count(pc)==1)
			for k in range(1,4):
				var group=lc.party[lc.lc_key_str[k]]
				if group.values().has(pc):
					count+=1
					assert(i==0 or i==k)
					if enabled:
						assert(lc.has_arrows[lc.lc_key_str[k]] and group.find_key(pc) in ["up","down"])
					else:
						assert(lc.forced_arrow==0)
			assert(count==1)
			print("PASS dice ",i," forced ",enabled)
	ui.switch_phase(5)
	await scene_changed
	assert(not current_scene.has_node("QuickSelectTW/Dice"))
	print("PASS dice UI")
	quit()
