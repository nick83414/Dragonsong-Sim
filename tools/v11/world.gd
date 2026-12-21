extends "res://tw/drill.gd"

const SCALE = 0.1
const ROLES = ["t1","t2","h1","h2","m1","m2","r1","r2"]
var exercise = 0
var actors = []
var me = 0
var arena = Node3D.new()
var effects = Node3D.new()
var ropes = []
var badges = []
var meteor_notice: Label
var target_menu: OptionButton
var pair_menus = []
var spheres = {}
var impacts = Node3D.new()
var goal
var departed = []
var running = false
var fail_list

func _ready():
	layer = 4
	var scene = get_parent()
	scene.get_node("EncounterController/LimitCut/LimitCutSeq").stop()
	scene.get_node("EncounterController").process_mode = Node.PROCESS_MODE_DISABLED
	scene.get_node("Enemies").hide()
	scene.get_node("Enemies").process_mode = Node.PROCESS_MODE_DISABLED
	fail_list = scene.get_node("UI/FailList")
	scene.get_node("UI/Buttons/RoleSelectButton").item_selected.connect(change_job)
	var party = scene.get_node("Controllers/PartyController").party
	for key in ROLES:
		actors.append(party[key])
		if party[key].is_player():
			me = actors.size()-1
	add_child(arena)
	arena.add_child(effects)
	arena.add_child(impacts)
	floor_art()
	setup_eye_icons()
	for i in 8:
		badges.append(caption("",Vector3.ZERO,Color.WHITE))
	hint = CheckButton.new()
	hint.text = "建議站位"
	hint.button_pressed = false
	hint.focus_mode = Control.FOCUS_NONE
	add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	hint.offset_left = -408
	hint.offset_right = -250
	hint.offset_top = 21
	hint.offset_bottom = 59
	if exercise==0:
		meteor_notice = Label.new()
		add_child(meteor_notice)
		meteor_notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		meteor_notice.offset_left = -250
		meteor_notice.offset_right = 250
		meteor_notice.offset_top = 52
		meteor_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		meteor_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
		meteor_notice.add_theme_font_size_override("font_size",26)
		meteor_notice.add_theme_constant_override("outline_size",8)
		meteor_notice.add_theme_color_override("font_outline_color",Color.BLACK)
		add_angles(self)
		angle_menu.select(get_node("/root/DragonTW").angle_index)
		angle_menu.item_selected.connect(change_angle)
		var room = get_node("/root/DragonTW").room
		target_menu = OptionButton.new()
		add_child(target_menu)
		target_menu.add_item("隕石點名　隨機")
		target_menu.add_item("隕石點名　必定被點")
		for label in ["點 TH 組","點 DPS 組","自訂"]:
			target_menu.add_item("隕石點名　"+label)
		place_menu(target_menu,3)
		var forced = (room.meteor_mask & (1<<me))!=0 if room.active() else room.solo_meteor
		var mode = room.target_mode()
		target_menu.select(mode if mode else (1 if forced else 0))
		if room.active() and not room.host:
			for option in [2,3,4]:
				target_menu.set_item_disabled(option,true)
			target_menu.disabled = mode!=0
		if mode==4:
			add_pair_menus(room)
		if room.active() and mode==0 and not room.valid_meteors(room.meteor_mask | (1<<me)):
			target_menu.set_item_disabled(1,true)
			target_menu.tooltip_text = "已有人指定點名，最多兩人且須同為坦補或同為 DPS。"
		target_menu.item_selected.connect(change_target)
	agents = ring(0)
	restart()

# Normal walking covers half the outer track in seven drop intervals.
# Scale the controller once so sprint activation/expiry remains independent.
const HALF_TURN_FACTOR = PI*RUN_RADIUS*SCALE/(7*METEOR_INTERVAL*14.3)
var half_turn_active = false

func update_pace(s):
	var enabled = s.get("angle",0)==180 and s.has("drop") and me in s.marked
	if enabled==half_turn_active:
		return
	var control = actors[me].find_child("PlayerMovementController",true,false)
	if control:
		control.move_speed *= HALF_TURN_FACTOR if enabled else 1.0/HALF_TURN_FACTOR
		half_turn_active = enabled

