extends SceneTree
func _initialize():call_deferred("check")
func check():
	root.get_node("Global").encounter=1
	var ui=root.get_node("DragonTW")
	for i in [3,4,1,3]:
		ui.strategy=i
		root.get_node("DsrSavedVariables").save_data.p3.nidhogg=1
		change_scene_to_file("res://scenes/dsr/p3/p3_lc_main.tscn")
		await scene_changed
		await process_frame
		var n=current_scene.find_child("LimitCut")
		var p=n.positions
		var ring=n.nidhogg.get_node("../HitboxRing")
		assert(is_equal_approx(ring.rotation.y, -PI/2 if i==1 else PI/2))
		print("PASS ring ",i," ",ring.rotation_degrees.y)
		if i==1:
			assert(p.lc_setup.lc1.up.x>0)
			continue
		assert(n.nidhogg.global_basis.z.z>0.99)
		for g in ["lc1","lc3"]:
			assert(p.lc_setup[g].up.x<0 and p.lc_setup[g].down.x>0 and p.lc_setup[g].circle.y>0)
		assert(p.t2_p1.lc2.up.y<0 and p.t2_p1.lc2.down.y<0 and p.west.x>0 and p.t2_west.x>0)
		for group in n.party:
			for key in n.party[group]:
				var pos=n.party[group][key].position
				assert(Vector2(pos.x,pos.z).distance_to(p.spawn_pos[group][key])<0.1)
		if i==4:
			for tick in 46:
				await create_timer(1).timeout
				if tick in [13,14,15,24,38]:
					for group in n.party:
						n.has_arrows[group]=true
				if tick in [19,29,41]:
					var group={19:"lc1",29:"lc2",41:"lc3"}[tick]
					for key in ["up","down"]:
						var actor=n.party[group][key]
						if actor.is_player():continue
						var facing=actor.get_arrow_vector(1.0,"up")-actor.position
						print("CHECK ",group,key," ",actor.position," ",facing)
						assert(facing.x>0.98)
		print("PASS north ",i)
	quit()
