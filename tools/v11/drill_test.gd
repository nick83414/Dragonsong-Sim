# Exercise both retained 3D timelines with all eight roles.
extends SceneTree
func _initialize():call_deferred("check")
func check():
	root.get_node("Global").encounter=1
	root.get_node("DragonTW").training=0
	change_scene_to_file("res://scenes/dsr/p3/p3_lc_main.tscn")
	await scene_changed
	var w=current_scene.get_node("Practice3D")
	assert(not w.meteor_notice.visible)
	for ids in [[0,3],[5,7]]:
		w.steps[1].marked=ids
		for k in [1,2,w.steps.size()-1]:
			w.idx=k
			w.begin_step()
			assert(w.meteor_notice.visible==(k!=w.steps.size()-1))
			assert(("TH" if ids[0]<4 else "DPS") in w.meteor_notice.text)
			for i in ids:
				assert(w.JOB[i] in w.meteor_notice.text)
				if k==1:
					assert(w.JOB[i] in w.badges[i].text)
	w.restart()
	assert(not w.meteor_notice.visible)
	print("PASS TH and DPS notices")
	w.running=false
	for m in 2:
		for j in 8:
			for trial in 12:
				w.steps.clear()
				w.failures.clear()
				w.angle_menu.select(trial%3)
				if m==0:
					w.meteors()
				else:
					w.eyes()
				w.idx=0
				w.time=w.steps[0].duration
				for s in w.steps:
					w.agents=s.spots.duplicate()
					w.guard=j in s.get("knock",[])
					w.advance(w.time+0.01,j)
				assert(not w.warning_kind and w.failures.is_empty(),str(m,j,w.failures))
	print("PASS: 192 drills")
	for offset in [49,51]:
		w.steps.clear()
		w.meteors()
		for k in [2,w.steps.size()-1]:
			w.failures.clear()
			w.idx=k
			w.time=0.1
			w.agents=w.steps[k].spots.duplicate()
			var role=0
			if k==2:
				while w.steps[k].towers[role].length()>150:
					role+=1
			var center=w.steps[k].towers[role]
			w.agents[role]=center-center.normalized()*offset
			w.advance(0.2,role)
			assert((w.warning_kind==0)==(offset<50))
			if offset>50:
				assert(w.warning_roles==1<<role)
				assert(w.warning_kind==(1 if k==2 else 2))
	for radius in [274,275,276]:
		w.failures.clear()
		w.idx=1
		w.time=0.1
		w.agents=w.steps[1].spots.duplicate()
		var role=w.steps[1].marked[0]
		w.agents[role]=w.agents[role].normalized()*radius
		w.advance(0.2,role)
		assert(w.failures.is_empty() if radius<275 else "月環" in w.failures.back())
	print("PASS tower and moon boundaries")
	w.steps.clear()
	w.meteors()
	w.failures.clear()
	var marked=w.steps[3].marked
	var fixed=Vector2(350,0)
	w.idx=2
	w.time=0.1
	w.agents=w.steps[2].spots.duplicate()
	w.agents[marked[0]]=fixed
	w.agents[marked[1]]=Vector2(-350,0)
	w.advance(0.1,marked[0])
	assert(w.steps[3].trail.is_empty())
	for k in 7:
		w.idx=k+3
		var step=w.steps[w.idx]
		assert(is_equal_approx(w.time,1.426))
		w.agents=step.spots.duplicate()
		w.agents[marked[0]]=fixed
		var off_path=Vector2(-350,k*10)
		w.agents[marked[1]]=Vector2(-350,(k+1)*10)
		w.guard=step.has("knock")
		w.advance(1.416,marked[0])
		assert(step.trail.size()==2*k)
		w.advance(0.01,marked[0])
		var trail=w.steps[w.idx].trail
		assert(trail.size()==2*(k+1))
		assert(trail[-2]==fixed and trail[-1]==off_path)
		if k>0:
			assert(w.meteor_overlap)
	w.steps.clear()
	w.meteors()
	assert(w.steps[3].trail.is_empty() and not w.meteor_overlap)
	w.idx=3
	w.steps[3].locked={w.steps[3].marked[0]:Vector2.ZERO,w.steps[3].marked[1]:Vector2.ZERO}
	w.begin_step()
	w.running=true
	for actor in w.actors:
		actor.position=Vector3.ZERO
	w.time=0.01
	w._process(0.02)
	assert(w.running and w.idx==4 and "隕石距離過近" in w.failures.back())
	w.restart()
	assert(w.running and not w.meteor_overlap)
	print("PASS warning and restart")
	print("PASS live meteor drops")
	quit()