var runner_speeds = {}
var edge_segment = 0
var spectating = false

func auto_move(i):
	return i!=me or spectating

func sync_spectator(s):
	var player = actors[me]
	if spectating==player.spectate_mode:
		return
	spectating = player.spectate_mode
	if not spectating:
		if runner_speeds.has(player):
			player.move_speed = runner_speeds[player]
			runner_speeds.erase(player)
		player.move_to(Vector2(player.position.x,player.position.z))
		return
	# Join the current movement without restarting the mechanic or rerolling.
	if s.has("drop") and me in s.marked:
		steer_runner(s,me,edge_segment)
	elif s.has("swap_delay") and time>s.duration-s.swap_delay:
		player.move_to(steps[idx-1].spots[me]*SCALE)
	elif me in departed:
		player.move_to(steps[idx+1].spots[me]*SCALE)
	elif not (idx>0 and steps[idx-1].has("knock") and me not in steps[idx-1].knock):
		player.move_to(s.spots[me]*SCALE)


func restore_runners():
	for bot in runner_speeds:
		bot.move_speed = runner_speeds[bot]
	runner_speeds.clear()

func steer_runner(s,i,segment):
	var bot = actors[i]
	if not runner_speeds.has(bot):
		runner_speeds[bot] = bot.move_speed
	var dst = s.spots[i]
	var span = s.duration
	if s.angle==150:
		var start = steps[idx-1].spots[i].normalized()
		var direction = start.rotated(start.angle_to(dst)*segment/7.0)
		dst = field_edge(s,direction)
		span /= 7.0
	var distance = Vector2(bot.position.x,bot.position.z).distance_to(dst*SCALE)
	# Let the native bot controller idle at the target on the stop/start route.
	if s.angle==120:
		bot.move_speed = runner_speeds[bot]
	else:
		bot.move_speed = maxf(0.01,distance/span)
		# Aim beyond the waypoint so native arrival tolerance cannot idle mid-route.
		var here = Vector2(bot.position.x,bot.position.z)
		dst += here.direction_to(dst*SCALE)*(1.2/SCALE)
	bot.move_to(dst*SCALE)

func restart():
	meteor_timer.fill(0.0)
	restore_runners()
	for child in impacts.get_children():
		child.free()
	var room = get_node("/root/DragonTW").room
	if room.active():
		rng.seed = room.round_id
	steps.clear()
	failures.clear()
	fail_list.clear_list()
	match exercise:
		0: meteors(room.target_mask(me),room.target_mode())
		1:
			eyes()
	sync_eye_icons()
	idx = 0
	running = true
	begin_step()

func point(v,h=0.18):
	return Vector3(v.x*SCALE,h,v.y*SCALE)

func mesh(parent,shape,pos,color):
	var n = MeshInstance3D.new()
	n.mesh = shape
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if color.a < 1:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	n.position = pos
	return n

func loop(parent,v,r,c,w=0.13):
	var shape = TorusMesh.new()
	shape.inner_radius = r-w
	shape.outer_radius = r+w
	shape.rings = 80
	shape.ring_segments = 6
	return mesh(parent,shape,point(v,0.21),c)

func disc(v,r,c,h=0.035,parent=effects):
	var shape = CylinderMesh.new()
	shape.top_radius = r
	shape.bottom_radius = r
	shape.height = h
	mesh(parent,shape,point(v,0.14+h/2),Color(c,0.23))
	loop(parent,v,r,c)

func caption(txt,pos,c,parent=arena):
	var l = Label3D.new()
	parent.add_child(l)
	l.position = pos
	l.text = txt
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.fixed_size = true
	l.pixel_size = 0.001
	l.font_size = 34
	l.outline_size = 10
	l.modulate = c
	l.no_depth_test = true
	return l

