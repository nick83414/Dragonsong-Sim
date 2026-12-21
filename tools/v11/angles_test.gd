extends SceneTree
func _initialize():call_deferred("check")
func check():
	root.get_node("Global").encounter=1
	var ui=root.get_node("DragonTW")
	ui.training=0
	change_scene_to_file("res://scenes/dsr/p3/p3_lc_main.tscn")
	await scene_changed
	await process_frame
	assert(current_scene.get_node("Practice3D").angle_menu.selected==3)
	var model=current_scene.get_node("Practice3D")
	assert(model.farthest_pair([0,-1],[-1])==[-1,-1])
	assert(model.farthest_pair([0,1],[0,-1])==[0,0])
	assert(model.farthest_pair([-1,1],[0])==[-1,0])
	assert(model.farthest_pair([0,1],[-1,1])==[1,1])
	var seen = {}
	var pairs = {}
	var fallback = false
	for k in [3,0,1,2]:
		var w=current_scene.get_node("Practice3D")
		assert(not w.goal.visible and not w.hint.button_pressed)
		assert(w.hint.position.x>1100 and w.hint.position.y<50)
		w.hint.button_pressed=true
		await process_frame
		await process_frame
		assert(w.goal.visible)
		assert(w.angle_menu.selected==k)
		for trial in 80:
			w.steps.clear()
			w.meteors()
			var ids=w.steps[1].marked
			var p=w.steps[2].towers
			for i in 4:
				var center=w.steps[2].fire[i]
				for tower in [w.at(2*i+1,w.INNER_TOWER),w.at(2*i+2.0/3,w.TOWER_RADIUS),w.at(2*i+4.0/3,w.TOWER_RADIUS)]:
					assert(is_equal_approx(center.distance_to(tower),w.FIELD_RADIUS))
			for tower in p+w.steps.back().towers:
				if tower.length()>150:
					assert(is_equal_approx(tower.length()+w.SOAK_RADIUS,375.0))
					assert(is_equal_approx(tower.length()-w.SOAK_RADIUS,w.MOON_EDGE))
			var roles=[[0,3,1,2],[6,5,7,4]]
			var team=0 if ids[0]<4 else 1
			var m=roles[team]
			var others=roles[1-team]
			var pair=ids.duplicate()
			pair.sort()
			pairs[str(pair)]=true
			if m[1] in ids and m[3] in ids:
				m=[m[3],m[2],m[1],m[0]]
			elif m[1] in ids or m[3] in ids:
				var src=1 if m[1] in ids else 3
				var dst=0 if m[0] not in ids else 2
				var temp=m[src]
				m[src]=m[dst]
				m[dst]=temp
			for i in 4:
				var axis=w.at(2*i,210)
				assert(w.steps[1].spots[m[i]]==axis and w.steps[1].spots[others[i]]==axis)
				assert(p[m[i]].length()>300)
				var second=p[others[i]]
				var cw=w.at(2*i+1,112)
				if second.length()>300:
					if i%2==1:
						assert(abs(axis.angle_to(p[m[i]]))<0.001 or axis.angle_to(p[m[i]])<0 and axis.angle_to(second)>0)
				elif cw in p:
					assert(second==cw)
				else:
					fallback=true
				assert(w.steps.back().spots[others[i]]==w.at(2*i+1,w.TOWER_RADIUS))
				assert(w.steps.back().spots[m[i]].distance_to(w.at(2*i+(4 if i%2==0 else 0),w.TOWER_RADIUS))<0.01)
			assert(w.steps[2].fire==w.steps[3].fire and not w.steps[2].has("moon"))
			for opening in w.steps.slice(0,2):
				assert(opening.spots.all(func(v): return v.length()<w.MOON_EDGE))
				assert(opening.moon and opening.fire.size()==4 and opening.towers==p)
			for i in 8:
				var safe=w.steps[2].spots[i]
				assert(safe.distance_to(p[i])<w.SOAK_RADIUS)
				for v in w.steps[2].fire:
					assert(safe.distance_to(v)>w.FIELD_RADIUS)
				if p[i].length()<150:
					assert(w.steps[2].fire.any(func(v):return abs(v.distance_to(p[i])-w.FIELD_RADIUS)<15))
			var chosen=p[m[0]].distance_to(p[m[2]])
			for north in [p[m[0]],p[others[0]]]:
				for south in [p[m[2]],p[others[2]]]:
					if min(north.length(),south.length())>300:
						assert(chosen+0.01>=north.distance_to(south))
			var angle=abs(rad_to_deg(p[ids[0]].angle_to(p[ids[1]])))
			if k==3:
				assert(roundi(angle) in w.ANGLES)
				seen[roundi(angle)] = true
			else:
				assert(abs(angle-w.ANGLES[k])<0.001)
			for i in 8:
				for j in range(i):
					assert(p[i].distance_to(p[j])>64)
			for s in w.steps.slice(3,10):
				assert(s.outer.size() in [5,6])
				assert(s.fire.size()==4 and s.ice.size()==4)
				for i in 8:
					assert(w.field_error(s,s.spots[i],i)=="")
					if i not in s.outer:
						assert(s.spots[i].length()<90)
			assert(w.field_error(w.steps[4],w.steps[4].fire[0],0)=="踩進火圈")
			assert(w.field_error(w.steps[4],w.steps[4].ice[0],0)=="踩進冰圈")
		assert(w.angle_menu.anchor_right==1 and w.angle_menu.position.y>=105)
		print("PASS angle ",w.angle_menu.text)
		if k!=2:
			w.angle_menu.item_selected.emit((k+1)%4)
			await scene_changed
			await process_frame
	assert(seen.size()==3 and pairs.size()==12 and fallback)
	print("PASS all 12 swaps, both tower waves and inner fallback")
	var d=current_scene.get_node("Practice3D")
	d.restart()
	while d.time>5.0:
		assert(not d.effects.has_node("MoonRing"))
		await process_frame
	assert(d.idx==0 and d.steps[0].duration==8.0)
	assert(d.effects.has_node("MoonRing"))
	print("PASS P2 reveal after 3 seconds")
	while d.idx<10 and d.running:
		d.actors[d.me].position=d.point(d.steps[d.idx].spots[d.me],0)
		await process_frame
	assert(d.idx==10 and not d.meteor_overlap)
	await create_timer(0.85).timeout
	for i in 8:
		if i not in d.steps[9].outer and i!=d.me:
			var pos=d.actors[i].position
			print("CHECK landing ",i,pos)
			assert(Vector2(pos.x,pos.z).distance_to(d.steps[10].spots[i]*0.1)<3.2)
	ui.switch_phase(6)
	await scene_changed
	await process_frame
	d=current_scene.get_node("Practice3D")
	assert(not d.goal.visible)
	d.set_process(false)
	d.actors[d.me].position=Vector3(30,0,0)
	d._process(d.time+0.1)
	assert(d.failures.is_empty())
	for k in [8,10,12,14]:
		d.idx=k
		d.running=true
		d.begin_step()
		d._process(0.1)
		assert(d.ropes.size()==8 and d.impacts.get_child_count()==0)
		for i in 8:
			assert(d.badges[i].text.is_empty())
		d._process(d.time+0.1)
		assert(d.impacts.get_child_count()==2)
		for i in 2:
			var victim=d.steps[k].dives[i]
			assert(victim in d.red_team and d.badges[victim].text.is_empty())
			assert(d.eye_icons.any(func(e):return e[0]==victim and e[1]==1 and e[2].visible and e[3].text=="13"))
			assert(d.impacts.get_child(i).position.x==d.actors[victim].position.x)
		await create_timer(0.4).timeout
		assert(d.impacts.get_child_count()==2)
		await create_timer(0.17).timeout
		assert(d.impacts.get_child_count()==0)
	print("PASS fields, hints, dives")
	quit()
