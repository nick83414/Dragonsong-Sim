extends SceneTree
func _initialize():call_deferred("check")
func check():
	root.get_node("Global").encounter=1
	var ui=root.get_node("DragonTW")
	ui.training=0
	ui.angle_index=0
	ui.room.solo_meteor=true
	change_scene_to_file("res://scenes/dsr/p3/p3_lc_main.tscn")
	await scene_changed
	await process_frame
	var w=current_scene.get_node("Practice3D")
	var pc=w.actors[w.me]
	var c=pc.find_child("PlayerMovementController",true,false)
	print("speed ",c.move_speed," push ",w.PUSH," wait ",w.INNER_WAIT)
	w.rng.seed=123
	w.restart()
	while w.idx<3:
		pc.position=w.point(w.steps[w.idx].spots[w.me],0)
		await process_frame
	assert(is_equal_approx(c.move_speed,6*w.UNIT*w.SCALE))
	var start=w.steps[2].spots[w.me].normalized()
	var distance=0.0
	var prev=start
	var last=0
	var arrived=false
	var elapsed=0.0
	while w.idx<10:
		var pos=Vector2(pc.position.x,pc.position.z)
		distance+=prev.angle_to(pos)
		prev=pos
		if last!=w.idx:
			print("time ",elapsed," deg ",rad_to_deg(distance)," r ",pos.length()," overlap ",w.meteor_overlap)
			last=w.idx
		if not arrived and distance>=PI:
			arrived=true
			print("arrival ",elapsed)
		if distance<PI:
			var direction=pos.normalized().rotated(0.055)
			var radius=maxf(330,w.field_edge(w.steps[w.idx],direction).length())
			var aim=direction*radius*w.SCALE-pos
			c.twist_pivot.rotation.y=atan2(-aim.x,-aim.y)
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		pc.kb_resist=true
		await process_frame
		elapsed+=1.0/60
	Input.action_release("move_forward")
	print("end ",rad_to_deg(distance)," overlap ",w.meteor_overlap," errors ",w.failures)
	assert(not w.meteor_overlap and w.failures.is_empty())
	assert(abs(elapsed-7*1.426)<1.0/60+0.00001)
	print("target ",w.steps[10].spots[w.me]*w.SCALE," actual ",pc.position," elapsed ",elapsed)
	assert(abs(rad_to_deg(distance)-180)<4)
	for frame in 170:
		var aim=w.steps[10].spots[w.me]*w.SCALE-Vector2(pc.position.x,pc.position.z)
		if aim.length()<2:break
		c.twist_pivot.rotation.y=atan2(-aim.x,-aim.y)
		Input.action_press("move_forward")
		await process_frame
	Input.action_release("move_forward")
	assert(Vector2(pc.position.x,pc.position.z).distance_to(w.steps[10].spots[w.me]*w.SCALE)<w.SOAK_RADIUS*w.SCALE)
	assert(is_equal_approx(c.move_speed,6*w.UNIT*w.SCALE))
	var trail=w.steps[9].trail
	print("last to opposite start ",trail[12].distance_to(trail[1])," ",trail[13].distance_to(trail[0])," minimum ",2*w.METEOR_RADIUS)
	w.running=false
	for r in [w.INNER_WAIT,80,90,100,w.INNER_TOWER]:
		pc.position=w.point(w.at(1,r),0)
		pc.velocity=Vector3.ZERO
		pc.kb_resist=false
		pc.knockback(w.PUSH*w.SCALE,Vector2.ZERO)
		await create_timer(0.65).timeout
		print("inner ",r," landing ",pc.position.length()/w.SCALE)
		assert(abs(pc.position.length()/w.SCALE-w.TOWER_RADIUS)<w.SOAK_RADIUS)
	for sprint in [false,true]:
		pc.position=Vector3.ZERO
		pc.velocity=Vector3.ZERO
		if sprint:pc.sprint()
		Input.action_press("move_forward")
		for frame in 25:await physics_frame
		var origin=pc.position
		for frame in 60:await physics_frame
		Input.action_release("move_forward")
		var speed=Vector2(pc.position.x-origin.x,pc.position.z-origin.z).length()/(w.SCALE*w.UNIT)
		print("measured speed ",speed)
		assert(absf(speed-(7.8 if sprint else 6.0))<0.02)
	print("PASS continuous and knockback")
	quit()