const P2_MAP = "res://tw/DSR_P2a_Arena.png"
const P2_CUSTOM = "user://p2-floor.png"
var floor_plane: MeshInstance3D

func show_floor(texture):
	if not floor_plane:
		var plane = PlaneMesh.new()
		plane.size = Vector2(75,75)
		floor_plane = mesh(arena,plane,Vector3.UP*0.09,Color.WHITE)
		floor_plane.name = "ArenaFloor"
	floor_plane.material_override.albedo_texture = texture
	if texture.has_alpha():
		floor_plane.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

func p2_texture(img):
	if img.get_width()>4096:
		img.resize(4096,4096,Image.INTERPOLATE_BILINEAR)
	img.generate_mipmaps()
	var texture = ImageTexture.create_from_image(img)
	get_node("/root/DragonTW").set_meta("p2_floor",texture)
	show_floor(texture)

func import_floor(files):
	if files.size()!=1 or files[0].get_extension().to_lower()!="png":
		return
	var img = Image.new()
	if img.load(files[0])!=OK or img.get_width()!=img.get_height():
		return
	if img.save_png(P2_CUSTOM)==OK:
		p2_texture(img)

func eye_anchor(red):
	return point(Vector2(156 if red else -156,0),3)

func dragon_eyes():
	var path = "res://assets/dsr/p5/enemies/dragon_eye/red_eye.glb"
	var model = load(path) if ResourceLoader.exists(path) else null
	for red in [false,true]:
		var anchor = eye_anchor(red)
		var c = RED if red else BLUE
		loop(arena,Vector2(anchor.x,0)/SCALE,4,c)
		if not model:
			caption("紅眼" if red else "藍眼",anchor,c)
			continue
		var eye = model.instantiate()
		eye.name = "RedEye" if red else "BlueEye"
		arena.add_child(eye)
		eye.position = anchor
		# Raw GLB faces +Z. P5 flips its child by 180 degrees.
		eye.look_at(Vector3.UP*anchor.y,Vector3.UP,true)
		eye.scale = Vector3.ONE*1.55
		if red:
			continue
		for part in eye.find_children("*","MeshInstance3D",true,false):
			for i in part.mesh.get_surface_count():
				var source = part.get_active_material(i)
				var blue = ShaderMaterial.new()
				blue.shader = Shader.new()
				blue.shader.code = """
shader_type spatial;
uniform sampler2D diffuse_map : source_color;
uniform sampler2D glow_map : source_color;
uniform sampler2D detail_map : hint_normal;
vec3 azure(vec3 c) {
	return vec3(c.b, mix(c.g,c.r,0.32),c.r);
}
void fragment() {
	ALBEDO = azure(texture(diffuse_map,UV).rgb);
	EMISSION = azure(texture(glow_map,UV).rgb);
	NORMAL_MAP = texture(detail_map,UV).rgb;
	ROUGHNESS = 0.45;
}
"""
				blue.set_shader_parameter("diffuse_map",source.albedo_texture)
				blue.set_shader_parameter("glow_map",source.emission_texture)
				blue.set_shader_parameter("detail_map",source.normal_texture)
				part.set_surface_override_material(i,blue)

func floor_art():
	var folder = OS.get_executable_path().get_base_dir()
	if exercise==0:
		get_window().files_dropped.connect(import_floor)
		var tw = get_node("/root/DragonTW")
		if tw.has_meta("p2_floor"):
			show_floor(tw.get_meta("p2_floor"))
		else:
			for path in [P2_CUSTOM,folder.path_join("dsu-p2b-cropped.png"),P2_MAP]:
				if not FileAccess.file_exists(path):
					continue
				var img = Image.new()
				if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK:
					p2_texture(img)
					break
	else:
		var path = folder.path_join("dsu-p4-cropped.png")
		if FileAccess.file_exists(path):
			var img = Image.load_from_file(path)
			if img and not img.is_empty():
				img.generate_mipmaps()
				show_floor(ImageTexture.create_from_image(img))
	var tint = BLUE if exercise==1 else GOLD
	if exercise==1:
		dragon_eyes()
		for i in 4:
			var edge = BoxMesh.new()
			edge.size = Vector3(75,0.08,0.22)
			var border = mesh(arena,edge,point(at(i*2,375),0.2),tint)
			border.rotation.y = i*PI/2
	else:
		loop(arena,Vector2.ZERO,ARENA_RADIUS*SCALE,tint)
		loop(arena,Vector2.ZERO,36.9,Color(tint,0.45),0.05)
	for i in 8:
		caption(["北","東北","東","東南","南","西南","西","西北"][i],point(at(i,380),2),tint)

