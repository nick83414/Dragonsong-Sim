extends SceneTree
func _initialize():call_deferred("check")
func check():
	root.get_node("Global").encounter=1
	root.get_node("DragonTW").training=1
	change_scene_to_file("res://scenes/dsr/p3/p3_lc_main.tscn")
	await scene_changed
	await process_frame
	var w=current_scene.get_node("Practice3D")
	assert(w.eye_icons.size()==27)
	w.running=false
	w.cooldown[w.me]=3
	w.dive_vuln[w.me]=13
	w.sync_eye_icons()
	assert(w.badges.all(func(b):return b.text.is_empty()))
	var active=w.eye_icons.filter(func(e):return e[2].visible)
	assert(active.size()==4)
	for e in active:
		assert(e[3].text==("3" if e[1]==0 else "13"))
		assert(e[2].texture!=null)
	w._process(3.0)
	assert(w.eye_icons.filter(func(e):return e[2].visible and e[3].text=="10").size()==2)
	w._process(10.0)
	assert(not w.eye_icons.any(func(e):return e[2].visible))
	w.cooldown.fill(3)
	w.dive_vuln.fill(13)
	w.sync_eye_icons()
	w.restart()
	assert(not w.eye_icons.any(func(e):return e[2].visible))
	print("PASS dual icons, personal and party, expiry and reset")
	quit()
