extends SceneTree
var server
var room
var limit
func _initialize():call_deferred("check")
func check():
	server=OS.get_cmdline_user_args()[0]=="server"
	root.get_node("Global").encounter=1
	change_scene_to_file("res://scenes/dsr/p3/p3_lc_main.tscn")
	await scene_changed
	await process_frame
	var ui=root.get_node("DragonTW")
	room=ui.room
	if server:
		ui.select_strategy(4)
		await scene_changed
		await process_frame
	room.solo_meteor=server
	if server:
		ui.force_arrow=true
		root.get_node("DsrSavedVariables").save_data.p3.in_line=3
	if server: ui.angle_index=3
	room.flip()
	room.port.text="24796"
	room.job.select(0 if server else 3)
	room.nick.text="Host" if server else "Guest"
	if not server:
		await create_timer(2.4).timeout
		print("DISCOVERY ",room.found)
		room.job.select(0)
		room.connect_room(false)
		await create_timer(1.5).timeout
		assert(room.peer==null and room.notice.contains("職位"))
		print("PASS duplicate")
		room.job.select(3)
	room.connect_room(server)
	print("CONNECT ",server,room.notice)
	for phase in [0,5,6,1,2,3,4]:
		limit=Time.get_ticks_msec()+24000
		while not room.started or room.members.size()<2 or room.phase!=phase or room.remotes.is_empty():
			if Time.get_ticks_msec()>limit:
				print("TIMEOUT ",room.status.text, room.members,room.phase,room.received,room.notice)
				quit(1)
				return
			await process_frame
		assert(ui.strategy==4)
		if phase==3:
			assert(current_scene.find_child("WB1Button",true,false).disabled)
			assert(current_scene.find_child("WrothMarkersButton",true,false).disabled)
		var pc=room.players[room.local_job]
		assert(pc.is_player())
		assert(current_scene.find_child("DSRSequenceSelectButton",true,false).get_selected_id()==phase)
		Input.action_press("move_forward" if server else "move_right")
		await create_timer(0.6).timeout
		Input.action_release("move_forward" if server else "move_right")
		await create_timer(0.8).timeout
		var list=current_scene.get_node("UI/FailList")
		list.add_fail("Player looked at Eye Gaze" if phase<5 else ("【MT】踩進火圈" if server else "【H2】踩進冰圈"))
		await create_timer(0.45).timeout
		var labels=[]
		for child in list.find_children("*","Label",true,false):
			if child.visible: labels.append(child.text)
		print("SHARED ",phase," ",labels)
		for role in ["MT","H2"]:
			var expected="【%s】"%role + ("看向了龍眼。" if phase<5 else ("踩進火圈" if role=="MT" else "踩進冰圈"))
			assert(labels.count(expected)==1)
		print("ASSIGN ",phase," ",room.assignments(current_scene))
		print("CHECK ",phase," ",room.round_id," ",room.players[0].position," ",room.players[3].position," ",room.received)
		if phase==0:
			var lc=current_scene.find_child("LimitCut")
			assert(lc.forced_arrow==3 and lc.party.lc3.find_key(room.players[0]) in ["up","down"])
			print("PASS host dice")
			assert(lc.nidhogg.global_basis.z.z>0.99 and lc.positions.lc_setup.lc1.up.x<0)
			var p=current_scene.find_child("LimitCut").party
			for k in p:
				print("LC ",k," ",p[k].values().map(func(n):return n.get_role()))
		if phase==5:
			var practice=current_scene.get_node("Practice3D")
			assert(practice.angle_menu.selected==3 and 0 in practice.steps[1].marked)
			if not server:
				await create_timer(0.65).timeout
				practice.target_menu.item_selected.emit(1)
			while room.meteor_mask!=9 or not room.started:
				await process_frame
			practice=current_scene.get_node("Practice3D")
			assert(practice.target_menu.selected==1 and room.meteor_mask==9)
			assert(0 in practice.steps[1].marked and 3 in practice.steps[1].marked)
			print("PASS online forced pair")
			await create_timer(0.5).timeout
			print("TOWERS ",practice.steps[2].spots)
			if server:
				practice.idx=2
				practice.begin_step()
				for i in 8:
					practice.actors[i].position=practice.point(practice.steps[2].spots[i],0)
				practice.actors[3].position=Vector3.ZERO
				practice.time=0.01
				practice._process(0.02)
			await create_timer(0.45).timeout
			assert(practice.running)
			assert(practice.failures.back()=="【H2】第一輪漏踩塔")
			print("PASS shared tower warning")
			if server:
				await create_timer(0.4).timeout
				practice.target_menu.item_selected.emit(4)
			while room.meteor_mode!=4 or not room.started:
				await process_frame
			practice=current_scene.get_node("Practice3D")
			assert(practice.pair_menus[0].disabled==(not server))
			if server:
				await create_timer(0.4).timeout
				practice.pair_menus[0].item_selected.emit(6)
			while room.meteor_pair[0]!=6 or not room.started:
				await process_frame
			practice=current_scene.get_node("Practice3D")
			assert(6 in practice.steps[1].marked and 7 in practice.steps[1].marked)
			print("PASS custom network pair")
		if phase>=5:
			var w=current_scene.get_node("Practice3D")
			print("TWROLL ",w.steps[1].get("marked",w.steps[2].get("red")))
		if server:
			await create_timer(2 if phase==4 else 1).timeout
			var order=[0,5,6,1,2,3,4]
			if phase!=4:
				ui.switch_phase(order[order.find(phase)+1])
	print("PASS NETWORK")
	if not server:
		await create_timer(0.8).timeout
		room.disconnect_room("test")
		await scene_changed
		assert(not room.active())
		assert(ui.strategy==0)
		print("PASS leave")
	quit()