func beam(a,b,c,width):
	var shape = BoxMesh.new()
	shape.size = Vector3(width,0.1,1)
	var n = mesh(effects,shape,a,c)
	connect_points(n,a,b)
	return n

func connect_points(n,a,b):
	n.position = (a+b)/2
	var d = b-a
	if d.length()>0.01:
		n.look_at(b,Vector3.RIGHT if abs(d.normalized().y)>0.99 else Vector3.UP)
		n.scale = Vector3(1,1,d.length())

func clear_fx():
	if dive_bar:
		dive_bar.hide()
	if meteor_notice:
		meteor_notice.hide()
	for child in effects.get_children():
		child.free()
	ropes.clear()
	for badge in badges:
		badge.text = ""
	spheres.clear()
	goal = null

func moon_ring():
	var shape = ImmediateMesh.new()
	shape.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 129:
		var direction = Vector3(cos(TAU*i/128),0,sin(TAU*i/128))
		shape.surface_add_vertex(direction*MOON_EDGE*SCALE)
		shape.surface_add_vertex(direction*ARENA_RADIUS*SCALE)
	shape.surface_end()
	mesh(effects,shape,Vector3.UP*0.19,Color(1,0.28,0.08,0.45)).name = "MoonRing"
	loop(effects,Vector2.ZERO,MOON_EDGE*SCALE,FIRE)

var meteor_timer = [0.,0.,0.,0.,0.,0.,0.,0.]

func party_warning(kind,mask):
	var msg = warning_message(kind,mask)
	failures.append(msg)
	var room = get_node("/root/DragonTW").room
	room.showing_failure = true
	fail_list.add_fail(msg)
	room.showing_failure = false

var dive_bar: CanvasLayer
var dive_progress: ProgressBar

func show_dive_cast():
	if time > DIVE_CAST_SECONDS + 0.000001:
		return
	# P4 shares P3's scene. Use its native HUD with the practice clock.
	if not dive_bar:
		dive_bar = get_parent().find_child("CastBar",true,false)
		var box = dive_bar.get_node("MarginContainer/VBoxContainer")
		box.get_node("Label").text = "幻象衝"
		dive_progress = box.get_node("ProgressBar")
	if not dive_bar.visible:
		dive_bar.show()
		get_node("/root/DragonTW").center_cast(dive_bar.get_node("MarginContainer"))
	dive_progress.value = dive_progress.max_value*(1.0-time/DIVE_CAST_SECONDS)

func begin_step():
	departed.clear()
	if steps[idx].has("hold"):
		burst.clear()
	clear_fx()
	var s = steps[idx]
	update_pace(s)
	if exercise==0 and idx==1:
		for role in s.marked:
			meteor_timer[role] = 23.0
		sync_eye_icons()
	if meteor_notice and idx>0 and idx<steps.size()-1:
		var targets = steps[1].marked
		var th = targets[0]<4
		meteor_notice.text = "隕石點名　%s　%s" % ["TH（坦補）" if th else "DPS",names(targets)]
		meteor_notice.modulate = BLUE if th else GOLD
		meteor_notice.show()
	restore_runners()
	edge_segment = 1
	spectating = actors[me].spectate_mode
	var duration = float(s.duration)
	for i in 8:
		var dst = s.spots[i]*SCALE
		var actor = actors[i]
		var landing = idx>0 and steps[idx-1].has("knock") and i not in steps[idx-1].knock
		if auto_move(i) and not s.has("swap_delay") and not landing:
			if s.has("drop") and i in s.marked and actor.is_physics_processing():
				steer_runner(s,i,edge_segment)
			else:
				actor.move_to(dst)
	# The mechanic clock must not slow down when someone moves away.
	time = duration
	if s.has("dives"):
		show_dive_cast()
	guard = false
	goal = loop(effects,s.spots[me],4.55,GREEN,0.21)
	goal.position.y += 0.24
	goal.visible = hint.button_pressed
	if not s.has("preview_delay"):
		draw_fields(s)
	for i in 8:
		var badge = badges[i]
		badge.modulate = Color.WHITE
		if s.has("red"):
			ropes.append(beam(Vector3.UP,actors[i].position,BLUE,0.19))
		if i in s.get("marked",[]):
			badge.text = "◆ 隕石　"+JOB[i]
			badge.modulate = RED

func tower_chime():
	var sound = AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = 24000
	var samples = PackedByteArray()
	samples.resize(21600)
	for i in 10800:
		var t = i/24000.0
		var env = minf(t/0.005,1.0)*exp(-10*t)*clampf((0.45-t)/0.04,0,1)
		var tone = sin(TAU*660*t)+0.5*sin(TAU*990*t)+0.22*sin(TAU*1320*t)
		samples.encode_s16(i*2,roundi(9000*env*tone))
	sound.data = samples
	return sound

func fade_rim(v,color,width,seconds):
	var rim = loop(effects,v,SOAK_RADIUS*SCALE,color,width)
	rim.position.y = 0.29
	rim.add_to_group("TowerPulse")
	var fade = rim.create_tween()
	fade.tween_property(rim.material_override,"albedo_color:a",0.0,seconds)
	fade.tween_callback(rim.queue_free)

func resolve_first_towers():
	for v in steps[idx-1].towers:
		fade_rim(v,Color(1,1,1,0.99),0.32,0.18)
	var cue = AudioStreamPlayer.new()
	cue.name = "TowerChime"
	cue.stream = tower_chime()
	effects.add_child(cue)
	cue.play()

func rise_tower(v,radius):
	var column = Node3D.new()
	effects.add_child(column)
	column.add_to_group("RisingTower")
	column.position = point(v,0.14)
	var shape = CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = 3.5
	mesh(column,shape,Vector3.UP*1.75,Color(GOLD,0.23))
	column.scale.y = 0.01
	column.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(column,"scale:y",1.0,0.3)
	loop(effects,v,radius,GOLD)
	fade_rim(v,Color(1.5,1.2,0.42,0.95),0.26,0.5)

func draw_fields(s):
	# Only the first meteor step introduces wave two. Later drops redraw it.
	var transition = exercise==0 and s.has("drop") and s.number==1
	if transition:
		resolve_first_towers()
	for key in ["small_yellow","small_blue"]:
		for v in s.get(key,[]):
			var preview = SphereMesh.new()
			preview.radius = 1.4
			preview.height = 2.8
			var color = GOLD if key=="small_yellow" else BLUE
			var ball = mesh(effects,preview,point(v,0.875),Color(color,0.78))
			ball.add_to_group("preview_orbs")
	if s.has("moon"):
		moon_ring()
	for key in ["ice","fire","towers","balls","yellow","trail"]:
		for v in s.get(key,[]):
			var c = {"towers":GOLD,"ice":BLUE,"fire":FIRE,"balls":BLUE,"yellow":GOLD,"trail":RED}[key]
			var radius = FIELD_RADIUS*SCALE if key in ["ice","fire"] else 3.2
			if key=="trail":
				radius = METEOR_RADIUS*SCALE
			if key=="towers":
				radius = SOAK_RADIUS*SCALE
			var group = effects
			if s.has("eyes"):
				if burst.has(v):
					continue
				group = Node3D.new()
				effects.add_child(group)
				group.position = point(v,0)
				disc(Vector2.ZERO,3.2,c,0.05,group)
			elif transition and key=="towers":
				rise_tower(v,radius)
			else:
				disc(v,radius,c,3.5 if key=="towers" else 0.05)
			if key in ["balls","yellow","trail"]:
				var orb = SphereMesh.new()
				orb.radius = 1.45
				orb.height = 2.9
				var obj = mesh(effects,orb,point(v,2),Color(c,0.78))
				if s.has("eyes"):
					obj.reparent(group)
					obj.scale = Vector3.ONE*(3.2/1.45)
					spheres[v] = group
					group.scale = Vector3.ONE*(orb_size(s)/32.0)

func _process(delta):
	if get_tree().paused:
		return
	if exercise==0 and meteor_timer.max()>0:
		for i in 8:
			meteor_timer[i] = maxf(0.0,meteor_timer[i]-delta)
			if meteor_timer[i]<0.000001:
				meteor_timer[i] = 0.0
		sync_eye_icons()
	if not running:
		if exercise==1 and (dive_vuln.max()>0 or cooldown.max()>0 or fire_vuln.max()>0):
			for i in 8:
				cooldown[i] = maxf(0,cooldown[i]-delta)
			tick_vuln(delta)
			sync_eye_icons()
		return
	var s = steps[idx]
	if s.has("preview_delay"):
		var reveal_at = s.duration-s.preview_delay
		if time>reveal_at and time-delta<=reveal_at:
			draw_fields(s)
	var actor = actors[me]
	sync_spectator(s)
	if s.get("angle",0)==150:
		var segment = mini(7,1+floori((s.duration-time)*7.0/s.duration+0.0001))
		if segment>edge_segment:
			edge_segment = segment
			for i in s.marked:
				if runner_speeds.has(actors[i]):
					steer_runner(s,i,segment)
	for i in 8:
		var pos = actors[i].position
		agents[i] = Vector2(pos.x,pos.z)/SCALE
		badges[i].position = pos+Vector3.UP*4.4
	goal.visible = hint.button_pressed
	if s.has("knock"):
		guard = (me in s.knock) if spectating else actor.kb_resist
	var prev = idx
	var count = failures.size()
	if s.has("swap_delay") and time > s.duration-s.swap_delay and time-delta <= s.duration-s.swap_delay:
		for i in 8:
			if auto_move(i):
				actors[i].move_to(s.spots[i]*SCALE)
	for v in spheres.keys():
		var group = spheres[v]
		group.scale = Vector3.ONE*(orb_size(s)/32.0)
		if s.has("hold"):
			continue
		for pos in agents:
			if pos.distance_to(v)>orb_size(s):
				continue
			record_orb(s,v)
			spheres.erase(v)
			group.queue_free()
			var color = RED if s.has("hold") else (GOLD if s.has("yellow") else BLUE)
			var flash = mesh(arena,SphereMesh.new(),point(v,1.4),Color(color,0.75))
			var tween = flash.create_tween()
			tween.tween_property(flash,"scale",Vector3.ONE*(2*SPLASH_RADIUS*SCALE),0.38)
			tween.parallel().tween_property(flash.material_override,"albedo_color:a",0.0,0.38)
			tween.tween_callback(flash.queue_free)
			break
	var resisted = guard
	advance(delta,me)
	for index in range(count,failures.size()):
		fail_list.add_fail(failures[index])
	if warning_kind and exercise==0:
		var room = get_node("/root/DragonTW").room
		if not room.active() or room.host:
			if room.active():
				room.broadcast(["p2_warning",room.round_id,warning_kind,warning_roles])
			party_warning(warning_kind,warning_roles)
	if exercise==1:
		sync_eye_icons()
	if prev == idx:
		if s.has("dives"):
			show_dive_cast()
		if s.has("exchange"):
			for i in 8:
				var done = exchanged(s,i)
				if done == (i in departed):
					continue
				if done:
					departed.append(i)
				else:
					departed.erase(i)
				var dst = steps[idx+1].spots[i] if done else s.spots[i]
				if i==me:
					goal.position = point(dst,0.45)
				if auto_move(i):
					actors[i].move_to(dst*SCALE)
		for i in ropes.size():
			var red = i in red_team
			var c = RED if red else BLUE
			var anchor = eye_anchor(red)
			connect_points(ropes[i],anchor,actors[i].position+Vector3.UP*1.45)
			ropes[i].material_override.albedo_color = c
		return
	# Snapshot the hit at resolution. The next step clears its own effects.
	for victim in s.get("dives",[]):
		var zone = Node3D.new()
		impacts.add_child(zone)
		disc(Vector2.ZERO,DIVE_RADIUS*SCALE,RED,0.05,zone)
		var pos = actors[victim].position
		zone.position = Vector3(pos.x,0,pos.z)
		zone.create_tween().tween_interval(0.5).finished.connect(zone.queue_free)
	if s.has("knock"):
		for i in 8:
			if (i==me and not resisted) or (i!=me and i not in s.knock):
				actors[i].knockback(PUSH*SCALE,Vector2.ZERO)
	if idx < steps.size():
		begin_step()
	else:
		clear_fx()
		running = false

func change_job(_index):
	get_parent().save_variables()
	get_tree().reload_current_scene.call_deferred()

func change_angle(index):
	get_node("/root/DragonTW").angle_index = index
	get_tree().reload_current_scene.call_deferred()

func add_pair_menus(room):
	var pair = room.target_pair()
	for n in 2:
		var menu = OptionButton.new()
		add_child(menu)
		pair_menus.append(menu)
		place_menu(menu,4+n)
		menu.disabled = room.active() and not room.host
		for slot in 8:
			menu.add_item(JOB[slot])
			menu.set_item_disabled(slot,slot==pair[1-n] or (n==1 and not room.valid_pair(pair[0],slot)))
		menu.select(pair[n])
		menu.item_selected.connect(change_pair.bind(n))

func change_pair(slot,n):
	var room = get_node("/root/DragonTW").room
	if room.active() and not room.host:
		return
	var pair = room.target_pair()
	if slot==pair[1-n] or (n==1 and not room.valid_pair(pair[0],slot)):
		return
	pair[n] = slot
	if not room.valid_pair(pair[0],pair[1]):
		pair[1] = slot ^ 1
	if room.active():
		room.reload_host()
	else:
		get_tree().reload_current_scene.call_deferred()

func change_target(index):
	var room = get_node("/root/DragonTW").room
	var mode = index if index>=2 else 0
	if room.active():
		if room.host and (mode or room.meteor_mode):
			room.meteor_mode = mode
			room.meteor_mask = (1<<me) if index==1 else 0
			room.reload_host()
		elif not mode:
			target_menu.select(1 if room.meteor_mask & (1<<me) else 0)
			room.request_meteor(me,index==1)
	else:
		room.solo_mode = mode
		room.solo_meteor = index==1
		get_tree().reload_current_scene.call_deferred()

# The two native rows share the mechanic clocks, including pause and restart.
var eye_icons = []
func eye_texture(kind):
	var art = """<svg xmlns="http://www.w3.org/2000/svg" width="96" height="120" viewBox="0 0 32 40">
	<defs>
	<linearGradient id="rim" x2="0" y2="1"><stop stop-color="#fff5ea"/><stop offset=".45" stop-color="#473747"/><stop offset="1" stop-color="#dcb3aa"/></linearGradient>
	<linearGradient id="red" x2=".3" y2="1"><stop stop-color="#ec665b"/><stop offset=".55" stop-color="#941919"/><stop offset="1" stop-color="#440909"/></linearGradient>
	<linearGradient id="split"><stop stop-color="#142680"/><stop offset=".42" stop-color="#3172ed"/><stop offset=".52" stop-color="#271438"/><stop offset=".63" stop-color="#ee3027"/><stop offset="1" stop-color="#800726"/></linearGradient>
	<linearGradient id="silver" x2=".8" y2=".5"><stop stop-color="#95817e"/><stop offset="1" stop-color="#fffafa"/></linearGradient>
	</defs>
	<path d="M1 4Q1 1 4 1H28Q31 1 31 4V29L16 38L1 29Z" stroke="#190e1f" stroke-width="1.6"/>
	<path d="M2 4Q2 2 4 2H28Q30 2 30 4V28L16 36L2 28Z" fill="url(#FIELD)" stroke="url(#rim)"/>
	"""
	if kind==3:
		art += """<g stroke="#ffecdc" stroke-width="1.8" fill="none">
		<circle cx="16" cy="16" r="10"/><path d="M16 3V11M16 21V30M3 16H11M21 16H29"/>
		<circle cx="16" cy="16" r="2" fill="#fff"/></g>"""
	elif kind==2:
		art += """<path d="M6 13L13 18V7H19V18L26 13L16 31Z" fill="#ff8721" stroke="#641a08" stroke-width="2"/>
		<path d="M7 14L14 20V8H18V20L25 14L16 29Z" fill="#ffaf35" stroke="#fff0be"/>
		<path d="M16 26Q10 23 15 19L16 21L18 16Q22 23 16 26" fill="#fffdeb"/>"""
	elif kind==0:
		art += """<g stroke-linejoin="round" stroke-width="1.3">
		<path d="M10 4Q4 11 10 16L7 14Q4 23 14 30L12 23L15 25Q16 19 11 12L13 14Z" fill="#112268" stroke="#88ceff"/>
		<path d="M23 4Q25 9 20 15L26 11Q29 19 22 25L23 19Q16 23 18 30Q12 23 18 14L17 17Z" fill="#990323" stroke="#ff9984"/>
		<path d="M10 9L14 21M21 11L16 22" stroke="#fff" fill="none"/></g>"""
	else:
		art += """<path d="M23 6V30L15 26V24H8L12 20H6Z" fill="#370713" stroke="#320510" stroke-width="2"/>
		<path d="M22 5V28L14 24V22H8L12 18H6Z" fill="url(#silver)" stroke="#eee1d7" stroke-width=".65"/>"""
	var img = Image.new()
	if img.load_svg_from_string(art.replace("FIELD","split" if kind==0 else "red")+"</svg>")!=OK:
		push_error("Practice status icon unavailable")
		return null
	return ImageTexture.create_from_image(img)

func setup_eye_icons():
	var party = get_parent().get_node("UI/PartyList")
	var textures = {3:eye_texture(3)} if exercise==0 else {0:eye_texture(0),1:eye_texture(1),2:eye_texture(2)}
	for i in 8:
		var rows = [party.member_containers[ROLES[i]].get_node("AuraContainer")]
		if i==me:
			rows.append(party.player_debuff_container)
		for row in rows:
			var personal = row==party.player_debuff_container
			for kind in textures:
				var icon = TextureRect.new()
				icon.name = ["TetherLock","DiveVulnerability","FireVulnerability","MeteorTarget"][kind]
				icon.texture = textures[kind]
				icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				icon.custom_minimum_size = Vector2(34,43) if personal else Vector2(25,32)
				icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				icon.tooltip_text = ["換線冷卻，暫時無法交換紅藍線","突刺易傷，不能再承受幻象衝","火屬性易傷，不能再承受黃球或藍球爆炸","隕石點名，沿外圈順時針放隕石"][kind]
				icon.hide()
				row.add_child(icon)
				var count = Label.new()
				icon.add_child(count)
				count.mouse_filter = Control.MOUSE_FILTER_IGNORE
				count.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
				count.add_theme_font_size_override("font_size",17 if personal else 13)
				count.add_theme_constant_override("outline_size",4)
				count.add_theme_color_override("font_outline_color",Color.BLACK)
				eye_icons.append([i,kind,icon,count])

func sync_eye_icons():
	var timers = [cooldown,dive_vuln,fire_vuln,meteor_timer]
	for item in eye_icons:
		var seconds = ceili(timers[item[1]][item[0]])
		item[2].visible = seconds>0
		item[3].text = str(seconds) if seconds else ""
